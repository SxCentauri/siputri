import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/remote/model_auth.dart';
import 'package:siputri/data/sync/aturan_antrean.dart';
import 'package:siputri/data/sync/sinkron_provider.dart';
import 'package:siputri/features/auth/sesi_provider.dart';
import 'package:siputri/main.dart';

import '../../bantuan_tes.dart';
import '../../data/remote/server_palsu.dart';
import '../../data/sync/server_sinkron_palsu.dart';
import '../../notifications/layanan_palsu.dart';

void main() {
  late AppDatabase db;
  late ServerPalsu server;
  late ServerSinkronPalsu sinkronServer;

  setUp(() {
    db = buatDatabaseTes();
    sinkronServer = ServerSinkronPalsu();
    server = ServerPalsu(jedaSegarkan: Duration.zero)
      ..penanganSinkron = sinkronServer.tangani;
  });

  Future<void> pasang(WidgetTester tester, {bool masuk = true}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrideTes(
          db,
          LayananNotifikasiPalsu(),
          server: server,
          masuk: masuk,
        ),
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

  Future<void> bukaProfil(WidgetTester tester) =>
      ketuk(tester, find.text(Teks.navProfil));

  testWidgets('aplikasi dibuka dengan sesi tersimpan: langsung sinkron', (
    tester,
  ) async {
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00');
    await pasang(tester);
    expect(sinkronServer.permintaan, hasLength(1));
    expect(sinkronServer.jadwal, hasLength(1));
    expect(await db.select(db.antreanKirim).get(), isEmpty);
    await bongkar(tester, db);
  });

  testWidgets('belum masuk: tidak ada sinkron', (tester) async {
    await pasang(tester, masuk: false);
    expect(sinkronServer.permintaan, isEmpty);
    await bongkar(tester, db);
  });

  testWidgets(
    'perubahan berdekatan digabung menjadi satu sinkron setelah jeda',
    (tester) async {
      await pasang(tester);
      final awal = sinkronServer.permintaan.length;
      final repo = JadwalRepository(db, waktuSekarang: () => waktuTes);

      await tester.runAsync(() => repo.buatJadwal(jam: '07:00'));
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() => repo.buatJadwal(jam: '12:00'));
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() => repo.buatJadwal(jam: '19:00'));
      await tester.pump(const Duration(seconds: 1));
      // Belum 2 detik sejak perubahan terakhir.
      expect(sinkronServer.permintaan.length, awal);

      await tester.pump(jedaSinkronOtomatis);
      await tester.pumpAndSettle();
      expect(sinkronServer.permintaan.length, awal + 1);
      expect(sinkronServer.jadwal, hasLength(3));
      await bongkar(tester, db);
    },
  );

  testWidgets('Profil: nomor HP tampil seperti desain, tanpa email', (
    tester,
  ) async {
    final pegangan = tester.ensureSemantics();
    await pasang(tester);
    await bukaProfil(tester);
    expect(find.text('0812 3456 7890'), findsOneWidget);
    expect(find.textContaining('+62'), findsNothing);
    expect(find.textContaining('@'), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('${Teks.labelNomorHp} 0812 3456 7890')),
      findsOneWidget,
    );
    pegangan.dispose();
    await bongkar(tester, db);
  });

  testWidgets(
    'Profil: sesi lama tanpa nomor tidak galat, lalu nomor dari /saya tampil',
    (tester) async {
      final simpanan = PenyimpananTokenMemori();
      final daftar = overrideTes(
        db,
        LayananNotifikasiPalsu(),
        server: server,
        penyimpananTersimpan: simpanan,
      );
      // Seperti sesi yang disimpan aplikasi versi email: tanpa nomor_hp.
      simpanan.pengguna = PenggunaMasuk.dariJson({
        'id': penggunaTes.id,
        'nama': penggunaTes.nama,
        'email': 'lama@contoh.test',
        'peran': 'pengguna',
      });
      server.kedaluwarsakanAkses();
      await tester.pumpWidget(
        ProviderScope(overrides: daftar, child: const SiputriApp()),
      );
      await tester.pumpAndSettle();
      await bukaProfil(tester);

      expect(find.text(penggunaTes.nama), findsOneWidget);
      expect(server.jumlahSaya, 1);
      expect(find.text('0812 3456 7890'), findsOneWidget);
      expect(find.textContaining('@'), findsNothing);
      await bongkar(tester, db);
    },
  );

  /// Melewati pengulangan otomatis sampai kiriman gagal [kali] kali.
  Future<void> tungguGagal(WidgetTester tester, int kali) async {
    for (var i = 1; i < kali; i++) {
      await tester.pump(jedaSetelahGagal(i));
      await tester.pumpAndSettle();
    }
  }

  final tombolCobaLagi = find.widgetWithText(OutlinedButton, 'Coba kirim lagi');

  testWidgets('Profil: semua terkirim, tanpa tombol kirim', (tester) async {
    final semantik = tester.ensureSemantics();
    await pasang(tester);
    await bukaProfil(tester);
    expect(find.text(penggunaTes.nama), findsOneWidget);
    expect(find.text('Semua catatan sudah terkirim.'), findsOneWidget);
    expect(
      find.text('Terakhir terkirim: 10 Desember 2026 pukul 09:00.'),
      findsOneWidget,
    );
    expect(tombolCobaLagi, findsNothing);
    expect(find.text('Kirim data sekarang'), findsNothing);
    // Pembaca layar mengumumkan perubahan status dengan sopan.
    expect(
      tester.getSemantics(find.text('Semua catatan sudah terkirim.')),
      isSemantics(isLiveRegion: true),
    );
    semantik.dispose();
    await bongkar(tester, db);
  });

  testWidgets('Profil: catatan menunggu, tanpa tombol dan tanpa galat', (
    tester,
  ) async {
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00');
    server.sinkronPutus = true;
    await pasang(tester);
    await bukaProfil(tester);
    const menunggu =
        '1 catatan menunggu dikirim. Akan terkirim otomatis saat ada '
        'internet.';
    expect(find.text(menunggu), findsOneWidget);
    expect(tombolCobaLagi, findsNothing);

    // Kegagalan kedua belum menampilkan tombol.
    await tungguGagal(tester, 2);
    expect(find.text(menunggu), findsOneWidget);
    expect(tombolCobaLagi, findsNothing);
    expect(find.text('Belum bisa terhubung ke server.'), findsNothing);
    await bongkar(tester, db);
  });

  testWidgets('Profil: gagal 3 kali, "Coba kirim lagi" sampai berhasil', (
    tester,
  ) async {
    // HP kecil dengan huruf 130%.
    tester.view.physicalSize = const Size(320 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00');
    server.sinkronPutus = true;
    await pasang(tester);
    await bukaProfil(tester);
    await tungguGagal(tester, 3);
    await tester.scrollUntilVisible(
      tombolCobaLagi,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Belum bisa terhubung ke server.'), findsOneWidget);
    expect(tester.getSize(tombolCobaLagi).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);

    // Koneksi yang kembali memulai ulang jeda, tetapi belum ada yang
    // terkirim: tombol tetap tampil.
    ProviderScope.containerOf(tester.element(tombolCobaLagi))
        .read(pengendaliSinkronProvider.notifier)
        .mintaSinkron(mulaiUlangJeda: true);
    await tester.pump(jedaSinkronOtomatis);
    await tester.pumpAndSettle();
    expect(tombolCobaLagi, findsOneWidget);

    // Ditekan saat masih gagal: tetap tampil dan diberi tahu.
    await ketuk(tester, tombolCobaLagi);
    expect(find.text(Teks.tanpaInternetSimpan), findsOneWidget);
    expect(tombolCobaLagi, findsOneWidget);

    // Server terjangkau lagi: satu tekan, satu pengiriman, tombol hilang.
    server.sinkronPutus = false;
    final awal = sinkronServer.permintaan.length;
    await ketuk(tester, tombolCobaLagi);
    expect(sinkronServer.permintaan.length, awal + 1);
    expect(sinkronServer.jadwal, hasLength(1));
    expect(find.text(Teks.dataTerkirim), findsOneWidget);
    expect(find.text('Semua catatan sudah terkirim.'), findsOneWidget);
    expect(tombolCobaLagi, findsNothing);
    expect(find.text('Belum bisa terhubung ke server.'), findsNothing);
    await bongkar(tester, db);
  });

  testWidgets('Profil: tombol hilang bila pengulangan otomatis berhasil', (
    tester,
  ) async {
    server.sinkronPutus = true;
    await pasang(tester);
    await bukaProfil(tester);
    await tungguGagal(tester, 3);
    expect(tombolCobaLagi, findsOneWidget);

    server.sinkronPutus = false;
    await tester.pump(jedaSetelahGagal(3));
    await tester.pumpAndSettle();
    expect(tombolCobaLagi, findsNothing);

    // Hitungan mulai dari nol lagi setelah berhasil.
    server.sinkronPutus = true;
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
        .read(pengendaliSinkronProvider.notifier)
        .mintaSinkron();
    await tester.pump(jedaSinkronOtomatis);
    await tester.pumpAndSettle();
    expect(tombolCobaLagi, findsNothing);
    await bongkar(tester, db);
  });

  testWidgets('keluar menghapus hitungan gagal untuk akun berikutnya', (
    tester,
  ) async {
    server.sinkronPutus = true;
    await pasang(tester);
    await tungguGagal(tester, 3);
    final wadah = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    expect(wadah.read(pengendaliSinkronProvider).perluCobaLagi, isTrue);
    // Tidak ditunggu langsung: keluar baru selesai saat waktu tes maju.
    final keluar = wadah.read(sesiProvider.notifier).keluar();
    await tester.pumpAndSettle();
    await keluar;
    expect(wadah.read(pengendaliSinkronProvider).perluCobaLagi, isFalse);
    await bongkar(tester, db);
  });

  testWidgets('jam HP selisih lebih dari 5 menit: peringatan muncul', (
    tester,
  ) async {
    sinkronServer.waktuServer = (d) => '2026-12-10T02:07:00.00000${d % 10}Z';
    await pasang(tester);
    expect(find.text(Teks.jamHpJudul), findsOneWidget);
    expect(find.textContaining('lebih lambat 7 menit'), findsOneWidget);
    await bongkar(tester, db);
  });

  testWidgets('jam HP selisih 4 menit: tanpa peringatan', (tester) async {
    sinkronServer.waktuServer = (d) => '2026-12-10T01:56:00.00000${d % 10}Z';
    await pasang(tester);
    expect(find.text(Teks.jamHpJudul), findsNothing);
    await bongkar(tester, db);
  });

  testWidgets('keluar: layar masuk tampil, data dan pemilik tetap', (
    tester,
  ) async {
    // Layar tinggi: baris Keluar di bawah kartu "Sudah pernah haid?".
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00');
    await pasang(tester);
    await bukaProfil(tester);
    await ketuk(tester, find.bySemanticsLabel(Teks.keluar));
    expect(find.text(Teks.keluarJudul), findsOneWidget);
    await ketuk(tester, find.widgetWithText(FilledButton, Teks.keluar));

    // Setelah keluar, kembali ke layar Mulai.
    expect(find.text(Teks.mulaiJudul), findsOneWidget);
    expect(server.refreshSah, isNull);
    expect(await db.select(db.jadwal).get(), hasLength(1));
    await bongkar(tester, db);
  });

  testWidgets('Profil: ubah "Sudah pernah haid?" tersimpan dan terkirim', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400 * 2);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pasang(tester);
    // Kosong: Beranda menampilkan kartu tanya, belum ada kalender.
    expect(find.text(Teks.kalenderHaid), findsNothing);
    await bukaProfil(tester);

    final kartu = find.byKey(const Key('kartu-pernah-haid-profil'));
    expect(
      find.descendant(of: kartu, matching: find.text(Teks.sudahPernahHaid)),
      findsOneWidget,
    );
    Finder tombol(String teks) =>
        find.descendant(of: kartu, matching: find.text(teks));
    for (final t in [Teks.sudah, Teks.belum]) {
      expect(tester.getSize(tombol(t)).height, greaterThan(0));
    }

    await ketuk(tester, tombol(Teks.sudah));
    expect(find.text(Teks.jawabanDisimpan), findsOneWidget);
    expect((await db.select(db.profilPengguna).getSingle()).pernahHaid, isTrue);
    // Terkirim lewat /sinkron (outbox) setelah jeda sinkron otomatis.
    await tester.pump(jedaSinkronOtomatis);
    await tester.pumpAndSettle();
    expect(sinkronServer.profil['pernah_haid'], isTrue);
    expect(await db.select(db.antreanKirim).get(), isEmpty);

    await ketuk(tester, find.text(Teks.navBeranda).last);
    expect(find.text(Teks.kalenderHaid), findsOneWidget);

    await bukaProfil(tester);
    await ketuk(tester, tombol(Teks.belum));
    await tester.pump(jedaSinkronOtomatis);
    await tester.pumpAndSettle();
    // Jam tes tetap, jadi server palsu menganggap jawaban kedua tidak lebih
    // baru; yang diperiksa adalah kirimannya.
    expect(
      (sinkronServer.permintaan.last['profil'] as Map)['pernah_haid'],
      isFalse,
    );
    expect(await db.select(db.antreanKirim).get(), isEmpty);
    await ketuk(tester, find.text(Teks.navBeranda).last);
    expect(find.text(Teks.kalenderHaid), findsNothing);
    expect(find.text(Teks.sudahPernahHaid), findsNothing);
    await bongkar(tester, db);
  });
}
