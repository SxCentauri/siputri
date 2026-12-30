import 'format_waktu.dart';

// Aturan kalender haid. Ditulis sebagai fungsi murni
// agar mudah diuji dan dijelaskan. Tanggal selalu teks `YYYY-MM-DD` pada
// zona HP, tanpa jam, sehingga tidak bergeser karena zona waktu.

/// Satu periode haid paling lama 31 hari, hari mulai dan hari selesai ikut
/// dihitung. Sama dengan aturan server: `selesai - mulai <= 30`.
const batasHariPeriodeHaid = 31;

/// Setelah haid berjalan lebih dari sekian hari, aplikasi bertanya "Apakah
/// haidmu masih berlangsung?".
///
/// Angka 10 adalah ambang sementara, bukan batas medis. Bila berubah,
/// cukup ubah angka ini.
const ambangTanyaHaidMasihBerlangsung = 10;

/// Jenis kesalahan saat mencatat haid. Dipakai tampilan untuk memilih
/// kalimat, bukan teks mentah.
enum JenisKesalahanHaid {
  /// Tanggal yang dipilih belum tiba.
  tanggalMasaDepan,

  /// Masih ada haid yang belum ditandai selesai.
  sudahAdaPeriodeBerjalan,

  /// Tidak ada haid yang sedang berjalan untuk ditutup.
  tidakAdaPeriodeBerjalan,

  /// Tanggal selesai sebelum tanggal mulai.
  selesaiSebelumMulai,

  /// Periode lebih dari [batasHariPeriodeHaid] hari.
  terlaluLama,

  /// Bertabrakan dengan haid lain yang sudah tercatat (termasuk bersentuhan
  /// di hari yang sama).
  bertumpangTindih,

  /// Periode tidak ada atau milik akun lain.
  tidakDitemukan,
}

/// Kesalahan bertipe dari repository periode haid.
class KesalahanHaid implements Exception {
  const KesalahanHaid(this.jenis);

  final JenisKesalahanHaid jenis;

  @override
  String toString() => 'KesalahanHaid: ${jenis.name}';
}

/// Rentang satu periode. [selesai] kosong berarti haid masih berjalan.
class RentangHaid {
  const RentangHaid(this.mulai, this.selesai);

  final String mulai;
  final String? selesai;

  bool get berjalan => selesai == null;
}

/// Lama periode dalam hari, mulai dan [sampai] ikut dihitung.
int lamaHariHaid(String mulai, String sampai) {
  return teksKeTanggal(sampai).difference(teksKeTanggal(mulai)).inDays + 1;
}

/// Hari ke berapa haid pada [hariIni]; hari mulai adalah hari ke-1.
int hariKeHaid(String mulai, String hariIni) => lamaHariHaid(mulai, hariIni);

/// True bila haid sudah berjalan lebih dari [ambangTanyaHaidMasihBerlangsung]
/// hari, sehingga lembar "Apakah haidmu masih berlangsung?" perlu muncul.
bool perluTanyaMasihBerlangsung(String mulai, String hariIni) {
  return hariKeHaid(mulai, hariIni) > ambangTanyaHaidMasihBerlangsung;
}

/// True bila [tanggal] termasuk salah satu periode. Periode yang masih
/// berjalan dianggap berlangsung sampai [hariIni].
bool adalahHariHaid(
  String tanggal,
  Iterable<RentangHaid> periode,
  String hariIni,
) {
  for (final p in periode) {
    final akhir = p.selesai ?? hariIni;
    if (tanggal.compareTo(p.mulai) >= 0 && tanggal.compareTo(akhir) <= 0) {
      return true;
    }
  }
  return false;
}

/// Memeriksa haid baru yang mulai [mulai]. Mengembalikan `null` bila sah.
/// [lain] adalah periode lain milik pengguna yang sama yang tidak dihapus.
///
/// Tidak ada batas mundur: tanggal berapa pun yang sudah lewat
/// boleh, asalkan haid yang masih berjalan itu belum lebih dari 31 hari.
JenisKesalahanHaid? periksaMulaiHaid({
  required String mulai,
  required String hariIni,
  required Iterable<RentangHaid> lain,
}) {
  if (mulai.compareTo(hariIni) > 0) return JenisKesalahanHaid.tanggalMasaDepan;
  if (lain.any((p) => p.berjalan)) {
    return JenisKesalahanHaid.sudahAdaPeriodeBerjalan;
  }
  if (lamaHariHaid(mulai, hariIni) > batasHariPeriodeHaid) {
    return JenisKesalahanHaid.terlaluLama;
  }
  // Periode baru berjalan tanpa batas, jadi bertabrakan dengan periode lain
  // yang berakhir pada hari mulai atau sesudahnya.
  if (lain.any((p) => p.selesai!.compareTo(mulai) >= 0)) {
    return JenisKesalahanHaid.bertumpangTindih;
  }
  return null;
}

/// Memeriksa penutupan haid [mulai] dengan tanggal [selesai]. Mengembalikan
/// `null` bila sah. [lain] sama dengan [periksaMulaiHaid].
JenisKesalahanHaid? periksaSelesaiHaid({
  required String mulai,
  required String selesai,
  required String hariIni,
  required Iterable<RentangHaid> lain,
}) {
  if (selesai.compareTo(hariIni) > 0) {
    return JenisKesalahanHaid.tanggalMasaDepan;
  }
  if (selesai.compareTo(mulai) < 0) {
    return JenisKesalahanHaid.selesaiSebelumMulai;
  }
  if (lamaHariHaid(mulai, selesai) > batasHariPeriodeHaid) {
    return JenisKesalahanHaid.terlaluLama;
  }
  final tabrakan = lain.any((p) {
    final akhirLain = p.selesai;
    // Periode lain yang masih berjalan dianggap berlanjut tanpa batas.
    if (akhirLain == null) return p.mulai.compareTo(selesai) <= 0;
    return p.mulai.compareTo(selesai) <= 0 && akhirLain.compareTo(mulai) >= 0;
  });
  if (tabrakan) return JenisKesalahanHaid.bertumpangTindih;
  return null;
}
