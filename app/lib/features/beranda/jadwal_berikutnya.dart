import '../../core/format_waktu.dart';
import '../../core/kejadian_jadwal.dart';
import '../../core/status_kejadian.dart';

// Kejadian jadwal yang akan datang: mingguan pada hari minum,
// harian pada hari haid. Dipakai kartu "Pengingat berikutnya", layar
// Tercatat, dan daftar "Jadwal minum berikutnya" di halaman Jadwal.

/// Berapa hari ke depan dicari. Jadwal mingguan selalu punya kejadian
/// dalam 7 hari; batas ini hanya pengaman.
const batasHariMendatang = 62;

/// Satu kejadian mendatang.
class KejadianMendatang {
  const KejadianMendatang({
    required this.jadwalId,
    required this.tanggal,
    required this.jam,
    required this.jenis,
  });

  final String jadwalId;

  /// `YYYY-MM-DD`
  final String tanggal;

  /// `HH:MM`
  final String jam;
  final JenisKejadian jenis;
}

/// Kejadian mulai [dariTanggal] (termasuk hari itu), urut tanggal lalu jam,
/// paling banyak [jumlah]. [hariHaid] untuk hari mendatang menganggap haid
/// yang belum ditutup berlanjut.
List<KejadianMendatang> daftarKejadianMendatang({
  required List<JadwalUntukStatus> daftarJadwal,
  required HariHaid hariHaid,
  required String dariTanggal,
  required int jumlah,
}) {
  final hasil = <KejadianMendatang>[];
  for (var i = 0; i < batasHariMendatang && hasil.length < jumlah; i++) {
    final tanggal = geserTanggal(dariTanggal, i);
    final hariItu = <KejadianMendatang>[];
    for (final j in daftarJadwal) {
      final jenis = j.jenisKejadianPada(tanggal, hariHaid);
      if (jenis == null) continue;
      hariItu.add(
        KejadianMendatang(
          jadwalId: j.id,
          tanggal: tanggal,
          jam: j.jam,
          jenis: jenis,
        ),
      );
    }
    hariItu.sort((a, b) => a.jam.compareTo(b.jam));
    hasil.addAll(hariItu);
  }
  return hasil.take(jumlah).toList();
}

/// Kejadian terdekat yang jamnya belum lewat dan belum dicatat. [tercatat]
/// berisi `kunciKejadian` yang sudah punya log, sama dengan yang dipakai
/// penjadwal pengingat, sehingga kartu dan notifikasi sejalan.
/// [sekarang] adalah jam dinding
/// pada zona HP; jam yang sama dengan sekarang masih dihitung. Null bila
/// tidak ada (tanpa jadwal, atau jadwal lama tanpa hari di luar haid).
KejadianMendatang? cariKejadianBerikutnya({
  required List<JadwalUntukStatus> daftarJadwal,
  required HariHaid hariHaid,
  required Set<String> tercatat,
  required DateTime sekarang,
}) {
  final hariIni = tanggalKeTeks(sekarang);
  final jamSekarang = jamKeTeks(sekarang.hour, sekarang.minute);
  final daftar = daftarKejadianMendatang(
    daftarJadwal: daftarJadwal,
    hariHaid: hariHaid,
    dariTanggal: hariIni,
    // Yang bisa dilewati: satu kejadian per jadwal hari ini (jamnya lewat)
    // dan semua yang sudah dicatat.
    jumlah: daftarJadwal.length + tercatat.length + 1,
  );
  for (final k in daftar) {
    if (tercatat.contains(kunciKejadian(k.jadwalId, k.tanggal))) continue;
    if (k.tanggal != hariIni || k.jam.compareTo(jamSekarang) >= 0) return k;
  }
  return null;
}
