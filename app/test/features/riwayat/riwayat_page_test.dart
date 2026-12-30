import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/features/riwayat/kalender_bulan.dart';
import 'package:siputri/features/riwayat/riwayat_page.dart';

import '../../bantuan_tes.dart';

void main() {
  // waktuTes = 09:00 WIB, 10 Desember 2026.

  /// Layar sempit 360 dp agar kalender diuji pada HP kecil. Tinggi dibuat
  /// besar agar seluruh isi halaman terbangun tanpa digulir.
  void layarSempit(WidgetTester tester) {
    tester.view.physicalSize = const Size(360 * 3, 2400 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<String> buatJadwal(
    AppDatabase db,
    String jam,
    String tanggalMulai, {
    required int hari,
  }) => JadwalRepository(
    db,
    waktuSekarang: () => waktuTes,
  ).buatJadwal(jam: jam, tanggalMulai: tanggalMulai, hariMinggu: hari);

  LogMinumRepository logRepo(AppDatabase db) =>
      LogMinumRepository(db, waktuSekarang: () => waktuTes);

  /// Jadwal mingguan hari Kamis mulai 4 Desember, dengan haid 7 sampai 9
  /// Desember yang dicatat 7 Desember pagi: 7, 8, 9 kejadian harian,
  /// 10 kejadian mingguan. 8 diminum, 9 dilewati.
  Future<void> siapkanMingguanDanHaid(AppDatabase db) async {
    final id = await buatJadwal(db, '07:00', '2026-12-04', hari: 4);
    await sisipkanHaidTes(
      db,
      mulai: '2026-12-07',
      selesai: '2026-12-09',
      dicatat: DateTime.utc(2026, 12, 6, 23),
    );
    await logRepo(db)
        .catatDiminum(jadwalId: id, tanggalTerjadwal: '2026-12-08');
    await logRepo(db)
        .catatDilewati(jadwalId: id, tanggalTerjadwal: '2026-12-09');
  }

  /// Membuka Rekap lalu memilih tampilan "Bulan ini" (kalender).
  Future<void> bukaBulanIni(WidgetTester tester, AppDatabase db) async {
    await pasangHalaman(tester, db, const RiwayatPage());
    await tester.tap(find.text('Bulan ini'));
    await tester.pumpAndSettle();
  }

  Finder tanggalDiKalender(String hari) => find.descendant(
    of: find.byType(KalenderBulan),
    matching: find.text(hari),
  );

  testWidgets('tanpa jadwal: keadaan kosong yang ramah', (tester) async {
    layarSempit(tester);
    final db = buatDatabaseTes();

    await pasangHalaman(tester, db, const RiwayatPage());

    expect(find.text('Belum ada riwayat'), findsOneWidget);
    expect(find.text('Atur jadwal'), findsOneWidget);
    expect(find.byType(KalenderBulan), findsNothing);

    await bongkar(tester, db);
  });

  testWidgets('kalender menampilkan status dengan ikon dan tulisan', (
    tester,
  ) async {
    layarSempit(tester);
    final db = buatDatabaseTes();
    await siapkanMingguanDanHaid(db);

    await bukaBulanIni(tester, db);

    expect(find.text('Desember 2026'), findsOneWidget);
    // Pembaca layar membacakan tulisan status, bukan hanya warna.
    for (final (label, ada) in [
      ('6 Desember 2026, tidak ada jadwal', true),
      ('7 Desember 2026, Terlewat', true),
      ('8 Desember 2026, Sudah minum', true),
      ('9 Desember 2026, Dilewati', true),
      ('10 Desember 2026, Belum', true),
      ('11 Desember 2026, tidak ada jadwal', true),
    ]) {
      expect(
        find.bySemanticsLabel(label),
        ada ? findsOneWidget : findsNothing,
        reason: label,
      );
    }
    // Hari sebelum jadwal dibuat tidak bertanda terlewat.
    expect(
      find.bySemanticsLabel(RegExp(r'^[1-6] Desember.*Terlewat')),
      findsNothing,
    );

    // Area sentuh setiap tanggal minimal 48 dp, juga di layar 360 dp.
    final ukuranSel = tester.getSize(
      find.ancestor(
        of: tanggalDiKalender('15'),
        matching: find.byType(InkWell),
      ),
    );
    expect(ukuranSel.width, greaterThanOrEqualTo(48));
    expect(ukuranSel.height, greaterThanOrEqualTo(48));

    // Keterangan ikon dengan tulisan.
    expect(find.text('Keterangan'), findsOneWidget);

    // Kepatuhan: 1 diminum dari 3 yang dihitung (10 Des masih belum).
    expect(find.text('Kepatuhan Desember 2026'), findsOneWidget);
    expect(find.text('33%'), findsOneWidget);
    expect(find.text('Sudah minum 1 dari 3 kali.'), findsOneWidget);

    // Rincian awal: hari ini.
    expect(find.text('Rincian 10 Desember 2026'), findsOneWidget);

    await bongkar(tester, db);
  });

  testWidgets('mengetuk tanggal menampilkan rincian per jadwal', (
    tester,
  ) async {
    layarSempit(tester);
    final db = buatDatabaseTes();
    // Data lama: dua jadwal aktif pada hari Selasa (keduanya
    // dihitung).
    final pagi = await buatJadwal(db, '07:00', '2026-12-08', hari: 2);
    await buatJadwal(db, '19:00', '2026-12-08', hari: 2);
    await logRepo(db)
        .catatDiminum(jadwalId: pagi, tanggalTerjadwal: '2026-12-08');
    await bukaBulanIni(tester, db);

    await tester.tap(tanggalDiKalender('8'));
    await tester.pumpAndSettle();

    expect(find.text('Rincian 8 Desember 2026'), findsOneWidget);
    expect(find.text('07:00'), findsOneWidget);
    expect(find.text('19:00'), findsOneWidget);
    // Hari dengan dua jadwal: pagi diminum, malam terlewat.
    expect(find.bySemanticsLabel('8 Desember 2026, Terlewat'), findsOneWidget);

    await tester.tap(tanggalDiKalender('3'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada jadwal minum pada hari ini.'), findsOneWidget);

    await tester.tap(tanggalDiKalender('20'));
    await tester.pumpAndSettle();
    expect(find.text('Tanggal ini belum tiba.'), findsOneWidget);

    await bongkar(tester, db);
  });

  testWidgets('penyebut nol: "belum ada data", bukan 0%', (tester) async {
    layarSempit(tester);
    final db = buatDatabaseTes();
    // Jadwal baru hari ini jam 19:00; sekarang 09:00, jadi masih belum.
    await buatJadwal(db, '19:00', '2026-12-10', hari: 4);

    await bukaBulanIni(tester, db);

    expect(
      find.text('Belum ada data untuk dihitung pada bulan ini.'),
      findsOneWidget,
    );
    expect(find.text('0%'), findsNothing);

    await bongkar(tester, db);
  });

  testWidgets('pindah ke bulan sebelumnya, tidak bisa melewati bulan ini', (
    tester,
  ) async {
    layarSempit(tester);
    final db = buatDatabaseTes();
    // Mingguan hari Senin: 30 November dan 7 Desember.
    await buatJadwal(db, '07:00', '2026-11-29', hari: 1);
    await bukaBulanIni(tester, db);

    IconButton tombol(String tooltip) => tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip(tooltip),
        matching: find.byType(IconButton),
      ),
    );
    expect(tombol('Bulan berikutnya').onPressed, isNull);

    await tester.tap(find.byTooltip('Bulan sebelumnya'));
    await tester.pumpAndSettle();

    expect(find.text('November 2026'), findsOneWidget);
    // 30 November terlewat; 29 November bukan hari minum.
    expect(find.text('0%'), findsOneWidget);
    expect(
      find.bySemanticsLabel('28 November 2026, tidak ada jadwal'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('29 November 2026, tidak ada jadwal'),
      findsOneWidget,
    );
    // Bulan jadwal pertama: tidak bisa mundur lagi.
    expect(tombol('Bulan sebelumnya').onPressed, isNull);
    expect(tombol('Bulan berikutnya').onPressed, isNotNull);

    await bongkar(tester, db);
  });

  testWidgets('Minggu ini (bawaan): cincin, jumlah per status, tujuh hari', (
    tester,
  ) async {
    layarSempit(tester);
    final pegangan = tester.ensureSemantics();
    final db = buatDatabaseTes();
    await siapkanMingguanDanHaid(db);

    await pasangHalaman(tester, db, const RiwayatPage());

    expect(find.byType(KalenderBulan), findsNothing);
    expect(find.text('7 Des sampai 13 Des'), findsOneWidget);
    // Haid: Senin 7 terlewat, Selasa 8 diminum, Rabu 9 dilewati. Kamis 10
    // (mingguan) masih
    // ditunggu (tidak dihitung): 1 dari 3 = 33%, sama dengan aturan bulanan.
    expect(find.text('33%'), findsOneWidget);
    expect(find.bySemanticsLabel('Kepatuhan 33 persen'), findsOneWidget);
    expect(find.bySemanticsLabel('Sudah minum: 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Dilewati: 1'), findsOneWidget);
    expect(find.bySemanticsLabel('Terlewat: 1'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Selasa, 8 Desember, Sudah minum'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Kamis, 10 Desember, Hari ini, Belum'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Jumat, 11 Desember, tidak ada jadwal'),
      findsOneWidget,
    );

    pegangan.dispose();
    await bongkar(tester, db);
  });
}
