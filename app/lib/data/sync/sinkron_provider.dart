import 'dart:async';

import 'package:drift/drift.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/sesi_provider.dart';
import '../../notifications/pengingat_provider.dart';
import '../local/data_provider.dart';
import '../remote/api_provider.dart';
import '../remote/kesalahan_api.dart';
import 'aturan_antrean.dart';
import 'layanan_sinkron.dart';

/// Jeda sebelum sinkron otomatis berjalan. Beberapa pemicu yang berdekatan
/// (mis. Sudah minum lalu membuka Riwayat) digabung menjadi satu sinkron.
const jedaSinkronOtomatis = Duration(seconds: 2);

/// Selang pemeriksaan antrean selama aplikasi terbuka di depan.
const selangSinkronBerkala = Duration(minutes: 5);

/// Kegagalan yang tidak hilang dengan mengulang sendiri: sesi berakhir,
/// permintaan ditolak seluruhnya, atau alamat server salah. Data tetap di
/// antrean dan masih dicoba pada pemicu lain.
const _galatTanpaUlang = {
  JenisKesalahan.sesiBerakhir,
  JenisKesalahan.validasi,
  JenisKesalahan.dilarang,
  JenisKesalahan.alamatTidakSah,
};

/// Kegagalan berturut-turut sebelum Profil menawarkan "Coba kirim lagi".
/// Gangguan sebentar cukup diurus pengulangan otomatis.
const batasTawarkanCobaLagi = 3;

/// Selisih jam HP dan server yang memicu peringatan.
const ambangSelisihJam = Duration(minutes: 5);

final layananSinkronProvider = Provider<LayananSinkron>((ref) {
  return LayananSinkron(
    ref.watch(databaseProvider),
    ref.watch(klienApiProvider),
    waktuSekarang: ref.watch(waktuSekarangProvider),
    zonaPerangkat: ref.watch(zonaPerangkatProvider),
  );
});

/// Jumlah data yang menunggu dikirim dan yang berhenti karena ditolak.
final ringkasanAntreanProvider = StreamProvider<RingkasanAntrean>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.antreanKirim).watch().map(ringkasAntrean);
});

/// Id entri antrean kirim terbesar. Naik setiap ada perubahan baru yang
/// perlu dikirim, dan tidak berubah saat sinkron menghapus atau menandai
/// entri, sehingga cocok sebagai pemicu sinkron.
final idAntreanTerakhirProvider = StreamProvider<int?>((ref) {
  final db = ref.watch(databaseProvider);
  final maks = db.antreanKirim.id.max();
  return (db.selectOnly(
    db.antreanKirim,
  )..addColumns([maks])).watchSingle().map((baris) => baris.read(maks));
});

/// Menentukan apakah perubahan [idAntreanTerakhirProvider] perlu memicu
/// sinkron otomatis.
///
/// Akar masalah lama: antrean kosong membuat `MAX(id)` bernilai `null`, dan
/// syarat lama meminta nilai sebelumnya tidak `null`. Setiap sinkron yang
/// berhasil mengosongkan antrean, jadi perubahan pertama sesudahnya (`null`
/// menjadi angka) tidak pernah memicu sinkron; data baru terkirim hanya bila
/// ada perubahan kedua, aplikasi dibuka ulang, atau sinkron berkala.
///
/// Aturan sekarang:
/// - Pembacaan pertama saat aplikasi dibuka ([sebelum] belum punya nilai)
///   tidak memicu; sinkron saat masuk atau dibuka sudah mengurusnya.
/// - Antrean berkurang atau kosong (`null`) karena sinkron menghapus entri:
///   tidak memicu, jadi sinkron tidak memicu dirinya sendiri.
/// - Id terbesar bertambah, termasuk dari kosong: memicu.
bool perluSinkronKarenaAntrean(
  AsyncValue<int?>? sebelum,
  AsyncValue<int?> berikutnya,
) {
  if (sebelum == null || !sebelum.hasValue || !berikutnya.hasValue) {
    return false;
  }
  final baru = berikutnya.value;
  if (baru == null) return false;
  final lama = sebelum.value;
  return lama == null || baru > lama;
}

/// Waktu sinkron terakhir yang berhasil, atau `null` bila belum pernah.
final terakhirSinkronProvider = StreamProvider<DateTime?>((ref) {
  final db = ref.watch(databaseProvider);
  return db
      .select(db.pengaturanSinkron)
      .watchSingle()
      .map((p) => p.terakhirSinkron);
});

