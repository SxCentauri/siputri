import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';

/// Pesan penting di atas formulir: ikon dan tulisan, tidak hanya warna.
/// `liveRegion` membuat pembaca layar membacakannya saat muncul.
class KotakPesan extends StatelessWidget {
  const KotakPesan({
    super.key,
    required this.pesan,
    this.ikon = Icons.error_outline,
    this.tindakan,
  });

  final String pesan;
  final IconData ikon;

  /// Tombol tambahan di bawah pesan, mis. "Hapus data di HP ini".
  final Widget? tindakan;

  @override
  Widget build(BuildContext context) {
    final skema = Theme.of(context).colorScheme;
    // Pesan muncul dengan memudar dan geser kecil; pesan baru (kunci
    // berbeda) muncul ulang.
    return MasukBertahap(
      key: ValueKey(pesan),
      jarak: 8,
      durasi: Gerak.sedang,
      child: Semantics(
        liveRegion: true,
        child: Card(
          color: skema.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(ikon, color: skema.onErrorContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        pesan,
                        style: Theme.of(context).textTheme.bodyLarge
                            ?.copyWith(color: skema.onErrorContainer),
                      ),
                    ),
                  ],
                ),
                if (tindakan != null) ...[
                  const SizedBox(height: 12),
                  tindakan!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
