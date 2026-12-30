import 'package:timezone/timezone.dart' as tz;

import '../core/format_waktu.dart';
import '../core/kejadian_jadwal.dart';
import '../core/status_kejadian.dart';
import '../core/zona_waktu.dart';
import 'payload_pengingat.dart';

// Perhitungan murni: dari jadwal dan log, menghasilkan daftar notifikasi
// yang perlu dijadwalkan. Tidak menyentuh plugin notifikasi atau database,
// sehingga mudah diuji.

/// Banyak hari yang dijadwalkan sekaligus, termasuk hari ini.
const jendelaHari = 14;

/// Batas aman jumlah notifikasi terjadwal. Sebagian HP Android menolak
/// lebih dari 500 alarm per aplikasi.
const batasNotifikasi = 400;

/// ID khusus notifikasi uji di mode debug. Tidak mungkin dipakai pengingat,
/// karena ID pengingat selalu 10.000 ke atas.
const idNotifikasiUji = 1;

/// Hari pertama hitungan nomor hari dalam ID notifikasi.
final _hariNol = DateTime.utc(2020, 1, 1);

/// Jadwal beserta data tambahan yang dibutuhkan pengingat.
class JadwalUntukPengingat {
  const JadwalUntukPengingat({
    required this.nomor,
    required this.zonaWaktu,
    required this.jadwal,
  });

  /// Nomor baris SQLite jadwal di HP ini. Dipakai untuk ID notifikasi.
  final int nomor;
  final String zonaWaktu;
  final JadwalUntukStatus jadwal;
}

/// Satu notifikasi yang akan dijadwalkan.
class RencanaPengingat {
  const RencanaPengingat({
    required this.id,
    required this.jadwalId,
    required this.tanggal,
    required this.waktu,
  });

  final int id;
  final String jadwalId;
  final String tanggal;
  final tz.TZDateTime waktu;

  /// Payload pengingat asli (belum pernah ditunda).
  PayloadPengingat get payload =>
      PayloadPengingat(jadwalId: jadwalId, tanggal: tanggal);

  @override
  String toString() => 'RencanaPengingat($id, $tanggal, $waktu)';
}

/// Apakah notifikasi tunda yang masih menunggu tetap perlu berbunyi.
/// Tidak lagi bila kejadiannya sudah dicatat, atau jadwalnya sudah dihapus,
/// atau tanggal itu bukan kejadian lagi, mis. haid dihapus.
bool tundaMasihBerlaku(
  PayloadPengingat tunda, {
  required List<JadwalUntukPengingat> daftarJadwal,
  required Set<String> kejadianTercatat,
  required HariHaid hariHaid,
}) {
  if (kejadianTercatat.contains(tunda.kunci)) return false;
  return daftarJadwal.any(
    (j) =>
        j.jadwal.id == tunda.jadwalId &&
        j.jadwal.jenisKejadianPada(tunda.tanggal, hariHaid) != null,
  );
}

/// ID notifikasi = nomor jadwal × 10.000 + nomor hari sejak 1 Januari 2020.
/// Hasilnya selalu sama untuk jadwal dan tanggal yang sama, berbeda untuk
/// pasangan lain, dan tetap di bawah batas bilangan bulat 32-bit Android
/// (2.147.483.647) selama nomor jadwal di bawah 214.748 dan tanggal
/// sebelum tahun 2047.
int idNotifikasi(int nomorJadwal, String tanggal) {
  final nomorHari = teksKeTanggal(tanggal).difference(_hariNol).inDays;
  if (nomorHari < 0 || nomorHari >= 10000) {
    throw RangeError.range(nomorHari, 0, 9999, 'nomorHari');
  }
  if (nomorJadwal < 1 || nomorJadwal > 214747) {
    throw RangeError.range(nomorJadwal, 1, 214747, 'nomorJadwal');
  }
  return nomorJadwal * 10000 + nomorHari;
}

