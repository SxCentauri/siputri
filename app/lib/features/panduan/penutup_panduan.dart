import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/ilustrasi.dart';
import '../../core/komponen.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../notifications/pengingat_provider.dart';
import '../bantuan/bantuan_page.dart';

/// Penutup panduan pertama kali, dua langkah:
/// 1. Bila notifikasi belum diizinkan: penjelasan singkat, lalu dialog izin
///    Android hanya bila "Izinkan notifikasi" ditekan.
/// 2. Tawaran mengatur jadwal. Bila izin ditolak atau ditunda, ada petunjuk
///    singkat dan tombol ke Bantuan. Tidak ada yang wajib.
class PenutupPanduan extends ConsumerStatefulWidget {
  const PenutupPanduan({super.key, required this.saatSelesai});

  final void Function({required bool bukaJadwal}) saatSelesai;

  @override
  ConsumerState<PenutupPanduan> createState() => _PenutupPanduanState();
}

class _PenutupPanduanState extends ConsumerState<PenutupPanduan> {
  /// Sudah menjawab langkah izin (diizinkan, ditolak, atau nanti saja),
  /// jadi tidak ditanya lagi.
  var _izinDijawab = false;
  var _meminta = false;

  Future<void> _mintaIzin() async {
    if (_meminta) return;
    setState(() => _meminta = true);
    try {
      await ref.read(izinPengingatProvider.notifier).mintaIzinNotifikasi();
    } catch (_) {
      // Dianggap belum diizinkan; petunjuknya tampil di langkah berikutnya.
    }
    if (!mounted) return;
    setState(() {
      _meminta = false;
      _izinDijawab = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Keadaan izin yang belum atau gagal dibaca tidak ditanyakan di sini;
    // Beranda tetap menampilkan kartu izin bila ternyata belum ada.
    final diizinkan = ref.watch(izinPengingatProvider).value?.notifikasi;
    final tanyaIzin = diizinkan == false && !_izinDijawab;

    return LayoutBuilder(
      builder: (context, batas) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: batas.maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 12),
            child: MasukBertahap(
              key: ValueKey(tanyaIzin),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: tanyaIzin
                    ? _langkahIzin()
                    : _langkahJadwal(tanpaNotifikasi: diizinkan == false),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _langkahIzin() => [
    Center(
      child: IkonGaris(
        IkonSiputri.lonceng,
        ukuran: 88,
        warna: WarnaSiputri.berry,
      ),
    ),
    const SizedBox(height: 24),
    const _JudulDanIsi(judul: Teks.panduanIzinJudul, isi: Teks.panduanIzinIsi),
    const SizedBox(height: 28),
    EfekTekan(
      child: FilledButton(
        onPressed: _meminta ? null : _mintaIzin,
        child: const Text(Teks.panduanIzinkan, textAlign: TextAlign.center),
      ),
    ),
    const SizedBox(height: 4),
    TextButton(
      onPressed: _meminta ? null : () => setState(() => _izinDijawab = true),
      child: const Text(Teks.izinNanti),
    ),
  ];

  List<Widget> _langkahJadwal({required bool tanpaNotifikasi}) => [
    const Center(child: Maskot(lebar: 96)),
    const SizedBox(height: 24),
    const _JudulDanIsi(judul: Teks.panduanSiapJudul, isi: Teks.panduanSiapIsi),
    if (tanpaNotifikasi) ...[
      const SizedBox(height: 20),
      KotakInfo(ikon: IkonSiputri.lonceng, teks: Teks.panduanIzinDitolak),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const BantuanPage())),
        child: const Text(Teks.bantuanPengingat, textAlign: TextAlign.center),
      ),
    ],
    SizedBox(height: tanpaNotifikasi ? 12 : 28),
    EfekTekan(
      child: FilledButton(
        onPressed: () => widget.saatSelesai(bukaJadwal: true),
        child: const Text(Teks.panduanAturJadwal, textAlign: TextAlign.center),
      ),
    ),
    const SizedBox(height: 4),
    TextButton(
      onPressed: () => widget.saatSelesai(bukaJadwal: false),
      child: const Text(Teks.panduanKeBeranda),
    ),
  ];
}

/// Judul dan isi langkah, dibaca pembaca layar sekaligus saat muncul.
class _JudulDanIsi extends StatelessWidget {
  const _JudulDanIsi({required this.judul, required this.isi});

  final String judul;
  final String isi;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    liveRegion: true,
    excludeSemantics: true,
    label: '$judul. $isi',
    child: Column(
      children: [
        Text(judul, textAlign: TextAlign.center, style: gayaJudulHalaman),
        const SizedBox(height: 12),
        Text(
          isi,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    ),
  );
}
