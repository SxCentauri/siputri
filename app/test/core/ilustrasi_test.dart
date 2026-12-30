import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/ilustrasi.dart';

void main() {
  testWidgets('semua ilustrasi tergambar tanpa galat dan berukuran benar', (
    tester,
  ) async {
    final pegangan = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          // Wrap tidak meregangkan anak, jadi ukuran asli bisa diperiksa.
          body: SingleChildScrollView(
            child: Wrap(
              children: const [
                LogoSiputri(),
                LogoDenganNama(lebarLogo: 22, ukuranHuruf: 22),
                LogoDenganNama(
                  lebarLogo: 22,
                  ukuranHuruf: 22,
                  ikonPemilik: true,
                ),
                Maskot(label: 'Maskot tetes darah'),
                Maskot(lebar: 40, pipi: false),
                MaskotGembira(),
                IlustrasiGelas(label: 'Gelas air dan satu tablet'),
                HiasanTablet(),
                IlustrasiSelDarah(label: 'Sel darah merah'),
                IkonJamBeker(),
                IlustrasiMulai(lebar: 320, label: 'Dua remaja putri'),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    // Ukuran mengikuti perbandingan viewBox desain.
    expect(
      tester.getSize(find.byType(LogoSiputri).first),
      const Size(30, 37.5),
    );
    expect(tester.getSize(find.byType(IlustrasiMulai)), const Size(320, 300));

    // Ilustrasi berlabel dibacakan, hiasan tidak.
    expect(find.bySemanticsLabel('Maskot tetes darah'), findsOneWidget);
    expect(find.bySemanticsLabel('Dua remaja putri'), findsOneWidget);
    expect(find.bySemanticsLabel('SIPUTRI'), findsOneWidget);
    // Ikon SIPUTRI: sekitar 40 px dan berlabel Logo SIPUTRI.
    expect(find.bySemanticsLabel('Logo SIPUTRI'), findsOneWidget);
    expect(tester.getSize(find.byType(Image)), const Size(40, 40));
    pegangan.dispose();
  });
}