/// Keadaan sinkron untuk tampilan.
class KeadaanSinkron {
  const KeadaanSinkron({
    this.berjalan = false,
    this.galatTerakhir,
    this.selisihJam,
    this.gagalSejakSukses = 0,
  });

  final bool berjalan;

  /// Jenis kegagalan sinkron terakhir, `null` bila terakhir berhasil.
  final JenisKesalahan? galatTerakhir;

  /// Jam server dikurangi jam HP dari sinkron terakhir yang berhasil.
  final Duration? selisihJam;

  /// Kegagalan sejak kiriman terakhir yang berhasil, hanya untuk tampilan.
  /// Berbeda dari hitungan jeda pengulangan, yang juga kembali ke nol saat
  /// aplikasi dibuka lagi atau koneksi kembali walau belum ada yang terkirim.
  final int gagalSejakSukses;

  bool get perluCobaLagi => gagalSejakSukses >= batasTawarkanCobaLagi;

  /// Selisih jam yang perlu diperingatkan, atau `null` bila wajar.
  Duration? get selisihJamBermasalah {
    final s = selisihJam;
    if (s == null || s.abs() <= ambangSelisihJam) return null;
    return s;
  }
}

final pengendaliSinkronProvider =
    NotifierProvider<PengendaliSinkron, KeadaanSinkron>(PengendaliSinkron.new);

/// Mengatur kapan sinkron berjalan. Hanya berjalan bila sudah
/// masuk, dan hanya satu pengiriman aktif pada satu waktu.
class PengendaliSinkron extends Notifier<KeadaanSinkron> {
  /// Menunggu [jedaSinkronOtomatis] agar perubahan beruntun jadi satu kiriman.
  Timer? _jeda;

  /// Menunggu giliran mengulang setelah gagal.
  Timer? _ulang;
  int _gagalBerturut = 0;

  /// Pengiriman yang sedang berjalan. Pemanggil lain ikut menunggu ini.
  Future<HasilSinkron?>? _berjalan;

  /// Keadaan koneksi terakhir dari HP, `null` bila belum diketahui.
  bool? _koneksi;

  @override
  KeadaanSinkron build() {
    // Keluar atau sesi berakhir: tidak ada lagi yang boleh dikirim.
    ref.listen(sesiProvider, (_, sesi) {
      if (sesi.value != null) return;
      _hentikanPenjadwalan();
      // Kegagalan akun ini tidak ditampilkan ke akun berikutnya.
      state = KeadaanSinkron(
        berjalan: state.berjalan,
        galatTerakhir: state.galatTerakhir,
        selisihJam: state.selisihJam,
      );
    });
    ref.onDispose(_hentikanPenjadwalan);
    return const KeadaanSinkron();
  }

  bool get _sudahMasuk => ref.read(sesiProvider).value != null;

  void _hentikanPenjadwalan() {
    _jeda?.cancel();
    _ulang?.cancel();
    _gagalBerturut = 0;
  }

  /// Meminta sinkron otomatis setelah [jedaSinkronOtomatis]. Permintaan
  /// baru selama jeda memundurkan jadwalnya, jadi server tidak dibanjiri.
  /// [mulaiUlangJeda]: keadaan sudah berubah (aplikasi dibuka lagi, koneksi
  /// kembali), jadi jeda pengulangan dihitung dari yang terpendek lagi.
  void mintaSinkron({bool mulaiUlangJeda = false}) {
    if (!_sudahMasuk) return;
    if (mulaiUlangJeda) _gagalBerturut = 0;
    _jeda?.cancel();
    _jeda = Timer(jedaSinkronOtomatis, () => unawaited(sinkronOtomatis()));
  }

  /// Dipanggil saat HP mengabarkan koneksi ada atau hilang. Hanya perubahan
  /// dari hilang menjadi ada yang memicu kiriman; kabar pertama hanya
  /// keadaan awal, dan sinkron saat aplikasi dibuka sudah mengurusnya.
  void saatKoneksiBerubah(bool tersedia) {
    final kembali = _koneksi == false && tersedia;
    _koneksi = tersedia;
    if (kembali) mintaSinkron(mulaiUlangJeda: true);
  }

  /// Aplikasi akan ditinggalkan: perubahan yang masih menunggu jeda dikirim
  /// sekarang, karena Android bisa membekukan aplikasi di latar belakang.
  void kirimSebelumDitinggalkan() {
    if (_jeda?.isActive ?? false) unawaited(sinkronOtomatis());
  }

