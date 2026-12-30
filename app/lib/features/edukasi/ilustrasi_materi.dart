import 'package:material_ui/material_ui.dart';

import '../../core/tema.dart';
import '../../core/vektor.dart';

// Enam ilustrasi materi Edukasi. Digambar sendiri sebagai vektor
// datar bersudut bulat dengan warna tema, tanpa gambar bitmap dan tanpa
// tulisan. Semua bentuk ditulis dalam kotak 200 x 140; painter yang sama
// dipakai untuk kartu kecil (tinggi 104) dan isi materi (tinggi 220).

const _kotak = Rect.fromLTWH(0, 0, 200, 140);

/// Warna latar setiap ilustrasi, nomor 1 sampai 6.
Color latarIlustrasi(int nomor) => switch (nomor) {
  1 => WarnaSiputri.blush,
  2 => WarnaSiputri.latarLangit,
  3 => WarnaSiputri.latarPersik,
  4 => WarnaSiputri.diminumMuda,
  5 => WarnaSiputri.blush,
  _ => WarnaSiputri.latarLangit,
};

/// Bentuk setiap ilustrasi, nomor 1 sampai 6.
List<Bentuk> bentukIlustrasi(int nomor) => switch (nomor) {
  1 => _selDarah,
  2 => _remajaLelah,
  3 => _piringKalender,
  4 => _blisterGelas,
  5 => _bukuBaterai,
  _ => _mangkukPerisai,
};

/// Menggambar ilustrasi [nomor]: latar memenuhi seluruh ukuran, gambar
/// diperbesar sama rata (tidak gepeng) dan diletakkan di tengah.
class LukisanIlustrasiMateri extends CustomPainter {
  LukisanIlustrasiMateri(this.nomor);

  final int nomor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = latarIlustrasi(nomor));
    final skala = [
      size.width / _kotak.width,
      size.height / _kotak.height,
    ].reduce((a, b) => a < b ? a : b);
    final lebar = _kotak.width * skala;
    final tinggi = _kotak.height * skala;
    canvas.save();
    canvas.translate((size.width - lebar) / 2, (size.height - tinggi) / 2);
    LukisanVektor(
      bentuk: bentukIlustrasi(nomor),
      kotak: _kotak,
    ).paint(canvas, Size(lebar, tinggi));
    canvas.restore();
  }

  @override
  bool shouldRepaint(LukisanIlustrasiMateri lama) => lama.nomor != nomor;
}

/// Ilustrasi materi sebagai widget: sudut membulat [sudut], tinggi
/// [tinggi], lebar mengikuti induk. Bila [bingkai], diberi garis tepi.
/// Hiasan saja (judul materi sudah dibacakan pembaca layar).
class IlustrasiMateri extends StatelessWidget {
  const IlustrasiMateri({
    super.key,
    required this.nomor,
    required this.tinggi,
    this.sudut = 18,
    this.bingkai = false,
  });

  final int nomor;
  final double tinggi;
  final double sudut;
  final bool bingkai;

