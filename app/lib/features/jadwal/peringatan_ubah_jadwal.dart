import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/teks.dart';
import '../../core/zona_waktu.dart';
import '../../data/local/data_provider.dart';
import '../../data/local/data_status.dart';
import '../../data/local/database.dart';
import '../haid/haid_provider.dart';

// Mengubah jam atau hari menutup jadwal lama kemarin dan membuat jadwal baru
// mulai hari ini. Catatan minum hari ini tetap ada pada jadwal
// lama, tetapi tidak dihitung lagi. Pengguna diberi tahu lebih dulu.

/// True bila perubahan pada [terdampak] boleh disimpan: tidak ada catatan
/// hari ini yang terpengaruh, atau pengguna memilih "Tetap simpan".
///
/// [terdampak] hanya berisi jadwal yang benar-benar akan ditutup, yaitu yang
/// jam atau harinya berubah atau yang dihentikan.
Future<bool> bolehUbahJadwal(
  BuildContext context,
  WidgetRef ref,
  Iterable<JadwalData> terdampak,
) async {
  for (final jadwal in terdampak) {
    if (!await _hariIniSudahDiminum(ref, jadwal)) continue;
    if (!context.mounted) return false;
    return _tanyaTetapSimpan(context);
  }
  return true;
}

/// Hari ini [jadwal] punya kejadian yang dihitung dan sudah dicatat diminum.
Future<bool> _hariIniSudahDiminum(WidgetRef ref, JadwalData jadwal) async {
  final hariIni = hariIniDiZona(
    ref.read(waktuSekarangProvider)(),
    jadwal.zonaWaktu,
  );
  // Tanpa kejadian hari ini (mis. catatan haid sudah dihapus), catatannya
  // memang sudah tidak dihitung, jadi tidak ada yang hilang.
  final hariHaid = ref.read(hariHaidProvider).value;
  if (hariHaid != null &&
      jadwalKeStatus(jadwal).jenisKejadianPada(hariIni, hariHaid) == null) {
    return false;
  }
  final log = await ref
      .read(logMinumRepositoryProvider)
      .ambilLog(jadwalId: jadwal.id, tanggalTerjadwal: hariIni);
  return log?.status == 'diminum';
}

/// Menutup dialog tanpa memilih dianggap "Batal".
Future<bool> _tanyaTetapSimpan(BuildContext context) async {
  final setuju = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      content: const Text(Teks.peringatanUbahJadwal),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text(Teks.batal),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text(Teks.tetapSimpan),
        ),
      ],
    ),
  );
  return setuju ?? false;
}
