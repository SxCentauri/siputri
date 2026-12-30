import 'package:material_ui/material_ui.dart';

import 'tema.dart';
import 'vektor.dart';

/// Ikon garis SIPUTRI. Path disalin dari berkas desain,
/// semuanya dalam kotak 24 x 24 dengan garis 1.8, ujung bulat.
abstract final class IkonSiputri {
  static Bentuk _g(String d) => Bentuk.jalur(d, garisIkut: true);
  static Bentuk _o(double cx, double cy, double r) =>
      Bentuk.lingkaran(cx, cy, r, garisIkut: true);

  // Navigasi bawah.
  static final beranda = [
    _g('M3 11l9-8 9 8v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z'),
  ];
  static final jadwal = [
    _o(12, 13, 8),
    _g('M12 9v4l2.5 1.5M5 3.5L2.5 6M19 3.5L21.5 6'),
  ];
  static final rekap = [_g('M5 20v-8M12 20V5M19 20v-5')];
  static final edukasi = [
    _g(
      'M12 6c-2-1.5-5-2-8-1.5v13c3-.5 6 0 8 1.5 2-1.5 5-2 8-1.5v-13'
      'c-3-.5-6 0-8 1.5zM12 6v13',
    ),
  ];
  static final profil = [
    _o(12, 8, 4),
    _g('M4 21c0-4 3.6-6.5 8-6.5s8 2.5 8 6.5'),
  ];

  // Ikon umum.
  static final tablet = [
    Bentuk.persegi(
      2.5,
      8.5,
      19,
      7,
      rx: 3.5,
      garisIkut: true,
      putar: const Putaran(-45, 12, 12),
    ),
    _g('M9.2 9.2l5.6 5.6'),
  ];
  static final makanan = [
    _g(
      'M4 11h16a8 8 0 0 1-16 0zM8 7c0-1.2 1-1.8 1-3M12 7c0-1.2 1-1.8 1-3'
      'M16 7c0-1.2 1-1.8 1-3',
    ),
  ];
  static final sinkron = [
    _g('M20 11a8 8 0 0 0-14-4M4 5v4h4M4 13a8 8 0 0 0 14 4M20 19v-4h-4'),
  ];
  static final sandi = [
    Bentuk.persegi(5, 11, 14, 10, rx: 2, garisIkut: true),
    _g('M8 11V8a4 4 0 0 1 8 0v3'),
  ];
  static final keluar = [
    _g('M9 4H5a1 1 0 0 0-1 1v14a1 1 0 0 0 1 1h4M16 8l4 4-4 4M20 12H9'),
  ];

  // Ikon status.
  static final centang = [_g('M5 12.5l4.5 4.5L19 7.5')];
  static final jam = [_o(12, 12, 9), _g('M12 7v5l3 2')];
  static final hariIni = [Bentuk.lingkaran(12, 12, 3, isiIkut: true)];
  static final strip = [_g('M5 12h14')];

  // Ikon dari berkas layar.
  static final panahKanan = [_g('M5 12h14M13 6l6 6-6 6')]; // Main
  static final kembali = [_g('M15 6l-6 6 6 6')]; // Catat
  static final chevronKanan = [_g('M9 6l6 6-6 6')]; // Profil
  static final chevronBawah = [_g('M6 9l6 6 6-6')]; // DataDiri
  static final mata = [
    _g('M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z'),
    _o(12, 12, 3),
  ]; // Masuk
  static final lingkaranCentang = [
    _o(12, 12, 9),
    _g('M8 12.5l3 3 5-6'),
  ]; // Catat
  static final tanya = [
    _o(12, 12, 9),
    _g('M9.5 9.5a2.5 2.5 0 1 1 3.5 2.3c-.7.4-1 .9-1 1.7M12 17h.01'),
  ]; // Profil
  static final info = [_o(12, 12, 9), _g('M12 11v5M12 8h.01')]; // Profil
  static final pensil = [_g('M4 20h4L19 9l-4-4L4 16z')]; // Profil
  static final kalender = [
    Bentuk.persegi(3, 5, 18, 16, rx: 3, garisIkut: true),
    _g('M3 10h18M8 3v4M16 3v4'),
  ]; // Profil
  static final lonceng = [
    _g('M6 16v-5a6 6 0 0 1 12 0v5l1.5 2h-15zM10 21h4'),
  ]; // Profil
  static final vitaminC = [
    _o(12, 12, 8),
    _g('M12 4v16M4 12h16M6.3 6.3l11.4 11.4M17.7 6.3L6.3 17.7'),
  ]; // Edukasi
  static final hp = [
    Bentuk.persegi(7, 2.5, 10, 19, rx: 2.5, garisIkut: true),
    _g('M11 18h2'),
  ]; // Masuk, Profil (Nomor HP)

  // Ikon berikut tidak ada di berkas desain. Dibuat dengan gaya yang sama
  // karena dibutuhkan: halaman Jadwal punya tombol tambah dan hapus; dan kata
  // sandi yang sedang ditampilkan diberi garis miring di atas ikon mata.
  static final tambah = [_g('M12 5v14M5 12h14')];

  /// Tetes haid (Beranda kalender haid), bentuk terisi.
  static final tetes = [
    Bentuk.jalur(
      'M12 2.5C12 2.5 4.5 11 4.5 15.5a7.5 7.5 0 0 0 15 0C19.5 11 12 2.5 12 2.5Z',
      isiIkut: true,
    ),
  ];
  static final hapus = [_g('M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13')];
  static final garisMiring = [_g('M4 4l16 16')];

  // Edukasi dan kuis: silang untuk jawaban kurang tepat dan tombol
  // tutup, bintang untuk hasil kuis, panah kiri untuk materi sebelumnya.
  static final silang = [_g('M6.5 6.5l11 11M17.5 6.5l-11 11')];
  static final panahKiri = [_g('M19 12H5M11 6l-6 6 6 6')];
  static final bintang = [
    Bentuk.jalur(
      'M12 3.2l2.6 5.4 5.9.8-4.3 4.1 1 5.9L12 16.6l-5.2 2.8 1-5.9L3.5 9.4'
      'l5.9-.8z',
      isiIkut: true,
      garisIkut: true,
    ),
  ];
}

/// Ikon garis berwarna [warna] (bawaan: warna ikon dari tema sekitarnya).
/// Tanpa [label], ikon dianggap hiasan dan dilewati pembaca layar; tulisan
/// di sebelahnya yang dibacakan.
class IkonGaris extends StatelessWidget {
  const IkonGaris(
    this.ikon, {
    super.key,
    this.ukuran = 22,
    this.warna,
    this.tebal,
    this.label,
  });

  final List<Bentuk> ikon;
  final double ukuran;
  final Color? warna;

  /// Tebal garis dalam kotak 24, mis. 2.4 untuk ikon status kecil.
  final double? tebal;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final w = warna ?? IconTheme.of(context).color ?? WarnaSiputri.tinta;
    // Center melonggarkan batas dari induk (mis. prefixIcon setinggi 52)
    // agar ikon tetap persegi dan tidak tertarik memanjang.
    final gambar = Center(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox.square(
        dimension: ukuran,
        child: CustomPaint(
          painter: LukisanVektor(
            bentuk: ikon,
            kotak: const Rect.fromLTWH(0, 0, 24, 24),
            warna: w,
            tebalIkut: tebal,
          ),
        ),
      ),
    );
    if (label == null) return ExcludeSemantics(child: gambar);
    return Semantics(label: label, child: gambar);
  }
}