  @override
  Widget build(BuildContext context) {
    final bulat = BorderRadius.circular(sudut);
    return ExcludeSemantics(
      child: Container(
        height: tinggi,
        decoration: BoxDecoration(
          borderRadius: bulat,
          border: bingkai
              ? Border.all(color: WarnaSiputri.garis, width: 1.5)
              : null,
        ),
        child: ClipRRect(
          borderRadius: bulat,
          child: CustomPaint(
            painter: LukisanIlustrasiMateri(nomor),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

// Tetes darah kecil, dipakai di beberapa ilustrasi.
Bentuk _tetes(double x, double y, double r, Color warna) => Bentuk.jalur(
  'M$x ${y - r * 1.6}C$x ${y - r * 1.6} ${x - r} ${y - r * .3} ${x - r} $y'
  'a$r $r 0 0 0 ${r * 2} 0C${x + r} ${y - r * .3} $x ${y - r * 1.6} $x '
  '${y - r * 1.6}Z',
  isi: warna,
);

/// 1. Sel darah merah tersenyum dikelilingi sel kecil.
final _selDarah = [
  // Sel kecil di sekitar.
  Bentuk.elips(36, 36, 15, 12, isi: WarnaSiputri.maskot),
  Bentuk.elips(36, 37, 7, 5, isi: WarnaSiputri.berry, opasitas: .35),
  Bentuk.elips(166, 104, 17, 13, isi: WarnaSiputri.maskot),
  Bentuk.elips(166, 105, 8, 6, isi: WarnaSiputri.berry, opasitas: .35),
  Bentuk.elips(168, 30, 9, 7, isi: WarnaSiputri.maskot, opasitas: .8),
  Bentuk.elips(30, 108, 8, 6, isi: WarnaSiputri.maskot, opasitas: .8),
  Bentuk.lingkaran(150, 60, 3, isi: WarnaSiputri.garis),
  Bentuk.lingkaran(52, 76, 2.5, isi: WarnaSiputri.garis),
  // Sel utama: cakram dengan cekungan di tengah.
  Bentuk.elips(100, 72, 50, 44, isi: WarnaSiputri.maskot),
  Bentuk.elips(100, 76, 31, 24, isi: WarnaSiputri.berry, opasitas: .28),
  Bentuk.jalur(
    'M66 56q6-14 20-20',
    garis: WarnaSiputri.putih,
    opasitas: .55,
    tebal: 5,
  ),
  // Wajah.
  Bentuk.lingkaran(89, 70, 4, isi: WarnaSiputri.tinta),
  Bentuk.lingkaran(111, 70, 4, isi: WarnaSiputri.tinta),
  Bentuk.lingkaran(90.5, 68.5, 1.2, isi: WarnaSiputri.putih),
  Bentuk.lingkaran(112.5, 68.5, 1.2, isi: WarnaSiputri.putih),
  Bentuk.jalur('M92 82Q100 90 108 82', garis: WarnaSiputri.tinta, tebal: 3),
  Bentuk.lingkaran(80, 82, 5, isi: WarnaSiputri.pipi, opasitas: .8),
  Bentuk.lingkaran(120, 82, 5, isi: WarnaSiputri.pipi, opasitas: .8),
];

/// 2. Remaja lelah dengan awan pusing di atas kepala.
final _remajaLelah = [
  // Awan pusing.
  Bentuk.lingkaran(132, 30, 12, isi: WarnaSiputri.putih),
  Bentuk.lingkaran(148, 24, 15, isi: WarnaSiputri.putih),
  Bentuk.lingkaran(164, 31, 11, isi: WarnaSiputri.putih),
  Bentuk.persegi(124, 30, 50, 13, rx: 6.5, isi: WarnaSiputri.putih),
  Bentuk.jalur(
    'M146 32a5 5 0 1 1 5-5a2.6 2.6 0 1 1-2.6 2.6',
    garis: WarnaSiputri.tinta2,
    tebal: 2.2,
  ),
  Bentuk.jalur('M116 52l6-4M110 44l5-6', garis: WarnaSiputri.tinta2, tebal: 2),
  // Badan dan leher.
  Bentuk.jalur(
    'M58 140V124Q58 102 82 102H118Q142 102 142 124V140Z',
    isi: WarnaSiputri.berry,
  ),
  Bentuk.jalur('M92 104h16l-8 10z', isi: WarnaSiputri.putih),
  Bentuk.persegi(92, 90, 16, 14, rx: 5, isi: WarnaSiputri.kulitTerang),
  // Kepala dan rambut.
  Bentuk.jalur(
    'M74 74Q74 44 100 44Q126 44 126 74L128 98Q100 104 72 98Z',
    isi: WarnaSiputri.rambut,
  ),
  Bentuk.elips(100, 74, 22, 24, isi: WarnaSiputri.kulitTerang),
  Bentuk.jalur(
    'M78 68Q80 50 100 50Q120 50 122 68Q112 58 100 60Q88 58 78 68Z',
    isi: WarnaSiputri.rambut,
  ),
  // Mata lelah, kantung mata, mulut datar.
  Bentuk.jalur(
    'M88 74q4 3 8 0M104 74q4 3 8 0',
    garis: WarnaSiputri.tinta,
    tebal: 2.4,
  ),
  Bentuk.jalur(
    'M88 80q4 2 8 0M104 80q4 2 8 0',
    garis: WarnaSiputri.tinta2,
    opasitas: .5,
    tebal: 1.6,
  ),
  Bentuk.jalur('M95 88q5-3 10 0', garis: WarnaSiputri.tinta, tebal: 2.2),
  // Keringat.
  _tetes(127, 66, 3.6, WarnaSiputri.air),
];

/// 3. Piring berisi makanan dan kalender bertanda tetes darah.
final _piringKalender = [
  // Piring.
  Bentuk.lingkaran(
    72,
    80,
    42,
    isi: WarnaSiputri.putih,
    garis: WarnaSiputri.garis,
    tebal: 3,
  ),
  Bentuk.lingkaran(72, 80, 29, isi: WarnaSiputri.blush),
  // Telur, sayur, dan ikan di piring.
  Bentuk.elips(60, 72, 12, 10, isi: WarnaSiputri.putih),
  Bentuk.lingkaran(60, 72, 5, isi: WarnaSiputri.terlewatGaris),
  Bentuk.elips(
    84,
    68,
    11,
    6,
    isi: WarnaSiputri.diminum,
    putar: const Putaran(-30, 84, 68),
  ),
  Bentuk.jalur('M78 72l12-8', garis: WarnaSiputri.diminumMuda, tebal: 1.6),
  Bentuk.jalur(
    'M58 92q14-10 28 0q-14 10-28 0zM86 92l8-6v12z',
    isi: WarnaSiputri.maskot,
  ),
  // Kalender.
  Bentuk.persegi(
    120,
    40,
    64,
    66,
    rx: 12,
    isi: WarnaSiputri.putih,
    garis: WarnaSiputri.garis,
    tebal: 3,
  ),
  Bentuk.persegi(120, 40, 64, 20, rx: 12, isi: WarnaSiputri.berry),
  Bentuk.persegi(120, 50, 64, 10, isi: WarnaSiputri.berry),
  Bentuk.jalur('M136 34v12M168 34v12', garis: WarnaSiputri.berryTua, tebal: 4),
  for (final (x, y) in const [
    (132.0, 70.0),
    (144.0, 70.0),
    (172.0, 70.0),
    (132.0, 82.0),
    (172.0, 82.0),
    (132.0, 94.0),
    (144.0, 94.0),
    (172.0, 94.0),
  ])
    Bentuk.lingkaran(x, y, 3, isi: WarnaSiputri.garis),
  _tetes(158, 84, 8, WarnaSiputri.maskot),
  Bentuk.jalur(
    'M154 80q1-4 4-6',
    garis: WarnaSiputri.putih,
    opasitas: .6,
    tebal: 2,
  ),
];

/// 4. Blister tablet dan gelas air.
const _miringBlister = Putaran(-10, 74, 76);

final _blisterGelas = [
  Bentuk.persegi(
    40,
    36,
    68,
    82,
    rx: 14,
    isi: WarnaSiputri.putih,
    garis: WarnaSiputri.gelasGaris,
    tebal: 3,
    putar: _miringBlister,
  ),
  for (final (x, y) in const [
    (60.0, 56.0),
    (88.0, 56.0),
    (60.0, 78.0),
    (88.0, 78.0),
    (60.0, 100.0),
  ])
    Bentuk.lingkaran(x, y, 8.5, isi: WarnaSiputri.berry, putar: _miringBlister),
  // Satu tempat tablet sudah kosong.
  Bentuk.lingkaran(
    88,
    100,
    8.5,
    garis: WarnaSiputri.gelasGaris,
    tebal: 2,
    putus: const [3, 3],
    putar: _miringBlister,
  ),
  for (final (x, y) in const [(57.0, 53.0), (85.0, 53.0), (57.0, 75.0)])
    Bentuk.lingkaran(
      x,
      y,
      2.2,
      isi: WarnaSiputri.putih,
      opasitas: .6,
      putar: _miringBlister,
    ),
  // Gelas.
  Bentuk.jalur(
    'M128 44h48l-5 70q-1 7-8 7h-22q-7 0-8-7z',
    isi: WarnaSiputri.gelas,
    garis: WarnaSiputri.gelasGaris,
    tebal: 3,
  ),
  Bentuk.jalur(
    'M131 70h42l-3 44q-1 5-6 5h-24q-5 0-6-5z',
    isi: WarnaSiputri.air,
  ),
  Bentuk.jalur('M128 44q24 7 48 0', garis: WarnaSiputri.gelasGaris, tebal: 3),
  Bentuk.lingkaran(144, 92, 3, isi: WarnaSiputri.putih, opasitas: .85),
  Bentuk.lingkaran(158, 82, 2.2, isi: WarnaSiputri.putih, opasitas: .85),
  Bentuk.lingkaran(152, 106, 1.8, isi: WarnaSiputri.putih, opasitas: .85),
];

/// 5. Buku terbuka dan baterai lemah dengan tanda zZ.
final _bukuBaterai = [
  // Baterai lemah.
  Bentuk.persegi(
    120,
    20,
    48,
    26,
    rx: 7,
    isi: WarnaSiputri.putih,
    garis: WarnaSiputri.tinta,
    tebal: 3,
  ),
  Bentuk.persegi(168, 27, 6, 12, rx: 2.5, isi: WarnaSiputri.tinta),
  Bentuk.persegi(125, 25, 10, 16, rx: 3, isi: WarnaSiputri.maskot),
  // zZ (bentuk garis, bukan tulisan).
  Bentuk.jalur('M62 26h12l-12 14h12', garis: WarnaSiputri.berry, tebal: 3),
  Bentuk.jalur('M82 12h8l-8 9h8', garis: WarnaSiputri.berry, tebal: 2.4),
  // Buku terbuka.
  Bentuk.jalur(
    'M28 120Q62 106 100 120V68Q62 54 28 68Z',
    isi: WarnaSiputri.putih,
    garis: WarnaSiputri.garis,
    tebal: 3,
  ),
  Bentuk.jalur(
    'M100 120Q138 106 172 120V68Q138 54 100 68Z',
    isi: WarnaSiputri.putih,
    garis: WarnaSiputri.garis,
    tebal: 3,
  ),
  Bentuk.jalur('M100 68v52', garis: WarnaSiputri.berry, tebal: 3),
  Bentuk.jalur(
    'M40 78q20-6 48 0M40 90q20-6 48 0M40 102q20-6 34 0'
    'M112 78q28-6 48 0M112 90q28-6 48 0M112 102q14-6 34 0',
    garis: WarnaSiputri.tinta2,
    opasitas: .45,
    tebal: 2.4,
  ),
  Bentuk.jalur(
    'M22 124Q62 110 100 124Q138 110 178 124',
    garis: WarnaSiputri.berry,
    tebal: 3,
  ),
];

/// 6. Mangkuk sayur dan buah, perisai bercentang, dan jeruk.
final _mangkukPerisai = [
  // Isi mangkuk di atas bibir mangkuk.
  Bentuk.lingkaran(54, 74, 12, isi: WarnaSiputri.diminum),
  Bentuk.lingkaran(66, 66, 11, isi: WarnaSiputri.diminum),
  Bentuk.lingkaran(62, 76, 9, isi: WarnaSiputri.diminum, opasitas: .8),
  Bentuk.lingkaran(86, 70, 12, isi: WarnaSiputri.maskot),
  Bentuk.jalur('M86 58v-4', garis: WarnaSiputri.diminum, tebal: 2.6),
  Bentuk.elips(
    104,
    70,
    12,
    6,
    isi: WarnaSiputri.diminum,
    putar: const Putaran(-35, 104, 70),
  ),
  Bentuk.jalur('M96 76l15-11', garis: WarnaSiputri.diminumMuda, tebal: 1.6),
  // Mangkuk.
  Bentuk.jalur(
    'M32 78h88Q120 124 76 124Q32 124 32 78Z',
    isi: WarnaSiputri.putih,
    garis: WarnaSiputri.garis,
    tebal: 3,
  ),
  Bentuk.jalur('M44 94q32 8 64 0', garis: WarnaSiputri.blush, tebal: 4),
  // Perisai bercentang.
  Bentuk.jalur(
    'M152 22l26 9v21c0 19-12 32-26 38c-14-6-26-19-26-38V31z',
    isi: WarnaSiputri.berry,
  ),
  Bentuk.jalur('M141 54l8 8 14-15', garis: WarnaSiputri.putih, tebal: 4.5),
  // Jeruk.
  Bentuk.lingkaran(158, 112, 17, isi: WarnaSiputri.terlewatGaris),
  Bentuk.lingkaran(
    158,
    112,
    11,
    garis: WarnaSiputri.terlewat,
    opasitas: .35,
    tebal: 1.6,
  ),
  Bentuk.jalur(
    'M158 101v22M147 112h22',
    garis: WarnaSiputri.terlewat,
    opasitas: .35,
    tebal: 1.6,
  ),
  Bentuk.elips(
    166,
    94,
    7,
    3.5,
    isi: WarnaSiputri.diminum,
    putar: const Putaran(-30, 166, 94),
  ),
];
