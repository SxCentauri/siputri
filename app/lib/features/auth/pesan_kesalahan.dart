import '../../core/teks.dart';
import '../../data/remote/kesalahan_api.dart';

/// Kalimat di layar untuk setiap jenis kesalahan (docs/06).
/// Tidak pernah menampilkan pesan mentah dari server.
String pesanKesalahan(Object galat) {
  if (galat is! KesalahanApi) return Teks.galatLain;
  return switch (galat.jenis) {
    JenisKesalahan.gagalMasuk => Teks.galatGagalMasuk,
    JenisKesalahan.tanpaInternet => Teks.galatTanpaInternet,
    JenisKesalahan.sesiBerakhir => Teks.galatSesiBerakhir,
    JenisKesalahan.sudahAda => Teks.galatNomorHpTerdaftar,
    JenisKesalahan.validasi => Teks.galatIsian,
    JenisKesalahan.terlaluBanyak => Teks.galatTerlaluBanyak,
    JenisKesalahan.server => Teks.galatServer,
    JenisKesalahan.bukanAkunPengguna => Teks.galatBukanPengguna,
    JenisKesalahan.dilarang => Teks.galatBukanPengguna,
    JenisKesalahan.akunLain => Teks.galatAkunLain,
    JenisKesalahan.alamatTidakSah => Teks.galatAlamatServer,
    JenisKesalahan.lainnya => Teks.galatLain,
  };
}