/// Semua ID notifikasi milik satu kejadian: tunda lebih dulu, lalu
/// pengingat aslinya. Tunda dibatalkan lebih dulu agar tidak ada yang
/// tersisa berbunyi bila pembatalan berhenti di tengah jalan.
List<int> idNotifikasiKejadian(int nomorJadwal, String tanggal) {
  final id = idNotifikasi(nomorJadwal, tanggal);
  return [idTunda(id), id];
}

/// Kebalikan [idNotifikasi], juga untuk ID tunda (negatif). Null bila [id]
/// bukan milik pengingat, mis. notifikasi uji atau ringkasan kelompok
/// buatan Android.
({int nomorJadwal, String tanggal})? _kejadianDariId(int id) {
  final nomorJadwal = id.abs() ~/ 10000;
  if (nomorJadwal < 1 || nomorJadwal > 214747) return null;
  final hari = _hariNol.add(Duration(days: id.abs() % 10000));
  return (nomorJadwal: nomorJadwal, tanggal: tanggalKeTeks(hari));
}

/// ID dari [idTampil] yang kejadiannya tidak berlaku lagi: jadwalnya
/// diubah atau dihapus, atau tanggal itu bukan hari minum lagi, mis. catatan
/// haid dihapus. Bila dibiarkan, tombolnya mencatat ke jadwal lama yang
/// tidak ikut dihitung. Pengingat hari lalu yang masih berlaku tidak ikut.
List<int> idTampilTidakBerlaku(
  Iterable<int> idTampil, {
  required List<JadwalUntukPengingat> daftarJadwal,
  required HariHaid hariHaid,
}) {
  return [
    for (final id in idTampil)
      if (_kejadianDariId(id) case final kejadian?)
        if (!daftarJadwal.any(
          (j) =>
              j.nomor == kejadian.nomorJadwal &&
              j.jadwal.jenisKejadianPada(kejadian.tanggal, hariHaid) != null,
        ))
          id,
  ];
}

/// Menghitung notifikasi untuk [jendelaHari] hari mulai hari ini.
///
/// - "Hari ini" dan jam tampil dihitung pada zona waktu masing-masing jadwal.
/// - Hanya tanggal kejadian yang dijadwalkan: hari minum mingguan,
///   atau setiap hari haid yang dihitung menurut [hariHaid]. Untuk hari
///   mendatang pemanggil menganggap haid yang belum ditutup berlanjut.
/// - Jadwal yang dihapus, dan tanggal di luar masa berlaku jadwal, dilewati.
/// - Kejadian yang kuncinya ada di [kejadianTercatat] (sudah punya log
///   diminum atau dilewati) dilewati.
/// - Waktu yang sudah lewat atau tepat [sekarang] tidak dijadwalkan.
/// Hasil diurutkan dari yang paling awal dan dibatasi [batasNotifikasi].
List<RencanaPengingat> hitungRencanaPengingat({
  required List<JadwalUntukPengingat> daftarJadwal,
  required Set<String> kejadianTercatat,
  required HariHaid hariHaid,
  required DateTime sekarang,
  int jumlahHari = jendelaHari,
}) {
  final hasil = <RencanaPengingat>[];

  for (final item in daftarJadwal) {
    final jadwal = item.jadwal;
    final hariIni = hariIniDiZona(sekarang, item.zonaWaktu);

    for (var i = 0; i < jumlahHari; i++) {
      final tanggal = geserTanggal(hariIni, i);
      if (jadwal.jenisKejadianPada(tanggal, hariHaid) == null) continue;
      if (kejadianTercatat.contains(kunciKejadian(jadwal.id, tanggal))) {
        continue;
      }

      final waktu = waktuKejadian(tanggal, jadwal.jam, item.zonaWaktu);
      if (!waktu.isAfter(sekarang)) continue;

      hasil.add(
        RencanaPengingat(
          id: idNotifikasi(item.nomor, tanggal),
          jadwalId: jadwal.id,
          tanggal: tanggal,
          waktu: waktu,
        ),
      );
    }
  }

  hasil.sort((a, b) => a.waktu.compareTo(b.waktu));
  return hasil.take(batasNotifikasi).toList();
}
