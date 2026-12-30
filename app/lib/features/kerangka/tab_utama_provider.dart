import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Urutan tab di navigasi bawah.
enum TabUtama { beranda, jadwal, rekap, edukasi, profil }

/// Tab yang sedang tampil. Dibuang saat kerangka ditutup (keluar akun),
/// sehingga setelah masuk lagi selalu mulai dari Beranda.
final tabUtamaProvider = NotifierProvider.autoDispose<PengaturTab, TabUtama>(
  PengaturTab.new,
);

class PengaturTab extends Notifier<TabUtama> {
  @override
  TabUtama build() => TabUtama.beranda;

  void pilih(TabUtama tab) => state = tab;
}
