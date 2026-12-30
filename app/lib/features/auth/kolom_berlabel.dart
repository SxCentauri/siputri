import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/ilustrasi.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../core/vektor.dart';

/// Kolom isian dengan label di atasnya: label 13 tebal,
/// kolom setinggi 52 dengan ikon di kiri. Label ikut dibacakan pembaca
/// layar sebagai nama kolom.
class KolomBerlabel extends StatelessWidget {
  const KolomBerlabel({
    super.key,
    required this.label,
    required this.ikon,
    required this.kolom,
  });

  final String label;
  final List<Bentuk> ikon;

  /// Membuat kolomnya dengan dekorasi yang sudah berisi ikon. Pemanggil
  /// boleh menambah isian lain lewat `copyWith`.
  final Widget Function(InputDecoration dekorasi) kolom;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: HurufSiputri.isi,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: WarnaSiputri.tinta,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: label,
          child: kolom(
            InputDecoration(
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: 14, right: 10),
                child: IkonGaris(ikon, warna: WarnaSiputri.ikonKolom),
              ),
              prefixIconConstraints: const BoxConstraints(minHeight: 52),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pindah antara layar Masuk dan Daftar lewat pilihan segmen. Isi layar
/// memudar, sedangkan pil segmen terbang dari Masuk ke Daftar (Hero
/// [tagPilAuth]) sehingga tampak bergeser. Tanpa gerak bila gerak
/// dimatikan. Bila layar ini adalah layar pertama (ditampilkan oleh
/// GerbangSesi), tujuan ditumpuk di atasnya agar gerbang tidak ikut
/// terganti; selain itu layar ini diganti.
void gantiLayarAuth(BuildContext context, Widget tujuan) {
  final durasi = durasiGerak(context, Gerak.sedang);
  final rute = PageRouteBuilder<void>(
    pageBuilder: (_, _, _) => tujuan,
    transitionDuration: durasi,
    reverseTransitionDuration: durasi,
    transitionsBuilder: (_, animasi, _, anak) => FadeTransition(
      opacity: CurvedAnimation(parent: animasi, curve: Gerak.kurvaPindah),
      child: anak,
    ),
  );
  final navigator = Navigator.of(context);
  if (ModalRoute.of(context)?.isFirst ?? true) {
    navigator.push(rute);
  } else {
    navigator.pushReplacement(rute);
  }
}

/// Tag Hero pil segmen Masuk/Daftar.
const tagPilAuth = 'pil-segmen-auth';

/// Lingkaran hiasan, logo, judul, dan keterangan di atas layar Masuk dan
/// Daftar.
class KepalaAuth extends StatelessWidget {
  const KepalaAuth({super.key, required this.judul, required this.keterangan});

  final String judul;
  final String keterangan;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(
            judul,
            style: gayaJudulHalaman.copyWith(fontSize: 32, height: 1.1),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          keterangan,
          style: const TextStyle(
            fontFamily: HurufSiputri.isi,
            fontSize: 15,
            height: 1.45,
            color: WarnaSiputri.tinta2,
          ),
        ),
      ],
    );
  }
}

/// Latar layar Masuk dan Daftar: lingkaran merah muda di pojok kanan atas.
class LatarAuth extends StatelessWidget {
  const LatarAuth({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned(right: -70, top: -70, child: LingkaranHiasan()),
          SafeArea(child: child),
        ],
      ),
    );
  }
}

/// Maskot dengan gelembung kata di bawah layar Masuk dan Daftar.
class GelembungMaskot extends StatelessWidget {
  const GelembungMaskot({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Mengapung(child: Maskot(lebar: 58)),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: WarnaSiputri.putih,
              border: Border.all(color: WarnaSiputri.garis, width: 1.5),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: const Text(
              Teks.gelembungMaskot,
              style: TextStyle(
                fontFamily: HurufSiputri.isi,
                fontSize: 13,
                height: 1.4,
                color: WarnaSiputri.tinta,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
