import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/format_waktu.dart';
import '../../core/status_kejadian.dart';
import '../../core/zona_waktu.dart';
import '../../notifications/rencana_pengingat.dart';
import '../sync/antrean_kirim.dart';
import 'database.dart';
import 'kesalahan_data.dart';

/// Akses data jadwal di HP. Setiap perubahan jadwal ikut menulis
/// antrean kirim di transaksi yang sama.
/// "Hari ini" selalu dihitung pada zona waktu jadwal.
class JadwalRepository {
  JadwalRepository(
    this._db, {
    DateTime Function()? waktuSekarang,
    Uuid? uuid,
    this.zonaPerangkat = zonaCadangan,
  }) : _waktuSekarang = waktuSekarang ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final AppDatabase _db;

  /// Bisa diganti di tes agar "sekarang" bisa diatur.
  final DateTime Function() _waktuSekarang;
  final Uuid _uuid;

  /// Zona waktu HP. Dipakai untuk jadwal baru dan daftar jadwal aktif.
  final String zonaPerangkat;

  /// Membuat jadwal baru dan mengembalikan id-nya.
  /// [jam] berbentuk `HH:MM`. [tanggalMulai] berbentuk `YYYY-MM-DD`,
  /// bawaannya hari ini. [zonaWaktu] bawaannya zona HP.
  /// [hariMinggu] adalah hari minum mingguan 1 (Senin) sampai 7 (Minggu).
  /// Tampilan selalu mengisinya; kosong hanya untuk data lama. Melempar
  /// [JamSudahAda] bila sudah ada jadwal aktif dengan jam yang sama.
  Future<String> buatJadwal({
    required String jam,
    int? hariMinggu,
    String? tanggalMulai,
    String? zonaWaktu,
  }) {
    _pastikanJamValid(jam);
    _pastikanHariValid(hariMinggu);
    final zona = zonaWaktu ?? zonaPerangkat;
    return _db.transaction(() async {
      final waktu = _waktuSekarang();
      final hariIni = hariIniDiZona(waktu, zona);
      await _pastikanJamBelumDipakai(jam, hariIni);
      return _sisipkanJadwal(
        jam: jam,
        hariMinggu: hariMinggu,
        tanggalMulai: tanggalMulai ?? hariIni,
        zonaWaktu: zona,
        sekarang: waktu.toUtc(),
      );
    });
  }

  /// Mengubah jam jadwal, hari minum tetap. Lihat [ubahJadwal].
  Future<String> ubahJam({required String jadwalId, required String jamBaru}) {
    return _db.transaction(() async {
      final lama = await _ambilJadwalAktif(jadwalId, _waktuSekarang());
      return ubahJadwal(
        jadwalId: jadwalId,
        jamBaru: jamBaru,
        hariBaru: lama.hariMinggu,
      );
    });
  }

  /// Mengubah jam dan/atau hari minum: jadwal lama
  /// ditutup kemarin, jadwal baru mulai hari ini, sehingga kejadian yang
  /// sudah lewat tidak berubah. Jika jadwal lama belum punya hari yang sudah
  /// lewat (mulai hari ini atau nanti), jadwal lama dihapus lunak karena
  /// tidak ada riwayat yang perlu dijaga. Mengembalikan id jadwal
  /// baru, atau id lama bila tidak ada yang berubah.
  Future<String> ubahJadwal({
    required String jadwalId,
    required String jamBaru,
    required int? hariBaru,
  }) {
    _pastikanJamValid(jamBaru);
    _pastikanHariValid(hariBaru);
    return _db.transaction(() async {
      final waktu = _waktuSekarang();
      final sekarang = waktu.toUtc();
      final lama = await _ambilJadwalAktif(jadwalId, waktu);
      final hariIni = hariIniDiZona(waktu, lama.zonaWaktu);
      // Tidak ada yang berubah: tidak ada yang perlu ditutup atau dibuat.
      if (lama.jam == jamBaru && lama.hariMinggu == hariBaru) return lama.id;
      await _pastikanJamBelumDipakai(jamBaru, hariIni, kecualiId: jadwalId);

      final String tanggalMulaiBaru;
      if (lama.tanggalMulai.compareTo(hariIni) < 0) {
        // Ada hari yang sudah lewat: tutup kemarin agar riwayatnya tetap.
        await _perbaruiJadwal(
          jadwalId,
          JadwalCompanion(
            tanggalSelesai: Value(geserTanggal(hariIni, -1)),
            diperbaruiPada: Value(sekarang),
          ),
          sekarang,
        );
        tanggalMulaiBaru = hariIni;
      } else {
        await _perbaruiJadwal(
          jadwalId,
          JadwalCompanion(
            dihapusPada: Value(sekarang),
            diperbaruiPada: Value(sekarang),
          ),
          sekarang,
        );
        tanggalMulaiBaru = lama.tanggalMulai;
      }

      return _sisipkanJadwal(
        jam: jamBaru,
        hariMinggu: hariBaru,
        tanggalMulai: tanggalMulaiBaru,
        tanggalSelesai: lama.tanggalSelesai,
        zonaWaktu: lama.zonaWaktu,
        sekarang: sekarang,
      );
    });
  }

