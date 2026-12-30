import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../haid/haid_provider.dart';
import 'isi_panduan.dart';
import 'penutup_panduan.dart';

/// Panduan penggunaan: lima layar yang bisa digeser.
///
/// Dua cara pakai:
/// - Pertama kali ([PanduanPage.new]): tampil menggantikan Beranda, sekali
///   per akun. Setelah "Mulai", layar penutup meminta izin notifikasi bila
///   belum ada dan menawarkan mengatur jadwal.
/// - Ulang ([PanduanPage.ulang]): dibuka dari Profil sebagai halaman biasa.
///   Tidak meminta izin; selesai berarti kembali ke Profil.
class PanduanPage extends ConsumerStatefulWidget {
  const PanduanPage({
    super.key,
    required void Function({required bool bukaJadwal}) this.saatSelesai,
  });

  const PanduanPage.ulang({super.key}) : saatSelesai = null;

  /// Dipanggil saat panduan pertama kali ditutup. Null di mode ulang.
  final void Function({required bool bukaJadwal})? saatSelesai;

  @override
  ConsumerState<PanduanPage> createState() => _PanduanPageState();
}

class _PanduanPageState extends ConsumerState<PanduanPage> {
  final _pengendali = PageController();
  var _indeks = 0;
  var _diPenutup = false;

  bool get _ulang => widget.saatSelesai == null;

  @override
  void dispose() {
    _pengendali.dispose();
    super.dispose();
  }

  /// Pindah layar; tanpa gerak bila "Hapus animasi" aktif di HP.
  void _keLayar(int indeks) {
    if (gerakDimatikan(context)) {
      _pengendali.jumpToPage(indeks);
    } else {
      _pengendali.animateToPage(
        indeks,
        duration: Gerak.sedang,
        curve: Gerak.kurvaPindah,
      );
    }
  }

  /// Menutup panduan: ke Profil di mode ulang, selain itu ke Beranda.
  void _tutup() {
    if (_ulang) {
      Navigator.of(context).pop();
    } else {
      widget.saatSelesai!(bukaJadwal: false);
    }
  }

  void _mulai() {
    if (_ulang) {
      _tutup();
    } else {
      setState(() => _diPenutup = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final layar = susunLayarPanduan(
      pernahHaid: ref.watch(profilPenggunaProvider).value?.pernahHaid,
    );
    return PopScope(
      // Pertama kali, panduan adalah layar paling bawah: tombol kembali
      // Android akan menutup aplikasi. Karena itu diarahkan ke Beranda.
      canPop: _ulang,
      onPopInvokedWithResult: (sudahTertutup, _) {
        if (!sudahTertutup) _tutup();
      },
      child: Scaffold(
        body: SafeArea(
          child: _diPenutup
              ? PenutupPanduan(saatSelesai: widget.saatSelesai!)
              : Column(
                  children: [
                    Expanded(child: _isi(layar)),
                    _bilahBawah(layar.length),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _isi(List<LayarPanduan> layar) {
    final tanpaGerak = gerakDimatikan(context);
    final halaman = PageView.builder(
      controller: _pengendali,
      // Sesudah jari diangkat, PageView selalu meluncur ke halaman terdekat.
      // Saat gerak dimatikan, geseran ditangani di bawah dan langsung pindah.
      physics: tanpaGerak ? const NeverScrollableScrollPhysics() : null,
      onPageChanged: (i) => setState(() => _indeks = i),
      itemCount: layar.length,
      itemBuilder: (_, i) =>
          _IsiLayar(layar: layar[i], nomor: i + 1, jumlah: layar.length),
    );
    if (!tanpaGerak) return halaman;
    return GestureDetector(
      excludeFromSemantics: true,
      onHorizontalDragEnd: (rincian) {
        final laju = rincian.primaryVelocity ?? 0;
        if (laju < 0 && _indeks < layar.length - 1) _keLayar(_indeks + 1);
        if (laju > 0 && _indeks > 0) _keLayar(_indeks - 1);
      },
      child: halaman,
    );
  }

  Widget _bilahBawah(int jumlah) {
    final terakhir = _indeks == jumlah - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Titik(jumlah: jumlah, aktif: _indeks),
          const SizedBox(height: 16),
          EfekTekan(
            child: FilledButton(
              onPressed: terakhir ? _mulai : () => _keLayar(_indeks + 1),
              child: Text(terakhir ? Teks.panduanMulai : Teks.panduanLanjut),
            ),
          ),
          const SizedBox(height: 4),
          // Di layar terakhir tidak ada yang bisa dilewati. Tempatnya tetap
          // disisakan agar tombol utama tidak bergeser.
          Visibility(
            visible: !terakhir,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: TextButton(
              onPressed: _tutup,
              child: const Text(Teks.panduanLewati),
            ),
          ),
        ],
      ),
    );
  }
}

/// Isi satu layar. Pembaca layar membacanya sebagai satu kesatuan ("Layar 2
/// dari 5", judul, lalu isi), dan langsung dibacakan saat layar berganti.
class _IsiLayar extends StatelessWidget {
  const _IsiLayar({
    required this.layar,
    required this.nomor,
    required this.jumlah,
  });

  final LayarPanduan layar;
  final int nomor;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      // Di tengah bila muat; bisa digulir bila huruf HP sangat besar.
      builder: (context, batas) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: batas.maxHeight),
          child: Semantics(
            container: true,
            liveRegion: true,
            excludeSemantics: true,
            label: Teks.labelLayarPanduan(
              nomor,
              jumlah,
              layar.judul,
              layar.isi,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  layar.gambar,
                  const SizedBox(height: 28),
                  Text(
                    layar.judul,
                    textAlign: TextAlign.center,
                    style: gayaJudulHalaman,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    layar.isi,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Titik penunjuk layar; yang aktif lebih panjang dan berwarna berry.
/// Hiasan bagi pembaca layar, karena nomor layar sudah ikut dibacakan.
class _Titik extends StatelessWidget {
  const _Titik({required this.jumlah, required this.aktif});

  final int jumlah;
  final int aktif;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < jumlah; i++)
          AnimatedContainer(
            key: ValueKey('titik-panduan-$i'),
            duration: durasiGerak(context, Gerak.sedang),
            curve: Gerak.kurvaPindah,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == aktif ? 24 : 8,
            height: 8,
            decoration: ShapeDecoration(
              // garisIsian: kontras 3:1 terhadap latar.
              color: i == aktif ? WarnaSiputri.berry : WarnaSiputri.garisIsian,
              shape: const StadiumBorder(),
            ),
          ),
      ],
    );
  }
}
