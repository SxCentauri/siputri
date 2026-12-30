import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/features/beranda/beranda_page.dart';
import 'package:siputri/features/beranda/kartu_hari_ini.dart';
import 'package:siputri/features/catat/catat_selesai_page.dart';

import '../bantuan_tes.dart';

/// Beranda dengan jadwal mingguan dan harian saat haid.
/// waktuTes = Kamis 10 Desember 2026 pukul 09:00 WIB.
void main() {
  void layarTinggi(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  JadwalRepository repo(db) =>
      JadwalRepository(db, waktuSekarang: () => waktuTes);

  testWidgets('bukan hari minum: tanpa Kartu hari ini, tampil minum '
      'berikutnya', (tester) async {
    layarTinggi(tester);
    final db = buatDatabaseTes();
    await repo(db).buatJadwal(jam: '07:00', hariMinggu: 1);

    await pasangHalaman(tester, db, const BerandaPage());

    expect(find.text(Teks.jadwalHariIni), findsNothing);
    expect(
      find.text(Teks.minumBerikutnya('Senin, 14 Desember')),
      findsOneWidget,
    );
    // Kartu berry: jam dan hari minum berikutnya.
    expect(find.text('Senin, 14 Desember'), findsOneWidget);
    expect(find.text(Teks.judulPilihHariMinum), findsNothing);

    await bongkar(tester, db);
  });

  testWidgets('hari minum: Kartu hari ini tampil', (tester) async {
    layarTinggi(tester);
    final db = buatDatabaseTes();
    await repo(db).buatJadwal(jam: '19:00', hariMinggu: 4);

    await pasangHalaman(tester, db, const BerandaPage());

    expect(find.text(Teks.jadwalHariIni), findsOneWidget);
    expect(find.textContaining('Minum berikutnya'), findsNothing);

    await bongkar(tester, db);
  });

  testWidgets('saat haid: kejadian harian walau bukan hari minum', (
    tester,
  ) async {
    layarTinggi(tester);
    final db = buatDatabaseTes();
    await repo(db).buatJadwal(jam: '19:00', hariMinggu: 1);
    await sisipkanHaidTes(
      db,
      mulai: '2026-12-09',
      dicatat: DateTime.utc(2026, 12, 9, 1),
    );

    await pasangHalaman(tester, db, const BerandaPage());

    expect(
      find.descendant(
        of: find.byType(KartuHariIni),
        matching: find.text('19:00'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Minum berikutnya'), findsNothing);

    await bongkar(tester, db);
  });

  testWidgets('pengguna lama tanpa hari: kartu pilih hari di Beranda', (
    tester,
  ) async {
    layarTinggi(tester);
    final db = buatDatabaseTes();
    await repo(db).buatJadwal(jam: '07:00', tanggalMulai: '2026-12-01');

    await pasangHalaman(tester, db, const BerandaPage());

    expect(find.text(Teks.judulPilihHariMinum), findsOneWidget);
    expect(find.text(Teks.isiPilihHariBanyakJadwal), findsNothing);
    // Tanpa hari dan tanpa haid: belum ada kejadian.
    expect(find.text(Teks.pilihHariDulu), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('chip-hari-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, Teks.simpan));
    await tester.pumpAndSettle();

    expect(find.text(Teks.judulPilihHariMinum), findsNothing);
    expect(find.text(Teks.jadwalHariIni), findsOneWidget);
    final semua = await db.select(db.jadwal).get();
    // Jadwal lama ditutup kemarin; jadwal baru Kamis mulai hari ini.
    expect(
      semua.map((j) => (j.hariMinggu, j.tanggalMulai, j.tanggalSelesai)),
      unorderedEquals([
        (null, '2026-12-01', '2026-12-09'),
        (4, '2026-12-10', null),
      ]),
    );

    await bongkar(tester, db);
  });

  testWidgets('layar Tercatat menyebut pengingat berikutnya minggu depan', (
    tester,
  ) async {
    final db = buatDatabaseTes();
    await repo(db).buatJadwal(jam: '07:00', hariMinggu: 4);

    await pasangHalaman(tester, db, const CatatSelesaiPage());

    expect(
      find.text(Teks.catatBerikutnya('07:00', 'Kamis, 17 Desember')),
      findsOneWidget,
    );

    await bongkar(tester, db);
  });
}
