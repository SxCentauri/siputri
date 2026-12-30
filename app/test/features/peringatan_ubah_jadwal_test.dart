import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/features/jadwal/jadwal_page.dart';

import '../bantuan_tes.dart';

/// Peringatan sebelum mengubah jadwal yang hari ini sudah dicatat.
/// waktuTes = Kamis 10 Desember 2026 pukul 09:00 WIB.
void main() {
  late AppDatabase db;
  late JadwalRepository repo;

  setUp(() {
    db = buatDatabaseTes();
    repo = JadwalRepository(db, waktuSekarang: () => waktuTes);
  });

  final peringatan = find.text(
    'Hari ini sudah kamu catat minum. Bila jam/hari diubah, catatan hari '
    'ini tidak dihitung lagi. Tetap simpan?',
  );
  final batal = find.widgetWithText(TextButton, 'Batal');
  final tetapSimpan = find.widgetWithText(FilledButton, 'Tetap simpan');

  Future<String> buat(String jam, int? hari) =>
      repo.buatJadwal(jam: jam, hariMinggu: hari, tanggalMulai: '2026-12-01');

  Future<void> catat(String id, String tanggal) => LogMinumRepository(
    db,
    waktuSekarang: () => waktuTes,
  ).catatDiminum(jadwalId: id, tanggalTerjadwal: tanggal);

  Future<void> pasang(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pasangHalaman(tester, db, const JadwalPage());
  }

  Future<void> ketuk(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Finder chip(int hari) => find.byKey(ValueKey('chip-hari-$hari'));
  final simpanHari = find.byKey(const Key('simpan-hari-minum'));
  final simpanFormulir = find.widgetWithText(FilledButton, Teks.simpan);

  Future<int> jumlahJadwal() async => (await db.select(db.jadwal).get()).length;

  testWidgets('ganti hari sesudah dicatat: Batal tidak mengubah apa pun, '
      'Tetap simpan mengubah', (tester) async {
    await catat(await buat('07:00', 4), '2026-12-10');
    await pasang(tester);

    await ketuk(tester, chip(5));
    await ketuk(tester, simpanHari);
    expect(peringatan, findsOneWidget);
    await ketuk(tester, batal);
    expect(peringatan, findsNothing);
    expect(await jumlahJadwal(), 1);
    // Pilihan tidak hilang dan bisa disimpan lagi.
    expect(find.text(Teks.hariMinumBelumDisimpan), findsOneWidget);

    await ketuk(tester, simpanHari);
    await ketuk(tester, tetapSimpan);
    expect(find.text(Teks.hariMinumDiubah), findsOneWidget);
    expect(await jumlahJadwal(), 2);
    // Catatan lama tetap ada.
    expect(await db.select(db.logMinum).get(), hasLength(1));
    await bongkar(tester, db);
  });

  testWidgets('menutup dialog dengan tombol kembali sama dengan Batal', (
    tester,
  ) async {
    await catat(await buat('07:00', 4), '2026-12-10');
    await pasang(tester);
    await ketuk(tester, chip(5));
    await ketuk(tester, simpanHari);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(peringatan, findsNothing);
    expect(await jumlahJadwal(), 1);
    expect(tester.widget<FilledButton>(simpanHari).onPressed, isNotNull);
    await bongkar(tester, db);
  });

  testWidgets('formulir: peringatan hanya bila jam atau hari berubah', (
    tester,
  ) async {
    await catat(await buat('07:00', 4), '2026-12-10');
    await pasang(tester);

    // Disimpan tanpa perubahan: tidak ada peringatan.
    await ketuk(tester, find.text(Teks.jamMinum));
    await ketuk(tester, simpanFormulir);
    expect(peringatan, findsNothing);
    expect(await jumlahJadwal(), 1);

    // Jam diubah ke 19:30.
    await ketuk(tester, find.text(Teks.jamMinum));
    await ketuk(tester, find.text(Teks.pilihJam));
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '19');
    await tester.enterText(find.byType(TextField).at(1), '30');
    await tester.tap(find.text(Teks.ok));
    await tester.pumpAndSettle();
    await ketuk(tester, simpanFormulir);
    expect(peringatan, findsOneWidget);

    // Batal: formulir tetap terbuka dengan jam pilihan.
    await ketuk(tester, batal);
    expect(find.text(Teks.judulUbahJam), findsOneWidget);
    expect(find.text('19:30'), findsOneWidget);
    expect(await jumlahJadwal(), 1);

    await ketuk(tester, simpanFormulir);
    await ketuk(tester, tetapSimpan);
    expect(find.text(Teks.jamDiubah), findsOneWidget);
    expect(await jumlahJadwal(), 2);
    await bongkar(tester, db);
  });

  testWidgets('belum dicatat hari ini (hanya minggu lalu): tanpa peringatan', (
    tester,
  ) async {
    await catat(await buat('07:00', 4), '2026-12-03');
    await pasang(tester);
    await ketuk(tester, chip(5));
    await ketuk(tester, simpanHari);
    expect(peringatan, findsNothing);
    expect(await jumlahJadwal(), 2);
    await bongkar(tester, db);
  });

  testWidgets('kejadian harian saat haid yang sudah dicatat: diperingatkan', (
    tester,
  ) async {
    await sisipkanHaidTes(
      db,
      mulai: '2026-12-09',
      dicatat: DateTime.utc(2026, 12, 9, 1),
    );
    await catat(await buat('07:00', 1), '2026-12-10');
    await pasang(tester);
    await ketuk(tester, chip(5));
    await ketuk(tester, simpanHari);
    expect(peringatan, findsOneWidget);
    await ketuk(tester, batal);
    await bongkar(tester, db);
  });

  testWidgets('catatan hari ini yang memang sudah tidak dihitung: tanpa '
      'peringatan', (tester) async {
    // Dicatat saat haid, lalu catatan haidnya dihapus: hari ini (Kamis)
    // bukan hari minum jadwal Senin.
    await catat(await buat('07:00', 1), '2026-12-10');
    await pasang(tester);
    await ketuk(tester, chip(5));
    await ketuk(tester, simpanHari);
    expect(peringatan, findsNothing);
    expect(await jumlahJadwal(), 2);
    await bongkar(tester, db);
  });

  testWidgets('kartu pilih hari: jadwal lain yang akan dihentikan sudah '
      'dicatat', (tester) async {
    await buat('07:00', 4);
    await catat(await buat('19:00', 4), '2026-12-10');
    await pasang(tester);
    expect(find.text(Teks.judulPilihHariMinum), findsOneWidget);

    await ketuk(tester, simpanFormulir);
    expect(peringatan, findsOneWidget);
    await ketuk(tester, batal);
    expect(find.text(Teks.judulPilihHariMinum), findsOneWidget);

    await ketuk(tester, simpanFormulir);
    await ketuk(tester, tetapSimpan);
    expect(find.text(Teks.judulPilihHariMinum), findsNothing);
    await bongkar(tester, db);
  });

  testWidgets('kartu pilih hari: jadwal yang dicatat tidak berubah, tanpa '
      'peringatan', (tester) async {
    // Yang pertama (urut jam) dipertahankan dengan jam dan hari yang sama.
    await catat(await buat('07:00', 4), '2026-12-10');
    await buat('19:00', 4);
    await pasang(tester);
    await ketuk(tester, simpanFormulir);
    expect(peringatan, findsNothing);
    expect(find.text(Teks.judulPilihHariMinum), findsNothing);
    await bongkar(tester, db);
  });

  testWidgets('peringatan tidak meluap pada layar kecil dengan huruf 130%', (
    tester,
  ) async {
    await catat(await buat('07:00', 4), '2026-12-10');
    tester.view.physicalSize = const Size(360 * 3, 690 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pasangHalaman(tester, db, const JadwalPage());
    await ketuk(tester, chip(5));
    await ketuk(tester, simpanHari);
    expect(tester.takeException(), isNull);
    expect(peringatan, findsOneWidget);
    for (final tombol in [batal, tetapSimpan]) {
      expect(tester.getSize(tombol).height, greaterThanOrEqualTo(48));
    }
    await ketuk(tester, batal);
    await bongkar(tester, db);
  });
}
