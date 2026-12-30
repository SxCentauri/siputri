import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/teks.dart';
import '../../data/sync/sinkron_provider.dart';

/// Peringatan bila jam HP berbeda lebih dari 5 menit dari jam server. Jam yang
/// salah bisa membuat log ditolak `tanggal_di_luar_jadwal`.
class KartuJamHp extends ConsumerWidget {
  const KartuJamHp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selisih = ref.watch(
      pengendaliSinkronProvider.select((k) => k.selisihJamBermasalah),
    );
    if (selisih == null) return const SizedBox.shrink();

    final tema = Theme.of(context);
    final menit = selisih.abs().inMinutes;
    // Selisih positif: jam server lebih maju, jadi jam HP lebih lambat.
    final lebihCepat = selisih.isNegative;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        liveRegion: true,
        child: Card(
          color: tema.colorScheme.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.schedule, color: tema.colorScheme.onErrorContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Teks.jamHpJudul,
                        style: tema.textTheme.titleMedium?.copyWith(
                          color: tema.colorScheme.onErrorContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        Teks.jamHpIsi(
                          Teks.lamaSelisih(menit ~/ 60, menit % 60),
                          lebihCepat,
                        ),
                        style: tema.textTheme.bodyLarge?.copyWith(
                          color: tema.colorScheme.onErrorContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
