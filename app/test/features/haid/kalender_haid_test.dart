import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/core/zona_waktu.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/periode_haid_repository.dart';
import 'package:siputri/data/local/profil_pengguna_repository.dart';
import 'package:siputri/main.dart';

import '../../bantuan_tes.dart';
import '../../data/remote/server_palsu.dart';
import '../../notifications/layanan_palsu.dart';

/// Tes tampilan kalender haid di Beranda dan Jadwal. Hari ini menurut
/// [waktuTes] adalah 10 Desember 2026 (WIB).
void main() {
  late AppDatabase db;
  late PeriodeHaidRepository periode;
  late ProfilPenggunaRepository profil;
  final id = penggunaTes.id;

  setUp(() {
    db = buatDatabaseTes();
    periode = PeriodeHaidRepository(
      db,
      zonaPerangkat: zonaCadangan,
      waktuSekarang: () => waktuTes,
    );
    profil = ProfilPenggunaRepository(db, waktuSekarang: () => waktuTes);
  });

  Future<void> pasang(WidgetTester tester) async {
    // Layar tinggi agar kartu haid di bawah Kartu hari ini terlihat.
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrideTes(db, LayananNotifikasiPalsu()),
        child: const SiputriApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> ketuk(WidgetTester tester, Finder f) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  /// Periode langsung di tabel, seperti data dari server, agar bisa
  /// membuat periode yang tidak bisa dibuat lewat tombol (lebih dari 31 hari).
  Future<void> sisipkanPeriode(String mulai, {String? selesai}) {
    return db
        .into(db.periodeHaid)
        .insert(
          PeriodeHaidCompanion.insert(
            id: 'periode-$mulai',
            penggunaId: id,
            mulai: mulai,
            selesai: Value(selesai),
            dibuatPada: waktuTes,
            diperbaruiPada: waktuTes,
          ),
        );
  }

  testWidgets('kartu "Sudah pernah haid?": Sudah menampilkan kalender', (
    tester,
  ) async {
    await pasang(tester);
    expect(find.text(Teks.sudahPernahHaid), findsOneWidget);
    expect(find.text(Teks.kalenderHaid), findsNothing);

    await ketuk(tester, find.text(Teks.sudah));
    expect(find.text(Teks.sudahPernahHaid), findsNothing);
    expect(find.text(Teks.kalenderHaid), findsOneWidget);
    expect(find.text(Teks.tidakSedangHaid), findsOneWidget);
    expect((await profil.baca(id))?.pernahHaid, isTrue);
    await bongkar(tester, db);
  });

  testWidgets('kartu "Sudah pernah haid?": Belum menyembunyikan bagian haid', (
    tester,
  ) async {
    await pasang(tester);
    await ketuk(tester, find.text(Teks.belum));
    expect(find.text(Teks.sudahPernahHaid), findsNothing);
    expect(find.text(Teks.kalenderHaid), findsNothing);
    expect((await profil.baca(id))?.pernahHaid, isFalse);
    await bongkar(tester, db);
  });

  testWidgets('tombol tutup menyembunyikan kartu tanpa menjawab', (
    tester,
  ) async {
    await pasang(tester);
    await ketuk(tester, find.byTooltip(Teks.tutupTanyaNanti));
    expect(find.text(Teks.sudahPernahHaid), findsNothing);
    final p = await profil.baca(id);
    expect(p?.pernahHaid, isNull);
    expect(p?.kartuTanyaDitutup, isTrue);
    await bongkar(tester, db);
  });

  testWidgets('Saya sedang haid: lembar bawah, simpan, lalu hari ke-1', (
    tester,
  ) async {
    await profil.simpanPernahHaid(id, true);
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '19:00', hariMinggu: 4);
    await pasang(tester);
    expect(find.text(Teks.infoBelumAdaHaid), findsOneWidget);
    expect(find.text(Teks.jadwalHariIniHaid(1)), findsNothing);

    await ketuk(tester, find.text(Teks.sayaSedangHaid));
    expect(find.text(Teks.kapanHaidMulai), findsOneWidget);
    expect(find.text(Teks.tanggalMulaiHaid), findsOneWidget);

    await ketuk(tester, find.widgetWithText(FilledButton, Teks.simpan));
    expect(find.text(Teks.kapanHaidMulai), findsNothing);
    expect(find.text(Teks.sedangHaidHariKe(1)), findsOneWidget);
    expect(find.text(Teks.haidSayaSudahSelesai), findsOneWidget);
    // Kartu hari ini ikut berubah.
    expect(find.text(Teks.jadwalHariIniHaid(1)), findsOneWidget);
    // Sel hari ini terbaca pembaca layar sebagai hari haid.
    final semantik = tester.ensureSemantics();
    await tester.pump();
    expect(
      find.bySemanticsLabel(Teks.labelSelHaid('2026-12-10', true, true)),
      findsOneWidget,
    );
    semantik.dispose();

    final berjalan = await periode.periodeBerjalan(id);
    expect(berjalan?.mulai, '2026-12-10');
    await bongkar(tester, db);
  });

  testWidgets('tanggal mulai bertumpang tindih ditolak dengan pesan', (
    tester,
  ) async {
    await profil.simpanPernahHaid(id, true);
    await sisipkanPeriode('2026-12-08', selesai: '2026-12-10');
    await pasang(tester);

    await ketuk(tester, find.text(Teks.sayaSedangHaid));
    await ketuk(tester, find.widgetWithText(FilledButton, Teks.simpan));
    expect(find.text(Teks.kapanHaidMulai), findsOneWidget);
    expect(find.text(Teks.haidBertumpangTindih), findsOneWidget);
    expect(await periode.periodeBerjalan(id), isNull);
    await bongkar(tester, db);
  });

  testWidgets('Haid saya sudah selesai: konfirmasi lalu tertutup hari ini', (
    tester,
  ) async {
    await profil.simpanPernahHaid(id, true);
    await periode.mulaiHaid(id, '2026-12-08');
    await pasang(tester);
    expect(find.text(Teks.sedangHaidHariKe(3)), findsOneWidget);

    // Belum: tidak ada yang berubah.
    await ketuk(tester, find.text(Teks.haidSayaSudahSelesai));
    expect(find.text(Teks.haidmuSudahSelesai), findsOneWidget);
    await ketuk(tester, find.text(Teks.belum).last);
    expect(find.text(Teks.sedangHaidHariKe(3)), findsOneWidget);

    await ketuk(tester, find.text(Teks.haidSayaSudahSelesai));
    await ketuk(tester, find.text(Teks.yaSudahSelesai));
    expect(find.text(Teks.tidakSedangHaid), findsOneWidget);
    expect(
      find.text(Teks.infoHaidTerakhir('2026-12-08', '2026-12-10', 3)),
      findsOneWidget,
    );
    // Kalimat sama dengan dialog selesai dan halaman Jadwal.
    expect(
      find.textContaining('Jadwal TTD kembali ke hari minum mingguanmu.'),
      findsOneWidget,
    );
    expect(find.textContaining('seperti biasa'), findsNothing);
    final semua = await periode.riwayatPeriode(id);
    expect(semua.single.selesai, '2026-12-10');
    await bongkar(tester, db);
  });

  testWidgets('lebih dari 10 hari: Masih berlangsung tidak bertanya lagi', (
    tester,
  ) async {
    await profil.simpanPernahHaid(id, true);
    await sisipkanPeriode('2026-11-30'); // hari ke-11
    await pasang(tester);
    expect(find.text(Teks.haidMasihBerlangsung), findsOneWidget);

    await ketuk(tester, find.text(Teks.masihBerlangsung));
    expect(find.text(Teks.haidMasihBerlangsung), findsNothing);
    expect(find.text(Teks.sedangHaidHariKe(11)), findsOneWidget);

    // Pindah tab lalu kembali: tidak ditanya lagi.
    await ketuk(tester, find.text(Teks.navJadwal).last);
    await ketuk(tester, find.text(Teks.navBeranda).last);
    expect(find.text(Teks.haidMasihBerlangsung), findsNothing);
    expect(await periode.periodeBerjalan(id), isNotNull);
    await bongkar(tester, db);
  });

  testWidgets('lebih dari 10 hari: Sudah selesai menutup haid hari ini', (
    tester,
  ) async {
    await profil.simpanPernahHaid(id, true);
    await sisipkanPeriode('2026-11-30');
    await pasang(tester);

    await ketuk(tester, find.text(Teks.sudahSelesai));
    expect(find.text(Teks.tidakSedangHaid), findsOneWidget);
    expect((await periode.riwayatPeriode(id)).single.selesai, '2026-12-10');
    await bongkar(tester, db);
  });

  testWidgets('lebih dari 31 hari: tidak bisa ditutup, bisa dihapus', (
    tester,
  ) async {
    await profil.simpanPernahHaid(id, true);
    await sisipkanPeriode('2026-11-01'); // hari ke-40
    await pasang(tester);
    // Lembar 4e muncul lebih dulu; pilih Sudah selesai.
    await ketuk(tester, find.text(Teks.sudahSelesai));
    expect(find.text(Teks.haidTerlaluLamaTutup), findsOneWidget);
    expect(await periode.periodeBerjalan(id), isNotNull);

    await ketuk(tester, find.text(Teks.hapusCatatanHaid));
    expect(find.text(Teks.judulHapusCatatanHaid), findsOneWidget);
    await ketuk(tester, find.text(Teks.hapus));
    expect(find.text(Teks.catatanHaidDihapus), findsOneWidget);
    expect(await periode.riwayatPeriode(id), isEmpty);
    expect(find.text(Teks.infoBelumAdaHaid), findsOneWidget);
    await bongkar(tester, db);
  });

  testWidgets('Jadwal saat haid: kotak info dan jadwal harian', (tester) async {
    await profil.simpanPernahHaid(id, true);
    await periode.mulaiHaid(id, '2026-12-09');
    // Hari minum Senin; selama haid tetap ada jadwal setiap hari.
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '19:00', hariMinggu: 1);
    await pasang(tester);

    await ketuk(tester, find.text(Teks.navJadwal).last);
    expect(find.text(Teks.keteranganJadwalHaid(2)), findsOneWidget);
    expect(find.text(Teks.hariIni), findsWidgets);
    expect(find.text(Teks.jenisHarian), findsNWidgets(2));
    await bongkar(tester, db);
  });

  testWidgets('akun lain di HP yang sama tidak melihat haid akun ini', (
    tester,
  ) async {
    await profil.simpanPernahHaid('akun-lain', true);
    await db
        .into(db.periodeHaid)
        .insert(
          PeriodeHaidCompanion.insert(
            id: 'periode-lain',
            penggunaId: 'akun-lain',
            mulai: '2026-12-09',
            dibuatPada: waktuTes,
            diperbaruiPada: waktuTes,
          ),
        );
    await pasang(tester);
    // Akun yang masuk belum menjawab, jadi yang tampil kartu 4f.
    expect(find.text(Teks.sudahPernahHaid), findsOneWidget);
    expect(find.text(Teks.sedangHaidHariKe(2)), findsNothing);
    expect(find.text(Teks.jadwalHariIniHaid(2)), findsNothing);
    await bongkar(tester, db);
  });
}
