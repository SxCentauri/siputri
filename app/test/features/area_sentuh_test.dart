import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/ikon_siputri.dart';
import 'package:siputri/core/komponen.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/core/tema.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/features/auth/masuk_page.dart';
import 'package:siputri/features/riwayat/riwayat_page.dart';

import '../bantuan_tes.dart';

/// Area sentuh minimal 48 dp pada pemakai utama
/// [UkuranSiputri.areaSentuh], dengan huruf 130% di HP kecil.
void main() {
  late AppDatabase db;

  setUp(() => db = buatDatabaseTes());

  void hpKecilHurufBesar(WidgetTester tester) {
    tester.view.physicalSize = const Size(360 * 3, 690 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  /// Setiap pilihan pil segmen setinggi minimal 48 dp dan muat di layar.
  void pilSegmenCukup(WidgetTester tester) {
    final segmen = find.byType(ToggleSegmen);
    expect(segmen, findsOneWidget);
    final pilihan = find.descendant(of: segmen, matching: find.byType(InkWell));
    expect(pilihan, findsNWidgets(2));
    for (final e in pilihan.evaluate()) {
      final ukuran = tester.getSize(find.byWidget(e.widget));
      expect(ukuran.height, greaterThanOrEqualTo(48));
    }
    final kotak = tester.getRect(segmen);
    expect(kotak.left, greaterThanOrEqualTo(0));
    expect(kotak.right, lessThanOrEqualTo(360));
  }

  test('areaSentuh 48 dp', () {
    expect(UkuranSiputri.areaSentuh, 48);
  });

  testWidgets('pil Masuk/Daftar 48 dp, huruf 130% tanpa luapan', (
    tester,
  ) async {
    hpKecilHurufBesar(tester);
    await pasangHalaman(tester, db, const MasukPage());
    expect(tester.takeException(), isNull);
    pilSegmenCukup(tester);
    // Tombol Masuk tetap di layar setelah digulir: pil yang lebih tinggi
    // tidak mendorong isi keluar dari halaman yang bisa digulir.
    final tombol = find.widgetWithText(FilledButton, Teks.tombolMasuk);
    await tester.ensureVisible(tombol);
    await tester.pumpAndSettle();
    expect(tester.getRect(tombol).bottom, lessThanOrEqualTo(690));
    await bongkar(tester, db);
  });

  testWidgets('pil Minggu ini/Bulan ini di Rekap 48 dp, huruf 130%', (
    tester,
  ) async {
    hpKecilHurufBesar(tester);
    // Rekap baru menampilkan pil bila sudah ada jadwal.
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00', hariMinggu: 4);
    await pasangHalaman(tester, db, const Scaffold(body: RiwayatPage()));
    expect(tester.takeException(), isNull);
    pilSegmenCukup(tester);
    await tester.tap(find.text(Teks.bulanIni));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await bongkar(tester, db);
  });

  testWidgets('TombolBulat bawaan 48 dp', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: TombolBulat(
            ikon: IkonSiputri.kembali,
            label: 'Kembali',
            saatDitekan: () {},
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(TombolBulat)), const Size.square(48));
  });
}
