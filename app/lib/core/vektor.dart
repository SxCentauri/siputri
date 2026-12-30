import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

// Gambar vektor sederhana tanpa paket tambahan. Ikon dan ilustrasi SIPUTRI
// ditulis dengan path SVG yang sama persis dengan berkas desain, lalu digambar
// dengan CustomPainter. Dengan begitu tidak ada gambar bitmap dan tidak ada
// paket ikon dari luar.

/// Putaran sebuah bentuk sebesar [derajat] mengelilingi titik ([cx], [cy]),
/// sama dengan `transform="rotate(derajat cx cy)"` di SVG.
class Putaran {
  const Putaran(this.derajat, this.cx, this.cy);

  final double derajat;
  final double cx;
  final double cy;
}

/// Satu bentuk dalam gambar vektor beserta cara menggambarnya.
///
/// Warna bisa tetap ([isi], [garis]) atau mengikuti warna ikon yang
/// diberikan saat menggambar ([isiIkut], [garisIkut]), seperti
/// `currentColor` di SVG.
class Bentuk {
  Bentuk.jalur(
    String d, {
    this.isi,
    this.garis,
    this.isiIkut = false,
    this.garisIkut = false,
    this.tebal = 1.8,
    this.opasitas = 1,
    this.putus,
    this.putar,
  }) : jalur = uraiJalurSvg(d);

  Bentuk.lingkaran(
    double cx,
    double cy,
    double r, {
    this.isi,
    this.garis,
    this.isiIkut = false,
    this.garisIkut = false,
    this.tebal = 1.8,
    this.opasitas = 1,
    this.putus,
    this.putar,
  }) : jalur = Path()
         ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r));

  Bentuk.elips(
    double cx,
    double cy,
    double rx,
    double ry, {
    this.isi,
    this.garis,
    this.isiIkut = false,
    this.garisIkut = false,
    this.tebal = 1.8,
    this.opasitas = 1,
    this.putus,
    this.putar,
  }) : jalur = Path()
         ..addOval(
           Rect.fromCenter(
             center: Offset(cx, cy),
             width: rx * 2,
             height: ry * 2,
           ),
         );

  Bentuk.persegi(
    double x,
    double y,
    double lebar,
    double tinggi, {
    double rx = 0,
    this.isi,
    this.garis,
    this.isiIkut = false,
    this.garisIkut = false,
    this.tebal = 1.8,
    this.opasitas = 1,
    this.putus,
    this.putar,
  }) : jalur = Path()
         ..addRRect(
           RRect.fromRectAndRadius(
             Rect.fromLTWH(x, y, lebar, tinggi),
             Radius.circular(rx),
           ),
         );

  final Path jalur;
  final Color? isi;
  final Color? garis;
  final bool isiIkut;
  final bool garisIkut;
  final double tebal;
  final double opasitas;

  /// Pola garis putus-putus, mis. `[4, 7]` (panjang garis, panjang jarak).
  final List<double>? putus;
  final Putaran? putar;
}

/// Menggambar daftar [bentuk] yang ditulis dalam koordinat [kotak]
/// (viewBox SVG) agar memenuhi ukuran widget.
class LukisanVektor extends CustomPainter {
  LukisanVektor({
    required this.bentuk,
    required this.kotak,
    this.warna,
    this.tebalIkut,
  });

  final List<Bentuk> bentuk;
  final Rect kotak;

  /// Warna untuk bentuk yang mengikuti warna ikon.
  final Color? warna;

  /// Bila diisi, mengganti tebal garis bentuk yang mengikuti warna ikon,
  /// mis. 2.4 untuk ikon status kecil.
  final double? tebalIkut;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / kotak.width, size.height / kotak.height);
    canvas.translate(-kotak.left, -kotak.top);
    for (final b in bentuk) {
      _gambar(canvas, b);
    }
    canvas.restore();
  }

  void _gambar(Canvas canvas, Bentuk b) {
    var jalur = b.jalur;
    final putar = b.putar;
    if (putar != null) {
      final sudut = putar.derajat * math.pi / 180;
      final m = Matrix4.identity()
        ..translateByDouble(putar.cx, putar.cy, 0, 1)
        ..rotateZ(sudut)
        ..translateByDouble(-putar.cx, -putar.cy, 0, 1);
      jalur = jalur.transform(m.storage);
    }

    final warnaIsi = b.isiIkut ? warna : b.isi;
    if (warnaIsi != null) {
      canvas.drawPath(
        jalur,
        Paint()
          ..style = PaintingStyle.fill
          ..isAntiAlias = true
          ..color = warnaIsi.withValues(alpha: warnaIsi.a * b.opasitas),
      );
    }

    final warnaGaris = b.garisIkut ? warna : b.garis;
    if (warnaGaris != null) {
      final cat = Paint()
        ..style = PaintingStyle.stroke
        ..isAntiAlias = true
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = b.garisIkut ? (tebalIkut ?? b.tebal) : b.tebal
        ..color = warnaGaris.withValues(alpha: warnaGaris.a * b.opasitas);
      final putus = b.putus;
      canvas.drawPath(putus == null ? jalur : _putusPutus(jalur, putus), cat);
    }
  }

  @override
  bool shouldRepaint(LukisanVektor lama) =>
      lama.bentuk != bentuk ||
      lama.kotak != kotak ||
      lama.warna != warna ||
      lama.tebalIkut != tebalIkut;
}

