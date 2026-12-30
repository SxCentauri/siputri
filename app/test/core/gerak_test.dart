import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/gerak.dart';
import 'package:siputri/core/ilustrasi.dart';
import 'package:siputri/core/komponen.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/main.dart';

import '../bantuan_tes.dart';
import '../notifications/layanan_palsu.dart';

/// Tes gerak: token, "Hapus animasi", animasi berulang, dan
/// pumpAndSettle yang tidak menggantung.
void main() {
  late AppDatabase db;

  setUp(() => db = buatDatabaseTes());

  /// Menyalakan animasi berulang hanya untuk satu tes (bawaannya mati di
  /// semua tes, lihat test/flutter_test_config.dart).
  void nyalakanBerulang() {
    Gerak.berulangAktif = true;
    addTearDown(() => Gerak.berulangAktif = false);
  }

  void hapusAnimasi(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  void hpKecilHurufBesar(WidgetTester tester) {
    tester.view.physicalSize = const Size(360 * 3, 690 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> pasangAplikasi(WidgetTester tester, {bool masuk = true}) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: overrideTes(db, LayananNotifikasiPalsu(), masuk: masuk),
        child: const SiputriApp(),
      ),
    );
  }

  /// pumpAndSettle dengan batas 10 detik waktu tes: gagal, bukan
  /// menggantung, bila ada animasi yang tidak pernah berhenti.
  Future<void> tenang(WidgetTester tester) => tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 10),
  );

  /// Menggulir sampai tombol tampak di atas navigasi bawah.
  Future<void> tampakkan(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tenang(tester);
    final nav = find.byType(NavigasiBawah);
    if (nav.evaluate().isEmpty) return;
    final bawah = tester.getRect(nav).top;
    final dari = tester.getRect(f).bottom;
    if (dari > bawah) {
      await tester.drag(
        find.ancestor(of: f, matching: find.byType(Scrollable)).first,
        Offset(0, bawah - dari - 16),
      );
      await tenang(tester);
    }
  }

  test('token: tidak ada satu gerak yang melebihi 400 ms', () {
    for (final d in [
      Gerak.cepat,
      Gerak.sedang,
      Gerak.lambat,
      Gerak.tekan,
      Gerak.setengahPutaranMengapung,
      const TransisiHalamanGerak().transitionDuration,
    ]) {
      expect(d.inMilliseconds, lessThanOrEqualTo(3000));
    }
    for (final d in [Gerak.cepat, Gerak.sedang, Gerak.lambat, Gerak.tekan]) {
      expect(d.inMilliseconds, lessThanOrEqualTo(400));
    }
    expect(Gerak.cepat.inMilliseconds, 150);
    expect(Gerak.sedang.inMilliseconds, 250);
    expect(Gerak.lambat.inMilliseconds, 400);
    // Maskot: enam kali naik atau turun, genap agar diam di awal.
    expect(Gerak.jumlahGerakMengapung, 6);
    expect(Gerak.jumlahGerakMengapung.isEven, isTrue);
    // Jeda berurutan: 40 sampai 60 ms.
    expect(Gerak.jedaBerurutan.inMilliseconds, inInclusiveRange(40, 60));
  });

  testWidgets('Hapus animasi: Mulai langsung di keadaan akhir dan tanpa '
      'animasi berulang', (tester) async {
    nyalakanBerulang();
    hapusAnimasi(tester);
    await pasangAplikasi(tester, masuk: false);
    // Bingkai pertama setelah data sesi terbaca.
    await tester.pump();
    await tester.pump();
    expect(find.text(Teks.mulaiJudul), findsOneWidget);

    // Semua elemen yang biasanya memudar masuk sudah penuh.
    for (final e in find.byType(FadeTransition).evaluate()) {
      expect((e.widget as FadeTransition).opacity.value, 1);
    }
    // Pop logo langsung di skala akhir.
    final skala = find.descendant(
      of: find.byType(MunculPop),
      matching: find.byType(Transform),
    );
    for (final e in skala.evaluate()) {
      expect((e.widget as Transform).transform.getMaxScaleOnAxis(), 1);
    }
    // Tidak ada bingkai yang terus dijadwalkan (maskot diam).
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await bongkar(tester, db);
  });

  testWidgets('tanpa Hapus animasi: maskot mengapung enam kali lalu diam, '
      'dan bergerak lagi saat layar dibuka ulang', (tester) async {
    nyalakanBerulang();
    double geser() => tester
        .widget<FractionalTranslation>(
          find.descendant(
            of: find.byType(Mengapung),
            matching: find.byType(FractionalTranslation),
          ),
        )
        .translation
        .dy;
    Widget layar(Key kunci) => MaterialApp(
      home: Center(
        child: Mengapung(key: kunci, child: const Maskot()),
      ),
    );

    await tester.pumpWidget(layar(const ValueKey(1)));
    await tester.pump(const Duration(milliseconds: 900));
    expect(geser(), lessThan(0), reason: 'sedang naik');

    // Dibangun ulang (misalnya data berubah): gerak tidak dimulai ulang.
    await tester.pumpWidget(layar(const ValueKey(1)));

    // Enam kali 1,8 detik = 10,8 detik, lalu diam di posisi awal.
    final lama = Gerak.setengahPutaranMengapung * Gerak.jumlahGerakMengapung;
    await tester.pump(lama - const Duration(milliseconds: 900));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(geser(), 0);
    await tester.pump(const Duration(seconds: 5));
    expect(geser(), 0);

    // Layar dibuka ulang (state baru): mengapung lagi.
    await tester.pumpWidget(layar(const ValueKey(2)));
    await tester.pump(const Duration(milliseconds: 900));
    expect(geser(), lessThan(0));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(geser(), 0);
  });

  testWidgets('maskot tidak menggambar saat layar tertutup', (tester) async {
    nyalakanBerulang();
    await tester.pumpWidget(
      const MaterialApp(
        home: TickerMode(
          enabled: false,
          child: Center(child: Mengapung(child: Maskot())),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Mengapung diam bila animasi berulang dimatikan (tes)', (
    tester,
  ) async {
    expect(Gerak.berulangAktif, isFalse);
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: Mengapung(child: Maskot())),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Hapus animasi dengan huruf 130%: lima tab dan Tercatat tanpa '
      'luapan, pumpAndSettle selesai', (tester) async {
    nyalakanBerulang();
    hapusAnimasi(tester);
    hpKecilHurufBesar(tester);
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00', hariMinggu: 4);
    await pasangAplikasi(tester);
    await tenang(tester);
    expect(tester.takeException(), isNull);

    for (final tab in [
      Teks.navJadwal,
      Teks.navRekap,
      Teks.navEdukasi,
      Teks.navProfil,
      Teks.navBeranda,
    ]) {
      await tester.tap(find.text(tab).last);
      // Tanpa gerak: satu bingkai cukup untuk keadaan akhir.
      await tester.pump();
      expect(tester.takeException(), isNull, reason: tab);
      await tenang(tester);
    }

    // Catat minum: layar Tercatat dengan maskot, tanpa gerak berulang.
    final tombol = find.widgetWithText(FilledButton, Teks.sudahMinum);
    await tampakkan(tester, tombol);
    await tester.tap(tombol);
    await tenang(tester);
    expect(find.text(Teks.catatSelesaiJudul), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.hasScheduledFrame, isFalse);
    await bongkar(tester, db);
  });

  testWidgets('dengan gerak, huruf 130%: pindah tab dan catat minum tanpa '
      'luapan selama animasi, pumpAndSettle selesai', (tester) async {
    hpKecilHurufBesar(tester);
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00', hariMinggu: 4);
    await pasangAplikasi(tester);
    // Di tengah gerak masuk Beranda.
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);
    await tenang(tester);

    for (final tab in [
      Teks.navJadwal,
      Teks.navRekap,
      Teks.navProfil,
      Teks.navBeranda,
    ]) {
      await tester.tap(find.text(tab).last);
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull, reason: '$tab di tengah gerak');
      await tenang(tester);
    }

    final tombol = find.widgetWithText(FilledButton, Teks.sudahMinum);
    await tampakkan(tester, tombol);
    await tester.tap(tombol);
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.takeException(), isNull);
    await tenang(tester);
    expect(find.text(Teks.catatSelesaiJudul), findsOneWidget);

    // Kembali: status di Beranda sudah "Sudah minum" (crossfade selesai).
    final kembali = find.text(Teks.kembaliKeBeranda);
    // ListView malas: gulir sampai tombol dibangun.
    await tester.scrollUntilVisible(kembali, 200);
    await tenang(tester);
    await tester.tap(kembali);
    await tenang(tester);
    expect(find.text(Teks.statusDiminum), findsWidgets);
    await bongkar(tester, db);
  });

  testWidgets('MasukBertahap hanya sekali: bangun ulang tidak mengulang', (
    tester,
  ) async {
    var nomor = 0;
    late StateSetter setel;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, s) {
            setel = s;
            return MasukBertahap(child: Text('isi $nomor'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    FadeTransition pudar() =>
        tester.widget<FadeTransition>(find.byType(FadeTransition).last);
    expect(pudar().opacity.value, 1);

    setel(() => nomor++);
    await tester.pump();
    expect(pudar().opacity.value, 1);
    expect(find.text('isi 1'), findsOneWidget);
  });
}
