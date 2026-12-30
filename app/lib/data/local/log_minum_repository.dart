import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../core/status_kejadian.dart';
import '../sync/antrean_kirim.dart';
import 'database.dart';
import 'kesalahan_data.dart';

/// Hasil menekan Tunda di notifikasi.
enum HasilTunda {
  /// Hitungan naik dan notifikasi 15 menit lagi dijadwalkan.
  ditunda,

  /// Kejadian sudah punya log. Tidak ada yang diubah.
  sudahDicatat,

  /// Notifikasi ini sudah pernah ditunda (tombol ditekan dua kali).
  sudahDiproses,

  /// Sudah mencapai batas tunda.
  melebihiBatas,
}

/// Akses data log minum dan tunda di HP.
class LogMinumRepository {
  LogMinumRepository(
    this._db, {
    DateTime Function()? waktuSekarang,
    Uuid? uuid,
    this.batasTunda = 3,
  }) : _waktuSekarang = waktuSekarang ?? DateTime.now,
       _uuid = uuid ?? const Uuid();

  final AppDatabase _db;
  final DateTime Function() _waktuSekarang;
  final Uuid _uuid;

  /// Batas tunda per kejadian (3 kali).
  final int batasTunda;

  /// Mencatat "Sudah minum". Mengembalikan `false` bila kejadian ini
  /// sudah punya log, dan log lama dibiarkan apa adanya.
  Future<bool> catatDiminum({
    required String jadwalId,
    required String tanggalTerjadwal,
  }) {
    return _catat(jadwalId, tanggalTerjadwal, 'diminum');
  }

  /// Mencatat "Dilewati". Aturan log ganda sama dengan [catatDiminum].
  Future<bool> catatDilewati({
    required String jadwalId,
    required String tanggalTerjadwal,
  }) {
    return _catat(jadwalId, tanggalTerjadwal, 'dilewati');
  }

  /// Menambah hitungan tunda satu kejadian dan mengembalikan jumlah barunya.
  /// Melempar [TundaMelebihiBatas] jika sudah mencapai [batasTunda].
  /// Tunda hanya disimpan di HP sampai log dicatat, jadi tidak masuk antrean.
  Future<int> tunda({
    required String jadwalId,
    required String tanggalTerjadwal,
  }) {
    return _db.transaction(() async {
      final jumlahLama = await _jumlahTunda(jadwalId, tanggalTerjadwal);
      if (jumlahLama >= batasTunda) {
        throw TundaMelebihiBatas(batasTunda);
      }
      final jumlahBaru = jumlahLama + 1;
      await _db
          .into(_db.tunda)
          .insertOnConflictUpdate(
            TundaCompanion.insert(
              jadwalId: jadwalId,
              tanggalTerjadwal: tanggalTerjadwal,
              jumlahTunda: jumlahBaru,
            ),
          );
      return jumlahBaru;
    });
  }

  /// Tunda dari tombol notifikasi. [ke] adalah jumlah tunda saat
  /// notifikasi itu tampil. [jadwalkan] menerima jumlah tunda baru dan
  /// menjadwalkan notifikasi berikutnya. Dipanggil di dalam transaksi, jadi bila
  /// penjadwalan gagal, hitungan tunda ikut dibatalkan.
  Future<HasilTunda> tundaDariNotifikasi({
    required String jadwalId,
    required String tanggalTerjadwal,
    required int ke,
    required Future<void> Function(int jumlahBaru) jadwalkan,
  }) {
    return _db.transaction(() async {
      final log = await ambilLog(
        jadwalId: jadwalId,
        tanggalTerjadwal: tanggalTerjadwal,
      );
      if (log != null) return HasilTunda.sudahDicatat;

      // Hitungan sudah melewati [ke]: notifikasi ini sudah pernah ditunda
      // (tombol ditekan dua kali). Jangan menjadwalkan lagi.
      if (await _jumlahTunda(jadwalId, tanggalTerjadwal) > ke) {
        return HasilTunda.sudahDiproses;
      }
      final jumlahBaru = ke + 1;
      if (jumlahBaru > batasTunda) return HasilTunda.melebihiBatas;

      await _db
          .into(_db.tunda)
          .insertOnConflictUpdate(
            TundaCompanion.insert(
              jadwalId: jadwalId,
              tanggalTerjadwal: tanggalTerjadwal,
              jumlahTunda: jumlahBaru,
            ),
          );
      await jadwalkan(jumlahBaru);
      return HasilTunda.ditunda;
    });
  }

