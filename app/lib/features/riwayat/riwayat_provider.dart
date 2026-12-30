import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format_waktu.dart';
import '../../core/status_kejadian.dart';
import '../../core/zona_waktu.dart';
import '../../data/local/data_provider.dart';
import '../../data/local/data_status.dart';
import '../../data/local/database.dart';
import '../haid/haid_provider.dart';
import '../jadwal/jadwal_provider.dart';
import 'ringkasan_bulan.dart';

/// Bulan yang dipilih di Riwayat: (tahun, bulan 1-12).
typedef Bulan = (int tahun, int bulan);

/// Log satu bulan, selalu mengikuti isi database lokal.
final logBulanProvider = StreamProvider.family<List<LogMinumData>, Bulan>((
  ref,
  bulan,
) {
  final (dari, sampai) = rentangBulan(bulan.$1, bulan.$2);
  return ref.watch(logMinumRepositoryProvider).pantauLogRentang(dari, sampai);
});

/// Ringkasan satu bulan untuk kalender dan kepatuhan. "Sekarang" memakai
/// zona HP, sama dengan Beranda, agar keduanya tidak berbeda.
final ringkasanBulanProvider =
    Provider.family<AsyncValue<RingkasanBulan>, Bulan>((ref, bulan) {
      final jadwal = ref.watch(semuaJadwalProvider);
      final log = ref.watch(logBulanProvider(bulan));
      final haid = ref.watch(hariHaidProvider);

      if (jadwal case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (log case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      if (haid case AsyncError(:final error, :final stackTrace)) {
        return AsyncError(error, stackTrace);
      }
      final daftarJadwal = jadwal.value;
      final daftarLog = log.value;
      final hariHaid = haid.value;
      if (daftarJadwal == null || daftarLog == null || hariHaid == null) {
        return const AsyncLoading();
      }

      return AsyncData(
        hitungRingkasanBulan(
          tahun: bulan.$1,
          bulan: bulan.$2,
          daftarJadwal: [for (final j in daftarJadwal) jadwalKeStatus(j)],
          daftarLog: [for (final l in daftarLog) ?logKeStatus(l)],
          hariHaid: hariHaid,
          sekarang: waktuDiZona(
            ref.watch(waktuSekarangProvider)(),
            ref.watch(zonaPerangkatProvider),
          ),
          toleransi: toleransiTerlewat,
        ),
      );
    });

/// Rentang tanggal `(dari, sampai)` berbentuk `YYYY-MM-DD`.
typedef Rentang = (String dari, String sampai);

/// Log dalam satu rentang, selalu mengikuti isi database lokal.
final logRentangProvider = StreamProvider.family<List<LogMinumData>, Rentang>(
  (ref, rentang) => ref
      .watch(logMinumRepositoryProvider)
      .pantauLogRentang(rentang.$1, rentang.$2),
);

/// Ringkasan minggu ini (Senin sampai Minggu, zona HP) untuk kartu Minggu
/// ini di Beranda dan tampilan Minggu ini di Rekap. Aturan status dan
/// kepatuhan sama dengan Riwayat bulanan.
final ringkasanMingguProvider = Provider<AsyncValue<RingkasanRentang>>((ref) {
  final sekarang = waktuDiZona(
    ref.watch(waktuSekarangProvider)(),
    ref.watch(zonaPerangkatProvider),
  );
  final rentang = rentangMinggu(tanggalKeTeks(sekarang));
  final jadwal = ref.watch(semuaJadwalProvider);
  final log = ref.watch(logRentangProvider(rentang));
  final haid = ref.watch(hariHaidProvider);

  if (jadwal case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  if (log case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  if (haid case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  final daftarJadwal = jadwal.value;
  final daftarLog = log.value;
  final hariHaid = haid.value;
  if (daftarJadwal == null || daftarLog == null || hariHaid == null) {
    return const AsyncLoading();
  }

  return AsyncData(
    hitungRingkasanRentang(
      dari: rentang.$1,
      sampai: rentang.$2,
      daftarJadwal: [for (final j in daftarJadwal) jadwalKeStatus(j)],
      daftarLog: [for (final l in daftarLog) ?logKeStatus(l)],
      hariHaid: hariHaid,
      sekarang: sekarang,
      toleransi: toleransiTerlewat,
    ),
  );
});
