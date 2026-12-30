import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aturan_haid.dart';
import '../../core/format_waktu.dart';
import '../../core/kejadian_jadwal.dart';
import '../../core/zona_waktu.dart';
import '../../data/local/data_provider.dart';
import '../../data/local/data_status.dart';
import '../../data/local/database.dart';
import '../beranda/jadwal_berikutnya.dart' show batasHariMendatang;
import '../../data/sync/antrean_kirim.dart';
import '../../data/sync/aturan_antrean.dart';
import '../auth/sesi_provider.dart';

/// Keadaan haid hari ini untuk tampilan (Beranda, Jadwal).
class KeadaanHaid {
  const KeadaanHaid({
    required this.hariIni,
    required this.periode,
    this.berjalan,
  });

  /// `YYYY-MM-DD` menurut zona HP.
  final String hariIni;

  /// Semua periode yang tidak dihapus, terbaru lebih dulu.
  final List<PeriodeHaidData> periode;

  /// Haid yang sedang berjalan, atau `null`.
  final PeriodeHaidData? berjalan;

  bool get sedangHaid => berjalan != null;

  /// Hari ke berapa haid berjalan (hari mulai = 1), atau `null`.
  int? get hariKe =>
      berjalan == null ? null : hariKeHaid(berjalan!.mulai, hariIni);

  /// Periode terakhir yang sudah selesai, atau `null`.
  PeriodeHaidData? get terakhirSelesai {
    for (final p in periode) {
      if (p.selesai != null) return p;
    }
    return null;
  }

  Iterable<RentangHaid> get rentang =>
      periode.map((p) => RentangHaid(p.mulai, p.selesai));

  bool hariHaid(String tanggal) => adalahHariHaid(tanggal, rentang, hariIni);

  /// Lembar "Apakah haidmu masih berlangsung?" perlu muncul.
  bool get perluTanyaMasihHaid =>
      berjalan != null && perluTanyaMasihBerlangsung(berjalan!.mulai, hariIni);
}

/// Id akun yang sedang masuk, atau `null`.
final idPenggunaProvider = Provider<String?>(
  (ref) => ref.watch(sesiProvider).value?.id,
);

/// Periode haid akun yang masuk, selalu mengikuti database lokal.
final riwayatHaidProvider = StreamProvider<List<PeriodeHaidData>>((ref) {
  final id = ref.watch(idPenggunaProvider);
  if (id == null) return Stream.value(const []);
  return ref.watch(periodeHaidRepositoryProvider).pantauRiwayat(id);
});

/// Profil lokal akun yang masuk (jawaban "Sudah pernah haid?").
final profilPenggunaProvider = StreamProvider<ProfilPenggunaData?>((ref) {
  final id = ref.watch(idPenggunaProvider);
  if (id == null) return Stream.value(null);
  return ref.watch(profilPenggunaRepositoryProvider).pantau(id);
});

/// Hari haid yang dihitung untuk status dan kepatuhan: periode
/// terbuka dihitung sampai hari ini WIB. Belum masuk: tidak ada hari haid.
final hariHaidProvider = Provider<AsyncValue<HariHaid>>((ref) {
  final daftar = ref.watch(riwayatHaidProvider);
  if (daftar case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  final periode = daftar.value;
  if (periode == null) return const AsyncLoading();
  return AsyncData(
    HariHaid.dari(
      periode.map(periodeKeKejadian),
      hariIniWib: hariIniDiZona(ref.watch(waktuSekarangProvider)(), zonaHaid),
    ),
  );
});

/// Hari haid untuk kejadian mendatang (kartu berikutnya, daftar di Jadwal):
/// haid yang belum ditutup dianggap berlanjut, sama dengan pengingat.
final hariHaidMendatangProvider = Provider<AsyncValue<HariHaid>>((ref) {
  final daftar = ref.watch(riwayatHaidProvider);
  if (daftar case AsyncError(:final error, :final stackTrace)) {
    return AsyncError(error, stackTrace);
  }
  final periode = daftar.value;
  if (periode == null) return const AsyncLoading();
  final hariIni = hariIniDiZona(ref.watch(waktuSekarangProvider)(), zonaHaid);
  return AsyncData(
    HariHaid.dari(
      periode.map(periodeKeKejadian),
      hariIniWib: geserTanggal(hariIni, batasHariMendatang),
    ),
  );
});

/// Keadaan haid hari ini, atau `null` selagi memuat atau belum masuk.
final keadaanHaidProvider = Provider<KeadaanHaid?>((ref) {
  final daftar = ref.watch(riwayatHaidProvider).value;
  if (daftar == null || ref.watch(idPenggunaProvider) == null) return null;
  final hariIni = hariIniDiZona(
    ref.watch(waktuSekarangProvider)(),
    ref.watch(zonaPerangkatProvider),
  );
  PeriodeHaidData? berjalan;
  for (final p in daftar) {
    if (p.selesai == null) {
      berjalan = p;
      break;
    }
  }
  return KeadaanHaid(hariIni: hariIni, periode: daftar, berjalan: berjalan);
});

/// Apa yang ditampilkan Beranda untuk kalender haid.
enum TampilanHaidBeranda {
  /// Masih memuat, atau jawaban "Belum pernah haid": tidak ada kartu.
  tidakAda,

  /// Kartu kecil "Sudah pernah haid?" untuk akun yang belum menjawab (4f).
  tanyaPernahHaid,

  /// Kartu Kalender haid.
  kalender,
}

final tampilanHaidBerandaProvider = Provider<TampilanHaidBeranda>((ref) {
  final profil = ref.watch(profilPenggunaProvider);
  if (!profil.hasValue || ref.watch(idPenggunaProvider) == null) {
    return TampilanHaidBeranda.tidakAda;
  }
  final data = profil.value;
  final jawaban = data?.pernahHaid;
  if (jawaban == false) return TampilanHaidBeranda.tidakAda;
  if (jawaban == null && !(data?.kartuTanyaDitutup ?? false)) {
    return TampilanHaidBeranda.tanyaPernahHaid;
  }
  return TampilanHaidBeranda.kalender;
});

/// True bila ada catatan haid yang berhenti dikirim karena ditolak server.
/// Ditampilkan dengan kotak pesan di kartu kalender.
final haidDitolakServerProvider = StreamProvider<bool>((ref) {
  final db = ref.watch(databaseProvider);
  final kueri = db.select(db.antreanKirim)
    ..where((t) => t.jenis.equals(JenisData.periodeHaid.nilai));
  return kueri.watch().map((daftar) => daftar.any(sudahBerhenti));
});

/// Id periode yang sudah dijawab "Masih berlangsung" sejak aplikasi dibuka.
/// Hanya di memori: pertanyaan muncul lagi saat aplikasi dibuka berikutnya
/// ("ditanya lagi nanti", peta isian).
final tanyaHaidDijawabProvider =
    NotifierProvider<TanyaHaidDijawab, Set<String>>(TanyaHaidDijawab.new);

class TanyaHaidDijawab extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void tandai(String idPeriode) => state = {...state, idPeriode};
}