  /// Pemeriksaan berkala: mengirim hanya bila ada yang siap dikirim, dan
  /// tidak mendahului pengulangan yang sudah dijadwalkan.
  Future<void> kirimBerkala() async {
    bool adaPengirimanLain() =>
        _berjalan != null || (_ulang?.isActive ?? false);

    if (!_sudahMasuk || adaPengirimanLain()) return;
    final adaYangSiap = await _adaYangSiap();
    // Diperiksa lagi: keadaan bisa berubah selagi membaca antrean.
    if (!adaYangSiap || !ref.mounted || adaPengirimanLain()) return;
    await sinkronOtomatis();
  }

  Future<bool> _adaYangSiap() async {
    final db = ref.read(databaseProvider);
    final sekarang = ref.read(waktuSekarangProvider)();
    final antrean = await db.select(db.antreanKirim).get();
    return adaYangSiapDikirim(antrean, sekarang);
  }

  /// Sinkron tanpa menampilkan kegagalan. Tanpa internet bukan kesalahan:
  /// data tetap di antrean dan diulang dengan jeda bertambah.
  Future<void> sinkronOtomatis() async {
    try {
      await sinkronSekarang();
    } on KesalahanApi {
      // Sudah tercatat di state.
    }
  }

  /// Sinkron sekarang juga ("Coba kirim lagi"), atau ikut menunggu pengiriman
  /// yang sedang berjalan. Melempar [KesalahanApi] bila gagal.
  /// Mengembalikan `null` bila belum masuk.
  Future<HasilSinkron?> sinkronSekarang() {
    final berjalan = _berjalan;
    if (berjalan != null) return berjalan;
    final baru = _jalankan().whenComplete(() => _berjalan = null);
    _berjalan = baru;
    return baru;
  }

  Future<HasilSinkron?> _jalankan() async {
    _jeda?.cancel();
    _ulang?.cancel();
    if (!_sudahMasuk) return null;

    // Kegagalan sebelumnya tetap terbaca sampai hasil kiriman ini diketahui.
    state = KeadaanSinkron(
      berjalan: true,
      galatTerakhir: state.galatTerakhir,
      selisihJam: state.selisihJam,
      gagalSejakSukses: state.gagalSejakSukses,
    );
    try {
      final hasil = await ref.read(layananSinkronProvider).sinkron();
      if (!ref.mounted) return hasil;
      _gagalBerturut = 0;
      state = KeadaanSinkron(selisihJam: hasil.selisihJam);
      if (hasil.adaPerubahanLokal) await _jadwalkanUlangPengingat();
      // Perubahan yang masuk selagi mengirim belum ikut terkirim.
      if (ref.mounted && await _adaYangSiap() && ref.mounted) mintaSinkron();
      return hasil;
    } on KesalahanApi catch (e) {
      _catatGagal(e.jenis);
      rethrow;
    } catch (galat) {
      // Hanya jenisnya yang dicatat: pesan galat database bisa memuat isi
      // jadwal, log minum, atau tanggal haid.
      debugPrint('Sinkron gagal: ${galat.runtimeType}');
      _catatGagal(JenisKesalahan.lainnya);
      throw const KesalahanApi(JenisKesalahan.lainnya);
    }
  }

  /// Menyimpan kegagalan ke state lalu menjadwalkan pengulangan, kecuali
  /// sudah keluar atau mengulang tidak akan menolong.
  void _catatGagal(JenisKesalahan jenis) {
    if (!ref.mounted) return;
    state = KeadaanSinkron(
      galatTerakhir: jenis,
      selisihJam: state.selisihJam,
      gagalSejakSukses: _sudahMasuk ? state.gagalSejakSukses + 1 : 0,
    );
    if (!_sudahMasuk || _galatTanpaUlang.contains(jenis)) return;
    _gagalBerturut++;
    _ulang?.cancel();
    _ulang = Timer(
      jedaSetelahGagal(_gagalBerturut),
      () => unawaited(sinkronOtomatis()),
    );
  }

  /// Log atau jadwal dari server bisa mengubah pengingat mana yang perlu
  /// berbunyi. Penjadwal memakai ID tetap, jadi tidak ada notifikasi ganda.
  Future<void> _jadwalkanUlangPengingat() async {
    try {
      await ref.read(penjadwalPengingatProvider).jadwalkanUlang();
    } catch (galat) {
      debugPrint('Gagal menjadwalkan pengingat setelah sinkron: $galat');
    }
  }
}