  /// Log sejak [tanggal], selalu mengikuti isi database. Dipakai Beranda.
  Stream<List<LogMinumData>> pantauLogSejak(String tanggal) {
    return (_db.select(
      _db.logMinum,
    )..where((l) => l.tanggalTerjadwal.isBiggerOrEqualValue(tanggal))).watch();
  }

  /// Log dengan tanggal terjadwal dari [dari] sampai [sampai] (termasuk
  /// keduanya), selalu mengikuti isi database. Dipakai Riwayat.
  Stream<List<LogMinumData>> pantauLogRentang(String dari, String sampai) {
    return (_db.select(
      _db.logMinum,
    )..where((l) => l.tanggalTerjadwal.isBetweenValues(dari, sampai))).watch();
  }

  /// Kunci kejadian (lihat `kunciKejadian`) yang sudah punya log
  /// pada [tanggal] atau sesudahnya. Dipakai agar pengingat tidak berbunyi
  /// untuk kejadian yang sudah dicatat.
  Future<Set<String>> kejadianTercatatSejak(String tanggal) async {
    final daftar = await (_db.select(
      _db.logMinum,
    )..where((l) => l.tanggalTerjadwal.isBiggerOrEqualValue(tanggal))).get();
    return {
      for (final l in daftar) kunciKejadian(l.jadwalId, l.tanggalTerjadwal),
    };
  }

  /// Log satu kejadian, atau null bila belum ada.
  Future<LogMinumData?> ambilLog({
    required String jadwalId,
    required String tanggalTerjadwal,
  }) {
    return (_db.select(_db.logMinum)..where(
          (l) =>
              l.jadwalId.equals(jadwalId) &
              l.tanggalTerjadwal.equals(tanggalTerjadwal),
        ))
        .getSingleOrNull();
  }

  Future<bool> _catat(String jadwalId, String tanggalTerjadwal, String status) {
    return _db.transaction(() async {
      final logLama = await ambilLog(
        jadwalId: jadwalId,
        tanggalTerjadwal: tanggalTerjadwal,
      );
      // Sama dengan aturan server: log yang sudah ada dipertahankan.
      if (logLama != null) return false;

      final sekarang = _waktuSekarang().toUtc();
      final id = _uuid.v4();
      await _db
          .into(_db.logMinum)
          .insert(
            LogMinumCompanion.insert(
              id: id,
              jadwalId: jadwalId,
              tanggalTerjadwal: tanggalTerjadwal,
              status: status,
              jumlahTunda: Value(
                await _jumlahTunda(jadwalId, tanggalTerjadwal),
              ),
              dikonfirmasiPada: sekarang,
            ),
          );
      await tambahKeAntrean(
        _db,
        jenis: JenisData.logMinum,
        dataId: id,
        waktu: sekarang,
      );
      // Hitungan tunda sudah tersalin ke log, jadi tidak diperlukan lagi.
      await (_db.delete(_db.tunda)..where(
            (t) =>
                t.jadwalId.equals(jadwalId) &
                t.tanggalTerjadwal.equals(tanggalTerjadwal),
          ))
          .go();
      return true;
    });
  }

  Future<int> _jumlahTunda(String jadwalId, String tanggalTerjadwal) async {
    final baris =
        await (_db.select(_db.tunda)..where(
              (t) =>
                  t.jadwalId.equals(jadwalId) &
                  t.tanggalTerjadwal.equals(tanggalTerjadwal),
            ))
            .getSingleOrNull();
    return baris?.jumlahTunda ?? 0;
  }
}
