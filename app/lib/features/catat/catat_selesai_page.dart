import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/ilustrasi.dart';
import '../../core/komponen.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../core/zona_waktu.dart';
import '../../data/local/data_provider.dart';
import '../beranda/beranda_provider.dart';

/// Layar setelah "Sudah minum" berhasil dicatat (keadaan
/// selesai). Hanya tampilan: catatan sudah tersimpan sebelum layar ini
/// dibuka, lewat logika yang sama dengan tombol di notifikasi.
class CatatSelesaiPage extends ConsumerWidget {
  const CatatSelesaiPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hariIni = hariIniDiZona(
      ref.watch(waktuSekarangProvider)(),
      ref.watch(zonaPerangkatProvider),
    );
    // Mingguan, atau besok bila sedang haid.
    final berikutnya = ref.watch(kejadianBerikutnyaProvider).value;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned(left: -80, bottom: -90, child: LingkaranHiasan()),
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(28, 56, 28, 24),
              children: [
                // Maskot muncul dengan pantulan kecil, lalu mengapung halus.
                const Center(
                  child: MunculPop(
                    child: Mengapung(
                      child: MaskotGembira(label: Teks.labelMaskotGembira),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    Teks.catatSelesaiJudul,
                    textAlign: TextAlign.center,
                    style: gayaJudulHalaman.copyWith(height: 1.1),
                  ),
                ),
                if (berikutnya != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    Teks.catatBerikutnya(
                      berikutnya.jam,
                      kapanKejadian(berikutnya.tanggal, hariIni, kecil: true),
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: HurufSiputri.isi,
                      fontSize: 15,
                      height: 1.45,
                      color: WarnaSiputri.tinta2,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                MasukBertahap(
                  tunda: Gerak.jedaBerurutan * 2,
                  child: KotakInfo.putih(
                    ikon: IkonSiputri.lingkaranCentang,
                    teks: Teks.catatInfo,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(Teks.kembaliKeBeranda),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