  /// Menjadikan satu jadwal aktif, untuk pengguna lama yang
  /// belum memilih hari atau punya lebih dari satu jadwal aktif. Jadwal
  /// [jadwalId] diberi [jam] dan [hariMinggu] lewat [ubahJadwal]; jadwal
  /// aktif lainnya dihentikan dengan cara yang sama (ditutup kemarin, atau
  /// dihapus lunak bila belum punya hari yang lewat), sehingga riwayat
  /// tidak berubah. Mengembalikan id jadwal yang tersisa.
  Future<String> aturJadwalTunggal({
    required String jadwalId,
    required String jam,
    required int hariMinggu,
  }) {
    _pastikanJamValid(jam);
    _pastikanHariValid(hariMinggu);
    return _db.transaction(() async {
      final waktu = _waktuSekarang();
      final sekarang = waktu.toUtc();
      final aktif = await _queryJadwalAktif(hariIniDiZona(waktu, zonaPerangkat))
          .get();
      for (final lain in aktif) {
        if (lain.id == jadwalId) continue;
        await _hentikanJadwal(
          lain,
          hariIniDiZona(waktu, lain.zonaWaktu),
          sekarang,
        );
      }
      return ubahJadwal(jadwalId: jadwalId, jamBaru: jam, hariBaru: hariMinggu);
    });
  }

  /// Menghentikan jadwal mulai hari ini tanpa mengubah hari yang lewat:
  /// ditutup kemarin, atau dihapus lunak bila mulai hari ini atau nanti.
  Future<void> _hentikanJadwal(
    JadwalData jadwal,
    String hariIni,
    DateTime sekarang,
  ) {
    final perubahan = jadwal.tanggalMulai.compareTo(hariIni) < 0
        ? JadwalCompanion(
            tanggalSelesai: Value(geserTanggal(hariIni, -1)),
            diperbaruiPada: Value(sekarang),
          )
        : JadwalCompanion(
            dihapusPada: Value(sekarang),
            diperbaruiPada: Value(sekarang),
          );
    return _perbaruiJadwal(jadwal.id, perubahan, sekarang);
  }

  /// Menghapus jadwal secara lunak dengan mengisi `dihapus_pada`.
  Future<void> hapusJadwal(String jadwalId) {
    return _db.transaction(() async {
      final sekarang = _waktuSekarang().toUtc();
      final jadwal = await _ambilJadwal(jadwalId);
      if (jadwal == null || jadwal.dihapusPada != null) {
        throw JadwalTidakAktif(jadwalId);
      }
      await _perbaruiJadwal(
        jadwalId,
        JadwalCompanion(
          dihapusPada: Value(sekarang),
          diperbaruiPada: Value(sekarang),
        ),
        sekarang,
      );
    });
  }

  /// Semua jadwal yang belum dihapus.
  Future<List<JadwalData>> semuaJadwal() {
    return (_db.select(_db.jadwal)..where((j) => j.dihapusPada.isNull())).get();
  }

  /// Semua jadwal yang belum dihapus, termasuk yang sudah ditutup, agar
  /// riwayat hari-hari lalu tetap terhitung. Dipakai Beranda dan Riwayat.
  Stream<List<JadwalData>> pantauSemuaJadwal() {
    return (_db.select(
      _db.jadwal,
    )..where((j) => j.dihapusPada.isNull())).watch();
  }

  /// Daftar jadwal aktif, diurutkan menurut jam, langsung dari database.
  /// Stream mengirim daftar baru setiap kali tabel jadwal berubah.
  /// "Hari ini" dihitung pada zona HP saat stream mulai didengarkan.
  Stream<List<JadwalData>> pantauJadwalAktif() {
    return _queryJadwalAktif(hariIniDiZona(_waktuSekarang(), zonaPerangkat))
        .watch();
  }

  /// Semua jadwal yang belum dihapus, beserta nomor baris SQLite-nya
  /// untuk ID notifikasi. Penyaringan tanggal dilakukan oleh
  /// `hitungRencanaPengingat`.
  Future<List<JadwalUntukPengingat>> jadwalUntukPengingat() async {
    final nomorBaris = _db.jadwal.rowId;
    final query = _db.select(_db.jadwal).addColumns([nomorBaris])
      ..where(_db.jadwal.dihapusPada.isNull());
    final baris = await query.get();
    return [
      for (final b in baris)
        _keJadwalUntukPengingat(b.readTable(_db.jadwal), b.read(nomorBaris)!),
    ];
  }

