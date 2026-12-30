import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/komponen.dart';
import '../../core/status_kejadian.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../core/zona_waktu.dart';
import '../../data/local/data_provider.dart';
import '../../notifications/payload_pengingat.dart';
import '../../notifications/pengingat_provider.dart';
import '../catat/catat_selesai_page.dart';
import '../haid/haid_provider.dart';
import 'beranda_provider.dart';

/// Kartu "Jadwal hari ini": status setiap jadwal hari ini dan tombol
/// Sudah minum untuk yang belum dicatat. Memakai logika yang sama
/// dengan tombol di notifikasi. Kejadian semalam yang masih dalam batas
/// toleransi ikut tampil dengan tanda "kemarin".
class KartuHariIni extends ConsumerWidget {
  const KartuHariIni({super.key, this.gantinya});

  /// Ditampilkan bila hari ini tidak ada kejadian, mis. tanggal
  /// minum berikutnya.
  final Widget? gantinya;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(kejadianHariIniProvider).value;
    if (daftar == null) return const SizedBox.shrink();
    if (daftar.isEmpty) return gantinya ?? const SizedBox.shrink();
    final hariIni = hariIniDiZona(
      ref.watch(waktuSekarangProvider)(),
      ref.watch(zonaPerangkatProvider),
    );

    final hariKeHaid = ref.watch(keadaanHaidProvider)?.hariKe;

    final tema = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              hariKeHaid == null
                  ? Teks.jadwalHariIni
                  : Teks.jadwalHariIniHaid(hariKeHaid),
              style: tema.textTheme.titleLarge,
            ),
            // Selama haid, tablet diminum setiap hari.
            if (hariKeHaid != null) ...[
              const SizedBox(height: 6),
              Text(
                Teks.minumSetiapHariSaatHaid,
                style: tema.textTheme.bodyLarge,
              ),
            ],
            for (final kejadian in daftar)
              _BarisKejadian(
                kejadian: kejadian,
                kemarin: kejadian.tanggal != hariIni,
              ),
          ],
        ),
      ),
    );
  }
}

class _BarisKejadian extends ConsumerWidget {
  const _BarisKejadian({required this.kejadian, required this.kemarin});

  final Kejadian kejadian;

  /// Kejadian semalam yang masih dalam batas toleransi.
  final bool kemarin;

  String get _jamTampil =>
      kemarin ? Teks.jamKemarin(kejadian.jam) : kejadian.jam;

  bool get _belumDicatat =>
      kejadian.status == StatusKejadian.belum ||
      kejadian.status == StatusKejadian.terlewat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, batas) => Row(
              children: [
                // Jam mengisi sisa lebar sehingga lencana selalu rata kanan.
                // Satu baris: "kemarin" lebih kecil, dan di layar sempit
                // dengan huruf besar teks mengecil, tidak terpotong.
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _teksJam(tema.textTheme.headlineSmall),
                  ),
                ),
                const SizedBox(width: 12),
                // Status selalu dengan ikon dan tulisan, bukan warna saja.
                // Berganti dengan crossfade dan pantulan kecil.
                // Lebarnya dibatasi agar jam tetap punya ruang pada ukuran
                // huruf terbesar.
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: batas.maxWidth * .58),
                  child: GantiHalus(
                    skala: true,
                    geser: 0,
                    child: PilStatus(
                      key: ValueKey(kejadian.status),
                      status: kejadian.status,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_belumDicatat) ...[
            const SizedBox(height: 8),
            Semantics(
              label: Teks.labelSudahMinum(_jamTampil),
              excludeSemantics: true,
              button: true,
              child: EfekTekan(
                child: FilledButton.icon(
                  onPressed: () => _sudahMinum(context, ref),
                  icon: IkonGaris(IkonSiputri.centang, tebal: 2.4),
                  label: const Text(Teks.sudahMinum),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _teksJam(TextStyle? gaya) {
    if (!kemarin) return Text(kejadian.jam, style: gaya);
    return Text.rich(
      TextSpan(
        text: kejadian.jam,
        style: gaya,
        children: const [
          TextSpan(
            text: ' ${Teks.kemarin}',
            style: TextStyle(
              fontFamily: HurufSiputri.isi,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: WarnaSiputri.tinta2,
            ),
          ),
        ],
      ),
      maxLines: 1,
      softWrap: false,
    );
  }

  Future<void> _sudahMinum(BuildContext context, WidgetRef ref) async {
    final pesan = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    String teks;
    try {
      final tercatat = await ref
          .read(aksiPengingatProvider)
          .sudahMinum(
            PayloadPengingat(
              jadwalId: kejadian.jadwalId,
              tanggal: kejadian.tanggal,
            ),
          );
      if (tercatat) {
        // Getar ringan sebagai tanda tercatat (HapticFeedback bawaan).
        unawaited(HapticFeedback.lightImpact());
        // Catatan sudah tersimpan; layar ini hanya ucapan terima kasih.
        navigator.push(
          MaterialPageRoute<void>(builder: (_) => const CatatSelesaiPage()),
        );
        return;
      }
      teks = Teks.sudahTercatat;
    } catch (_) {
      teks = Teks.gagalMencatat;
    }
    pesan.showSnackBar(SnackBar(content: Text(teks)));
  }
}
