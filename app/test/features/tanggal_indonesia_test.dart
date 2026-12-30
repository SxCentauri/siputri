import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/profil_pengguna_repository.dart';
import 'package:siputri/main.dart';

import '../bantuan_tes.dart';
import '../data/remote/server_palsu.dart';
import '../notifications/layanan_palsu.dart';

/// Teks bawaan Flutter berbahasa Indonesia, diperiksa lewat
/// aplikasi utuh agar pengaturan bahasa di main.dart ikut teruji.
/// Hari ini menurut waktuTes: Kamis, 10 Desember 2026.
void main() {
  late AppDatabase db;

  setUp(() => db = buatDatabaseTes());

  Future<void> pasang(WidgetTester tester, {double skala = 1}) async {
    tester.view.physicalSize = const Size(360 * 3, 690 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = skala;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await ProfilPenggunaRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).simpanPernahHaid(penggunaTes.id, true);
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00', hariMinggu: 4);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrideTes(db, LayananNotifikasiPalsu()),
        child: const SiputriApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> ketuk(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Future<void> bukaPemilihTanggal(WidgetTester tester) async {
    await tester.scrollUntilVisible(find.text(Teks.sayaSedangHaid), 200);
    await ketuk(tester, find.text(Teks.sayaSedangHaid));
    await ketuk(
      tester,
      find.textContaining('10 Des 2026', findRichText: true).last,
    );
    expect(find.byType(DatePickerDialog), findsOneWidget);
  }

  Future<void> bukaPemilihJam(WidgetTester tester) async {
    await ketuk(tester, find.text(Teks.navJadwal).last);
    await tester.scrollUntilVisible(find.text(Teks.jamMinum).first, 200);
    await ketuk(tester, find.text(Teks.jamMinum).first);
    // Pada huruf besar, tombol ada di bawah batas layar formulir.
    await tester.scrollUntilVisible(
      find.text(Teks.pilihJam),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await ketuk(tester, find.text(Teks.pilihJam));
    expect(find.byType(TimePickerDialog), findsOneWidget);
  }

  Finder diDialog(Type dialog, Finder isi) =>
      find.descendant(of: find.byType(dialog), matching: isi);

  testWidgets('pemilih tanggal haid berbahasa Indonesia', (tester) async {
    final semantik = tester.ensureSemantics();
    await pasang(tester);
    await bukaPemilihTanggal(tester);

    Finder isi(String teks) => diDialog(DatePickerDialog, find.text(teks));
    expect(isi('Kam, 10 Des'), findsOneWidget);
    expect(isi('Desember 2026'), findsOneWidget);
    expect(isi(Teks.pilihTanggalMulaiHaid), findsOneWidget);
    expect(isi('Batal'), findsOneWidget);
    expect(isi('OK'), findsOneWidget);
    // Minggu dimulai hari Senin, sama dengan kalender lain di aplikasi.
    final senin = tester.getCenter(isi('7'));
    final minggu = tester.getCenter(isi('6'));
    expect(senin.dx, lessThan(minggu.dx));
    expect(senin.dy, greaterThan(minggu.dy));

    // Dibaca pembaca layar.
    expect(
      find.bySemanticsLabel(RegExp('Kamis, 10 Desember 2026')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Bulan sebelumnya'));
    await tester.pumpAndSettle();
    expect(isi('November 2026'), findsOneWidget);

    // Tidak ada nama hari atau bulan bahasa Inggris.
    final inggris = RegExp(
      'December|Dec\\b|Thursday|Thu\\b|Cancel|Previous|Next',
    );
    expect(
      diDialog(DatePickerDialog, find.textContaining(inggris)),
      findsNothing,
    );
    expect(find.bySemanticsLabel(inggris), findsNothing);

    // Hasil pilihan tetap benar.
    await tester.tap(isi('30'));
    await tester.tap(isi('OK'));
    await tester.pumpAndSettle();
    expect(find.text('30 Nov 2026', findRichText: true), findsOneWidget);
    semantik.dispose();
    await bongkar(tester, db);
  });

  testWidgets('pemilih jam: 24 jam dengan titik dua, label Indonesia', (
    tester,
  ) async {
    await pasang(tester);
    await bukaPemilihJam(tester);
    expect(diDialog(TimePickerDialog, find.text(':')), findsOneWidget);
    expect(diDialog(TimePickerDialog, find.text('.')), findsNothing);
    expect(
      find.byTooltip('Beralih ke mode input teks'),
      findsOneWidget,
      reason: 'tooltip bawaan berbahasa Indonesia',
    );
    await bongkar(tester, db);
  });

  testWidgets('pemilih tanggal dan jam tidak meluap pada huruf 130%', (
    tester,
  ) async {
    await pasang(tester, skala: 1.3);
    await bukaPemilihTanggal(tester);
    expect(tester.takeException(), isNull);
    await tester.tap(diDialog(DatePickerDialog, find.text('Batal')));
    await tester.pumpAndSettle();
    await ketuk(tester, find.text(Teks.batal));
    await bukaPemilihJam(tester);
    expect(tester.takeException(), isNull);
    await bongkar(tester, db);
  });

  testWidgets('nama hari dan bulan buatan sendiri sama dengan bawaan', (
    tester,
  ) async {
    await pasang(tester);
    final bahasa = MaterialLocalizations.of(
      tester.element(find.byType(Scaffold).first),
    );
    // Satu tanggal di setiap bulan 2026, dan tujuh hari berurutan.
    for (final tanggal in [
      for (var bulan = 1; bulan <= 12; bulan++) DateTime(2026, bulan, 5),
      for (var hari = 7; hari <= 13; hari++) DateTime(2026, 12, hari),
    ]) {
      final teks =
          '${tanggal.year}-${'${tanggal.month}'.padLeft(2, '0')}-'
          '${'${tanggal.day}'.padLeft(2, '0')}';
      expect(
        bahasa.formatFullDate(tanggal),
        '${Teks.tanggalDenganHari(teks)} ${tanggal.year}',
      );
      expect(bahasa.formatShortDate(tanggal), Teks.tanggalSingkat(teks));
      expect(
        bahasa.formatMonthYear(tanggal),
        Teks.judulBulan(tanggal.year, tanggal.month),
      );
      expect(
        bahasa.formatMediumDate(tanggal),
        startsWith(Teks.namaHariSingkat[tanggal.weekday - 1]),
      );
    }
    await bongkar(tester, db);
  });
}