  /// Nomor baris SQLite satu jadwal, termasuk yang sudah dihapus,
  /// karena notifikasinya bisa masih tampil. Null bila tidak ada.
  Future<int?> nomorJadwal(String jadwalId) async {
    final nomorBaris = _db.jadwal.rowId;
    final query = _db.selectOnly(_db.jadwal)
      ..addColumns([nomorBaris])
      ..where(_db.jadwal.id.equals(jadwalId));
    final baris = await query.getSingleOrNull();
    return baris?.read(nomorBaris);
  }

  JadwalUntukPengingat _keJadwalUntukPengingat(JadwalData j, int nomor) {
    return JadwalUntukPengingat(
      nomor: nomor,
      zonaWaktu: j.zonaWaktu,
      jadwal: JadwalUntukStatus(
        id: j.id,
        jam: j.jam,
        tanggalMulai: j.tanggalMulai,
        tanggalSelesai: j.tanggalSelesai,
        hariMinggu: j.hariMinggu,
        dihapus: j.dihapusPada != null,
      ),
    );
  }

  /// Jadwal aktif pada [hariIni]: belum dihapus dan belum selesai.
  SimpleSelectStatement<$JadwalTable, JadwalData> _queryJadwalAktif(
    String hariIni,
  ) {
    return _db.select(_db.jadwal)
      ..where(
        (j) =>
            j.dihapusPada.isNull() &
            (j.tanggalSelesai.isNull() |
                j.tanggalSelesai.isBiggerOrEqualValue(hariIni)),
      )
      ..orderBy([(j) => OrderingTerm.asc(j.jam)]);
  }

  /// Menolak jam yang sudah dipakai jadwal aktif lain.
  Future<void> _pastikanJamBelumDipakai(
    String jam,
    String hariIni, {
    String? kecualiId,
  }) async {
    final aktif = await _queryJadwalAktif(hariIni).get();
    final kembar = aktif.any((j) => j.jam == jam && j.id != kecualiId);
    if (kembar) throw JamSudahAda(jam);
  }

  Future<String> _sisipkanJadwal({
    required String jam,
    required int? hariMinggu,
    required String tanggalMulai,
    String? tanggalSelesai,
    required String zonaWaktu,
    required DateTime sekarang,
  }) async {
    final id = _uuid.v4();
    await _db
        .into(_db.jadwal)
        .insert(
          JadwalCompanion.insert(
            id: id,
            jam: jam,
            zonaWaktu: Value(zonaWaktu),
            tanggalMulai: tanggalMulai,
            tanggalSelesai: Value(tanggalSelesai),
            hariMinggu: Value(hariMinggu),
            dibuatPada: sekarang,
            diperbaruiPada: sekarang,
          ),
        );
    await tambahKeAntrean(
      _db,
      jenis: JenisData.jadwal,
      dataId: id,
      waktu: sekarang,
    );
    return id;
  }

  Future<void> _perbaruiJadwal(
    String jadwalId,
    JadwalCompanion perubahan,
    DateTime sekarang,
  ) async {
    await (_db.update(
      _db.jadwal,
    )..where((j) => j.id.equals(jadwalId))).write(perubahan);
    await tambahKeAntrean(
      _db,
      jenis: JenisData.jadwal,
      dataId: jadwalId,
      waktu: sekarang,
    );
  }

  Future<JadwalData?> _ambilJadwal(String jadwalId) {
    return (_db.select(
      _db.jadwal,
    )..where((j) => j.id.equals(jadwalId))).getSingleOrNull();
  }

  /// Jadwal yang ada, belum dihapus, dan belum selesai sebelum hari ini
  /// (hari ini menurut zona jadwal itu sendiri).
  Future<JadwalData> _ambilJadwalAktif(String jadwalId, DateTime waktu) async {
    final jadwal = await _ambilJadwal(jadwalId);
    if (jadwal == null || jadwal.dihapusPada != null) {
      throw JadwalTidakAktif(jadwalId);
    }
    final hariIni = hariIniDiZona(waktu, jadwal.zonaWaktu);
    final selesai = jadwal.tanggalSelesai;
    if (selesai != null && selesai.compareTo(hariIni) < 0) {
      throw JadwalTidakAktif(jadwalId);
    }
    return jadwal;
  }

  void _pastikanHariValid(int? hari) {
    if (hari != null && (hari < 1 || hari > 7)) {
      throw ArgumentError.value(hari, 'hariMinggu', 'harus 1 sampai 7');
    }
  }

  void _pastikanJamValid(String jam) {
    if (!jamValid(jam)) {
      throw ArgumentError.value(jam, 'jam', 'harus berbentuk HH:MM');
    }
  }
}
