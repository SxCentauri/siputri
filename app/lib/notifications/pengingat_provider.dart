import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/local/data_provider.dart';
import 'aksi_pengingat.dart';
import 'layanan_notifikasi.dart';
import 'penjadwal_pengingat.dart';

/// Layanan notifikasi yang sudah disiapkan di main.dart.
/// Tidak punya nilai bawaan agar tes wajib memasang versi palsu.
final layananNotifikasiProvider = Provider<LayananNotifikasi>((ref) {
  throw UnimplementedError('Pasang layananNotifikasiProvider lewat override.');
});

final penjadwalPengingatProvider = Provider<PenjadwalPengingat>((ref) {
  return PenjadwalPengingat(
    jadwalRepository: ref.watch(jadwalRepositoryProvider),
    logMinumRepository: ref.watch(logMinumRepositoryProvider),
    periodeHaidRepository: ref.watch(periodeHaidRepositoryProvider),
    bacaPemilik: ref.watch(pemilikDataRepositoryProvider).bacaPemilik,
    layanan: ref.watch(layananNotifikasiProvider),
    waktuSekarang: ref.watch(waktuSekarangProvider),
  );
});

/// Tombol Sudah minum di Beranda memakai logika yang sama dengan notifikasi.
final aksiPengingatProvider = Provider<AksiPengingat>((ref) {
  return AksiPengingat(
    logMinum: ref.watch(logMinumRepositoryProvider),
    jadwal: ref.watch(jadwalRepositoryProvider),
    layanan: ref.watch(layananNotifikasiProvider),
    waktuSekarang: ref.watch(waktuSekarangProvider),
  );
});

/// Keadaan izin pengingat. Diperiksa ulang setiap aplikasi kembali dibuka,
/// karena pengguna bisa mengubah izin dari setelan HP.
final izinPengingatProvider =
    AsyncNotifierProvider<IzinPengingatNotifier, IzinPengingat>(
      IzinPengingatNotifier.new,
    );

class IzinPengingatNotifier extends AsyncNotifier<IzinPengingat> {
  LayananNotifikasi get _layanan => ref.read(layananNotifikasiProvider);

  @override
  Future<IzinPengingat> build() => _layanan.periksaIzin();

  /// Meminta izin notifikasi. Mengembalikan true bila sekarang diizinkan.
  Future<bool> mintaIzinNotifikasi() async {
    final izin = await _layanan.mintaIzinNotifikasi();
    state = AsyncData(izin);
    return izin.notifikasi;
  }

  Future<void> segarkan() async {
    state = AsyncData(await _layanan.periksaIzin());
  }
}
