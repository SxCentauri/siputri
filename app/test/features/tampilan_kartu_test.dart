import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/komponen.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/data/local/profil_pengguna_repository.dart';
import 'package:siputri/features/beranda/beranda_page.dart';
import 'package:siputri/features/jadwal/form_jadwal_page.dart';
import 'package:siputri/main.dart';

import '../bantuan_tes.dart';
import '../data/remote/server_palsu.dart';
import '../notifications/layanan_palsu.dart';

/// Tes tampilan kartu Beranda dan Rekap: teks kartu pengingat tidak tertimpa
/// hiasan, kartu tanpa jadwal, angka persen di dalam cincin, dan kartu haid
/// pada tiga keadaan "Sudah pernah haid?". waktuTes = Kamis 10 Des 2026.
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

  void layarTinggi(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  /// Lingkaran tablet hiasan: pusat (82, 70) jari 30 di kotak 150 x 150.
  Rect lingkaranTablet(WidgetTester tester) {
    final kotak = tester.getRect(find.byKey(const Key('hiasan-tablet')));
    final s = kotak.width / 150;
    return Rect.fromLTRB(
      kotak.left + 52 * s,
      kotak.top + 40 * s,
      kotak.left + 112 * s,
      kotak.top + 100 * s,
    );
  }

  /// Setiap teks di kartu berry tidak boleh menyentuh kotak lingkaran tablet.
  void teksTidakTertimpa(WidgetTester tester) {
    final tablet = lingkaranTablet(tester);
    final teks = find.descendant(
      of: find.byKey(const Key('kartu-pengingat-berikutnya')),
      matching: find.byType(Text),
    );
    expect(teks, findsWidgets);
    for (final e in teks.evaluate()) {
      final r = tester.getRect(find.byWidget(e.widget));
      // Tombol di bawah lingkaran boleh selebar kartu.
      if (r.top >= tablet.bottom) continue;
      expect(
        r.overlaps(tablet),
        isFalse,
        reason: '"${(e.widget as Text).data}" $r menabrak tablet $tablet',
      );
    }
  }

  testWidgets('kartu tanpa jadwal: teks tidak tertimpa hiasan pada huruf '
      '130%, tombol Atur jadwal membuka formulir', (tester) async {
    hpKecilHurufBesar(tester);
    await pasangHalaman(tester, db, const BerandaPage());
    expect(tester.takeException(), isNull);

    expect(find.text(Teks.berandaBelumAdaPengingat), findsOneWidget);
    teksTidakTertimpa(tester);

    final tombol = find.byKey(const Key('tombol-atur-jadwal'));
    expect(tester.getSize(tombol).height, greaterThanOrEqualTo(48));
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    expect(find.byType(FormJadwalPage), findsOneWidget);
    await bongkar(tester, db);
  });

  testWidgets('kartu dengan jadwal: jam dan hari tidak tertimpa hiasan', (
    tester,
  ) async {
    hpKecilHurufBesar(tester);
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '19:00', hariMinggu: 1);
    await pasangHalaman(tester, db, const BerandaPage());
    expect(tester.takeException(), isNull);
    expect(find.text('19:00'), findsOneWidget);
    expect(find.byKey(const Key('tombol-atur-jadwal')), findsNothing);
    teksTidakTertimpa(tester);
    await bongkar(tester, db);
  });

  group('angka 100% di dalam cincin pada huruf 130%', () {
    /// Jadwal Selasa yang sudah diminum 8 Des: kepatuhan minggu dan bulan
    /// ini 100%.
    Future<void> siapkan100Persen() async {
      final id = await JadwalRepository(
        db,
        waktuSekarang: () => waktuTes,
      ).buatJadwal(jam: '07:00', hariMinggu: 2, tanggalMulai: '2026-12-07');
      await LogMinumRepository(
        db,
        waktuSekarang: () => waktuTes,
      ).catatDiminum(jadwalId: id, tanggalTerjadwal: '2026-12-08');
    }

    /// Keempat sudut kotak teks "100%" berada di dalam lubang cincin.
    void angkaDiDalamCincin(WidgetTester tester) {
      final cincin = find.byType(CincinPersen);
      expect(cincin, findsWidgets);
      for (final e in cincin.evaluate()) {
        final w = e.widget as CincinPersen;
        final pusat = tester.getCenter(find.byWidget(w));
        final r = w.jari - w.tebal / 2;
        final angka = find.descendant(
          of: find.byWidget(w),
          matching: find.text('100%'),
        );
        expect(angka, findsOneWidget);
        final kotak = tester.getRect(angka);
        for (final sudut in [
          kotak.topLeft,
          kotak.topRight,
          kotak.bottomLeft,
          kotak.bottomRight,
        ]) {
          expect(
            (sudut - pusat).distance,
            lessThanOrEqualTo(r + 0.01),
            reason: 'sudut $sudut keluar dari lubang cincin r=$r',
          );
        }
      }
    }

    Future<void> pasangAplikasi(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrideTes(db, LayananNotifikasiPalsu()),
          child: const SiputriApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Beranda, Rekap Minggu ini, dan Rekap Bulan ini', (
      tester,
    ) async {
      hpKecilHurufBesar(tester);
      await siapkan100Persen();
      await pasangAplikasi(tester);

      await tester.scrollUntilVisible(find.text(Teks.mingguIni), 200);
      await tester.pumpAndSettle();
      angkaDiDalamCincin(tester);

      await tester.tap(find.text(Teks.navRekap).last);
      await tester.pumpAndSettle();
      angkaDiDalamCincin(tester);

      await tester.tap(find.text(Teks.bulanIni));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('100%'), 200);
      await tester.pumpAndSettle();
      angkaDiDalamCincin(tester);
      expect(tester.takeException(), isNull);
      await bongkar(tester, db);
    });
  });

  group('kartu haid pada tiga keadaan "Sudah pernah haid?", tanpa jadwal', () {
    Future<void> siapkanProfil(bool? jawaban) async {
      if (jawaban == null) return;
      await ProfilPenggunaRepository(
        db,
        waktuSekarang: () => waktuTes,
      ).simpanPernahHaid(penggunaTes.id, jawaban);
    }

    for (final (jawaban, nama) in [
      (true, 'Sudah'),
      (false, 'Belum'),
      (null, 'kosong'),
    ]) {
      testWidgets(nama, (tester) async {
        layarTinggi(tester);
        await siapkanProfil(jawaban);
        await pasangHalaman(tester, db, const BerandaPage());

        // Tanpa jadwal: kartu berry mengajak mengatur jadwal.
        expect(find.byKey(const Key('tombol-atur-jadwal')), findsOneWidget);
        final kalender = find.text(Teks.kalenderHaid);
        final tanya = find.text(Teks.sudahPernahHaid);
        switch (jawaban) {
          case true:
            expect(kalender, findsOneWidget);
            expect(tanya, findsNothing);
            expect(find.text(Teks.sayaSedangHaid), findsOneWidget);
          case false:
            expect(kalender, findsNothing);
            expect(tanya, findsNothing);
          case null:
            expect(kalender, findsNothing);
            expect(tanya, findsOneWidget);
        }
        await bongkar(tester, db);
      });
    }
  });

  test('kalimat kartu 4f dan Profil tidak menyebut siapa yang melihat '
      'jawaban', () {
    for (final kalimat in [
      Teks.keteranganPernahHaid,
      Teks.keteranganPernahHaidBeranda,
      Teks.keteranganPernahHaidProfil,
    ]) {
      expect(kalimat, isNot(contains('peneliti')));
      expect(kalimat, isNot(contains('dilihat')));
    }
  });
}
