import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/koneksi_hp.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/data/local/pemilik_data_repository.dart';
import 'package:siputri/data/local/periode_haid_repository.dart';
import 'package:siputri/data/local/profil_pengguna_repository.dart';
import 'package:siputri/data/remote/kesalahan_api.dart';
import 'package:siputri/data/sync/aturan_antrean.dart';
import 'package:siputri/data/sync/sinkron_provider.dart';
import 'package:siputri/features/auth/sesi_provider.dart';
import 'package:siputri/main.dart';
import 'package:siputri/notifications/penangan_aksi.dart';

import '../bantuan_tes.dart';
import '../data/remote/server_palsu.dart';
import '../data/sync/server_sinkron_palsu.dart';
import '../notifications/layanan_palsu.dart';

/// Kapan data dikirim sendiri, tanpa menekan tombol apa pun.
/// Waktu di tes widget dimajukan dengan `pump`, jadi jeda 15 menit pun
/// selesai seketika.
void main() {
  test('jeda pengulangan bertambah lalu tetap 15 menit', () {
    expect(
      [for (var i = 1; i <= 6; i++) jedaSetelahGagal(i)],
      const [
        Duration(seconds: 15),
        Duration(minutes: 1),
        Duration(minutes: 5),
        Duration(minutes: 15),
        Duration(minutes: 15),
        Duration(minutes: 15),
      ],
    );
  });

  test('item yang ditolak dan menunggu giliran tidak dianggap siap', () {
    AntreanKirimData entri(String? alasan, DateTime? ditolakPada) =>
        AntreanKirimData(
          id: 1,
          jenis: 'log_minum',
          dataId: 'l-1',
          dibuatPada: waktuTes,
          alasanDitolak: alasan,
          jumlahDitolak: alasan == null ? 0 : 1,
          ditolakPada: ditolakPada,
        );
    bool siap(AntreanKirimData e, DateTime saat) =>
        adaYangSiapDikirim([e], saat);
    final sejamLagi = waktuTes.add(jedaCobaLagi);

    expect(adaYangSiapDikirim(const [], waktuTes), isFalse);
    expect(siap(entri(null, null), waktuTes), isTrue);
    final sementara = entri(alasanTanggalDiLuarJadwal, waktuTes);
    expect(siap(sementara, waktuTes), isFalse);
    expect(siap(sementara, sejamLagi), isTrue);
    expect(siap(entri(alasanDataTidakValid, waktuTes), sejamLagi), isFalse);
  });

  group('di aplikasi', () {
    late AppDatabase db;
    late ServerPalsu server;
    late ServerSinkronPalsu sinkronServer;
    late StreamController<bool> koneksi;
    late int percobaan;
    late int sedangBerjalan;
    late int palingBanyakBersamaan;
    late bool putus;

    /// Bila diisi, balasan server ditahan sampai completer ini selesai.
    Completer<void>? tahan;

    setUp(() {
      db = buatDatabaseTes();
      koneksi = StreamController<bool>(sync: true);
      sinkronServer = ServerSinkronPalsu();
      percobaan = sedangBerjalan = palingBanyakBersamaan = 0;
      putus = false;
      tahan = null;
      server = ServerPalsu(jedaSegarkan: Duration.zero)
        ..penanganSinkron = (isi) async {
          percobaan++;
          sedangBerjalan++;
          if (sedangBerjalan > palingBanyakBersamaan) {
            palingBanyakBersamaan = sedangBerjalan;
          }
          try {
            if (putus) throw const SocketException('jaringan putus');
            final balasan = await sinkronServer.tangani(isi);
            await tahan?.future;
            return balasan;
          } finally {
            sedangBerjalan--;
          }
        };
    });

    tearDown(() => koneksi.close());

    Future<void> pasang(WidgetTester tester) async {
      await PemilikDataRepository(db).setelPemilik(penggunaTes.id);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...overrideTes(db, LayananNotifikasiPalsu(), server: server),
            aliranKoneksiProvider.overrideWithValue(koneksi.stream),
          ],
          child: const SiputriApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    ProviderContainer wadah(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(SiputriApp)));

    JadwalRepository jadwal() =>
        JadwalRepository(db, waktuSekarang: () => waktuTes);

    Future<String> tambahJadwal(WidgetTester tester, String jam) async =>
        (await tester.runAsync(
          () => jadwal().buatJadwal(jam: jam, hariMinggu: 4),
        ))!;

    /// Memajukan waktu lalu menyelesaikan pekerjaan yang terpicu.
    Future<void> maju(WidgetTester tester, Duration lama) async {
      await tester.pump(lama);
      await tester.pumpAndSettle();
    }

    void siklus(WidgetTester tester, List<AppLifecycleState> urutan) {
      for (final s in urutan) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
    }

    void keLatar(WidgetTester tester) => siklus(tester, const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);

    void keDepan(WidgetTester tester) => siklus(tester, const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);

    Future<bool> antreanKosong() async =>
        (await db.select(db.antreanKirim).get()).isEmpty;

    testWidgets('setiap jenis perubahan terkirim sendiri setelah 2 detik', (
      tester,
    ) async {
      await pasang(tester);
      final haid = PeriodeHaidRepository(
        db,
        waktuSekarang: () => waktuTes,
        zonaPerangkat: 'Asia/Jakarta',
      );
      late String idJadwal;
      final perubahan = <String, Future<void> Function()>{
        'buat jadwal': () async {
          idJadwal = await jadwal().buatJadwal(jam: '08:00', hariMinggu: 4);
        },
        'catat minum': () => LogMinumRepository(
          db,
          waktuSekarang: () => waktuTes,
        ).catatDiminum(jadwalId: idJadwal, tanggalTerjadwal: '2026-12-10'),
        'mulai haid': () async {
          await haid.mulaiHaid(penggunaTes.id, '2026-12-09');
        },
        'selesai haid': () => haid.selesaiHaid(penggunaTes.id, '2026-12-10'),
        'pernah haid': () => ProfilPenggunaRepository(
          db,
          waktuSekarang: () => waktuTes,
        ).simpanPernahHaid(penggunaTes.id, true),
        'hapus jadwal': () => jadwal().hapusJadwal(idJadwal),
      };
      for (final MapEntry(key: nama, value: ubah) in perubahan.entries) {
        final awal = percobaan;
        await tester.runAsync(ubah);
        await maju(tester, const Duration(seconds: 2));
        expect(percobaan, awal + 1, reason: nama);
        expect(await antreanKosong(), isTrue, reason: nama);
      }
      await bongkar(tester, db);
    });

    testWidgets('perubahan beruntun digabung menjadi satu kiriman', (
      tester,
    ) async {
      await pasang(tester);
      final awal = percobaan;
      for (final jam in ['07:00', '12:00', '19:00']) {
        await tambahJadwal(tester, jam);
        await tester.pump(const Duration(seconds: 1));
      }
      expect(percobaan, awal);
      await maju(tester, const Duration(seconds: 2));
      expect(percobaan, awal + 1);
      expect(sinkronServer.jadwal, hasLength(3));
      await bongkar(tester, db);
    });

    testWidgets('resume mengirim catatan dari proses notifikasi', (
      tester,
    ) async {
      await pasang(tester);
      keLatar(tester);
      await maju(tester, const Duration(seconds: 1));
      final awal = percobaan;
      // Koneksi database lain (isolate notifikasi) tidak mengabari stream
      // di sini, jadi baris disisipkan tanpa pemberitahuan drift.
      await tester.runAsync(
        () => db.customStatement(
          "INSERT INTO antrean_kirim (jenis, data_id, dibuat_pada) "
          "VALUES ('jadwal', 'dari-notifikasi', 0)",
        ),
      );
      await maju(tester, const Duration(seconds: 10));
      expect(percobaan, awal);

      keDepan(tester);
      await maju(tester, jedaSinkronOtomatis);
      expect(percobaan, awal + 1);
      expect(await antreanKosong(), isTrue);
      await bongkar(tester, db);
    });

    testWidgets('meninggalkan aplikasi: yang menunggu jeda langsung dikirim', (
      tester,
    ) async {
      await pasang(tester);
      final awal = percobaan;
      await tambahJadwal(tester, '07:00');
      await tester.pump(const Duration(milliseconds: 100));
      expect(percobaan, awal);
      keLatar(tester);
      await maju(tester, const Duration(milliseconds: 100));
      expect(percobaan, awal + 1);
      expect(await antreanKosong(), isTrue);

      // Tanpa perubahan, meninggalkan aplikasi tidak mengirim apa pun.
      keDepan(tester);
      await maju(tester, jedaSinkronOtomatis);
      final setelahResume = percobaan;
      keLatar(tester);
      await maju(tester, jedaSinkronOtomatis);
      expect(percobaan, setelahResume);
      keDepan(tester);
      await bongkar(tester, db);
    });

    testWidgets('koneksi kembali: antrean terkirim tanpa menunggu giliran', (
      tester,
    ) async {
      await pasang(tester);
      koneksi.add(true);
      await maju(tester, jedaSinkronOtomatis);
      final awal = percobaan;
      expect(awal, 1, reason: 'kabar pertama bukan "koneksi kembali"');

      koneksi.add(false);
      putus = true;
      await tambahJadwal(tester, '07:00');
      await maju(tester, jedaSinkronOtomatis);
      await maju(tester, const Duration(seconds: 15));
      await maju(tester, const Duration(minutes: 1));
      final selamaPutus = percobaan;
      expect(selamaPutus, awal + 3);

      // Giliran berikutnya masih 5 menit lagi.
      putus = false;
      koneksi.add(true);
      await maju(tester, jedaSinkronOtomatis);
      expect(percobaan, selamaPutus + 1);
      expect(await antreanKosong(), isTrue);
      await bongkar(tester, db);
    });

    testWidgets('tunda dan catat minum dari notifikasi selagi aplikasi hidup: '
        'digabung jadi satu kiriman setelah 2 detik', (tester) async {
      await pasang(tester);
      final id = await tambahJadwal(tester, '07:00');
      await maju(tester, jedaSinkronOtomatis);
      final awal = percobaan;

      // Tunda tidak menambah antrean, tetapi tetap memicu kiriman.
      final log = LogMinumRepository(db, waktuSekarang: () => waktuTes);
      Future<bool> kabari() async =>
          (await tester.runAsync(() => kabariAplikasi()))!;
      await tester.runAsync(
        () => log.tunda(jadwalId: id, tanggalTerjadwal: '2026-12-10'),
      );
      expect(await antreanKosong(), isTrue);
      expect(await kabari(), isTrue);
      await maju(tester, jedaSinkronOtomatis);
      expect(percobaan, awal + 1);

      expect(await kabari(), isTrue);
      await tester.runAsync(
        () => log.catatDiminum(jadwalId: id, tanggalTerjadwal: '2026-12-10'),
      );
      expect(await kabari(), isTrue);
      await maju(tester, jedaSinkronOtomatis);
      expect(percobaan, awal + 2);
      expect(sinkronServer.log.values.single['jumlah_tunda'], 1);
      await bongkar(tester, db);
    });

    testWidgets('isolate notifikasi yang mengirim: teks Profil ikut benar', (
      tester,
    ) async {
      await pasang(tester);
      putus = true;
      await tambahJadwal(tester, '07:00');
      await maju(tester, jedaSinkronOtomatis);
      await tester.tap(find.text(Teks.navProfil));
      await tester.pumpAndSettle();
      expect(find.text(Teks.menungguDikirim(1)), findsOneWidget);
      expect(find.textContaining('pukul 09:00'), findsOneWidget);

      // Koneksi lain mengosongkan antrean dan mencatat waktu kirim; stream
      // di aplikasi tidak tahu sampai dikabari.
      final waktu =
          waktuTes.add(const Duration(minutes: 30)).millisecondsSinceEpoch ~/
          1000;
      await tester.runAsync(() async {
        await db.customStatement('DELETE FROM antrean_kirim');
        await db.customStatement(
          'UPDATE pengaturan_sinkron SET terakhir_sinkron = $waktu',
        );
        await kabariAplikasi();
      });
      await tester.pumpAndSettle();
      expect(find.text(Teks.semuaTerkirim), findsOneWidget);
      expect(find.textContaining('pukul 09:30'), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('berkala tiap 5 menit hanya bila ada antrean dan di depan', (
      tester,
    ) async {
      await pasang(tester);
      keDepan(tester);
      await maju(tester, jedaSinkronOtomatis);
      final awal = percobaan;
      await maju(tester, selangSinkronBerkala);
      await maju(tester, selangSinkronBerkala);
      expect(percobaan, awal, reason: 'antrean kosong');

      Future<void> sisipkanDiam() => tester.runAsync(
        () => db.customStatement(
          "INSERT INTO antrean_kirim (jenis, data_id, dibuat_pada) "
          "VALUES ('jadwal', 'tanpa-kabar', 0)",
        ),
      );
      await sisipkanDiam();
      await maju(tester, selangSinkronBerkala);
      expect(percobaan, awal + 1);
      expect(await antreanKosong(), isTrue);

      keLatar(tester);
      await sisipkanDiam();
      await maju(tester, selangSinkronBerkala * 2);
      expect(percobaan, awal + 1, reason: 'di latar belakang');
      keDepan(tester);
      await bongkar(tester, db);
    });

    testWidgets('gagal: diulang 15 d, 1 m, 5 m, 15 m, lalu terkirim sekali', (
      tester,
    ) async {
      await pasang(tester);
      keDepan(tester);
      await maju(tester, jedaSinkronOtomatis);
      putus = true;
      final id = await tambahJadwal(tester, '07:00');
      await maju(tester, jedaSinkronOtomatis);
      var harapan = percobaan;
      for (final jeda in [...jedaUlangKirim, jedaUlangKirim.last]) {
        // Longgar 5 detik: tiap `pumpAndSettle` ikut memajukan jam tes.
        await maju(tester, jeda - const Duration(seconds: 5));
        expect(percobaan, harapan, reason: 'sebelum $jeda');
        await maju(tester, const Duration(seconds: 5));
        expect(percobaan, ++harapan, reason: 'setelah $jeda');
      }

      putus = false;
      await maju(tester, jedaUlangKirim.last);
      expect(await antreanKosong(), isTrue);
      final kiriman = sinkronServer.permintaan
          .expand((p) => (p['jadwal'] as List).cast<Map>())
          .where((j) => j['id'] == id);
      expect(kiriman, hasLength(1));

      // Setelah berhasil, tidak ada pengulangan yang tersisa.
      final selesai = percobaan;
      await maju(tester, const Duration(minutes: 30));
      expect(percobaan, selesai);

      // Kegagalan berikutnya mulai lagi dari jeda terpendek.
      putus = true;
      await tambahJadwal(tester, '19:00');
      await maju(tester, jedaSinkronOtomatis);
      await maju(tester, jedaUlangKirim.first);
      expect(percobaan, selesai + 2);
      await bongkar(tester, db);
    });

    testWidgets('balasan hilang di jalan: diulang tanpa data ganda', (
      tester,
    ) async {
      await pasang(tester);
      sinkronServer.putusSetelahSimpan = true;
      await tambahJadwal(tester, '07:00');
      await maju(tester, jedaSinkronOtomatis);
      expect(sinkronServer.jadwal, hasLength(1));
      expect(await antreanKosong(), isFalse);

      sinkronServer.putusSetelahSimpan = false;
      await maju(tester, jedaUlangKirim.first);
      expect(sinkronServer.jadwal, hasLength(1));
      expect(await antreanKosong(), isTrue);
      await bongkar(tester, db);
    });

    testWidgets('satu pengiriman aktif; perubahan selagi mengirim menyusul', (
      tester,
    ) async {
      await pasang(tester);
      final awal = percobaan;
      tahan = Completer<void>();
      await tambahJadwal(tester, '07:00');
      await maju(tester, jedaSinkronOtomatis);
      expect(sedangBerjalan, 1);

      // Semua pemicu selagi balasan belum datang.
      final idKedua = await tambahJadwal(tester, '19:00');
      final manual = wadah(tester)
          .read(pengendaliSinkronProvider.notifier)
          .sinkronSekarang();
      koneksi
        ..add(false)
        ..add(true);
      keLatar(tester);
      keDepan(tester);
      // `pump`, bukan `pumpAndSettle`: tidak ada yang selesai dulu.
      await tester.pump(const Duration(seconds: 5));
      expect(percobaan, awal + 1);

      final penahan = tahan!;
      tahan = null;
      penahan.complete();
      await tester.pumpAndSettle();
      expect(await manual, isNotNull);

      // Perubahan kedua tidak menunggu pemeriksaan berkala.
      await maju(tester, jedaSinkronOtomatis);
      expect(percobaan, awal + 2);
      expect(sinkronServer.jadwal.keys, contains(idKedua));
      expect(await antreanKosong(), isTrue);
      expect(palingBanyakBersamaan, 1);
      await bongkar(tester, db);
    });

    testWidgets('keluar: jeda dan pengulangan batal, masuk lagi terkirim', (
      tester,
    ) async {
      await pasang(tester);
      putus = true;
      await tambahJadwal(tester, '07:00');
      await maju(tester, jedaSinkronOtomatis);
      final saatKeluar = percobaan;
      // Pengulangan sudah dijadwalkan, dan satu jeda baru sedang berjalan.
      await tambahJadwal(tester, '19:00');
      await tester.pump(const Duration(milliseconds: 100));

      final sesi = wadah(tester).read(sesiProvider.notifier);
      final keluar = sesi.keluar();
      await tester.pumpAndSettle();
      await keluar;
      putus = false;
      koneksi
        ..add(false)
        ..add(true);
      keLatar(tester);
      keDepan(tester);
      await maju(tester, const Duration(hours: 1));
      expect(percobaan, saatKeluar);
      expect(wadah(tester).read(sesiBerakhirProvider), isFalse);
      expect(await db.select(db.antreanKirim).get(), hasLength(2));

      final masuk = sesi.masuk('0812 3456 7890', ServerPalsu.kataSandiBenar);
      await tester.pumpAndSettle();
      await masuk;
      await tester.pumpAndSettle();
      expect(sinkronServer.jadwal, hasLength(2));
      expect(await antreanKosong(), isTrue);
      await bongkar(tester, db);
    });

    testWidgets('keluar selagi mengirim lalu gagal: tidak diulang', (
      tester,
    ) async {
      await pasang(tester);
      tahan = Completer<void>();
      await tambahJadwal(tester, '07:00');
      await maju(tester, jedaSinkronOtomatis);
      final saatKeluar = percobaan;
      final keluar = wadah(tester).read(sesiProvider.notifier).keluar();
      await tester.pumpAndSettle();
      await keluar;
      tahan!.completeError(const SocketException('jaringan putus'));
      await tester.pumpAndSettle();
      await maju(tester, const Duration(hours: 1));
      expect(percobaan, saatKeluar);
      await bongkar(tester, db);
    });

    testWidgets('sesi berakhir: ke layar Masuk, tidak diulang', (tester) async {
      await pasang(tester);
      final pengendali = wadah(tester).read(pengendaliSinkronProvider.notifier);
      server.accessSah = null;
      server.refreshSah = null;
      // Sesi dicabut server: berakhir di layar Masuk, tanpa pengulangan.
      await tambahJadwal(tester, '07:00');
      await maju(tester, jedaSinkronOtomatis);
      final segarkan = server.jumlahSegarkan;
      expect(wadah(tester).read(sesiBerakhirProvider), isTrue);
      expect(pengendali.state.galatTerakhir, JenisKesalahan.sesiBerakhir);
      await maju(tester, const Duration(hours: 1));
      expect(server.jumlahSegarkan, segarkan);
      await bongkar(tester, db);
    });
  });
}
