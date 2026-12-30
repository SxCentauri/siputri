import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/core/versi_aplikasi.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/main.dart';

import '../../bantuan_tes.dart';
import '../../notifications/layanan_palsu.dart';

/// Kredit pembuat di bawah menu Profil.
void main() {
  late AppDatabase db;

  setUp(() => db = buatDatabaseTes());

  testWidgets('Profil menampilkan versi aplikasi dan nama pembuat tebal', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrideTes(db, LayananNotifikasiPalsu()),
        child: const SiputriApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(Teks.navProfil).last);
    await tester.pumpAndSettle();

    final pembuat = find.text(
      '${Teks.dibuatOleh}${Teks.namaPembuat}',
      findRichText: true,
    );
    await tester.scrollUntilVisible(pembuat, 200);
    expect(find.text('SIPUTRI versi $versiAplikasi'), findsOneWidget);
    expect(pembuat, findsOneWidget);

    // Hanya nama pembuat yang tebal.
    final widget = tester.widget(pembuat);
    final akar =
        (widget is Text ? widget.textSpan : (widget as RichText).text)
            as TextSpan;
    TextSpan? nama;
    akar.visitChildren((span) {
      if (span is TextSpan && span.text == Teks.namaPembuat) nama = span;
      return nama == null;
    });
    expect(nama, isNotNull);
    expect(nama!.style?.fontWeight, FontWeight.w700);

    // Kredit berada di bawah kartu menu (baris Keluar).
    expect(
      tester.getTopLeft(pembuat).dy,
      greaterThan(tester.getBottomLeft(find.text(Teks.keluar).last).dy),
    );
    await bongkar(tester, db);
  });
}
