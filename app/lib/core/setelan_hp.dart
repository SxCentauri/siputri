import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Membuka halaman Setelan HP. Dibuat sebagai antarmuka agar tes bisa
/// memakai versi palsu.
abstract class SetelanHp {
  /// Membuka "Info aplikasi" SIPUTRI (izin, baterai, mulai otomatis).
  /// Mengembalikan `false` bila halaman itu tidak bisa dibuka.
  Future<bool> bukaInfoAplikasi();
}

/// Pelaksanaan lewat kanal native di `MainActivity.kt`, tanpa paket
/// tambahan.
class SetelanHpAndroid implements SetelanHp {
  static const _kanal = MethodChannel('com.siputri.app/setelan');

  @override
  Future<bool> bukaInfoAplikasi() async {
    try {
      return await _kanal.invokeMethod<bool>('bukaInfoAplikasi') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}

final setelanHpProvider = Provider<SetelanHp>((ref) => SetelanHpAndroid());
