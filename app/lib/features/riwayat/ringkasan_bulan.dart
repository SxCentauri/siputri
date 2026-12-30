import '../../core/format_waktu.dart';
import '../../core/kejadian_jadwal.dart';
import '../../core/status_kejadian.dart';

// Perhitungan murni untuk Rekap dan kartu Minggu ini di Beranda:
// status per hari dan kepatuhan satu bulan atau satu minggu. Status setiap
// kejadian tetap dihitung oleh hitungStatusKejadian (docs/02); berkas
// ini hanya mengelompokkan.

/// Tanggal pertama dan terakhir bulan [bulan] (1-12) tahun [tahun],
/// berbentuk `YYYY-MM-DD`.
(String dari, String sampai) rentangBulan(int tahun, int bulan) {
  final awal = DateTime.utc(tahun, bulan, 1);
  // Hari ke-0 bulan berikutnya adalah hari terakhir bulan ini.
  final akhir = DateTime.utc(tahun, bulan + 1, 0);
  return (tanggalKeTeks(awal), tanggalKeTeks(akhir));
}

/// Status yang mewakili satu hari di kalender: yang terburuk dari semua
/// kejadian hari itu. Urutan: terlewat, belum, dilewati, diminum.
/// Jadi sebuah hari hanya bertanda "Sudah minum" bila semua kejadiannya
/// diminum. Null bila hari itu tidak punya kejadian.
StatusKejadian? statusHari(List<Kejadian> kejadianHariItu) {
  const urutanTerburuk = [
    StatusKejadian.terlewat,
    StatusKejadian.belum,
    StatusKejadian.dilewati,
    StatusKejadian.diminum,
  ];
  for (final status in urutanTerburuk) {
    if (kejadianHariItu.any((k) => k.status == status)) return status;
  }
  return null;
}

/// Senin dan Minggu dari minggu yang memuat [tanggal] (`YYYY-MM-DD`).
/// Minggu dimulai Senin, sama dengan kolom kalender.
(String dari, String sampai) rentangMinggu(String tanggal) {
  final senin = geserTanggal(tanggal, 1 - teksKeTanggal(tanggal).weekday);
  return (senin, geserTanggal(senin, 6));
}

/// Ringkasan kejadian dalam satu rentang tanggal untuk kalender, baris
/// hari, dan kepatuhan.
class RingkasanRentang {
  const RingkasanRentang({
    required this.dari,
    required this.sampai,
    required this.kejadianPerHari,
    required this.jumlah,
  });

  /// Tanggal pertama dan terakhir rentang, `YYYY-MM-DD`.
  final String dari;
  final String sampai;

  /// Kejadian dikelompokkan per tanggal `YYYY-MM-DD`, urut jam.
  /// Tanggal tanpa kejadian (sebelum jadwal mulai, atau belum tiba)
  /// tidak ada di sini.
  final Map<String, List<Kejadian>> kejadianPerHari;

  /// Banyak kejadian untuk setiap status.
  final Map<StatusKejadian, int> jumlah;

  int jumlahStatus(StatusKejadian status) => jumlah[status] ?? 0;

  /// Pembagi kepatuhan: kejadian yang sudah dihitung (diminum, dilewati,
  /// terlewat). Kejadian `belum` tidak masuk (docs/02).
  int get pembagi =>
      jumlahStatus(StatusKejadian.diminum) +
      jumlahStatus(StatusKejadian.dilewati) +
      jumlahStatus(StatusKejadian.terlewat);

  /// Kepatuhan 0 sampai 1, atau null bila belum ada kejadian yang dihitung.
  /// Null ditampilkan sebagai "belum ada data", bukan 0%.
  double? get kepatuhan {
    if (pembagi == 0) return null;
    return jumlahStatus(StatusKejadian.diminum) / pembagi;
  }

  /// Benar bila rentang ini tidak punya kejadian sama sekali.
  bool get kosong => kejadianPerHari.isEmpty;

  StatusKejadian? statusPada(String tanggal) {
    final daftar = kejadianPerHari[tanggal];
    return daftar == null ? null : statusHari(daftar);
  }
}

/// Ringkasan satu bulan untuk kalender dan kartu kepatuhan.
class RingkasanBulan extends RingkasanRentang {
  const RingkasanBulan({
    required this.tahun,
    required this.bulan,
    required super.dari,
    required super.sampai,
    required super.kejadianPerHari,
    required super.jumlah,
  });

  final int tahun;
  final int bulan;
}

/// Menghitung ringkasan bulan [bulan] tahun [tahun].
/// [sekarang] adalah jam dinding pada zona HP, seperti di Beranda.
RingkasanBulan hitungRingkasanBulan({
  required int tahun,
  required int bulan,
  required List<JadwalUntukStatus> daftarJadwal,
  required List<LogUntukStatus> daftarLog,
  required HariHaid hariHaid,
  required DateTime sekarang,
  required Duration toleransi,
}) {
  final (dari, sampai) = rentangBulan(tahun, bulan);
  final r = hitungRingkasanRentang(
    dari: dari,
    sampai: sampai,
    daftarJadwal: daftarJadwal,
    daftarLog: daftarLog,
    hariHaid: hariHaid,
    sekarang: sekarang,
    toleransi: toleransi,
  );
  return RingkasanBulan(
    tahun: tahun,
    bulan: bulan,
    dari: dari,
    sampai: sampai,
    kejadianPerHari: r.kejadianPerHari,
    jumlah: r.jumlah,
  );
}

/// Menghitung ringkasan rentang [dari] sampai [sampai] (`YYYY-MM-DD`).
/// [sekarang] adalah jam dinding pada zona HP, seperti di Beranda.
RingkasanRentang hitungRingkasanRentang({
  required String dari,
  required String sampai,
  required List<JadwalUntukStatus> daftarJadwal,
  required List<LogUntukStatus> daftarLog,
  required HariHaid hariHaid,
  required DateTime sekarang,
  required Duration toleransi,
}) {
  final semua = hitungStatusKejadian(
    daftarJadwal: daftarJadwal,
    daftarLog: daftarLog,
    dari: dari,
    sampai: sampai,
    hariHaid: hariHaid,
    sekarang: sekarang,
    toleransi: toleransi,
  );

  final perHari = <String, List<Kejadian>>{};
  final jumlah = <StatusKejadian, int>{};
  for (final k in semua) {
    perHari.putIfAbsent(k.tanggal, () => []).add(k);
    jumlah[k.status] = (jumlah[k.status] ?? 0) + 1;
  }
  return RingkasanRentang(
    dari: dari,
    sampai: sampai,
    kejadianPerHari: perHari,
    jumlah: jumlah,
  );
}
