import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/komponen.dart';
import '../../core/teks.dart';
import '../beranda/beranda_page.dart';
import '../edukasi/edukasi_page.dart';
import '../jadwal/jadwal_page.dart';
import '../profil/profil_page.dart';
import '../riwayat/riwayat_page.dart';
import 'tab_utama_provider.dart';

/// Kerangka setelah masuk: lima tab dengan navigasi bawah (Beranda,
/// Jadwal, Rekap, Edukasi, Profil). Hanya tab yang aktif yang dibangun.
class KerangkaUtama extends ConsumerWidget {
  const KerangkaUtama({super.key});

  static final _tujuan = [
    TujuanNavigasi(ikon: IkonSiputri.beranda, label: Teks.navBeranda),
    TujuanNavigasi(ikon: IkonSiputri.jadwal, label: Teks.navJadwal),
    TujuanNavigasi(ikon: IkonSiputri.rekap, label: Teks.navRekap),
    TujuanNavigasi(ikon: IkonSiputri.edukasi, label: Teks.navEdukasi),
    TujuanNavigasi(ikon: IkonSiputri.profil, label: Teks.navProfil),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(tabUtamaProvider);
    return Scaffold(
      // Pindah tab: transisi fade-through singkat, tab lama memudar keluar
      // lalu tab baru memudar masuk sambil sedikit membesar.
      body: AnimatedSwitcher(
        duration: durasiGerak(context, Gerak.sedang),
        switchInCurve: Interval(.35, 1, curve: Gerak.kurvaMasuk),
        // Animasi tab lama berjalan mundur (1 ke 0), jadi ia sudah hilang
        // pada 35 persen pertama waktu, sebelum tab baru mulai muncul.
        switchOutCurve: const Interval(.65, 1, curve: Curves.easeOut),
        transitionBuilder: (anak, animasi) => FadeTransition(
          opacity: animasi,
          child: ScaleTransition(
            scale: Tween<double>(begin: .98, end: 1).animate(animasi),
            child: anak,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(tab),
          child: switch (tab) {
            TabUtama.beranda => const BerandaPage(),
            TabUtama.jadwal => const JadwalPage(),
            TabUtama.rekap => const RiwayatPage(),
            TabUtama.edukasi => const EdukasiPage(),
            TabUtama.profil => const ProfilPage(),
          },
        ),
      ),
      bottomNavigationBar: NavigasiBawah(
        tujuan: _tujuan,
        terpilih: tab.index,
        saatDipilih: (i) =>
            ref.read(tabUtamaProvider.notifier).pilih(TabUtama.values[i]),
      ),
    );
  }
}
