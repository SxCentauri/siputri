/// Bentuk data materi dan kuis Edukasi. Isinya ada di `materi_edukasi.dart`
/// dan `kuis_edukasi.dart`, disalin apa adanya dari
/// docs/11-konten-edukasi.md (sumber tunggal).
library;

/// Satu bagian dalam materi. Boleh hanya teks, hanya butir, atau keduanya;
/// bila keduanya ada, teks tampil lebih dulu.
class BagianMateri {
  const BagianMateri({required this.judul, this.teks, this.butir = const []});

  final String judul;
  final String? teks;
  final List<String> butir;
}

/// Satu materi Edukasi.
class Materi {
  const Materi({
    required this.nomor,
    required this.judul,
    required this.gambar,
    required this.pengantar,
    required this.bagian,
    required this.poinPenting,
    required this.sumber,
  });

  /// Nomor urut 1 sampai 6.
  final int nomor;
  final String judul;

  /// Nomor ilustrasi 1 sampai 6 (kolom `gambar` di docs/11).
  final int gambar;
  final String pengantar;
  final List<BagianMateri> bagian;
  final List<String> poinPenting;
  final String sumber;
}

/// Satu soal kuis dengan tiga pilihan (A, B, C).
class SoalKuis {
  const SoalKuis({
    required this.pertanyaan,
    required this.pilihan,
    required this.indeksBenar,
    required this.penjelasan,
  });

  final String pertanyaan;
  final List<String> pilihan;

  /// Indeks pilihan yang benar: 0 = A, 1 = B, 2 = C.
  final int indeksBenar;
  final String penjelasan;
}

/// Huruf pilihan untuk indeks 0, 1, 2.
const hurufPilihan = ['A', 'B', 'C'];
