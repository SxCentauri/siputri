import 'dart:async';

import 'package:siputri/core/gerak.dart';

/// Dijalankan Flutter sebelum setiap berkas tes. Maskot mengapung (sekitar
/// 11 detik) dimatikan agar `pumpAndSettle` tidak menunggu dan tidak
/// ada animasi panjang di tes; tes gerak menyalakannya sendiri bila perlu.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  Gerak.berulangAktif = false;
  await testMain();
}