/// Gambar vektor sebagai widget berukuran [lebar] x [tinggi].
/// Tanpa [label], gambar disembunyikan dari pembaca layar (hiasan).
class GambarVektor extends StatelessWidget {
  const GambarVektor({
    super.key,
    required this.bentuk,
    required this.kotak,
    required this.lebar,
    required this.tinggi,
    this.label,
  });

  final List<Bentuk> bentuk;
  final Rect kotak;
  final double lebar;
  final double tinggi;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final gambar = SizedBox(
      width: lebar,
      height: tinggi,
      child: CustomPaint(
        painter: LukisanVektor(bentuk: bentuk, kotak: kotak),
      ),
    );
    if (label == null) return ExcludeSemantics(child: gambar);
    return Semantics(label: label, image: true, child: gambar);
  }
}

Path _putusPutus(Path asal, List<double> pola) {
  final hasil = Path();
  for (final ukur in asal.computeMetrics()) {
    var jarak = 0.0;
    var i = 0;
    while (jarak < ukur.length) {
      final panjang = pola[i % pola.length];
      if (i.isEven) {
        hasil.addPath(ukur.extractPath(jarak, jarak + panjang), Offset.zero);
      }
      jarak += panjang;
      i++;
    }
  }
  return hasil;
}

/// Mengurai atribut `d` path SVG menjadi [Path]. Mendukung perintah
/// M, L, H, V, C, S, Q, T, A, dan Z (huruf besar dan kecil), cukup untuk
/// semua path di berkas desain.
Path uraiJalurSvg(String d) {
  final token = RegExp(
    r'[MmLlHhVvCcSsQqTtAaZz]|[+-]?(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?',
  ).allMatches(d).map((m) => m.group(0)!).toList();

  final jalur = Path();
  var i = 0;
  var perintah = '';
  var x = 0.0, y = 0.0; // titik sekarang
  var awalX = 0.0, awalY = 0.0; // awal sub-path, untuk Z
  var kendaliX = 0.0, kendaliY = 0.0; // titik kendali terakhir, untuk S dan T
  var perintahLalu = '';

  bool adaAngka() => i < token.length && !_huruf(token[i]);
  double angka() => double.parse(token[i++]);

  while (i < token.length) {
    if (_huruf(token[i])) {
      perintah = token[i++];
    } else if (perintah.isEmpty) {
      throw FormatException('Path SVG tidak diawali perintah', d);
    }
    final relatif = perintah == perintah.toLowerCase();
    final dx = relatif ? x : 0.0;
    final dy = relatif ? y : 0.0;

    switch (perintah.toUpperCase()) {
      case 'M':
        x = angka() + dx;
        y = angka() + dy;
        jalur.moveTo(x, y);
        awalX = x;
        awalY = y;
        // Pasangan angka setelah M berarti L.
        perintah = relatif ? 'l' : 'L';
      case 'L':
        x = angka() + dx;
        y = angka() + dy;
        jalur.lineTo(x, y);
      case 'H':
        x = angka() + dx;
        jalur.lineTo(x, y);
      case 'V':
        y = angka() + dy;
        jalur.lineTo(x, y);
      case 'C':
        final x1 = angka() + dx, y1 = angka() + dy;
        final x2 = angka() + dx, y2 = angka() + dy;
        x = angka() + dx;
        y = angka() + dy;
        jalur.cubicTo(x1, y1, x2, y2, x, y);
        kendaliX = x2;
        kendaliY = y2;
      case 'S':
        final pantul = 'CcSs'.contains(perintahLalu);
        final x1 = pantul ? 2 * x - kendaliX : x;
        final y1 = pantul ? 2 * y - kendaliY : y;
        final x2 = angka() + dx, y2 = angka() + dy;
        x = angka() + dx;
        y = angka() + dy;
        jalur.cubicTo(x1, y1, x2, y2, x, y);
        kendaliX = x2;
        kendaliY = y2;
      case 'Q':
        final x1 = angka() + dx, y1 = angka() + dy;
        x = angka() + dx;
        y = angka() + dy;
        jalur.quadraticBezierTo(x1, y1, x, y);
        kendaliX = x1;
        kendaliY = y1;
      case 'T':
        final pantul = 'QqTt'.contains(perintahLalu);
        final x1 = pantul ? 2 * x - kendaliX : x;
        final y1 = pantul ? 2 * y - kendaliY : y;
        x = angka() + dx;
        y = angka() + dy;
        jalur.quadraticBezierTo(x1, y1, x, y);
        kendaliX = x1;
        kendaliY = y1;
      case 'A':
        final rx = angka(), ry = angka(), rotasi = angka();
        final besar = angka() != 0;
        final searahJarum = angka() != 0;
        x = angka() + dx;
        y = angka() + dy;
        // Sumbu y layar mengarah ke bawah seperti SVG, jadi sweep-flag 1
        // sama dengan searah jarum jam.
        jalur.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: rotasi,
          largeArc: besar,
          clockwise: searahJarum,
        );
      case 'Z':
        jalur.close();
        x = awalX;
        y = awalY;
    }
    perintahLalu = perintah;
    // Z tidak punya angka; perintah lain boleh diulang tanpa huruf.
    if (perintah.toUpperCase() == 'Z' && adaAngka()) {
      throw FormatException('Angka setelah Z', d);
    }
  }
  return jalur;
}

bool _huruf(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
