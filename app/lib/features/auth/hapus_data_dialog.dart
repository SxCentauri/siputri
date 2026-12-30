import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/teks.dart';
import '../../data/local/data_provider.dart';
import 'sesi_provider.dart';

/// Menanyakan dulu, lalu menghapus semua data di HP ini.
/// Mengembalikan true bila data dihapus.
Future<bool> tanyaLaluHapusDataLokal(
  BuildContext context,
  WidgetRef ref,
) async {
  final belumTerkirim = await ref
      .read(pemilikDataRepositoryProvider)
      .jumlahBelumTerkirim();
  if (!context.mounted) return false;
  final setuju = await showDialog<bool>(
    context: context,
    builder: (konteks) => AlertDialog(
      title: const Text(Teks.hapusDataJudul),
      content: Text(
        belumTerkirim > 0
            ? '${Teks.hapusDataIsi} ${Teks.hapusDataBelumTerkirim(belumTerkirim)}'
            : Teks.hapusDataIsi,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(konteks).pop(false),
          child: const Text(Teks.batal),
        ),
        FilledButton(
          onPressed: () => Navigator.of(konteks).pop(true),
          child: const Text(Teks.hapusDataYa),
        ),
      ],
    ),
  );
  if (setuju != true) return false;
  await ref.read(sesiProvider.notifier).hapusDataLokal();
  return true;
}
