import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/features/jadwal/jadwal_page.dart';

import '../bantuan_tes.dart';

void main() {
  late AppDatabase db;
  late JadwalRepository repo;

  setUp(() {
    db = buatDatabaseTes();
    repo = JadwalRepository(db, waktuSekarang: () => waktuTes);
  });

  testWidgets('keadaan kosong menampilkan ajakan dan tombol tambah', (
    tester,
  ) async {
    await pasangHalaman(tester, db, const JadwalPage());

    expect(find.text('Belum ada pengingat'), findsOneWidget);
    expect(find.text('Tambah pengingat'), findsOneWidget);

    await bongkar(tester, db);
  });

  Finder chip(int hari) => find.byKey(ValueKey('chip-hari-$hari'));

  testWidgets('tambah jadwal: pilih hari dulu, lalu jadwal mingguan tampil', (
    tester,
  ) async {
    await pasangHalaman(tester, db, const JadwalPage());

    await tester.tap(find.text(Teks.tambahPengingat));
    await tester.pumpAndSettle();
    expect(find.text(Teks.judulTambahJadwal), findsOneWidget);
    expect(find.text('07:00'), findsOneWidget, reason: 'jam bawaan');

    // Belum memilih hari: Simpan tidak bisa ditekan.
    expect(find.byKey(const Key('pilih-hari-dulu')), findsOneWidget);
    final simpan = find.widgetWithText(FilledButton, Teks.simpan);
    expect(tester.widget<FilledButton>(simpan).onPressed, isNull);

    // Pemilih jam berbahasa Indonesia dan bisa dibatalkan.
    await tester.tap(find.text(Teks.pilihJam));
    await tester.pumpAndSettle();
    expect(find.text(Teks.pemilihJamJudul), findsOneWidget);
    await tester.tap(find.text(Teks.batal));
    await tester.pumpAndSettle();

    // Kamis (hari ini menurut waktuTes).
    await tester.ensureVisible(chip(4));
    await tester.tap(chip(4));
    await tester.pumpAndSettle();
    await tester.ensureVisible(simpan);
    await tester.tap(simpan);
    await tester.pumpAndSettle();

    expect(find.text(Teks.pengingatDisimpan), findsOneWidget);
    expect((await repo.semuaJadwal()).single.hariMinggu, 4);
    expect(find.text(Teks.hariMinum), findsOneWidget);
    expect(find.text(Teks.hariMinumKeterangan), findsOneWidget);
    // Tiga jadwal berikutnya: hari ini, lalu Kamis-Kamis berikutnya.
    expect(find.text(Teks.hariIni), findsOneWidget);
    expect(find.text(Teks.jenisMingguan), findsNWidgets(2));
    expect(
      find.bySemanticsLabel(RegExp('Kamis, 17 Desember, 07:00')),
      findsOneWidget,
    );
    // Satu jadwal aktif: tidak ada tombol tambah lagi.
    expect(find.text(Teks.tambahPengingat), findsNothing);

    await bongkar(tester, db);
  });

  testWidgets('hari terpilih ditandai selain warna dan target 48 dp', (
    tester,
  ) async {
    final pegangan = tester.ensureSemantics();
    await repo.buatJadwal(jam: '07:00', hariMinggu: 3);
    await pasangHalaman(tester, db, const JadwalPage());

    final rabu = tester.getSemantics(chip(3));
    expect(rabu.label, 'Hari minum Rabu');
    expect(rabu.flagsCollection.isSelected, Tristate.isTrue);
    expect(
      tester.getSemantics(chip(4)).flagsCollection.isSelected,
      Tristate.isFalse,
    );
    for (var hari = 1; hari <= 7; hari++) {
      final ukuran = tester.getSize(chip(hari));
      expect(ukuran.width, greaterThanOrEqualTo(48));
      expect(ukuran.height, greaterThanOrEqualTo(48));
    }

    pegangan.dispose();
    await bongkar(tester, db);
  });

  testWidgets('pilih hari lalu Simpan membuat tepat satu jadwal baru, '
      'riwayat tetap', (tester) async {
    await repo.buatJadwal(
      jam: '07:00',
      hariMinggu: 3,
      tanggalMulai: '2026-12-01',
    );
    await pasangHalaman(tester, db, const JadwalPage());
    final simpan = find.byKey(const Key('simpan-hari-minum'));
    bool simpanAktif() => tester.widget<FilledButton>(simpan).onPressed != null;

    // Hari sama dengan jadwal aktif: Simpan nonaktif.
    expect(simpanAktif(), isFalse);

    // Mengetuk beberapa chip hanya memilih; belum ada jadwal baru.
    for (final hari in [5, 6, 2, 3, 1, 5]) {
      await tester.tap(chip(hari));
      await tester.pumpAndSettle();
    }
    expect(await db.select(db.jadwal).get(), hasLength(1));
    expect(find.text(Teks.hariMinumBelumDisimpan), findsOneWidget);
    expect(
      tester.getSemantics(chip(5)).flagsCollection.isSelected,
      Tristate.isTrue,
    );

    // Kembali ke hari semula: Simpan nonaktif lagi.
    await tester.tap(chip(3));
    await tester.pumpAndSettle();
    expect(simpanAktif(), isFalse);

    await tester.tap(chip(5));
    await tester.pumpAndSettle();
    expect(simpanAktif(), isTrue);
    await tester.ensureVisible(simpan);
    await tester.pumpAndSettle();
    await tester.tap(simpan);
    await tester.pumpAndSettle();

    expect(find.text(Teks.hariMinumDiubah), findsOneWidget);
    expect(simpanAktif(), isFalse);
    final semua = await db.select(db.jadwal).get();
    // Tepat satu jadwal baru.
    expect(semua, hasLength(2));
    final lama = semua.firstWhere((j) => j.hariMinggu == 3);
    expect(lama.tanggalSelesai, '2026-12-09');
    final baru = semua.firstWhere((j) => j.hariMinggu == 5);
    expect(baru.tanggalMulai, '2026-12-10');
    expect(baru.jam, '07:00');

    await bongkar(tester, db);
  });

  testWidgets('pengguna lama dengan dua jadwal: kartu pilih hari', (
    tester,
  ) async {
    await repo.buatJadwal(jam: '07:00', tanggalMulai: '2026-12-01');
    await repo.buatJadwal(jam: '19:00', tanggalMulai: '2026-12-01');
    await pasangHalaman(tester, db, const JadwalPage());

    expect(find.text(Teks.judulPilihHariMinum), findsOneWidget);
    expect(find.text(Teks.isiPilihHariBanyakJadwal), findsOneWidget);
    final simpan = find.widgetWithText(FilledButton, Teks.simpan);
    expect(tester.widget<FilledButton>(simpan).onPressed, isNull);

    await tester.tap(chip(6));
    await tester.pumpAndSettle();
    await tester.ensureVisible(simpan);
    await tester.tap(simpan);
    await tester.pumpAndSettle();

    // Satu jadwal aktif tersisa: 07:00 hari Sabtu; yang lain ditutup kemarin.
    final aktif = (await db.select(db.jadwal).get())
        .where((j) => j.dihapusPada == null && j.tanggalSelesai == null)
        .toList();
    expect(aktif, hasLength(1));
    expect((aktif.single.jam, aktif.single.hariMinggu), ('07:00', 6));
    final ditutup = (await db.select(db.jadwal).get())
        .where((j) => j.tanggalSelesai == '2026-12-09')
        .map((j) => j.jam)
        .toSet();
    expect(ditutup, {'07:00', '19:00'});
    expect(find.text(Teks.judulPilihHariMinum), findsNothing);

    await bongkar(tester, db);
  });

  testWidgets('hapus meminta konfirmasi terlebih dahulu', (tester) async {
    await repo.buatJadwal(jam: '07:00', hariMinggu: 4);
    await pasangHalaman(tester, db, const JadwalPage());

    // Batal: jadwal tetap ada.
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus pengingat 07:00?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Jam minum'), findsOneWidget);
    expect(await repo.semuaJadwal(), hasLength(1));

    // Setuju: jadwal hilang dan keadaan kosong tampil.
    await tester.tap(find.byTooltip('Hapus'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.text('Belum ada pengingat'), findsOneWidget);
    expect(find.text('Pengingat dihapus.'), findsOneWidget);
    expect(await repo.semuaJadwal(), isEmpty);

    await bongkar(tester, db);
  });

  testWidgets('ubah jam menghasilkan satu jadwal aktif dengan jam baru', (
    tester,
  ) async {
    // Jadwal sudah berjalan sejak tanggal 1, jadi jadwal lama akan ditutup.
    await repo.buatJadwal(
      jam: '07:00',
      hariMinggu: 4,
      tanggalMulai: '2026-12-01',
    );
    await pasangHalaman(tester, db, const JadwalPage());

    await tester.tap(find.text('Jam minum'));
    await tester.pumpAndSettle();
    expect(find.text(Teks.judulUbahJam), findsOneWidget);
    expect(find.text(Teks.keteranganUbahJam), findsOneWidget);

    // Pilih 19:30 lewat mode ketik di pemilih jam.
    await tester.tap(find.text('Pilih jam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    final kolom = find.byType(TextField);
    await tester.enterText(kolom.at(0), '19');
    await tester.enterText(kolom.at(1), '30');
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('19:30'), findsOneWidget);

    final simpan = find.widgetWithText(FilledButton, Teks.simpan);
    await tester.ensureVisible(simpan);
    await tester.tap(simpan);
    await tester.pumpAndSettle();

    expect(find.text(Teks.jamDiubah), findsOneWidget);
    expect(find.text('19:30'), findsWidgets);
    expect(find.text('07:00'), findsNothing);
    expect(find.byTooltip('Hapus'), findsOneWidget, reason: 'satu kartu');

    // Di database: jadwal lama ditutup kemarin, bukan dihapus; hari tetap.
    final semua = await db.select(db.jadwal).get();
    expect(semua, hasLength(2));
    final lama = semua.firstWhere((j) => j.jam == '07:00');
    expect(lama.tanggalSelesai, '2026-12-09');
    expect(semua.firstWhere((j) => j.jam == '19:30').hariMinggu, 4);

    await bongkar(tester, db);
  });
}
