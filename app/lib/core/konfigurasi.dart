import 'package:flutter/foundation.dart';

/// Alamat server dari konfigurasi build, tidak ditulis tetap di kode:
///
/// ```
/// flutter run --dart-define=API_BASE_URL=http://192.0.2.10:8080
/// flutter build apk --release --dart-define=API_BASE_URL=https://api.contoh.id
/// ```
///
/// Isinya alamat server saja. Awalan `/api/v1/` ditambahkan klien API.
const alamatApiMentah = String.fromEnvironment('API_BASE_URL');

/// Alamat API yang sudah diperiksa, atau `null` bila tidak boleh dipakai.
/// [rilis] bernilai true pada APK rilis: hanya HTTPS yang diterima, agar
/// kata sandi dan token tidak pernah lewat jaringan tanpa enkripsi.
/// HTTP hanya untuk debug ke komputer pengembang di jaringan lokal.
Uri? periksaAlamatApi(String alamat, {required bool rilis}) {
  final uri = Uri.tryParse(alamat.trim());
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.hasQuery || uri.hasFragment || uri.userInfo.isNotEmpty) return null;
  if (uri.scheme == 'https') return _denganApiV1(uri);
  if (uri.scheme == 'http' && !rilis) return _denganApiV1(uri);
  return null;
}

Uri _denganApiV1(Uri uri) {
  var jalur = uri.path;
  while (jalur.endsWith('/')) {
    jalur = jalur.substring(0, jalur.length - 1);
  }
  return uri.replace(path: '$jalur/api/v1/');
}

/// Alamat API untuk build yang sedang berjalan.
final Uri? alamatApi = periksaAlamatApi(alamatApiMentah, rilis: kReleaseMode);
