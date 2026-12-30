import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/features/beranda/beranda_page.dart';
import 'package:siputri/features/beranda/kartu_hari_ini.dart';

import '../bantuan_tes.dart';

/// "Pengingat berikutnya" tidak basi: kejadian yang sudah dicatat
/// dilewati, dan kartu dihitung ulang saat waktu berjalan.
/// 10 Desember 2026 adalah hari Kamis. Jam ditulis dalam WIB (UTC+7).
void main() {
  late AppDatabase db;
  late DateTime sekarang;

  setUp(() => db = buatDatabaseTes());

  DateTime wib(int hari, int jam, int menit) =>
      DateTime.utc(2026, 12, hari, jam - 7, menit);

  JadwalRepository repo() =>
      JadwalRepository(db, waktuSekarang: () => sekarang);

  Future<void> pasangBeranda(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pasangHalaman(tester, db, const BerandaPage(), jam: () => sekarang);
  }

  /// Jam HP maju ke [tujuan] sambil layar tetap terbuka.
  Future<void> majuKe(WidgetTester tester, DateTime tujuan) async {
    final lama = tujuan.difference(sekarang);
    sekarang = tujuan;
    await tester.pump(lama);
    await tester.pumpAndSettle();
  }

  void kartuMenampilkan(String jam, String kapan) {
    final kartu = find.byKey(const Key('kartu-pengingat-berikutnya'));
    for (final teks in [jam, kapan]) {
      expect(
        find.descendant(of: kartu, matching: find.text(teks)),
        findsOneWidget,
        reason: teks,
      );
    }
  }

  testWidgets('sesudah mencatat 00:05 hari ini, Beranda dan layar Tercatat '
      'menyebut minggu depan', (tester) async {
    sekarang = wib(10, 0, 2);
    await repo().buatJadwal(jam: '00:05', hariMinggu: 4);
    await pasangBeranda(tester);
    kartuMenampilkan('00:05', Teks.hariIni);

    await tester.tap(find.widgetWithText(FilledButton, Teks.sudahMinum));
    await tester.pumpAndSettle();
    expect(
      find.text(Teks.catatBerikutnya('00:05', 'Kamis, 17 Desember')),
      findsOneWidget,
    );

    await tester.tap(find.text(Teks.kembaliKeBeranda));
    await tester.pumpAndSettle();
    kartuMenampilkan('00:05', 'Kamis, 17 Desember');
    await bongkar(tester, db);
  });

  testWidgets('saat haid, sesudah mencatat hari ini berikutnya besok', (
    tester,
  ) async {
    sekarang = wib(10, 18, 0);
    final id = await repo().buatJadwal(jam: '19:00', hariMinggu: 1);
    await sisipkanHaidTes(db, mulai: '2026-12-10', dicatat: wib(10, 8, 0));
    await pasangBeranda(tester);
    kartuMenampilkan('19:00', Teks.hariIni);

    // Dicatat dari tempat lain (mis. tombol notifikasi): kartu ikut berganti.
    await LogMinumRepository(
      db,
      waktuSekarang: () => sekarang,
    ).catatDiminum(jadwalId: id, tanggalTerjadwal: '2026-12-10');
    await tester.pumpAndSettle();
    kartuMenampilkan('19:00', Teks.besok);
    await bongkar(tester, db);
  });

  testWidgets('waktu melewati jam kejadian saat Beranda terbuka', (
    tester,
  ) async {
    sekarang = wib(10, 18, 58);
    await repo().buatJadwal(jam: '19:00', hariMinggu: 4);
    await pasangBeranda(tester);
    kartuMenampilkan('19:00', Teks.hariIni);

    // Pada menit yang sama kejadian masih dihitung.
    await majuKe(tester, wib(10, 19, 0));
    kartuMenampilkan('19:00', Teks.hariIni);

    await majuKe(tester, wib(10, 19, 1));
    kartuMenampilkan('19:00', 'Kamis, 17 Desember');
    await bongkar(tester, db);
  });

  testWidgets('lintas hari: Besok menjadi Hari ini, kartu hari ini muncul', (
    tester,
  ) async {
    sekarang = wib(10, 23, 58);
    await repo().buatJadwal(jam: '07:00', hariMinggu: 5);
    await pasangBeranda(tester);
    kartuMenampilkan('07:00', Teks.besok);
    expect(find.text(Teks.jadwalHariIni), findsNothing);

    await majuKe(tester, wib(11, 0, 0));
    kartuMenampilkan('07:00', Teks.hariIni);
    expect(
      find.descendant(
        of: find.byType(KartuHariIni),
        matching: find.text('07:00'),
      ),
      findsOneWidget,
    );
    await bongkar(tester, db);
  });

  testWidgets('lintas hari saat haid belum ditutup: kejadian harian hari '
      'baru ikut tampil', (tester) async {
    sekarang = wib(10, 23, 58);
    await repo().buatJadwal(jam: '19:00', hariMinggu: 1);
    await sisipkanHaidTes(db, mulai: '2026-12-10', dicatat: wib(10, 8, 0));
    await pasangBeranda(tester);

    await majuKe(tester, wib(11, 0, 0));
    kartuMenampilkan('19:00', Teks.hariIni);
    expect(find.text(Teks.jadwalHariIniHaid(2)), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(KartuHariIni),
        matching: find.text('19:00'),
      ),
      findsOneWidget,
    );
    await bongkar(tester, db);
  });

  testWidgets('jadwal diubah sesudah dicatat: kejadian baru hari ini tampil', (
    tester,
  ) async {
    sekarang = wib(10, 9, 0);
    final id = await repo().buatJadwal(jam: '10:00', hariMinggu: 4);
    await LogMinumRepository(
      db,
      waktuSekarang: () => sekarang,
    ).catatDiminum(jadwalId: id, tanggalTerjadwal: '2026-12-10');
    await pasangBeranda(tester);
    kartuMenampilkan('10:00', 'Kamis, 17 Desember');

    await repo().ubahJam(jadwalId: id, jamBaru: '20:00');
    await tester.pumpAndSettle();
    kartuMenampilkan('20:00', Teks.hariIni);

    // Timer mengikuti jadwal yang baru.
    await majuKe(tester, wib(10, 20, 1));
    kartuMenampilkan('20:00', 'Kamis, 17 Desember');
    await bongkar(tester, db);
  });
}
