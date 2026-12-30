import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'model_auth.dart';

/// Tempat menyimpan refresh token dan data akun yang sedang masuk.
/// Access token TIDAK disimpan di sini; ia hanya ada di memori klien API
/// dan hilang saat aplikasi ditutup.
abstract class PenyimpananToken {
  Future<String?> bacaRefreshToken();
  Future<PenggunaMasuk?> bacaPengguna();
  Future<void> simpan(String refreshToken, PenggunaMasuk pengguna);

  /// Hanya data akun, tanpa menyentuh refresh token.
  Future<void> simpanPengguna(PenggunaMasuk pengguna);
  Future<void> hapus();
}

/// Penyimpanan aman di HP memakai flutter_secure_storage. Di Android isinya
/// dienkripsi AES-GCM dengan kunci di Android Keystore (bawaan paket versi 10
/// ke atas), sehingga aplikasi lain dan salinan berkas tidak bisa membacanya.
class PenyimpananTokenAman implements PenyimpananToken {
  PenyimpananTokenAman([FlutterSecureStorage? penyimpanan])
    : _penyimpanan = penyimpanan ?? const FlutterSecureStorage();

  /// Untuk isolate tombol notifikasi. Bawaan paket menghapus semua
  /// isi bila gagal membaca kunci; di latar belakang itu akan mengeluarkan
  /// pengguna, jadi di sini galat cukup dilempar.
  PenyimpananTokenAman.latar()
    : _penyimpanan = const FlutterSecureStorage(
        aOptions: AndroidOptions(resetOnError: false),
      );

  final FlutterSecureStorage _penyimpanan;

  static const _kunciRefresh = 'refresh_token';
  static const _kunciPengguna = 'pengguna';

  @override
  Future<String?> bacaRefreshToken() => _penyimpanan.read(key: _kunciRefresh);

  @override
  Future<PenggunaMasuk?> bacaPengguna() async {
    final teks = await _penyimpanan.read(key: _kunciPengguna);
    if (teks == null) return null;
    try {
      return PenggunaMasuk.dariJson(jsonDecode(teks) as Map<String, dynamic>);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  @override
  Future<void> simpan(String refreshToken, PenggunaMasuk pengguna) async {
    // Refresh token ditulis lebih dulu: bila aplikasi mati di tengah jalan,
    // token terbaru tetap tersimpan dan token lama tidak terpakai lagi.
    await _penyimpanan.write(key: _kunciRefresh, value: refreshToken);
    await simpanPengguna(pengguna);
  }

  @override
  Future<void> simpanPengguna(PenggunaMasuk pengguna) => _penyimpanan.write(
    key: _kunciPengguna,
    value: jsonEncode(pengguna.keJson()),
  );

  @override
  Future<void> hapus() async {
    await _penyimpanan.delete(key: _kunciRefresh);
    await _penyimpanan.delete(key: _kunciPengguna);
  }
}
