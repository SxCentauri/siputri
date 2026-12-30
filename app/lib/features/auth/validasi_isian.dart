import 'dart:convert';

import '../../core/nomor_hp.dart';
import '../../core/teks.dart';

// Aturan isian di HP. Server tetap memeriksa ulang; di sini hanya
// agar responden langsung tahu apa yang perlu diperbaiki.

/// Kata sandi pendaftaran di aplikasi minimal 12 karakter, sama dengan
/// akun admin, walau server menerima 8.
const panjangKataSandiMinimal = 12;

String? periksaNama(String? nilai) {
  final nama = (nilai ?? '').trim();
  if (nama.isEmpty) return Teks.namaKosong;
  if (nama.runes.length > 100) return Teks.namaTerlaluPanjang;
  return null;
}

/// Nomor HP untuk layar masuk dan daftar (aturan sama dengan server).
String? periksaNomorHp(String? nilai) {
  final isian = (nilai ?? '').trim();
  if (isian.isEmpty) return Teks.nomorHpKosong;
  if (normalkanNomorHp(isian) == null) return Teks.nomorHpTidakSah;
  return null;
}

/// Untuk layar masuk: cukup tidak kosong, agar akun lama tetap bisa masuk.
String? periksaKataSandiMasuk(String? nilai) {
  if ((nilai ?? '').isEmpty) return Teks.kataSandiKosong;
  return null;
}

/// Untuk layar daftar: minimal 12 karakter, maksimal 72 byte (batas bcrypt).
String? periksaKataSandiBaru(String? nilai) {
  final sandi = nilai ?? '';
  if (sandi.isEmpty) return Teks.kataSandiKosong;
  if (sandi.runes.length < panjangKataSandiMinimal) return Teks.kataSandiPendek;
  if (utf8.encode(sandi).length > 72) return Teks.kataSandiPanjang;
  return null;
}
