import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/data/local/pemilik_data_repository.dart';
import 'package:siputri/data/sync/sinkron_provider.dart';
import 'package:siputri/features/auth/sesi_provider.dart';
import 'package:siputri/main.dart';

import '../bantuan_tes.dart';
import '../data/remote/server_palsu.dart';
import '../data/sync/server_sinkron_palsu.dart';
import '../notifications/layanan_palsu.dart';

/// Sinkron otomatis dari antrean kirim. Perubahan pertama
/// setelah antrean kosong juga harus memicu sinkron, walau `MAX(id)` antrean
/// kosong bernilai null.
void main() {
  group('perluSinkronKarenaAntrean', () {
    const memuat = AsyncLoading<int?>();
    AsyncValue<int?> nilai(int? n) => AsyncData<int?>(n);

    test('pembacaan pertama tidak memicu', () {
      expect(perluSinkronKarenaAntrean(null, nilai(3)), isFalse);
      expect(perluSinkronKarenaAntrean(memuat, nilai(3)), isFalse);
      expect(perluSinkronKarenaAntrean(memuat, nilai(null)), isFalse);
    });

    test('dari kosong ke ada isi memicu (akar masalah lama)', () {
      expect(perluSinkronKarenaAntrean(nilai(null), nilai(1)), isTrue);
      expect(perluSinkronKarenaAntrean(nilai(null), nilai(42)), isTrue);
    });

    test('bertambah memicu, berkurang atau kosong tidak', () {
      expect(perluSinkronKarenaAntrean(nilai(4), nilai(5)), isTrue);
      expect(perluSinkronKarenaAntrean(nilai(5), nilai(5)), isFalse);
      expect(perluSinkronKarenaAntrean(nilai(5), nilai(3)), isFalse);
      expect(perluSinkronKarenaAntrean(nilai(5), nilai(null)), isFalse);
    });
  });

  group('di aplikasi', () {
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

    /// Berapa kali data [id] dikirim ke server dalam semua permintaan.
    int jumlahKirim(String jenis, String id) => sinkronServer.permintaan
        .expand((p) => (p[jenis] as List? ?? const []).cast<Map>())
        .where((d) => d['id'] == id)
        .length;

    testWidgets('masuk: jadwal dan periode haid dari HP lain terambil', (
      tester,
    ) async {
      sinkronServer.simpanJadwal({
        'id': 'j-hp-lain',
        'jam': '20:00',
        'zona_waktu': 'Asia/Jakarta',
        'hari_minggu': 4,
        'tanggal_mulai': '2026-12-01',
        'tanggal_selesai': null,
        'dihapus_pada': null,
        'dibuat_pada': '2026-12-01T00:00:00Z',
        'diperbarui_pada': '2026-12-01T00:00:00Z',
      });
      sinkronServer.simpanPeriode({
        'id': 'p-hp-lain',
        'mulai': '2026-12-08',
        'selesai': null,
        'dihapus_pada': null,
        'dibuat_pada': '2026-12-08T01:00:00Z',
        'diperbarui_pada': '2026-12-08T01:00:00Z',
      });

      // HP baru: belum masuk, lalu masuk lewat jalur yang sama dengan
      // layar Masuk (pemilik data HP ditetapkan saat itu).
      await pasang(tester, masuk: false);
      expect(sinkronServer.permintaan, isEmpty);
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(SiputriApp)),
      );
      final masuk = wadah
          .read(sesiProvider.notifier)
          .masuk('0812 3456 7890', ServerPalsu.kataSandiBenar);
      await tester.pumpAndSettle();
      await masuk;
      await tester.pumpAndSettle();
      expect(sinkronServer.permintaan, hasLength(1));

      final jadwal = await db.select(db.jadwal).getSingle();
      expect((jadwal.id, jadwal.hariMinggu), ('j-hp-lain', 4));
      final periode = await db.select(db.periodeHaid).getSingle();
      expect((periode.id, periode.mulai), ('p-hp-lain', '2026-12-08'));
      expect(periode.penggunaId, penggunaTes.id);
      await bongkar(tester, db);
    });

    testWidgets('satu perubahan setelah antrean kosong memicu sinkron, '
        'sekali saja', (tester) async {
      await pasang(tester);
      expect(await db.select(db.antreanKirim).get(), isEmpty);
      final awal = sinkronServer.permintaan.length;

      // Hanya SATU perubahan setelah antrean kosong.
      final idJadwal = await tester.runAsync(
        () => JadwalRepository(
          db,
          waktuSekarang: () => waktuTes,
        ).buatJadwal(jam: '19:00', hariMinggu: 4),
      );
      await tester.pump(jedaSinkronOtomatis);
      await tester.pumpAndSettle();

      expect(sinkronServer.permintaan.length, awal + 1);
      expect(sinkronServer.jadwal.keys, contains(idJadwal));
      expect(await db.select(db.antreanKirim).get(), isEmpty);

      // Perubahan berikutnya juga terkirim sendiri, setelah antrean kosong
      // lagi.
      await tester.runAsync(
        () => LogMinumRepository(
          db,
          waktuSekarang: () => waktuTes,
        ).catatDiminum(jadwalId: idJadwal!, tanggalTerjadwal: '2026-12-10'),
      );
      await tester.pump(jedaSinkronOtomatis);
      await tester.pumpAndSettle();
      expect(sinkronServer.permintaan.length, awal + 2);
      expect(sinkronServer.log, hasLength(1));

      // Tanpa pengiriman ganda: setiap data dikirim tepat sekali, dan
      // sinkron yang mengosongkan antrean tidak memicu sinkron lagi.
      expect(jumlahKirim('jadwal', idJadwal!), 1);
      final idLog = (await db.select(db.logMinum).getSingle()).id;
      expect(jumlahKirim('log_minum', idLog), 1);
      await tester.pump(jedaSinkronOtomatis * 2);
      await tester.pumpAndSettle();
      expect(sinkronServer.permintaan.length, awal + 2);
      await bongkar(tester, db);
    });

    testWidgets('sinkron diulang tetap idempoten', (tester) async {
      sinkronServer.simpanPeriode({
        'id': 'p-1',
        'mulai': '2026-11-01',
        'selesai': '2026-11-05',
        'dihapus_pada': null,
        'dibuat_pada': '2026-11-01T01:00:00Z',
        'diperbarui_pada': '2026-11-05T01:00:00Z',
      });
      await JadwalRepository(
        db,
        waktuSekarang: () => waktuTes,
      ).buatJadwal(jam: '07:00', hariMinggu: 1);
      // Seperti HP yang sudah pernah masuk.
      await PemilikDataRepository(db).setelPemilik(penggunaTes.id);
      await pasang(tester);

      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(SiputriApp)),
      );
      final pengendali = wadah.read(pengendaliSinkronProvider.notifier);
      for (var i = 0; i < 3; i++) {
        final selesai = pengendali.sinkronSekarang();
        await tester.pumpAndSettle();
        await selesai;
      }

      expect(await db.select(db.jadwal).get(), hasLength(1));
      expect(await db.select(db.periodeHaid).get(), hasLength(1));
      expect(sinkronServer.jadwal, hasLength(1));
      expect(sinkronServer.periode, hasLength(1));
      expect(await db.select(db.antreanKirim).get(), isEmpty);
      final idJadwal = (await db.select(db.jadwal).getSingle()).id;
      expect(jumlahKirim('jadwal', idJadwal), 1);
      await bongkar(tester, db);
    });
  });
}
