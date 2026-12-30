import 'format_waktu.dart';
import 'kejadian_jadwal.dart';

// Penghitung status kejadian sesuai aturan status di docs/02-fitur-dan-alur.md.
// Sengaja tidak bergantung pada database supaya mudah diuji dan dijelaskan.
// Aturan yang sama dipakai server.

enum StatusKejadian { diminum, dilewati, terlewat, belum }

/// Batas terlambat sebelum kejadian dianggap terlewat (3 jam).
const toleransiTerlewat = Duration(hours: 3);

/// Data jadwal yang dibutuhkan untuk menghitung status.
class JadwalUntukStatus {
  const JadwalUntukStatus({
    required this.id,
    required this.jam,
    required this.tanggalMulai,
    this.tanggalSelesai,
    this.hariMinggu,
    this.dihapus = false,
  });

  final String id;

  /// `HH:MM`
  final String jam;

  /// `YYYY-MM-DD`
  final String tanggalMulai;

  /// `YYYY-MM-DD`, kosong bila masih berjalan.
  final String? tanggalSelesai;

  /// Hari minum mingguan 1 (Senin) sampai 7 (Minggu); kosong untuk jadwal
  /// lama yang belum memilih hari.
  final int? hariMinggu;
  final bool dihapus;

  /// Benar bila jadwal berlaku pada [tanggal].
  bool berlakuPada(String tanggal) {
    if (dihapus) return false;
    if (tanggal.compareTo(tanggalMulai) < 0) return false;
    final selesai = tanggalSelesai;
    return selesai == null || tanggal.compareTo(selesai) <= 0;
  }

  /// Jenis kejadian jadwal ini pada [tanggal], atau `null` bila
  /// tidak ada kejadian:
  /// 1. Hari haid yang dihitung: harian, menggantikan mingguan.
  /// 2. Selain itu, hari [tanggal] sama dengan [hariMinggu]: mingguan.
  /// 3. Selain itu (termasuk [hariMinggu] kosong): tidak ada.
  JenisKejadian? jenisKejadianPada(String tanggal, HariHaid hariHaid) {
    if (!berlakuPada(tanggal)) return null;
    if (hariHaid.dihitung(tanggal)) return JenisKejadian.harian;
    if (hariMinggu != null && hariMingguDari(tanggal) == hariMinggu) {
      return JenisKejadian.mingguan;
    }
    return null;
  }
}

/// Data log yang dibutuhkan untuk menghitung status.
class LogUntukStatus {
  const LogUntukStatus({
    required this.jadwalId,
    required this.tanggalTerjadwal,
    required this.status,
  });

  final String jadwalId;
  final String tanggalTerjadwal;

  /// Hanya [StatusKejadian.diminum] atau [StatusKejadian.dilewati].
  final StatusKejadian status;
}

/// Satu kejadian: satu jadwal pada satu tanggal.
class Kejadian {
  const Kejadian({
    required this.jadwalId,
    required this.tanggal,
    required this.jam,
    required this.status,
    this.jenis = JenisKejadian.mingguan,
  });

  final String jadwalId;
  final String tanggal;
  final String jam;
  final StatusKejadian status;
  final JenisKejadian jenis;

  @override
  String toString() =>
      'Kejadian($tanggal $jam, $jadwalId, ${jenis.name}, $status)';
}

/// Menghitung status setiap kejadian dari tanggal [dari] sampai [sampai].
///
/// [sekarang] adalah jam dinding pada zona waktu jadwal. Hanya tanggal, jam,
/// dan menitnya yang dipakai. Pemanggil mengubah waktu HP lebih dulu
/// dengan `waktuDiZona(saat, zonaJadwal)` dari `core/zona_waktu.dart`.
///
/// Kejadian mana yang ada ditentukan [JadwalUntukStatus.jenisKejadianPada]
/// dengan [hariHaid]: mingguan pada hari minum, harian pada hari haid yang
/// dihitung. Log pada tanggal yang bukan kejadian tidak dihitung.
///
/// Syarat status:
/// - Ada log: status mengikuti log (diminum atau dilewati).
/// - Tidak ada log dan [sekarang] sudah melewati jam jadwal + [toleransi]: terlewat.
///   Batas ini berlaku walau jatuh di hari berikutnya.
/// - Tidak ada log dan belum melewati batas itu: belum.
/// - Tanggal setelah hari ini tidak dihitung.
/// Jadwal yang dihapus, dan tanggal di luar masa berlaku jadwal, diabaikan.
List<Kejadian> hitungStatusKejadian({
  required List<JadwalUntukStatus> daftarJadwal,
  required List<LogUntukStatus> daftarLog,
  required String dari,
  required String sampai,
  required HariHaid hariHaid,
  required DateTime sekarang,
  required Duration toleransi,
}) {
  final hariIni = tanggalKeTeks(sekarang);
  final logPerKejadian = {
    for (final log in daftarLog)
      kunciKejadian(log.jadwalId, log.tanggalTerjadwal): log.status,
  };

  final hasil = <Kejadian>[];
  for (
    var tanggal = dari;
    tanggal.compareTo(sampai) <= 0 && tanggal.compareTo(hariIni) <= 0;
    tanggal = geserTanggal(tanggal, 1)
  ) {
    for (final jadwal in daftarJadwal) {
      final jenis = jadwal.jenisKejadianPada(tanggal, hariHaid);
      if (jenis == null) continue;
      final statusLog = logPerKejadian[kunciKejadian(jadwal.id, tanggal)];
      hasil.add(
        Kejadian(
          jadwalId: jadwal.id,
          tanggal: tanggal,
          jam: jadwal.jam,
          jenis: jenis,
          status:
              statusLog ??
              _statusTanpaLog(tanggal, jadwal.jam, sekarang, toleransi),
        ),
      );
    }
  }

  hasil.sort((a, b) {
    final banding = a.tanggal.compareTo(b.tanggal);
    return banding != 0 ? banding : a.jam.compareTo(b.jam);
  });
  return hasil;
}

StatusKejadian _statusTanpaLog(
  String tanggal,
  String jam,
  DateTime sekarang,
  Duration toleransi,
) {
  return masihDalamToleransi(tanggal, jam, sekarang, toleransi)
      ? StatusKejadian.belum
      : StatusKejadian.terlewat;
}

/// Benar bila [sekarang] belum melewati jam jadwal + [toleransi] untuk
/// kejadian pada [tanggal] dan [jam]. Tepat di batas masih benar.
/// [sekarang] adalah jam dinding pada zona jadwal, sama seperti di
/// [hitungStatusKejadian].
bool masihDalamToleransi(
  String tanggal,
  String jam,
  DateTime sekarang,
  Duration toleransi,
) {
  // Semua dihitung sebagai jam dinding dalam UTC agar penjumlahan waktu
  // tidak terpengaruh zona waktu perangkat.
  final batas = teksKeTanggal(tanggal).add(teksKeJam(jam)).add(toleransi);
  final sekarangDinding = DateTime.utc(
    sekarang.year,
    sekarang.month,
    sekarang.day,
    sekarang.hour,
    sekarang.minute,
  );
  return !sekarangDinding.isAfter(batas);
}

/// Kunci unik satu kejadian, dipakai untuk mencari log jadwal pada satu tanggal.
String kunciKejadian(String jadwalId, String tanggal) => '$jadwalId|$tanggal';
