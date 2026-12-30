import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/nomor_hp.dart';
import '../../data/local/data_provider.dart';
import '../../data/remote/api_provider.dart';
import '../../data/remote/kesalahan_api.dart';
import '../../data/remote/model_auth.dart';
import '../../notifications/pengingat_provider.dart';

/// Versi lembar persetujuan yang dikirim saat daftar. Masih draf sampai
/// isinya final.
const versiPersetujuan = 'draf-1';

/// Akun yang sedang masuk, atau `null` bila belum masuk.
/// Saat memuat, aplikasi membaca sesi tersimpan dari penyimpanan aman.
final sesiProvider = AsyncNotifierProvider<SesiNotifier, PenggunaMasuk?>(
  SesiNotifier.new,
);

/// True bila layar masuk muncul karena sesi berakhir (refresh token
/// ditolak server), agar layar masuk bisa menjelaskan sebabnya.
final sesiBerakhirProvider = NotifierProvider<SesiBerakhirNotifier, bool>(
  SesiBerakhirNotifier.new,
);

class SesiBerakhirNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setel(bool nilai) => state = nilai;
}

class SesiNotifier extends AsyncNotifier<PenggunaMasuk?> {
  @override
  Future<PenggunaMasuk?> build() async {
    final klien = ref.watch(klienApiProvider);
    // Dipanggil klien API bila penyegaran token ditolak server.
    klien.saatSesiBerakhir = _sesiBerakhir;
    final tersimpan = await klien.sesiTersimpan();
    if (tersimpan != null && tersimpan.kosongNomorHp) {
      // Sesi lama (disimpan saat aplikasi masih memakai email) belum punya
      // nomor HP. Dilengkapi dari /saya di latar belakang; layar tidak
      // menunggu, dan gagal jaringan diabaikan (dicoba lagi saat dibuka).
      unawaited(_lengkapiNomorHp(tersimpan.id));
    }
    return tersimpan;
  }

  /// Masuk dengan nomor HP dan kata sandi. Nomor diseragamkan menjadi
  /// +628... lebih dulu, sama seperti di server. Melempar
  /// [KesalahanApi] bila gagal.
  Future<void> masuk(String nomorHp, String kataSandi) async {
    final klien = ref.read(klienApiProvider);
    final nomor = normalkanNomorHp(nomorHp) ?? nomorHp.trim();
    final sesi = await klien.masuk(nomor, kataSandi);
    await _mulai(sesi);
  }

  /// Daftar lalu langsung masuk. Melempar [KesalahanApi] bila gagal.
  /// [pernahHaid] adalah jawaban "Sudah pernah haid?" (boleh kosong). Jawaban
  /// disimpan di HP dan masuk antrean kirim sebelum Beranda tampil, lalu
  /// terkirim lewat `/sinkron`.
  Future<void> daftar(IsianDaftar isian, {bool? pernahHaid}) async {
    // HP yang sudah dimiliki akun lain ditolak sebelum akun baru dibuat.
    final pemilik = await ref.read(pemilikDataRepositoryProvider).bacaPemilik();
    if (pemilik != null) {
      throw const KesalahanApi(JenisKesalahan.akunLain);
    }
    final sesi = await ref.read(klienApiProvider).daftar(isian);
    await _mulai(
      sesi,
      sebelumMasuk: pernahHaid == null
          ? null
          : (id) => ref
                .read(profilPenggunaRepositoryProvider)
                .simpanPernahHaid(id, pernahHaid),
    );
  }

  /// Keluar: token dihapus. Data lokal dan pengingat tetap berjalan.
  Future<void> keluar() async {
    await ref.read(klienApiProvider).keluar();
    ref.read(sesiBerakhirProvider.notifier).setel(false);
    state = const AsyncData(null);
  }

  /// Menghapus seluruh data di HP ini dan pengingatnya, agar akun lain
  /// bisa masuk.
  Future<void> hapusDataLokal() async {
    await ref.read(pemilikDataRepositoryProvider).hapusSemuaData();
    // Tabel kosong, jadi semua pengingat terjadwal ikut dibatalkan.
    await ref.read(penjadwalPengingatProvider).jadwalkanUlang();
  }

  /// Memeriksa akun sebelum sesi dipakai: hanya peran `pengguna`, dan
  /// hanya pemilik data di HP ini. Sesi yang ditolak langsung dicabut.
  Future<void> _mulai(
    SesiBaru sesi, {
    Future<void> Function(String penggunaId)? sebelumMasuk,
  }) async {
    final klien = ref.read(klienApiProvider);
    if (sesi.pengguna.peran != 'pengguna') {
      await klien.cabut(sesi.refreshToken);
      throw const KesalahanApi(JenisKesalahan.bukanAkunPengguna);
    }
    final repo = ref.read(pemilikDataRepositoryProvider);
    final pemilik = await repo.bacaPemilik();
    if (pemilik != null && pemilik != sesi.pengguna.id) {
      await klien.cabut(sesi.refreshToken);
      throw const KesalahanApi(JenisKesalahan.akunLain);
    }
    if (pemilik == null) await repo.setelPemilik(sesi.pengguna.id);
    await klien.simpanSesi(sesi);
    if (sebelumMasuk != null) {
      try {
        await sebelumMasuk(sesi.pengguna.id);
      } catch (_) {
        // Akun sudah dibuat; jawaban yang gagal tersimpan ditanyakan lagi
        // lewat kartu di Beranda.
      }
    }
    ref.read(sesiBerakhirProvider.notifier).setel(false);
    state = AsyncData(sesi.pengguna);
  }

  /// Membaca data akun dari /saya untuk sesi lama tanpa nomor HP, lalu
  /// memperbarui tampilan bila akun yang masuk masih sama.
  Future<void> _lengkapiNomorHp(String idTersimpan) async {
    try {
      final baru = await ref.read(klienApiProvider).perbaruiPengguna();
      if (!ref.mounted) return;
      final sekarang = state.value;
      if (sekarang != null &&
          sekarang.id == idTersimpan &&
          baru.id == idTersimpan) {
        state = AsyncData(baru);
      }
    } catch (_) {
      // Tanpa internet, sesi berakhir, atau balasan tak terduga. Sesi
      // berakhir sudah diurus klien API lewat saatSesiBerakhir; selain itu
      // cukup dicoba lagi saat aplikasi dibuka berikutnya. Profil hanya
      // belum menampilkan nomor HP.
    }
  }

  void _sesiBerakhir() {
    ref.read(sesiBerakhirProvider.notifier).setel(true);
    state = const AsyncData(null);
  }
}
