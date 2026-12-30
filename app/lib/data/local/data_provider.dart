import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/zona_waktu.dart';
import 'database.dart';
import 'jadwal_repository.dart';
import 'kemajuan_edukasi_repository.dart';
import 'log_minum_repository.dart';
import 'pemilik_data_repository.dart';
import 'periode_haid_repository.dart';
import 'profil_pengguna_repository.dart';

/// Sumber waktu "sekarang". Tes menggantinya agar waktu bisa diatur.
final waktuSekarangProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// Satu-satunya koneksi database lokal untuk seluruh aplikasi.
/// Tes menggantinya dengan database di memori.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.bawaan();
  ref.onDispose(db.close);
  return db;
});

/// Nama zona waktu HP, mis. `Asia/Jakarta`. Dibaca sekali di main.dart
/// lalu dipasang lewat override. Tes memakai zona cadangan (WIB).
final zonaPerangkatProvider = Provider<String>((ref) => zonaCadangan);

final jadwalRepositoryProvider = Provider<JadwalRepository>((ref) {
  return JadwalRepository(
    ref.watch(databaseProvider),
    waktuSekarang: ref.watch(waktuSekarangProvider),
    zonaPerangkat: ref.watch(zonaPerangkatProvider),
  );
});

final logMinumRepositoryProvider = Provider<LogMinumRepository>((ref) {
  return LogMinumRepository(
    ref.watch(databaseProvider),
    waktuSekarang: ref.watch(waktuSekarangProvider),
  );
});

final pemilikDataRepositoryProvider = Provider<PemilikDataRepository>((ref) {
  return PemilikDataRepository(ref.watch(databaseProvider));
});

final kemajuanEdukasiRepositoryProvider = Provider<KemajuanEdukasiRepository>((
  ref,
) {
  return KemajuanEdukasiRepository(
    ref.watch(databaseProvider),
    waktuSekarang: ref.watch(waktuSekarangProvider),
  );
});

final periodeHaidRepositoryProvider = Provider<PeriodeHaidRepository>((ref) {
  return PeriodeHaidRepository(
    ref.watch(databaseProvider),
    waktuSekarang: ref.watch(waktuSekarangProvider),
    zonaPerangkat: ref.watch(zonaPerangkatProvider),
  );
});

final profilPenggunaRepositoryProvider = Provider<ProfilPenggunaRepository>((
  ref,
) {
  return ProfilPenggunaRepository(
    ref.watch(databaseProvider),
    waktuSekarang: ref.watch(waktuSekarangProvider),
  );
});
