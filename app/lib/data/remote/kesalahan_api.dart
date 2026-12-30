import 'dart:io';

import 'package:dio/dio.dart';

/// Jenis kegagalan yang dibedakan aplikasi. Teks layar dipilih dari jenis
/// ini, bukan dari bunyi pesan server.
enum JenisKesalahan {
  /// HP tidak bisa menjangkau server: tanpa internet, waktu habis, dan
  /// sejenisnya. Data tetap aman di HP.
  tanpaInternet,

  /// 401 dari `/auth/masuk`: nomor HP atau kata sandi tidak cocok. Sama
  /// untuk nomor yang tidak terdaftar dan sandi salah.
  gagalMasuk,

  /// 401 dari endpoint lain dan penyegaran token juga ditolak.
  sesiBerakhir,

  /// 409, misalnya nomor HP sudah terdaftar.
  sudahAda,

  /// 400 `VALIDASI_GAGAL`.
  validasi,

  /// 403. Misalnya akun admin memanggil `/sinkron`.
  dilarang,

  /// 429. Terlalu banyak percobaan dalam satu menit.
  terlaluBanyak,

  /// 5xx.
  server,

  /// Akun admin mencoba masuk di aplikasi. Admin memakai website.
  bukanAkunPengguna,

  /// Masuk dengan akun yang berbeda dari pemilik data di HP ini.
  akunLain,

  /// Alamat server tidak diatur atau tidak boleh dipakai (bukan HTTPS di rilis).
  alamatTidakSah,

  /// Selain di atas.
  lainnya,
}

/// Kesalahan dari pemanggilan API. Tidak memuat isi permintaan, token,
/// atau kata sandi, sehingga aman bila tercetak.
class KesalahanApi implements Exception {
  const KesalahanApi(this.jenis, {this.status, this.kode});

  final JenisKesalahan jenis;

  /// Status HTTP bila server membalas.
  final int? status;

  /// Kode galat dari server, mis. `VALIDASI_GAGAL`.
  final String? kode;

  @override
  String toString() => 'KesalahanApi($jenis, status: $status, kode: $kode)';
}

/// Endpoint yang arti 401-nya berbeda.
const endpointMasuk = 'auth/masuk';

/// Menerjemahkan kegagalan dio menjadi [KesalahanApi] menurut endpoint
/// yang dipanggil. 401 di luar `/auth/masuk` dipetakan ke [JenisKesalahan.sesiBerakhir];
/// penyegaran token diurus klien API sebelum sampai ke sini.
KesalahanApi petakanKesalahan(DioException e, {required String endpoint}) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.connectionError:
      return const KesalahanApi(JenisKesalahan.tanpaInternet);
    case DioExceptionType.badResponse:
      return _dariBalasan(e.response, endpoint);
    case DioExceptionType.unknown:
      if (e.error is SocketException || e.error is HttpException) {
        return const KesalahanApi(JenisKesalahan.tanpaInternet);
      }
      return const KesalahanApi(JenisKesalahan.lainnya);
    case DioExceptionType.badCertificate:
    case DioExceptionType.cancel:
    case DioExceptionType.transformTimeout:
      return const KesalahanApi(JenisKesalahan.lainnya);
  }
}

KesalahanApi _dariBalasan(Response<dynamic>? balasan, String endpoint) {
  final status = balasan?.statusCode;
  final kode = _kodeGalat(balasan?.data);
  final jenis = switch (status) {
    401 when endpoint == endpointMasuk => JenisKesalahan.gagalMasuk,
    401 => JenisKesalahan.sesiBerakhir,
    400 => JenisKesalahan.validasi,
    403 => JenisKesalahan.dilarang,
    409 => JenisKesalahan.sudahAda,
    429 => JenisKesalahan.terlaluBanyak,
    final s? when s >= 500 => JenisKesalahan.server,
    _ => JenisKesalahan.lainnya,
  };
  return KesalahanApi(jenis, status: status, kode: kode);
}

/// Membaca `kesalahan.kode` dari balasan `{"kesalahan":{"kode":...}}`.
String? _kodeGalat(Object? data) {
  if (data is Map && data['kesalahan'] is Map) {
    final kode = (data['kesalahan'] as Map)['kode'];
    if (kode is String) return kode;
  }
  return null;
}
