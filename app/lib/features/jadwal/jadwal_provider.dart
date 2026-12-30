import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/data_provider.dart';
import '../../data/local/database.dart';

/// Daftar jadwal aktif yang selalu mengikuti isi database lokal.
/// Tampilan membaca dari sini, bukan dari daftar yang disimpan di memori.
final jadwalAktifProvider = StreamProvider<List<JadwalData>>((ref) {
  return ref.watch(jadwalRepositoryProvider).pantauJadwalAktif();
});

/// Semua jadwal yang belum dihapus, termasuk yang sudah ditutup.
/// Dipakai untuk status hari-hari lalu (Beranda dan Riwayat).
final semuaJadwalProvider = StreamProvider<List<JadwalData>>((ref) {
  return ref.watch(jadwalRepositoryProvider).pantauSemuaJadwal();
});

/// Jadwal aktif bila pengguna perlu memilih hari minum: punya lebih
/// dari satu jadwal aktif, atau jadwalnya belum punya hari (data lama).
/// Null bila tidak perlu (tanpa jadwal, atau tepat satu dengan hari).
final jadwalPerluPilihHariProvider = Provider<List<JadwalData>?>((ref) {
  final aktif = ref.watch(jadwalAktifProvider).value;
  if (aktif == null || aktif.isEmpty) return null;
  if (aktif.length == 1 && aktif.single.hariMinggu != null) return null;
  return aktif;
});
