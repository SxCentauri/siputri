import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/aturan_haid.dart';
import '../../core/zona_waktu.dart';
import '../sync/antrean_kirim.dart';
import 'database.dart';

/// Akses data periode haid di HP. Setiap perubahan ditulis
/// ke tabel dan antrean kirim dalam satu transaksi, lalu dikirim lewat
/// `/sinkron`. Semua kueri disaring dengan id pengguna, sehingga akun lain
/// di HP yang sama tidak bisa membacanya.
///
/// Melempar [KesalahanHaid] bila aturan dilanggar; tampilan memilih
/// kalimat dari jenisnya. Tanggal tidak pernah dicatat ke log.
class PeriodeHaidRepository {
  PeriodeHaidRepository(
    this._db, {
    required this.zonaPerangkat,
    DateTime Function()? waktuSekarang,
    Uuid? uuid,
  }) : _waktuSekarang = waktuSekarang ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final DateTime Function() _waktuSekarang;
  final Uuid _uuid;

  /// Zona HP untuk menentukan "hari ini".
  final String zonaPerangkat;

  String _hariIni() => hariIniDiZona(_waktuSekarang(), zonaPerangkat);

  /// Periode yang tidak dihapus milik [penggunaId], terbaru lebih dulu.
  Future<List<PeriodeHaidData>> riwayatPeriode(String penggunaId) {
    return _kueriAktif(penggunaId).get();
  }

  /// Sama dengan [riwayatPeriode], selalu mengikuti isi database.
  Stream<List<PeriodeHaidData>> pantauRiwayat(String penggunaId) {
    return _kueriAktif(penggunaId).watch();
  }

  /// Haid yang sedang berjalan, atau `null`. Bila (karena data dari HP lain
  /// belum disamakan) ada lebih dari satu, yang mulainya paling akhir.
  Future<PeriodeHaidData?> periodeBerjalan(String penggunaId) async {
    return _berjalanDari(await riwayatPeriode(penggunaId));
  }

  /// Sama dengan [periodeBerjalan], selalu mengikuti isi database.
  Stream<PeriodeHaidData?> pantauPeriodeBerjalan(String penggunaId) {
    return pantauRiwayat(penggunaId).map(_berjalanDari);
  }

  /// Mencatat haid mulai [tanggal] (`YYYY-MM-DD`). Mengembalikan id baru.
  Future<String> mulaiHaid(String penggunaId, String tanggal) {
    return _db.transaction(() async {
      final semua = await riwayatPeriode(penggunaId);
      final kesalahan = periksaMulaiHaid(
        mulai: tanggal,
        hariIni: _hariIni(),
        lain: semua.map(_rentang),
      );
      if (kesalahan != null) throw KesalahanHaid(kesalahan);

      final sekarang = _waktuSekarang().toUtc();
      final id = _uuid.v4();
      await _db
          .into(_db.periodeHaid)
          .insert(
            PeriodeHaidCompanion.insert(
              id: id,
              penggunaId: penggunaId,
              mulai: tanggal,
              dibuatPada: sekarang,
              diperbaruiPada: sekarang,
            ),
          );
      await _antre(id, sekarang);
      return id;
    });
  }

  /// Menutup haid yang sedang berjalan dengan tanggal selesai [tanggal].
  Future<void> selesaiHaid(String penggunaId, String tanggal) {
    return _db.transaction(() async {
      final semua = await riwayatPeriode(penggunaId);
      final berjalan = _berjalanDari(semua);
      if (berjalan == null) {
        throw const KesalahanHaid(JenisKesalahanHaid.tidakAdaPeriodeBerjalan);
      }
      final kesalahan = periksaSelesaiHaid(
        mulai: berjalan.mulai,
        selesai: tanggal,
        hariIni: _hariIni(),
        lain: semua.where((p) => p.id != berjalan.id).map(_rentang),
      );
      if (kesalahan != null) throw KesalahanHaid(kesalahan);

      final sekarang = _waktuSekarang().toUtc();
      await (_db.update(
        _db.periodeHaid,
      )..where((t) => t.id.equals(berjalan.id))).write(
        PeriodeHaidCompanion(
          selesai: Value(tanggal),
          diperbaruiPada: Value(sekarang),
        ),
      );
      await _antre(berjalan.id, sekarang);
    });
  }

  /// Membatalkan catatan haid yang salah tekan (hapus lunak).
  /// Penghapusan bersifat final; untuk mencatat ulang, buat periode baru.
  Future<void> batalkanPeriode(String penggunaId, String id) {
    return _db.transaction(() async {
      final baris =
          await (_db.select(_db.periodeHaid)..where(
                (t) =>
                    t.id.equals(id) &
                    t.penggunaId.equals(penggunaId) &
                    t.dihapusPada.isNull(),
              ))
              .getSingleOrNull();
      if (baris == null) {
        throw const KesalahanHaid(JenisKesalahanHaid.tidakDitemukan);
      }
      final sekarang = _waktuSekarang().toUtc();
      await (_db.update(_db.periodeHaid)..where((t) => t.id.equals(id))).write(
        PeriodeHaidCompanion(
          dihapusPada: Value(sekarang),
          diperbaruiPada: Value(sekarang),
        ),
      );
      await _antre(id, sekarang);
    });
  }

  SimpleSelectStatement<$PeriodeHaidTable, PeriodeHaidData> _kueriAktif(
    String penggunaId,
  ) {
    return _db.select(_db.periodeHaid)
      ..where((t) => t.penggunaId.equals(penggunaId) & t.dihapusPada.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.mulai)]);
  }

  Future<void> _antre(String id, DateTime waktu) {
    return tambahKeAntrean(
      _db,
      jenis: JenisData.periodeHaid,
      dataId: id,
      waktu: waktu,
    );
  }

  static RentangHaid _rentang(PeriodeHaidData p) =>
      RentangHaid(p.mulai, p.selesai);

  /// Daftar sudah urut mulai terbaru, jadi periode berjalan pertama adalah
  /// yang mulainya paling akhir.
  static PeriodeHaidData? _berjalanDari(List<PeriodeHaidData> daftar) {
    for (final p in daftar) {
      if (p.selesai == null) return p;
    }
    return null;
  }
}
