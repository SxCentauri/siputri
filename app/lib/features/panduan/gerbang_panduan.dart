import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/local/data_provider.dart';
import '../kerangka/kerangka_utama.dart';
import '../kerangka/tab_utama_provider.dart';
import 'panduan_page.dart';

/// Memutuskan apakah panduan perlu tampil untuk satu akun.
/// Tes lain menggantinya agar langsung ke Beranda.
final giliranPanduanProvider = Provider<Future<bool> Function(String)>(
  (ref) => ref.watch(profilPenggunaRepositoryProvider).ambilGiliranPanduan,
);

/// Layar setelah masuk: panduan penggunaan sekali per akun, lalu kerangka
/// dengan Beranda. Pasang dengan `key` id akun, agar akun lain diperiksa
/// dari awal.
class GerbangPanduan extends ConsumerStatefulWidget {
  const GerbangPanduan({super.key, required this.penggunaId});

  final String penggunaId;

  @override
  ConsumerState<GerbangPanduan> createState() => _GerbangPanduanState();
}

class _GerbangPanduanState extends ConsumerState<GerbangPanduan> {
  /// Null selama penanda masih dibaca.
  bool? _tampilkanPanduan;

  @override
  void initState() {
    super.initState();
    _periksa();
  }

  Future<void> _periksa() async {
    bool perlu;
    try {
      perlu = await ref.read(giliranPanduanProvider)(widget.penggunaId);
    } catch (_) {
      // Penanda tidak bisa dibaca atau disimpan: langsung ke Beranda.
      // Panduan tetap bisa dibuka dari Profil.
      perlu = false;
    }
    if (mounted) setState(() => _tampilkanPanduan = perlu);
  }

  void _selesai({required bool bukaJadwal}) {
    if (bukaJadwal) ref.read(tabUtamaProvider.notifier).pilih(TabUtama.jadwal);
    setState(() => _tampilkanPanduan = false);
  }

  @override
  Widget build(BuildContext context) {
    // Menjaga pilihan tab tetap hidup sampai kerangka dipasang.
    ref.watch(tabUtamaProvider.notifier);
    return switch (_tampilkanPanduan) {
      null => const Scaffold(body: Center(child: CircularProgressIndicator())),
      true => PanduanPage(saatSelesai: _selesai),
      false => const KerangkaUtama(),
    };
  }
}
