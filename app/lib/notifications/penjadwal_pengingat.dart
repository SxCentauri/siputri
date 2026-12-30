import '../core/format_waktu.dart';
import '../core/kejadian_jadwal.dart';
import '../core/zona_waktu.dart';
import '../data/local/data_status.dart';
import '../data/local/jadwal_repository.dart';
import '../data/local/log_minum_repository.dart';
import '../data/local/periode_haid_repository.dart';
import 'layanan_notifikasi.dart';
import 'rencana_pengingat.dart';

/// Menghubungkan data jadwal, log, dan periode haid dengan layanan
/// notifikasi. Dipanggil setiap aplikasi dibuka, setiap jadwal berubah, dan
/// setiap periode haid berubah (mulai, selesai, dihapus).
class PenjadwalPengingat {
  PenjadwalPengingat({
    required this._jadwalRepository,
    required this._logMinumRepository,
    required this._periodeHaidRepository,
    required this._bacaPemilik,
    required this._layanan,
    required this._waktuSekarang,
  });

  final JadwalRepository _jadwalRepository;
  final LogMinumRepository _logMinumRepository;
  final PeriodeHaidRepository _periodeHaidRepository;

  /// Akun pemilik data di HP ini. Periode haid dibaca untuk akun ini
  /// saja, agar haid akun lain tidak memengaruhi pengingat.
  final Future<String?> Function() _bacaPemilik;
  final LayananNotifikasi _layanan;
  final DateTime Function() _waktuSekarang;

  /// Penjadwalan sebelumnya. Penjadwalan baru menunggu yang lama selesai,
  /// agar dua penjadwalan tidak berjalan bersamaan dan saling menimpa.
  Future<int> _sebelumnya = Future.value(0);

  /// Membatalkan pengingat lama lalu menjadwalkan jendela 14 hari.
  /// Mengembalikan jumlah notifikasi yang dijadwalkan.
  Future<int> jadwalkanUlang() {
    final berikutnya = _sebelumnya
        .catchError((_) => 0)
        .then((_) => _jadwalkanSekarang());
    _sebelumnya = berikutnya;
    return berikutnya;
  }

  Future<int> _jadwalkanSekarang() async {
    final sekarang = _waktuSekarang();
    final jadwal = await _jadwalRepository.jadwalUntukPengingat();
    // Mulai dari kemarin (zona cadangan) agar log hari ini di zona mana pun
    // ikut terbaca. Indonesia hanya berselisih paling banyak 2 jam.
    final dari = geserTanggal(hariIniDiZona(sekarang, zonaCadangan), -1);
    final tercatat = await _logMinumRepository.kejadianTercatatSejak(dari);
    final hariHaid = await _hariHaidJendela(sekarang);

    final rencana = hitungRencanaPengingat(
      daftarJadwal: jadwal,
      kejadianTercatat: tercatat,
      hariHaid: hariHaid,
      sekarang: sekarang,
    );
    await _layanan.gantiSemuaPengingat(
      rencana,
      tundaMasihBerlaku: (tunda) => tundaMasihBerlaku(
        tunda,
        daftarJadwal: jadwal,
        kejadianTercatat: tercatat,
        hariHaid: hariHaid,
      ),
    );
    await _tutupNotifikasiTercatat(jadwal, tercatat);
    await _tutupNotifikasiTidakBerlaku(jadwal, hariHaid);
    return rencana.length;
  }

  /// Hari haid yang dihitung untuk jendela pengingat. Haid yang belum
  /// ditutup dianggap berlanjut sampai akhir jendela (pengingat harian);
  /// saat haid ditutup, pengingat disusun ulang dan kembali mingguan.
  Future<HariHaid> _hariHaidJendela(DateTime sekarang) async {
    final pemilik = await _bacaPemilik();
    if (pemilik == null) return HariHaid.kosong;
    final periode = await _periodeHaidRepository.riwayatPeriode(pemilik);
    final akhirJendela = geserTanggal(
      hariIniDiZona(sekarang, zonaHaid),
      jendelaHari + 1,
    );
    return HariHaid.dari(
      periode.map(periodeKeKejadian),
      hariIniWib: akhirJendela,
    );
  }

  /// Menutup notifikasi (tampil atau tunda) milik kejadian yang sudah
  /// punya log, mis. bila penutupan saat mencatat gagal atau tertinggal.
  /// Dijalankan setiap aplikasi dibuka atau kembali ke depan.
  Future<void> _tutupNotifikasiTercatat(
    List<JadwalUntukPengingat> daftarJadwal,
    Set<String> tercatat,
  ) async {
    final ids = <int>[];
    for (final j in daftarJadwal) {
      for (final kunci in tercatat) {
        final tanggal = _tanggalDariKunci(kunci, j.jadwal.id);
        if (tanggal != null) {
          ids.addAll(idNotifikasiKejadian(j.nomor, tanggal));
        }
      }
    }
    if (ids.isNotEmpty) await _layanan.batalkanNotifikasi(ids);
  }

  /// Menutup notifikasi yang masih tampil dari jadwal yang sudah diubah atau
  /// dihapus, supaya tombolnya tidak mencatat ke jadwal lama.
  Future<void> _tutupNotifikasiTidakBerlaku(
    List<JadwalUntukPengingat> daftarJadwal,
    HariHaid hariHaid,
  ) async {
    final ids = idTampilTidakBerlaku(
      await _layanan.idNotifikasiTampil(),
      daftarJadwal: daftarJadwal,
      hariHaid: hariHaid,
    );
    if (ids.isNotEmpty) await _layanan.batalkanNotifikasi(ids);
  }

  /// Tanggal dari [kunci] (`jadwal_id|tanggal`) bila kunci itu milik
  /// [jadwalId]. Selain itu null.
  String? _tanggalDariKunci(String kunci, String jadwalId) {
    final awalan = '$jadwalId|';
    return kunci.startsWith(awalan) ? kunci.substring(awalan.length) : null;
  }
}
