import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/setelan_hp.dart';
import '../../core/teks.dart';

/// Halaman Bantuan: petunjuk pengaturan HP agar pengingat berbunyi.
/// Sengaja tanpa saran kesehatan.
class BantuanPage extends ConsumerWidget {
  const BantuanPage({super.key});

  /// Urutan langkah "Kenapa pengingat saya tidak berbunyi?".
  static const _langkah = [
    _Langkah(
      Icons.notifications_active,
      Teks.langkahNotifikasiJudul,
      Teks.langkahNotifikasiIsi,
    ),
    _Langkah(Icons.alarm_on, Teks.langkahAlarmJudul, Teks.langkahAlarmIsi),
    _Langkah(
      Icons.battery_charging_full,
      Teks.langkahBateraiJudul,
      Teks.langkahBateraiIsi,
    ),
    _Langkah(Icons.pause_circle, Teks.langkahJedaJudul, Teks.langkahJedaIsi),
    _Langkah(Icons.restart_alt, Teks.langkahMulaiJudul, Teks.langkahMulaiIsi),
    _Langkah(Icons.block, Teks.langkahPaksaJudul, Teks.langkahPaksaIsi),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final temaTeks = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(Teks.judulBantuan)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(Teks.bantuanPembuka, style: temaTeks.bodyLarge),
          const SizedBox(height: 24),
          Text(Teks.bantuanJudulTidakBerbunyi, style: temaTeks.titleLarge),
          const SizedBox(height: 8),
          for (final (i, langkah) in _langkah.indexed)
            _BarisLangkah(nomor: i + 1, langkah: langkah),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _bukaSetelan(context, ref),
            icon: const Icon(Icons.settings),
            label: const Text(Teks.bukaSetelanAplikasi),
          ),
          const SizedBox(height: 8),
          Text(Teks.bukaSetelanAplikasiKeterangan, style: temaTeks.bodyLarge),
          const SizedBox(height: 24),
          const _Bagian(
            ikon: Icons.search,
            judul: Teks.bantuanJudulMerek,
            isi: Teks.bantuanIsiMerek,
          ),
          const _Bagian(
            ikon: Icons.wifi_off,
            judul: Teks.bantuanJudulInternet,
            isi: Teks.bantuanIsiInternet,
          ),
          const _Bagian(
            ikon: Icons.event_repeat,
            judul: Teks.bantuanJudulBukaAplikasi,
            isi: Teks.bantuanIsiBukaAplikasi,
          ),
        ],
      ),
    );
  }

  Future<void> _bukaSetelan(BuildContext context, WidgetRef ref) async {
    final pesan = ScaffoldMessenger.of(context);
    final terbuka = await ref.read(setelanHpProvider).bukaInfoAplikasi();
    if (!terbuka) {
      pesan.showSnackBar(
        const SnackBar(content: Text(Teks.setelanTidakTerbuka)),
      );
    }
  }
}

class _Langkah {
  const _Langkah(this.ikon, this.judul, this.isi);

  final IconData ikon;
  final String judul;
  final String isi;
}

/// Satu langkah bernomor: nomor dan ikon, judul, lalu penjelasan.
class _BarisLangkah extends StatelessWidget {
  const _BarisLangkah({required this.nomor, required this.langkah});

  final int nomor;
  final _Langkah langkah;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(langkah.ikon, color: tema.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$nomor. ${langkah.judul}',
                  style: tema.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(langkah.isi, style: tema.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu penjelasan singkat dengan ikon dan judul.
class _Bagian extends StatelessWidget {
  const _Bagian({required this.ikon, required this.judul, required this.isi});

  final IconData ikon;
  final String judul;
  final String isi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(ikon, color: tema.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul, style: tema.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(isi, style: tema.textTheme.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
