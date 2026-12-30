import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/komponen.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/features/beranda/beranda_page.dart';
import 'package:siputri/features/beranda/kartu_hari_ini.dart';

import '../bantuan_tes.dart';
import 'huruf_besar_test.dart' show muatHurufAsli;

/// Tata letak baris di Kartu hari ini dengan huruf asli: jam
/// semalam satu baris tanpa terpotong, lencana status rata kanan.
void main() {
  setUpAll(muatHurufAsli);

  // 11 Desember 2026 pukul 00:30 WIB: kejadian 23:56 kemarin masih tampil.
  final lewatTengahMalam = DateTime.utc(2026, 12, 10, 17, 30);

  Future<void> pasang(
    WidgetTester tester,
    AppDatabase db, {
    required double lebar,
    required double skala,
    required bool dicatat,
  }) async {
    tester.view.physicalSize = Size(lebar * 3, 1600 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = skala;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final id = await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '23:56', hariMinggu: 4);
    if (dicatat) {
      await LogMinumRepository(
        db,
        waktuSekarang: () => lewatTengahMalam,
      ).catatDiminum(jadwalId: id, tanggalTerjadwal: '2026-12-10');
    }
    await pasangHalaman(
      tester,
      db,
      const BerandaPage(),
      waktu: lewatTengahMalam,
    );
  }

  for (final (lebar, skala) in [
    (360.0, 1.0),
    (393.0, 1.0),
    (360.0, 1.3),
    (393.0, 1.3),
    (360.0, 2.0),
  ]) {
    for (final dicatat in [false, true]) {
      testWidgets('lebar $lebar, huruf $skala, '
          '${dicatat ? 'Sudah minum' : 'Belum'}', (tester) async {
        final db = buatDatabaseTes();
        await pasang(tester, db, lebar: lebar, skala: skala, dicatat: dicatat);
        expect(tester.takeException(), isNull);

        final kartu = find.byType(KartuHariIni);
        final jam = find.descendant(
          of: kartu,
          matching: find.text(Teks.jamKemarin('23:56')),
        );
        final paragraf = tester.renderObject<RenderParagraph>(
          find.descendant(of: jam, matching: find.byType(RichText)),
        );
        final kotak = paragraf.getBoxesForSelection(
          TextSelection(
            baseOffset: 0,
            extentOffset: Teks.jamKemarin('23:56').length,
          ),
        );
        // Satu baris: semua potongan teks bertumpang tindih secara vertikal.
        final atas = kotak.map((k) => k.top).reduce(math.max);
        final bawah = kotak.map((k) => k.bottom).reduce(math.min);
        expect(atas, lessThan(bawah), reason: 'satu baris');
        expect(paragraf.didExceedMaxLines, isFalse);

        final pil = tester.getRect(
          find.descendant(of: kartu, matching: find.byType(PilStatus)),
        );
        // Tulisan lencana satu baris (sampai skala 1,3 yang diwajibkan).
        if (skala <= 1.3) {
          final tulisan = tester.renderObject<RenderParagraph>(
            find.descendant(
              of: find.descendant(of: kartu, matching: find.byType(PilStatus)),
              matching: find.byType(RichText),
            ),
          );
          expect(
            tulisan.size.height,
            lessThan(13 * skala * 2),
            reason: 'lencana satu baris',
          );
        }
        // Tepi kanan isi kartu: kartu dikurangi padding 20.
        expect(pil.right, closeTo(tester.getRect(kartu).right - 20, .5));
        // Teks (setelah diskalakan) tidak menyentuh lencana dan tetap
        // terbaca: jam tidak lebih kecil dari ukuran teks isi.
        final area = tester.getRect(jam);
        expect(area.right, lessThanOrEqualTo(pil.left - 11.5));
        final perkecilan = area.width / paragraf.size.width;
        expect(22 * skala * perkecilan, greaterThanOrEqualTo(16));
        await bongkar(tester, db);
      });
    }
  }
}
