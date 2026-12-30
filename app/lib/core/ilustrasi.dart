import 'package:material_ui/material_ui.dart';

import 'gerak.dart';
import 'teks.dart';
import 'tema.dart';
import 'vektor.dart';

// Ilustrasi SIPUTRI. Semua bentuk, ukuran, dan warna disalin dari berkas
// desain dan digambar sebagai vektor, tanpa gambar
// bitmap. Koordinat memakai viewBox asli setiap gambar.
// Satu pengecualian: ikon SIPUTRI adalah
// gambar PNG yang dipakai apa adanya di layar Masuk dan Daftar.

/// Ikon SIPUTRI (192 x 192 px), terdaftar di pubspec.
const asetIkonSiputri = 'assets/ikon/ikon-192.png';

/// Logo: tetes berry dengan tablet putih (
/// viewBox 32 x 40). Lebar bawaan 30, tinggi mengikuti perbandingan.
class LogoSiputri extends StatelessWidget {
  const LogoSiputri({super.key, this.lebar = 30});

  final double lebar;

  static final _bentuk = [
    Bentuk.jalur(
      'M16 2C16 2 4 16 4 25a12 12 0 0 0 24 0C28 16 16 2 16 2Z',
      isi: WarnaSiputri.berry,
    ),
    Bentuk.persegi(
      10.5,
      20,
      11,
      5.5,
      rx: 2.75,
      isi: WarnaSiputri.putih,
      putar: const Putaran(-35, 16, 22.75),
    ),
  ];

  @override
  Widget build(BuildContext context) => GambarVektor(
    bentuk: _bentuk,
    kotak: const Rect.fromLTWH(0, 0, 32, 40),
    lebar: lebar,
    tinggi: lebar * 40 / 32,
  );
}

/// Logo dengan tulisan SIPUTRI di sebelahnya (Bricolage 800, berry).
///
/// [ikonPemilik] mengganti tetes vektor dengan ikon SIPUTRI
/// selebar 40 (layar Masuk dan Daftar); [lebarLogo] lalu
/// tidak dipakai. Layar Mulai tetap memakai tetes vektor.
class LogoDenganNama extends StatelessWidget {
  const LogoDenganNama({
    super.key,
    required this.lebarLogo,
    required this.ukuranHuruf,
    this.ikonPemilik = false,
    this.mengapung = false,
  });

  final double lebarLogo;
  final double ukuranHuruf;
  final bool ikonPemilik;

  /// Tetes logo mengapung halus (layar Mulai).
  final bool mengapung;

  static const _lebarIkon = 40.0;

