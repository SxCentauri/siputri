import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/main.dart';

import 'bantuan_tes.dart';
import 'data/remote/server_palsu.dart';
import 'notifications/layanan_palsu.dart';

void main() {
  Future<void> pasangAplikasi(
    WidgetTester tester,
    AppDatabase db,
    LayananNotifikasiPalsu layanan,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrideTes(db, layanan),
        child: const SiputriApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Beranda tampil saat aplikasi dibuka', (tester) async {
    final db = buatDatabaseTes();
    await pasangAplikasi(tester, db, LayananNotifikasiPalsu());

    // Navigasi bawah lima tujuan dan sapaan dengan nama akun.
    for (final tujuan in ['Beranda', 'Jadwal', 'Rekap', 'Edukasi', 'Profil']) {
      expect(find.text(tujuan), findsOneWidget, reason: tujuan);
    }
    expect(find.text('Halo, ${penggunaTes.nama}'), findsOneWidget);

    await bongkar(tester, db);
  });

  testWidgets('Beranda menampilkan pengingat berikutnya', (tester) async {
    final db = buatDatabaseTes();
    final repo = JadwalRepository(db, waktuSekarang: () => waktuTes);
    await repo.buatJadwal(jam: '19:00', hariMinggu: 4);

    await pasangAplikasi(tester, db, LayananNotifikasiPalsu());

    // Kamis pukul 09:00, hari minum Kamis: berikutnya 19:00 hari ini.
    expect(find.text('Pengingat berikutnya'), findsOneWidget);
    // 19:00 juga tampil di kartu "Jadwal hari ini", jadi dicari di dalam
    // kartu pengingat berikutnya saja.
    final kartuBerikutnya = find.ancestor(
      of: find.text('Pengingat berikutnya'),
      matching: find.byType(Card),
    );
    expect(
      find.descendant(of: kartuBerikutnya, matching: find.text('19:00')),
      findsOneWidget,
    );
    expect(find.text('Hari ini'), findsOneWidget);

    // Tab Jadwal di navigasi bawah membuka halaman jadwal.
    await tester.tap(find.text('Jadwal'));
    await tester.pumpAndSettle();
    expect(find.text('Jadwal pengingat'), findsOneWidget);

    await bongkar(tester, db);
  });

  group('pengingat', () {
    testWidgets('aplikasi dibuka langsung menjadwalkan pengingat', (
      tester,
    ) async {
      final db = buatDatabaseTes();
      await JadwalRepository(
        db,
        waktuSekarang: () => waktuTes,
      ).buatJadwal(jam: '19:00', hariMinggu: 4);
      final layanan = LayananNotifikasiPalsu();

      await pasangAplikasi(tester, db, layanan);

      expect(layanan.riwayatGanti, isNotEmpty);
      expect(layanan.terakhir.map((r) => r.tanggal), [
        '2026-12-10',
        '2026-12-17',
      ], reason: 'mingguan hari Kamis dalam 14 hari');

      await bongkar(tester, db);
    });

    testWidgets('menambah jadwal menjadwalkan ulang pengingat', (tester) async {
      final db = buatDatabaseTes();
      final layanan = LayananNotifikasiPalsu();
      await pasangAplikasi(tester, db, layanan);
      expect(layanan.terakhir, isEmpty);

      await tester.runAsync(
        () => JadwalRepository(
          db,
          waktuSekarang: () => waktuTes,
        ).buatJadwal(jam: '19:00', hariMinggu: 4),
      );
      await tester.pumpAndSettle();

      expect(layanan.terakhir, hasLength(2));

      await bongkar(tester, db);
    });

    testWidgets('notifikasi mati: kartu tampil, penjelasan dulu, lalu izin', (
      tester,
    ) async {
      final db = buatDatabaseTes();
      final layanan = LayananNotifikasiPalsu(notifikasi: false);
      await pasangAplikasi(tester, db, layanan);

      await tester.tap(find.textContaining('notifikasi dimatikan'));
      await tester.pumpAndSettle();
      expect(find.text('Izinkan notifikasi?'), findsOneWidget);
      expect(
        layanan.jumlahMintaIzin,
        0,
        reason: 'belum diminta sebelum Lanjut',
      );

      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      expect(layanan.jumlahMintaIzin, 1);
      expect(find.textContaining('notifikasi dimatikan'), findsNothing);

      await bongkar(tester, db);
    });

    testWidgets('Nanti saja tidak meminta izin', (tester) async {
      final db = buatDatabaseTes();
      final layanan = LayananNotifikasiPalsu(notifikasi: false);
      await pasangAplikasi(tester, db, layanan);

      await tester.tap(find.textContaining('notifikasi dimatikan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nanti saja'));
      await tester.pumpAndSettle();

      expect(layanan.jumlahMintaIzin, 0);
      expect(find.textContaining('notifikasi dimatikan'), findsOneWidget);

      await bongkar(tester, db);
    });

    testWidgets('izin ditolak menawarkan buka setelan', (tester) async {
      final db = buatDatabaseTes();
      final layanan = LayananNotifikasiPalsu(
        notifikasi: false,
        izinkanSaatDiminta: false,
      );
      await pasangAplikasi(tester, db, layanan);

      await tester.tap(find.textContaining('notifikasi dimatikan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka setelan'));
      await tester.pumpAndSettle();

      expect(layanan.jumlahBukaSetelan, 1);

      await bongkar(tester, db);
    });

    testWidgets('alarm tepat ditolak menampilkan peringatan', (tester) async {
      final db = buatDatabaseTes();
      final layanan = LayananNotifikasiPalsu(alarmTepat: false);
      await pasangAplikasi(tester, db, layanan);

      await tester.tap(find.textContaining('terlambat beberapa menit'));
      await tester.pumpAndSettle();

      expect(layanan.jumlahMintaAlarmTepat, 1);

      await bongkar(tester, db);
    });

    testWidgets('semua izin ada: tidak ada kartu peringatan', (tester) async {
      final db = buatDatabaseTes();
      await pasangAplikasi(tester, db, LayananNotifikasiPalsu());

      expect(find.textContaining('notifikasi dimatikan'), findsNothing);
      expect(find.textContaining('terlambat beberapa menit'), findsNothing);

      await bongkar(tester, db);
    });

    testWidgets('tombol uji (mode debug) menjadwalkan 1 menit lagi', (
      tester,
    ) async {
      final db = buatDatabaseTes();
      final layanan = LayananNotifikasiPalsu();
      await pasangAplikasi(tester, db, layanan);

      // Beranda dibangun malas dan kini lebih panjang (kalender haid).
      await tester.scrollUntilVisible(
        find.text('Uji notifikasi 1 menit lagi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Uji notifikasi 1 menit lagi'));
      await tester.pumpAndSettle();

      expect(layanan.ujiDijadwalkan, [const Duration(minutes: 1)]);

      await bongkar(tester, db);
    });
  });
}
