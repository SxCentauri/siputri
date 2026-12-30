import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/ikon_siputri.dart';
import 'package:siputri/core/vektor.dart';

void main() {
  group('uraiJalurSvg', () {
    test('garis mutlak dan relatif', () {
      // Kotak 10 x 10 mulai (2, 3): l dan h relatif, V mutlak.
      final kotak = uraiJalurSvg('M2 3l10 0V13h-10z').getBounds();
      expect(kotak, const Rect.fromLTRB(2, 3, 12, 13));
    });

    test('angka berdempetan dengan tanda minus dan titik', () {
      // "l9-8" berarti (9, -8), ".5" berarti 0.5.
      final kotak = uraiJalurSvg('M3 11l9-8 9 8v.5').getBounds();
      expect(kotak.left, 3);
      expect(kotak.right, 21);
      expect(kotak.top, 3);
      expect(kotak.bottom, 11.5);
    });

    test('busur setengah lingkaran (perintah a)', () {
      // Dari (4, 11) ke (20, 11) dengan jari-jari 8, sweep 0: lengkung ke
      // bawah sampai y = 19 (ikon makanan).
      final kotak = uraiJalurSvg('M4 11a8 8 0 0 0 16 0').getBounds();
      expect(kotak.left, closeTo(4, 0.01));
      expect(kotak.right, closeTo(20, 0.01));
      expect(kotak.bottom, closeTo(19, 0.01));
    });

    test('kurva Q dan T', () {
      final jalur = uraiJalurSvg('M0 0Q5 10 10 0T20 0');
      expect(jalur.getBounds().right, 20);
    });

    test('path tanpa perintah di awal ditolak', () {
      expect(() => uraiJalurSvg('3 4 L5 6'), throwsFormatException);
    });
  });

  test('semua ikon SIPUTRI berada di dalam kotak 24 x 24', () {
    final semua = {
      'beranda': IkonSiputri.beranda,
      'jadwal': IkonSiputri.jadwal,
      'rekap': IkonSiputri.rekap,
      'edukasi': IkonSiputri.edukasi,
      'profil': IkonSiputri.profil,
      'makanan': IkonSiputri.makanan,
      'sinkron': IkonSiputri.sinkron,
      'keluar': IkonSiputri.keluar,
      'centang': IkonSiputri.centang,
      'jam': IkonSiputri.jam,
      'tanya': IkonSiputri.tanya,
      'lonceng': IkonSiputri.lonceng,
      'hp': IkonSiputri.hp,
    };
    semua.forEach((nama, ikon) {
      for (final b in ikon) {
        final k = b.jalur.getBounds();
        expect(k.left >= 0 && k.top >= 0, isTrue, reason: nama);
        expect(k.right <= 24 && k.bottom <= 24, isTrue, reason: nama);
      }
    });
  });

  testWidgets('ikon tanpa label tidak dibacakan, dengan label dibacakan', (
    tester,
  ) async {
    final pegangan = tester.ensureSemantics();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          children: [
            IkonGaris(IkonSiputri.centang),
            IkonGaris(IkonSiputri.jam, label: 'Terlewat'),
          ],
        ),
      ),
    );
    expect(find.bySemanticsLabel('Terlewat'), findsOneWidget);
    pegangan.dispose();
  });
}