  @override
  Widget build(BuildContext context) {
    // Logo dan tulisan dibacakan sekali sebagai satu kesatuan.
    return Semantics(
      label: ikonPemilik ? Teks.logoSiputri : Teks.namaAplikasi,
      image: ikonPemilik,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikonPemilik)
            Image.asset(
              asetIkonSiputri,
              width: _lebarIkon,
              height: _lebarIkon,
              excludeFromSemantics: true,
            )
          else if (mengapung)
            Mengapung(child: LogoSiputri(lebar: lebarLogo))
          else
            LogoSiputri(lebar: lebarLogo),
          const SizedBox(width: 10),
          // Mengecil bila huruf sistem diperbesar dan layar sempit.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                Teks.namaAplikasi,
                style: TextStyle(
                  fontFamily: HurufSiputri.judul,
                  // Desain memakai 800; berkas terberat yang dipasang 700.
                  fontWeight: FontWeight.w700,
                  fontSize: ukuranHuruf,
                  letterSpacing: -0.01 * ukuranHuruf,
                  color: WarnaSiputri.berry,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Maskot tetes darah (viewBox 80 x 100). [pipi] menampilkan pipi merah
/// muda; maskot kecil di kotak tips Beranda tidak memakainya.
class Maskot extends StatelessWidget {
  const Maskot({super.key, this.lebar = 84, this.pipi = true, this.label});

  final double lebar;
  final bool pipi;
  final String? label;

  static final _tubuh = [
    Bentuk.jalur(
      'M40 4C40 4 8 40 8 62a32 32 0 0 0 64 0C72 40 40 4 40 4Z',
      isi: WarnaSiputri.maskot,
    ),
    Bentuk.jalur(
      'M22 56c0-8 5-17 11-25',
      garis: WarnaSiputri.putih,
      opasitas: .55,
      tebal: 5,
    ),
    Bentuk.lingkaran(31, 66, 3.6, isi: WarnaSiputri.tinta),
    Bentuk.lingkaran(49, 66, 3.6, isi: WarnaSiputri.tinta),
    Bentuk.jalur('M33 75Q40 82 47 75', garis: WarnaSiputri.tinta, tebal: 2.6),
  ];

  static final _pipi = [
    Bentuk.lingkaran(24, 75, 4.5, isi: WarnaSiputri.pipi, opasitas: .7),
    Bentuk.lingkaran(56, 75, 4.5, isi: WarnaSiputri.pipi, opasitas: .7),
  ];

  @override
  Widget build(BuildContext context) => GambarVektor(
    bentuk: pipi ? [..._tubuh, ..._pipi] : _tubuh,
    kotak: const Rect.fromLTWH(0, 0, 80, 100),
    lebar: lebar,
    tinggi: lebar * 100 / 80,
    label: label,
  );
}

/// Maskot gembira dengan kedua tangan terangkat (keadaan
/// selesai, viewBox -6 0 92 100).
class MaskotGembira extends StatelessWidget {
  const MaskotGembira({super.key, this.lebar = 130, this.label});

  final double lebar;
  final String? label;

  static final _bentuk = [
    Bentuk.jalur(
      'M10 66L1 46M70 66L79 46',
      garis: WarnaSiputri.maskot,
      tebal: 8,
    ),
    Bentuk.lingkaran(
      1,
      45,
      5,
      isi: WarnaSiputri.putih,
      garis: WarnaSiputri.maskot,
      tebal: 2,
    ),
    Bentuk.lingkaran(
      79,
      45,
      5,
      isi: WarnaSiputri.putih,
      garis: WarnaSiputri.maskot,
      tebal: 2,
    ),
    Bentuk.jalur(
      'M40 4C40 4 8 40 8 62a32 32 0 0 0 64 0C72 40 40 4 40 4Z',
      isi: WarnaSiputri.maskot,
    ),
    Bentuk.jalur(
      'M22 56c0-8 5-17 11-25',
      garis: WarnaSiputri.putih,
      opasitas: .55,
      tebal: 5,
    ),
    Bentuk.jalur(
      'M26 66q5-6 10 0M44 66q5-6 10 0',
      garis: WarnaSiputri.tinta,
      tebal: 2.8,
    ),
    Bentuk.jalur('M32 74Q40 84 48 74Z', isi: WarnaSiputri.tinta),
    Bentuk.lingkaran(24, 75, 4.5, isi: WarnaSiputri.pipi, opasitas: .7),
    Bentuk.lingkaran(56, 75, 4.5, isi: WarnaSiputri.pipi, opasitas: .7),
  ];

  @override
  Widget build(BuildContext context) => GambarVektor(
    bentuk: _bentuk,
    kotak: const Rect.fromLTWH(-6, 0, 92, 100),
    lebar: lebar,
    tinggi: lebar * 160 / 130,
    label: label,
  );
}

/// Gelas air dan satu tablet (viewBox 240 x 220).
class IlustrasiGelas extends StatelessWidget {
  const IlustrasiGelas({super.key, this.lebar = 240, this.label});

  final double lebar;
  final String? label;

  static const _tablet = Putaran(-28, 170, 50);

  static final _bentuk = [
    Bentuk.lingkaran(120, 112, 100, isi: WarnaSiputri.blush),
    Bentuk.jalur(
      'M90 64h60l-6 104q-1 8-9 8h-30q-8 0-9-8z',
      isi: WarnaSiputri.gelas,
      garis: WarnaSiputri.gelasGaris,
      tebal: 3,
    ),
    Bentuk.jalur(
      'M93 100h54l-4 68q-1 8-9 8h-28q-8 0-9-8z',
      isi: WarnaSiputri.air,
    ),
    Bentuk.jalur('M90 64q30 9 60 0', garis: WarnaSiputri.gelasGaris, tebal: 3),
    Bentuk.lingkaran(110, 132, 3.5, isi: WarnaSiputri.putih, opasitas: .85),
    Bentuk.lingkaran(128, 118, 2.5, isi: WarnaSiputri.putih, opasitas: .85),
    Bentuk.lingkaran(122, 152, 2, isi: WarnaSiputri.putih, opasitas: .85),
    Bentuk.jalur(
      'M150 40Q122 26 120 60',
      garis: WarnaSiputri.berry,
      tebal: 2.5,
      putus: const [4, 7],
    ),
    Bentuk.elips(170, 50, 23, 15, isi: WarnaSiputri.berry, putar: _tablet),
    Bentuk.jalur(
      'M147 50h46',
      garis: WarnaSiputri.putih,
      opasitas: .4,
      tebal: 2.5,
      putar: _tablet,
    ),
    Bentuk.jalur(
      'M157 41q8-5 17-4',
      garis: WarnaSiputri.putih,
      tebal: 3,
      putar: _tablet,
    ),
  ];

  @override
  Widget build(BuildContext context) => GambarVektor(
    bentuk: _bentuk,
    kotak: const Rect.fromLTWH(0, 0, 240, 220),
    lebar: lebar,
    tinggi: lebar * 220 / 240,
    label: label,
  );
}

/// Hiasan tablet merah muda di kartu berry Beranda (viewBox 150 x 150).
class HiasanTablet extends StatelessWidget {
  const HiasanTablet({super.key, this.ukuran = 150});

  final double ukuran;

  static const _putar = Putaran(-28, 82, 70);

  static final _bentuk = [
    Bentuk.lingkaran(75, 75, 75, isi: WarnaSiputri.putih, opasitas: .08),
    Bentuk.lingkaran(82, 70, 30, isi: WarnaSiputri.merahMudaTablet),
    Bentuk.jalur(
      'M52 70h60',
      garis: WarnaSiputri.berry,
      opasitas: .35,
      tebal: 3,
      putar: _putar,
    ),
    Bentuk.jalur(
      'M66 50a26 26 0 0 1 22-5',
      garis: WarnaSiputri.putih,
      tebal: 4,
      putar: _putar,
    ),
  ];

  @override
  Widget build(BuildContext context) => GambarVektor(
    bentuk: _bentuk,
    kotak: const Rect.fromLTWH(0, 0, 150, 150),
    lebar: ukuran,
    tinggi: ukuran,
  );
}

/// Sel darah merah (viewBox 350 x 100).
class IlustrasiSelDarah extends StatelessWidget {
  const IlustrasiSelDarah({super.key, this.label});

  final String? label;

  static final _bentuk = [
    Bentuk.persegi(0, 0, 350, 100, rx: 24, isi: WarnaSiputri.blush),
    for (final (x, y, r) in const [
      (46.0, 58.0, 24.0),
      (108.0, 36.0, 17.0),
      (166.0, 64.0, 27.0),
      (232.0, 34.0, 20.0),
      (292.0, 60.0, 25.0),
      (330.0, 26.0, 11.0),
      (14.0, 22.0, 10.0),
    ])
      Bentuk.lingkaran(x, y, r, isi: WarnaSiputri.maskot),
    for (final (x, y, rx, ry) in const [
      (46.0, 58.0, 11.0, 8.0),
      (108.0, 36.0, 8.0, 6.0),
      (166.0, 64.0, 13.0, 9.0),
      (232.0, 34.0, 9.0, 7.0),
      (292.0, 60.0, 12.0, 8.0),
    ])
      Bentuk.elips(x, y, rx, ry, isi: WarnaSiputri.berry, opasitas: .38),
  ];

  @override
  Widget build(BuildContext context) {
    // Lebar mengikuti ruang yang ada; tinggi tetap sebanding 350 x 100.
    return LayoutBuilder(
      builder: (context, batas) {
        final lebar = batas.maxWidth.isFinite ? batas.maxWidth : 350.0;
        return GambarVektor(
          bentuk: _bentuk,
          kotak: const Rect.fromLTWH(0, 0, 350, 100),
          lebar: lebar,
          tinggi: lebar * 100 / 350,
          label: label,
        );
      },
    );
  }
}

/// Jam beker di judul halaman Jadwal (viewBox 52 x 52).
class IkonJamBeker extends StatelessWidget {
  const IkonJamBeker({super.key, this.ukuran = 52});

  final double ukuran;

  static final _bentuk = [
    Bentuk.lingkaran(
      26,
      28,
      17,
      isi: WarnaSiputri.blush,
      garis: WarnaSiputri.berry,
      tebal: 3,
    ),
    Bentuk.jalur('M26 19v9l5 3', garis: WarnaSiputri.berry, tebal: 3),
    Bentuk.jalur('M8 12l7-6M44 12l-7-6', garis: WarnaSiputri.berry, tebal: 3.5),
    Bentuk.jalur('M17 46l-3 4M35 46l3 4', garis: WarnaSiputri.berry, tebal: 3),
  ];

  @override
  Widget build(BuildContext context) => GambarVektor(
    bentuk: _bentuk,
    kotak: const Rect.fromLTWH(0, 0, 52, 52),
    lebar: ukuran,
    tinggi: ukuran,
  );
}

/// Lingkaran merah muda besar di pojok layar (Masuk, Catat, Data Diri).
class LingkaranHiasan extends StatelessWidget {
  const LingkaranHiasan({super.key, this.diameter = 260});

  final double diameter;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: diameter,
        height: diameter,
        decoration: const BoxDecoration(
          color: WarnaSiputri.blush,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// Dua remaja putri: satu berkerudung memegang gelas air, satu memegang
/// botol tablet bertuliskan TTD (viewBox 320 x 300).
class IlustrasiMulai extends StatelessWidget {
  const IlustrasiMulai({super.key, required this.lebar, this.label});

  final double lebar;
  final String? label;

  static final _bentuk = [
    Bentuk.lingkaran(160, 150, 142, isi: WarnaSiputri.blush),
    Bentuk.lingkaran(36, 60, 6, isi: WarnaSiputri.garis),
    Bentuk.lingkaran(292, 96, 9, isi: WarnaSiputri.garis),
    Bentuk.lingkaran(276, 30, 4, isi: WarnaSiputri.garis),
    // Remaja pertama (berkerudung, memegang gelas).
    Bentuk.jalur(
      'M58 300V196Q58 168 86 168H124Q152 168 152 196V300Z',
      isi: WarnaSiputri.putih,
    ),
    Bentuk.jalur('M99 170h12l3 36-9 6-9-6z', isi: WarnaSiputri.kerah),
    Bentuk.jalur(
      'M60 112Q60 56 105 56Q150 56 150 112L156 178Q105 198 54 178Z',
      isi: WarnaSiputri.putih,
      garis: WarnaSiputri.tepiKerudung,
      tebal: 2,
    ),
    Bentuk.elips(105, 108, 27, 30, isi: WarnaSiputri.kulitTerang),
    Bentuk.lingkaran(95, 106, 2.4, isi: WarnaSiputri.tinta),
    Bentuk.lingkaran(115, 106, 2.4, isi: WarnaSiputri.tinta),
    Bentuk.jalur(
      'M98 118Q105 124 112 118',
      garis: WarnaSiputri.tinta,
      tebal: 2,
    ),
    Bentuk.lingkaran(89, 116, 4, isi: WarnaSiputri.pipiRemaja, opasitas: .6),
    Bentuk.lingkaran(121, 116, 4, isi: WarnaSiputri.pipiRemaja, opasitas: .6),
    Bentuk.persegi(
      118,
      214,
      26,
      38,
      rx: 5,
      isi: WarnaSiputri.gelas,
      garis: WarnaSiputri.gelasGaris,
      tebal: 2,
    ),
    Bentuk.persegi(120, 228, 22, 22, rx: 3, isi: WarnaSiputri.air),
    Bentuk.lingkaran(120, 238, 9, isi: WarnaSiputri.kulitTerang),
    Bentuk.lingkaran(142, 238, 9, isi: WarnaSiputri.kulitTerang),
    // Remaja kedua (berambut, berpita, memegang botol TTD).
    Bentuk.jalur(
      'M172 112Q172 52 215 52Q258 52 258 112L262 198Q215 212 168 198Z',
      isi: WarnaSiputri.rambut,
    ),
    Bentuk.jalur(
      'M166 300V202Q166 176 194 176H236Q264 176 264 202V300Z',
      isi: WarnaSiputri.putih,
    ),
    Bentuk.jalur(
      'M204 182l11 7-11 7zM226 182l-11 7 11 7z',
      isi: WarnaSiputri.berry,
    ),
    Bentuk.lingkaran(215, 189, 4, isi: WarnaSiputri.berryTua),
    Bentuk.elips(215, 114, 27, 30, isi: WarnaSiputri.kulitSawo),
    Bentuk.jalur(
      'M186 106Q190 76 215 76Q240 76 244 106Q228 92 215 94Q202 92 186 106Z',
      isi: WarnaSiputri.rambut,
    ),
    Bentuk.jalur('M240 68L258 56V82Z', isi: WarnaSiputri.berry),
    Bentuk.jalur('M240 68L224 56V82Z', isi: WarnaSiputri.berry),
    Bentuk.lingkaran(240, 68, 4.5, isi: WarnaSiputri.berryTua),
    Bentuk.lingkaran(205, 112, 2.4, isi: WarnaSiputri.tinta),
    Bentuk.lingkaran(225, 112, 2.4, isi: WarnaSiputri.tinta),
    Bentuk.jalur(
      'M208 124Q215 130 222 124',
      garis: WarnaSiputri.tinta,
      tebal: 2,
    ),
    Bentuk.lingkaran(199, 122, 4, isi: WarnaSiputri.pipiRemaja, opasitas: .6),
    Bentuk.lingkaran(231, 122, 4, isi: WarnaSiputri.pipiRemaja, opasitas: .6),
    Bentuk.persegi(199, 216, 32, 10, rx: 3, isi: WarnaSiputri.berryTua),
    Bentuk.persegi(196, 224, 38, 52, rx: 8, isi: WarnaSiputri.berry),
    Bentuk.persegi(202, 236, 26, 22, rx: 4, isi: WarnaSiputri.putih),
    Bentuk.lingkaran(198, 256, 9, isi: WarnaSiputri.kulitSawo),
    Bentuk.lingkaran(232, 256, 9, isi: WarnaSiputri.kulitSawo),
  ];

  @override
  Widget build(BuildContext context) {
    final skala = lebar / 320;
    final gambar = SizedBox(
      width: lebar,
      height: 300 * skala,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: LukisanVektor(
                bentuk: _bentuk,
                kotak: const Rect.fromLTWH(0, 0, 320, 300),
              ),
            ),
          ),
          // Tulisan "TTD" pada label botol: kotak putih x 202..228,
          // garis dasar teks y 251, huruf 10 tebal 800.
          Positioned(
            left: 202 * skala,
            width: 26 * skala,
            top: 241 * skala,
            child: Text(
              'TTD',
              textAlign: TextAlign.center,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: HurufSiputri.isi,
                fontSize: 10 * skala,
                height: 1,
                // Bobot terberat yang dipasang.
                fontWeight: FontWeight.w700,
                color: WarnaSiputri.berry,
              ),
            ),
          ),
        ],
      ),
    );
    if (label == null) return ExcludeSemantics(child: gambar);
    return Semantics(
      label: label,
      image: true,
      excludeSemantics: true,
      child: gambar,
    );
  }
}
