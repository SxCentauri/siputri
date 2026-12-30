import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format_waktu.dart';
import '../../core/status_kejadian.dart';
import '../../core/teks.dart';
import '../../core/zona_waktu.dart';
import '../../data/local/data_provider.dart';
import '../../data/local/data_status.dart';
import '../../data/local/database.dart';
import '../haid/haid_provider.dart';
import '../jadwal/jadwal_provider.dart';
import 'jadwal_berikutnya.dart';

/// Log minum sejak kemarin (zona HP), selalu mengikuti isi database lokal.
/// Kemarin ikut dibaca untuk kejadian malam yang batas toleransinya
/// jatuh hari ini.
final logSejakKemarinProvider = StreamProvider<List<LogMinumData>>((ref) {
  final hariIni = hariIniDiZona(
    ref.watch(waktuSekarangProvider)(),
    ref.watch(zonaPerangkatProvider),
  );
  return ref
      .watch(logMinumRepositoryProvider)
      .pantauLogSejak(geserTanggal(hariIni, -1));
});

/// Kejadian untuk kartu "Jadwal hari ini": semua kejadian hari ini, ditambah
/// kejadian kemarin yang batas toleransinya belum lewat (mis. jadwal 22:00
/// dilihat pukul 00:30). Kejadian mingguan atau harian saat haid,
/// status dengan aturan yang sama dengan server.
final kejadianHariIniProvider = Provider<AsyncValue<List<Kejadian>>>((ref) {
  // Semua jadwal, bukan hanya yang aktif: jadwal yang ditutup kemarin
  // (karena jamnya diubah) masih bisa punya kejadian semalam.
  final jadwal = ref.watch(semuaJadwalProvider);
  final log = ref.watch(logSejakKemarinProvider);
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

  final sekarang = waktuDiZona(
    ref.watch(waktuSekarangProvider)(),
    ref.watch(zonaPerangkatProvider),
  );
  final hariIni = tanggalKeTeks(sekarang);
  final semua = hitungStatusKejadian(
    daftarJadwal: [for (final j in daftarJadwal) jadwalKeStatus(j)],
    daftarLog: [for (final l in daftarLog) ?logKeStatus(l)],
    dari: geserTanggal(hariIni, -1),
    sampai: hariIni,
    hariHaid: hariHaid,
    sekarang: sekarang,
    toleransi: toleransiTerlewat,
  );
  return AsyncData([
    for (final k in semua)
      if (k.tanggal == hariIni ||
          masihDalamToleransi(k.tanggal, k.jam, sekarang, toleransiTerlewat))
        k,
  ]);
});

/// Kejadian terdekat yang jamnya belum lewat dan belum dicatat, dari jadwal
/// aktif. Null di dalam AsyncData bila tidak ada.
///
/// Dihitung ulang saat jadwal, haid, atau catatan minum berubah, dan saat
/// waktu melewati kejadian itu atau berganti hari ([_hitungUlangNanti]).
final kejadianBerikutnyaProvider = Provider<AsyncValue<KejadianMendatang?>>((
  ref,
) {
  final jadwal = ref.watch(jadwalAktifProvider);
  final haid = ref.watch(hariHaidMendatangProvider);
  final log = ref.watch(logSejakKemarinProvider);
  if (jadwal case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  if (haid case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  if (log case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  final daftar = jadwal.value;
  final hariHaid = haid.value;
  final daftarLog = log.value;
  if (daftar == null || hariHaid == null || daftarLog == null) {
    return const AsyncLoading();
  }
  // Jam dinding menurut zona HP, sama dengan zona jadwal yang dibuat.
  final sekarang = waktuDiZona(
    ref.watch(waktuSekarangProvider)(),
    ref.watch(zonaPerangkatProvider),
  );
  final berikutnya = cariKejadianBerikutnya(
    daftarJadwal: daftar.map(jadwalKeStatus).toList(),
    hariHaid: hariHaid,
    tercatat: {
      for (final l in daftarLog) kunciKejadian(l.jadwalId, l.tanggalTerjadwal),
    },
    sekarang: sekarang,
  );
  _hitungUlangNanti(ref, berikutnya, sekarang);
  return AsyncData(berikutnya);
});

/// Memasang satu timer untuk menghitung ulang [kejadianBerikutnyaProvider]
/// tepat setelah menit kejadian [berikutnya] habis, atau saat berganti hari
/// ("Besok" menjadi "Hari ini"), mana yang lebih dulu. Data yang bergantung
/// pada tanggal ikut dihitung ulang agar Kartu hari ini tidak tertinggal.
///
/// Timer bisa berhenti selama HP tidur; itu aman karena main.dart membaca
/// ulang tabel saat aplikasi kembali ke depan.
void _hitungUlangNanti(
  Ref ref,
  KejadianMendatang? berikutnya,
  DateTime sekarang,
) {
  final zona = ref.read(zonaPerangkatProvider);
  final besok = geserTanggal(tanggalKeTeks(sekarang), 1);
  DateTime saat = waktuKejadian(besok, '00:00', zona);
  if (berikutnya != null) {
    // Pada menit yang sama kejadian masih dihitung "berikutnya".
    final habis = waktuKejadian(
      berikutnya.tanggal,
      berikutnya.jam,
      zona,
    ).add(const Duration(minutes: 1));
    if (habis.isBefore(saat)) saat = habis;
  }
  final timer = Timer(saat.difference(sekarang), () {
    ref.invalidate(hariHaidProvider);
    ref.invalidate(hariHaidMendatangProvider);
    ref.invalidate(keadaanHaidProvider);
    ref.invalidate(kejadianHariIniProvider);
    ref.invalidateSelf();
  });
  ref.onDispose(timer.cancel);
}

/// Teks kapan untuk kejadian pada [tanggal]: "hari ini", "besok", atau
/// "Kamis, 17 Desember".
String kapanKejadian(String tanggal, String hariIni, {bool kecil = false}) {
  if (tanggal == hariIni) return kecil ? Teks.hariIniKecil : Teks.hariIni;
  if (tanggal == geserTanggal(hariIni, 1)) {
    return kecil ? Teks.besokKecil : Teks.besok;
  }
  return Teks.tanggalDenganHari(tanggal);
}
