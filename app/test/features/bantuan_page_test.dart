import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/setelan_hp.dart';
import 'package:siputri/core/tema.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/features/bantuan/bantuan_page.dart';
import 'package:siputri/features/beranda/beranda_page.dart';

import '../bantuan_tes.dart';
import '../notifications/layanan_palsu.dart';

/// Pengganti kanal native: mencatat panggilan tanpa membuka Setelan HP.
class SetelanHpPalsu implements SetelanHp {
  SetelanHpPalsu({this.berhasil = true});

  final bool berhasil;
  int jumlahBuka = 0;

  @override
  Future<bool> bukaInfoAplikasi() async {
    jumlahBuka++;
    return berhasil;
  }
}

void main() {
  Future<void> pasang(
    WidgetTester tester,
    AppDatabase db,
    Widget halaman, {
    SetelanHp? setelan,
    LayananNotifikasiPalsu? layanan,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...overrideTes(db, layanan ?? LayananNotifikasiPalsu()),
          setelanHpProvider.overrideWithValue(setelan ?? SetelanHpPalsu()),
        ],
        child: MaterialApp(theme: buatTemaSiputri(), home: halaman),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Bantuan bisa dibuka dari Beranda', (tester) async {
    final db = buatDatabaseTes();
    await pasang(tester, db, const BerandaPage());

    final tombol = find.text('Bantuan pengaturan HP');
    await tester.scrollUntilVisible(tombol, 200);
    // Kartu berry kini lebih tinggi (tombol Atur jadwal): pastikan tombol
    // Bantuan utuh di layar sebelum diketuk.
    await tester.ensureVisible(tombol);
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();

    expect(find.text('Kenapa pengingat saya tidak berbunyi?'), findsOneWidget);

    await bongkar(tester, db);
  });

  testWidgets('Bantuan bisa dibuka dari kartu peringatan izin', (tester) async {
    final db = buatDatabaseTes();
    await pasang(
      tester,
      db,
      const BerandaPage(),
      layanan: LayananNotifikasiPalsu(notifikasi: false),
    );

    await tester.tap(find.text('Lihat bantuan'));
    await tester.pumpAndSettle();

    expect(find.text('Kenapa pengingat saya tidak berbunyi?'), findsOneWidget);

    await bongkar(tester, db);
  });

  testWidgets('semua bagian tampil', (tester) async {
    final db = buatDatabaseTes();
    await pasang(tester, db, const BantuanPage());

    final harus = [
      'Kenapa pengingat saya tidak berbunyi?',
      '1. Izinkan notifikasi',
      '2. Izinkan Alarm dan pengingat',
      '3. Atur penghemat baterai',
      '4. Matikan jeda aplikasi',
      '5. Izinkan Mulai otomatis',
      '6. Jangan Paksa henti',
      'Buka setelan aplikasi',
      'Nama menu berbeda di tiap HP',
      'Tanpa internet tetap berbunyi',
      'Buka aplikasi sesekali',
    ];
    for (final teks in harus) {
      await tester.scrollUntilVisible(find.text(teks), 200);
      expect(find.text(teks), findsOneWidget, reason: teks);
    }

    await bongkar(tester, db);
  });

  testWidgets('tombol setelan membuka Info aplikasi', (tester) async {
    final db = buatDatabaseTes();
    final setelan = SetelanHpPalsu();
    await pasang(tester, db, const BantuanPage(), setelan: setelan);

    final tombol = find.text('Buka setelan aplikasi');
    await tester.scrollUntilVisible(tombol, 200);
    await tester.ensureVisible(tombol);
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();

    expect(setelan.jumlahBuka, 1);
    expect(find.textContaining('tidak bisa dibuka'), findsNothing);

    await bongkar(tester, db);
  });

  testWidgets('setelan gagal dibuka: ada petunjuk lain', (tester) async {
    final db = buatDatabaseTes();
    final setelan = SetelanHpPalsu(berhasil: false);
    await pasang(tester, db, const BantuanPage(), setelan: setelan);

    final tombol = find.text('Buka setelan aplikasi');
    await tester.scrollUntilVisible(tombol, 200);
    await tester.ensureVisible(tombol);
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Setelan tidak bisa dibuka. Buka Setelan HP, lalu cari SIPUTRI.',
      ),
      findsOneWidget,
    );

    await bongkar(tester, db);
  });
}
