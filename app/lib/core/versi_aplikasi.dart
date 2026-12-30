/// Versi aplikasi yang tampil di Profil, sama dengan bagian sebelum
/// tanda `+` pada baris `version:` di pubspec.yaml.
///
/// Flutter tidak menyediakan versi pubspec ke kode Dart tanpa package
/// tambahan (package_info_plus), dan proyek ini tidak menambah package
/// untuk satu baris teks. Karena itu versi ditulis di sini, dan tes
/// test/core/versi_aplikasi_test.dart gagal bila keduanya berbeda. Saat
/// menaikkan versi di pubspec.yaml, ubah juga baris ini.
const versiAplikasi = '1.0.0';
