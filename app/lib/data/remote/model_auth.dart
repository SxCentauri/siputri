/// Akun yang sedang masuk, sesuai `pengguna` di balasan `/auth/*` dan
/// `/saya`. Juga disimpan di penyimpanan aman sebagai data sesi.
class PenggunaMasuk {
  const PenggunaMasuk({
    required this.id,
    required this.nama,
    required this.nomorHp,
    required this.peran,
  });

  final String id;
  final String nama;

  /// Nomor HP bentuk +628.... Kosong bila belum diketahui: sesi yang
  /// tersimpan sebelum nomor HP dipakai hanya memuat email, dan akun lama di
  /// server bisa belum punya nomor. Lihat [kosongNomorHp].
  final String nomorHp;

  /// `pengguna` atau `admin`. Aplikasi hanya menerima `pengguna`.
  final String peran;

  /// True bila nomor HP belum diketahui (lihat [nomorHp]).
  bool get kosongNomorHp => nomorHp.isEmpty;

  /// `nomor_hp` boleh tidak ada atau null (sesi lama, akun lama) dan
  /// dibaca sebagai teks kosong. Field `email` dari sesi lama diabaikan.
  factory PenggunaMasuk.dariJson(Map<String, dynamic> json) => PenggunaMasuk(
    id: json['id'] as String,
    nama: json['nama'] as String,
    nomorHp: (json['nomor_hp'] as String?) ?? '',
    peran: json['peran'] as String,
  );

  Map<String, dynamic> keJson() => {
    'id': id,
    'nama': nama,
    'nomor_hp': nomorHp,
    'peran': peran,
  };
}

/// Balasan `/auth/daftar`, `/auth/masuk`, dan `/auth/segarkan`.
class SesiBaru {
  const SesiBaru({
    required this.pengguna,
    required this.accessToken,
    required this.refreshToken,
  });

  final PenggunaMasuk pengguna;
  final String accessToken;
  final String refreshToken;

  factory SesiBaru.dariJson(Map<String, dynamic> json) => SesiBaru(
    pengguna: PenggunaMasuk.dariJson(json['pengguna'] as Map<String, dynamic>),
    accessToken: json['access_token'] as String,
    refreshToken: json['refresh_token'] as String,
  );
}

/// Isian pendaftaran.
class IsianDaftar {
  const IsianDaftar({
    required this.nama,
    required this.nomorHp,
    required this.kataSandi,
    required this.versiPersetujuan,
  });

  final String nama;

  /// Sudah diseragamkan menjadi +628... oleh layar Daftar.
  final String nomorHp;
  final String kataSandi;
  final String versiPersetujuan;

  /// `setuju` selalu true: tombol daftar hanya aktif setelah kotak
  /// persetujuan dicentang.
  Map<String, dynamic> keJson() => {
    'nama': nama,
    'nomor_hp': nomorHp,
    'kata_sandi': kataSandi,
    'setuju': true,
    'versi_persetujuan': versiPersetujuan,
  };
}
