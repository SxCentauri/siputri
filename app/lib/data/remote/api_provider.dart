import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/konfigurasi.dart';
import 'klien_api.dart';
import 'penyimpanan_token.dart';

/// Penyimpanan refresh token. Tes menggantinya dengan versi di memori.
final penyimpananTokenProvider = Provider<PenyimpananToken>(
  (ref) => PenyimpananTokenAman(),
);

/// Satu klien API untuk seluruh aplikasi, agar antrean penyegaran token
/// berlaku untuk semua permintaan. Tes menggantinya dengan klien
/// yang tersambung ke server palsu.
final klienApiProvider = Provider<KlienApi>((ref) {
  final dio = buatDio();
  ref.onDispose(dio.close);
  return KlienApi(
    dio: dio,
    penyimpanan: ref.watch(penyimpananTokenProvider),
    alamatSah: alamatApi != null,
  );
});

/// Koneksi HTTP ke server SIPUTRI. Dipakai juga isolate tombol notifikasi.
Dio buatDio() => Dio(
  BaseOptions(
    baseUrl: alamatApi?.toString() ?? '',
    connectTimeout: const Duration(seconds: 15),
    sendTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 30),
    contentType: Headers.jsonContentType,
    responseType: ResponseType.json,
  ),
);
