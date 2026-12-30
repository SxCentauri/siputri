import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/komponen.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/features/beranda/beranda_page.dart';
import 'package:siputri/features/beranda/kartu_hari_ini.dart';
import 'package:siputri/notifications/payload_pengingat.dart';
import 'package:siputri/notifications/rencana_pengingat.dart';

import '../bantuan_tes.dart';
import '../notifications/layanan_palsu.dart';

void main() {
  // waktuTes = 09:00 WIB, 10 Desember 2026.

  /// Layar tinggi: dengan lebih dari satu jadwal aktif (data lama) kartu
  /// pilih hari tampil di atas dan mendorong Kartu hari ini ke bawah.
  void layarTinggi(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('menampilkan status hari ini dengan ikon dan tulisan', (
    tester,
  ) async {
    layarTinggi(tester);
    final db = buatDatabaseTes();
    final jadwal = JadwalRepository(db, waktuSekarang: () => waktuTes);
    // Data lama dengan tiga jadwal aktif pada hari Kamis (hari ini).
    final pagi = await jadwal.buatJadwal(jam: '05:00', hariMinggu: 4);
    await jadwal.buatJadwal(jam: '07:00', hariMinggu: 4);
    await jadwal.buatJadwal(jam: '19:00', hariMinggu: 4);
    await LogMinumRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).catatDiminum(jadwalId: pagi, tanggalTerjadwal: '2026-12-10');

    await pasangHalaman(tester, db, const BerandaPage());

    expect(find.text('Jadwal hari ini'), findsOneWidget);
    // 05:00 diminum, 07:00 belum (masih dalam 3 jam), 19:00 belum.
    expect(
      find.descendant(
        of: find.byType(KartuHariIni),
        matching: find.text('Belum'),
      ),
      findsNWidgets(2),
    );
    expect(
      find.bySemanticsLabel('Sudah minum, jadwal jam 07:00'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Sudah minum, jadwal jam 05:00'),
      findsNothing,
      reason: 'yang sudah dicatat tidak punya tombol',
    );

    await bongkar(tester, db);
  });

  testWidgets('Sudah minum di Beranda mencatat log dan menutup notifikasi', (
    tester,
  ) async {
    final db = buatDatabaseTes();
    final jadwalRepo = JadwalRepository(db, waktuSekarang: () => waktuTes);
    final id = await jadwalRepo.buatJadwal(jam: '07:00', hariMinggu: 4);
    final idPengingat = idNotifikasi(
      (await jadwalRepo.nomorJadwal(id))!,
      '2026-12-10',
    );
    final layanan = LayananNotifikasiPalsu();
    // Pengingat jam 07:00 masih tampil di HP saat Beranda dibuka.
    layanan.tampil.add(idPengingat);
    await pasangHalaman(tester, db, const BerandaPage(), layanan: layanan);

    final tombol = find.widgetWithText(FilledButton, 'Sudah minum');
    await tester.ensureVisible(tombol);
    await tester.tap(tombol);
    await tester.pumpAndSettle();

    // Layar ucapan terima kasih, lalu kembali ke Beranda.
    expect(find.text(Teks.catatSelesaiJudul), findsOneWidget);
    await tester.tap(find.text(Teks.kembaliKeBeranda));
    await tester.pumpAndSettle();
    expect(tombol, findsNothing);
    // Status kini tampil sebagai pil "Sudah minum" (ikon dan tulisan).
    expect(find.widgetWithText(PilStatus, 'Sudah minum'), findsOneWidget);
    final log = await tester.runAsync(() => db.select(db.logMinum).get());
    expect(log!.single.status, 'diminum');
    expect(layanan.tampil, isEmpty);
    expect(layanan.idDibatalkan, [idTunda(idPengingat), idPengingat]);

    await bongkar(tester, db);
  });

  testWidgets('kejadian semalam yang masih dalam toleransi ikut tampil', (
    tester,
  ) async {
    layarTinggi(tester);
    final db = buatDatabaseTes();
    // 11 Desember 2026 pukul 00:30 WIB.
    final lewatTengahMalam = DateTime.utc(2026, 12, 10, 17, 30);
    final jadwalKemarin = JadwalRepository(db, waktuSekarang: () => waktuTes);
    // Haid sejak 9 Desember (dicatat hari itu): setiap hari ada kejadian
    // harian untuk setiap jadwal.
    await sisipkanHaidTes(
      db,
      mulai: '2026-12-09',
      dicatat: DateTime.utc(2026, 12, 9, 1),
    );
    final malam = await jadwalKemarin.buatJadwal(
      jam: '22:00',
      hariMinggu: 3,
      tanggalMulai: '2026-12-09',
    );
    // Jadwal pagi kemarin sudah lewat batas toleransi: tidak ikut tampil.
    await jadwalKemarin.buatJadwal(
      jam: '07:00',
      hariMinggu: 3,
      tanggalMulai: '2026-12-09',
    );
    // Lewat tengah malam jam malam diubah ke 21:00: jadwal 22:00 ditutup
    // kemarin, tetapi kejadian 22:00 kemarin masih dalam toleransi.
    await JadwalRepository(
      db,
      waktuSekarang: () => lewatTengahMalam,
    ).ubahJam(jadwalId: malam, jamBaru: '21:00');

    await pasangHalaman(
      tester,
      db,
      const BerandaPage(),
      waktu: lewatTengahMalam,
    );

    Finder diKartu(String teks) => find.descendant(
      of: find.byType(KartuHariIni),
      matching: find.text(teks),
    );
    expect(diKartu('22:00 kemarin'), findsOneWidget);
    expect(diKartu('07:00 kemarin'), findsNothing);
    expect(diKartu('07:00'), findsOneWidget);
    expect(diKartu('21:00'), findsOneWidget);

    // Tombol pertama milik kejadian kemarin (urut tanggal).
    final tombol = find.widgetWithText(FilledButton, 'Sudah minum').first;
    await tester.ensureVisible(tombol);
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    await tester.tap(find.text(Teks.kembaliKeBeranda));
    await tester.pumpAndSettle();

    final log = await tester.runAsync(() => db.select(db.logMinum).get());
    expect(log!.single.jadwalId, malam);
    expect(log.single.tanggalTerjadwal, '2026-12-10');
    // Setelah dicatat tetap tampil sampai batas toleransinya lewat.
    expect(find.text('22:00 kemarin'), findsOneWidget);

    await bongkar(tester, db);
  });
}
