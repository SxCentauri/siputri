import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/teks.dart';
import '../../notifications/pengingat_provider.dart';
import '../bantuan/bantuan_page.dart';

/// Pesan di Beranda bila pengingat tidak bisa berbunyi tepat waktu.
/// Tidak tampil apa pun bila semua izin sudah diberikan.
class KartuIzin extends ConsumerWidget {
  const KartuIzin({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final izin = ref.watch(izinPengingatProvider).value;
    if (izin == null) return const SizedBox.shrink();

    if (!izin.notifikasi) {
      return _Kartu(
        ikon: Icons.notifications_off,
        teks: Teks.izinNotifikasiMati,
        onTap: () => _mintaIzinNotifikasi(context, ref),
      );
    }
    if (!izin.alarmTepat) {
      return _Kartu(
        ikon: Icons.timer_off,
        teks: Teks.alarmTepatMati,
        onTap: () => ref.read(layananNotifikasiProvider).mintaIzinAlarmTepat(),
      );
    }
    return const SizedBox.shrink();
  }

  /// Penjelasan dulu, baru dialog izin dari Android. Bila tetap ditolak,
  /// tawarkan jalan keluar ke setelan HP (Android tidak menampilkan dialog
  /// izinnya lagi setelah ditolak dua kali).
  Future<void> _mintaIzinNotifikasi(BuildContext context, WidgetRef ref) async {
    final lanjut = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(Teks.izinJudul),
        content: const Text(Teks.izinPenjelasan),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(Teks.izinNanti),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(Teks.izinLanjut),
          ),
        ],
      ),
    );
    if (lanjut != true) return;

    final diizinkan = await ref
        .read(izinPengingatProvider.notifier)
        .mintaIzinNotifikasi();
    if (diizinkan || !context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(Teks.izinBukaSetelan),
        action: SnackBarAction(
          label: Teks.bukaSetelan,
          onPressed: () =>
              ref.read(layananNotifikasiProvider).bukaSetelanNotifikasi(),
        ),
      ),
    );
  }
}

class _Kartu extends StatelessWidget {
  const _Kartu({required this.ikon, required this.teks, required this.onTap});

  final IconData ikon;
  final String teks;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      color: tema.colorScheme.errorContainer,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Icon(ikon, color: tema.colorScheme.onErrorContainer),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      teks,
                      style: tema.textTheme.bodyLarge?.copyWith(
                        color: tema.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              // Jalan keluar lain: petunjuk lengkap pengaturan HP.
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: tema.colorScheme.onErrorContainer,
                ),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const BantuanPage()),
                ),
                icon: const Icon(Icons.help_outline),
                label: const Text(Teks.lihatBantuan),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
