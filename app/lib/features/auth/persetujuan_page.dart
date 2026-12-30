import 'package:material_ui/material_ui.dart';

import '../../core/teks.dart';

/// Isi lembar persetujuan responden (docs/07). Masih draf.
class PersetujuanPage extends StatelessWidget {
  const PersetujuanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final temaTeks = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text(Teks.judulPersetujuan)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.edit_note),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      Teks.persetujuanDraf,
                      style: temaTeks.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final (judul, isi) in Teks.persetujuanBagian) ...[
            Text(judul, style: temaTeks.titleMedium),
            const SizedBox(height: 4),
            Text(isi, style: temaTeks.bodyLarge),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}
