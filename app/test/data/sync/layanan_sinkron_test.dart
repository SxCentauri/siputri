import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/data/remote/kesalahan_api.dart';
import 'package:siputri/data/sync/aturan_antrean.dart';
import 'package:siputri/data/sync/layanan_sinkron.dart';

import '../../bantuan_tes.dart';
import '../remote/server_palsu.dart';
import 'server_sinkron_palsu.dart';

void main() {
  late AppDatabase db;
  late ServerSinkronPalsu sinkronServer;
  late LayananSinkron layanan;
  late JadwalRepository jadwalRepo;
  late LogMinumRepository logRepo;
  late DateTime sekarang;

  setUp(() async {
    db = buatDatabaseTes();
    sekarang = waktuTes;
    sinkronServer = ServerSinkronPalsu();
    final server = ServerPalsu(jedaSegarkan: Duration.zero)
      ..penanganSinkron = sinkronServer.tangani;
    final klien = server.buatKlien(PenyimpananTokenMemori());
    await klien.simpanSesi(server.buatSesi());
    layanan = LayananSinkron(db, klien, waktuSekarang: () => sekarang);
    jadwalRepo = JadwalRepository(db, waktuSekarang: () => sekarang);
    logRepo = LogMinumRepository(db, waktuSekarang: () => sekarang);
  });

  tearDown(() => db.close());

  Future<List<AntreanKirimData>> antrean() => db.select(db.antreanKirim).get();
  Future<String?> sejak() async =>
      (await db.select(db.pengaturanSinkron).getSingle()).sejak;

  /// [jumlah] log diminum untuk satu jadwal, satu per tanggal.
  Future<String> buatBanyakLog(int jumlah) async {
    final jadwalId = await jadwalRepo.buatJadwal(
      jam: '07:00',
      tanggalMulai: '2023-01-01',
    );
    final awal = DateTime.utc(2023, 1, 1);
    for (var i = 0; i < jumlah; i++) {
      final t = awal.add(Duration(days: i)).toIso8601String().substring(0, 10);
      await logRepo.catatDiminum(jadwalId: jadwalId, tanggalTerjadwal: t);
    }
    return jadwalId;
  }

  group('pengiriman', () {
    test(
      '1201 log dipecah per 500, jadwal lebih dulu, antrean kosong',
      () async {
        await buatBanyakLog(1201);

        final hasil = await layanan.sinkron();

        final ukuran = [
          for (final p in sinkronServer.permintaan)
            ((p['jadwal'] as List).length, (p['log_minum'] as List).length),
        ];
        expect(ukuran, [(1, 500), (0, 500), (0, 201)]);
        expect(sinkronServer.log, hasLength(1201));
        expect(hasil.terkirim, 1202);
        expect(await antrean(), isEmpty);
      },
    );

    test(
      'waktu_server disimpan persis sebagai teks untuk sejak berikutnya',
      () async {
        await jadwalRepo.buatJadwal(jam: '07:00');
        sinkronServer.waktuServer = (_) => '2026-12-10T02:00:00.000001Z';

        await layanan.sinkron();
        expect(await sejak(), '2026-12-10T02:00:00.000001Z');

        await layanan.sinkron();
        expect(
          sinkronServer.permintaan.last['sejak'],
          '2026-12-10T02:00:00.000001Z',
        );
      },
    );

    test(
      'kirim ulang aman: balasan hilang, kiriman kedua tidak menggandakan',
      () async {
        final jadwalId = await jadwalRepo.buatJadwal(jam: '07:00');
        await logRepo.catatDiminum(
          jadwalId: jadwalId,
          tanggalTerjadwal: '2026-12-10',
        );
        sinkronServer.putusSetelahSimpan = true;

        final galat = await layanan
            .sinkron()
            .then<Object?>((_) => null)
            .catchError((Object e) => e);
        expect((galat as KesalahanApi).jenis, JenisKesalahan.tanpaInternet);
        expect(await antrean(), hasLength(2), reason: 'antrean tetap utuh');
        expect(await sejak(), isNull);

        await layanan.sinkron();
        await layanan.sinkron();

        expect(sinkronServer.jadwal, hasLength(1));
        expect(sinkronServer.log, hasLength(1));
        expect(await antrean(), isEmpty);
        expect(await db.select(db.logMinum).get(), hasLength(1));
        // Sinkron ketiga tidak membawa apa pun.
        expect(sinkronServer.permintaan.last['log_minum'], isEmpty);
      },
    );

    test('perubahan selagi permintaan berjalan tidak ikut terhapus', () async {
      final jadwalId = await jadwalRepo.buatJadwal(jam: '07:00');
      sinkronServer.selagiBerjalan = () async {
        sinkronServer.selagiBerjalan = null;
        await logRepo.catatDiminum(
          jadwalId: jadwalId,
          tanggalTerjadwal: '2026-12-10',
        );
      };

      await layanan.sinkron();

      // Putaran pertama hanya membawa jadwal; log baru ikut di sinkron
      // berikutnya karena antreannya masuk setelah kiriman disiapkan.
      expect(sinkronServer.permintaan.first['log_minum'], isEmpty);
      final sisa = await antrean();
      expect(sisa.map((e) => e.jenis), ['log_minum']);

      await layanan.sinkron();
      expect(await antrean(), isEmpty);
      expect(sinkronServer.log, hasLength(1));
    });

    test('sinkron yang dipanggil bersamaan hanya berjalan sekali', () async {
      await jadwalRepo.buatJadwal(jam: '07:00');
      await Future.wait([layanan.sinkron(), layanan.sinkron()]);
      expect(sinkronServer.permintaan, hasLength(1));
    });

    test('selisih jam HP dihitung dari waktu_server', () async {
      sinkronServer.waktuServer = (_) => '2026-12-10T02:07:00.000000Z';
      final hasil = await layanan.sinkron();
      expect(hasil.selisihJam, const Duration(minutes: 7));
    });
  });

  group('item ditolak', () {
    test(
      'data_tidak_valid: berhenti dikirim, item lain tetap terkirim',
      () async {
        final rusak = await jadwalRepo.buatJadwal(jam: '07:00');
        await jadwalRepo.buatJadwal(jam: '19:00');
        sinkronServer.tolak[rusak] = alasanDataTidakValid;

        final hasil = await layanan.sinkron();
        expect(hasil.terkirim, 1);
        expect(hasil.ditolak, 1);
        final sisa = await antrean();
        expect(sisa, hasLength(1));
        expect(sisa.single.dataId, rusak);
        expect(sisa.single.alasanDitolak, alasanDataTidakValid);
        expect(ringkasAntrean(sisa).ditolak, 1);
        expect(ringkasAntrean(sisa).belumTerkirim, 0);

        // Sehari kemudian pun tidak dikirim lagi.
        sekarang = sekarang.add(const Duration(days: 1));
        await layanan.sinkron();
        expect(sinkronServer.permintaan.last['jadwal'], isEmpty);
      },
    );

    test('data yang ditolak lalu diubah pengguna dikirim lagi', () async {
      final id = await jadwalRepo.buatJadwal(jam: '07:00');
      sinkronServer.tolak[id] = alasanDataTidakValid;
      await layanan.sinkron();

      sinkronServer.tolak.clear();
      sekarang = sekarang.add(const Duration(minutes: 1));
      await jadwalRepo.hapusJadwal(id);
      await layanan.sinkron();

      expect(await antrean(), isEmpty);
      expect(sinkronServer.jadwal[id]?['dihapus_pada'], isNotNull);
    });

    test('tanggal_di_luar_jadwal: dicoba lagi setelah 1 jam, berhenti setelah 5 kali', () async {
      final jadwalId = await jadwalRepo.buatJadwal(jam: '07:00');
      await layanan.sinkron();
      await logRepo.catatDiminum(
        jadwalId: jadwalId,
        tanggalTerjadwal: '2026-12-10',
      );
      final logId = (await db.select(db.logMinum).getSingle()).id;
      sinkronServer.tolak[logId] = alasanTanggalDiLuarJadwal;

      int jumlahKirimLog() => sinkronServer.permintaan
          .where((p) => (p['log_minum'] as List).isNotEmpty)
          .length;

      await layanan.sinkron();
      expect(jumlahKirimLog(), 1);

      // Belum 1 jam: tidak dikirim.
      sekarang = sekarang.add(const Duration(minutes: 30));
      await layanan.sinkron();
      expect(jumlahKirimLog(), 1);
      expect(ringkasAntrean(await antrean()).belumTerkirim, 1);

      for (var i = 2; i <= 5; i++) {
        sekarang = sekarang.add(const Duration(hours: 1));
        await layanan.sinkron();
        expect(jumlahKirimLog(), i);
      }

      // Sudah 5 kali ditolak: berhenti.
      sekarang = sekarang.add(const Duration(days: 1));
      await layanan.sinkron();
      expect(jumlahKirimLog(), 5);
      final sisa = await antrean();
      expect(sisa.single.jumlahDitolak, batasDitolak);
      expect(ringkasAntrean(sisa).ditolak, 1);

      // Log di HP tidak dibuang.
      expect(await db.select(db.logMinum).get(), hasLength(1));
    });

    test('alasan sementara yang lalu diterima: antrean bersih', () async {
      final jadwalId = await jadwalRepo.buatJadwal(jam: '07:00');
      await layanan.sinkron();
      await logRepo.catatDiminum(
        jadwalId: jadwalId,
        tanggalTerjadwal: '2026-12-10',
      );
      final logId = (await db.select(db.logMinum).getSingle()).id;
      sinkronServer.tolak[logId] = alasanTanggalDiLuarJadwal;
      await layanan.sinkron();

      sinkronServer.tolak.clear();
      sekarang = sekarang.add(const Duration(hours: 2));
      await layanan.sinkron();
      expect(await antrean(), isEmpty);
      expect(sinkronServer.log, contains(logId));
    });

    test('perubahan_tidak_diizinkan: versi server diterapkan di HP', () async {
      final id = await jadwalRepo.buatJadwal(jam: '07:00');
      final lokal = await (db.select(db.jadwal)).getSingle();
      sinkronServer.simpanJadwal({...jadwalKeJson(lokal), 'jam': '06:00'});
      sinkronServer.tolak[id] = alasanPerubahanTidakDiizinkan;

      await layanan.sinkron();

      expect((await db.select(db.jadwal).getSingle()).jam, '06:00');
      expect(await antrean(), isEmpty);
    });
  });

  group('hari minum mingguan', () {
    test('hari_minggu terkirim dan kembali utuh', () async {
      final id = await jadwalRepo.buatJadwal(jam: '07:00', hariMinggu: 3);

      await layanan.sinkron();

      expect(sinkronServer.jadwal[id]!['hari_minggu'], 3);
      expect(await antrean(), isEmpty);
      await layanan.sinkron();
      expect((await db.select(db.jadwal).getSingle()).hariMinggu, 3);
    });

    test('jadwal dari server diterapkan dengan hari_minggu', () async {
      sinkronServer.simpanJadwal({
        'id': 'j-mingguan',
        'jam': '20:00',
        'zona_waktu': 'Asia/Jakarta',
        'hari_minggu': 7,
        'tanggal_mulai': '2026-12-01',
        'tanggal_selesai': null,
        'dihapus_pada': null,
        'dibuat_pada': '2026-12-01T00:00:00Z',
        'diperbarui_pada': '2026-12-01T00:00:00Z',
      });

      await layanan.sinkron();

      expect((await db.select(db.jadwal).getSingle()).hariMinggu, 7);
    });

    test('jadwal lama tanpa hari dikirim dengan hari_minggu null', () async {
      final id = await jadwalRepo.buatJadwal(jam: '07:00');

      await layanan.sinkron();

      final terkirim = sinkronServer.jadwal[id]!;
      expect(terkirim.containsKey('hari_minggu'), isTrue);
      expect(terkirim['hari_minggu'], isNull);
    });
  });

  group('menerima dari server', () {
    test('data dari HP lain diterapkan dan tunda lokal dibersihkan', () async {
      sinkronServer.simpanJadwal({
        'id': 'j-lain',
        'jam': '20:00',
        'zona_waktu': 'Asia/Makassar',
        'tanggal_mulai': '2026-12-01',
        'tanggal_selesai': null,
        'dihapus_pada': null,
        'dibuat_pada': '2026-12-01T00:00:00Z',
        'diperbarui_pada': '2026-12-01T00:00:00Z',
      });
      sinkronServer.simpanLog({
        'id': 'l-lain',
        'jadwal_id': 'j-lain',
        'tanggal_terjadwal': '2026-12-09',
        'status': 'dilewati',
        'jumlah_tunda': 2,
        'dikonfirmasi_pada': '2026-12-09T12:30:00.123456Z',
      });

      final hasil = await layanan.sinkron();

      expect(hasil.jadwalDiterapkan, 1);
      expect(hasil.logDiterapkan, 1);
      final j = await db.select(db.jadwal).getSingle();
      expect(j.zonaWaktu, 'Asia/Makassar');
      final l = await db.select(db.logMinum).getSingle();
      expect(l.status, 'dilewati');
      expect(l.jumlahTunda, 2);
      // Data dari server tidak masuk antrean kirim.
      expect(await antrean(), isEmpty);
    });

    test(
      'konflik log: log server menggantikan log HP untuk kejadian yang sama',
      () async {
        final jadwalId = await jadwalRepo.buatJadwal(jam: '07:00');
        await layanan.sinkron();
        sinkronServer.simpanLog({
          'id': 'l-server',
          'jadwal_id': jadwalId,
          'tanggal_terjadwal': '2026-12-10',
          'status': 'diminum',
          'jumlah_tunda': 1,
          'dikonfirmasi_pada': '2026-12-10T01:00:00Z',
        });
        await logRepo.catatDiminum(
          jadwalId: jadwalId,
          tanggalTerjadwal: '2026-12-10',
        );
        await db
            .into(db.tunda)
            .insert(
              TundaCompanion.insert(
                jadwalId: jadwalId,
                tanggalTerjadwal: '2026-12-11',
                jumlahTunda: 1,
              ),
            );

        await layanan.sinkron();

        final semuaLog = await db.select(db.logMinum).get();
        expect(semuaLog.map((l) => l.id), ['l-server']);
        expect(await antrean(), isEmpty);
        // Tunda kejadian lain tidak tersentuh.
        expect(await db.select(db.tunda).get(), hasLength(1));
      },
    );

    test('perubahan di HP yang belum terkirim tidak ditimpa balasan', () async {
      final id = await jadwalRepo.buatJadwal(jam: '07:00');
      await layanan.sinkron();
      // Server punya versi lama; HP sudah menghapus jadwal selagi kirim.
      sinkronServer.selagiBerjalan = () async {
        sinkronServer.selagiBerjalan = null;
        sekarang = sekarang.add(const Duration(minutes: 1));
        await jadwalRepo.hapusJadwal(id);
      };
      sinkronServer.simpanJadwal(
        jadwalKeJson(await db.select(db.jadwal).getSingle()),
      );

      await layanan.sinkron();

      final j = await db.select(db.jadwal).getSingle();
      expect(j.dihapusPada, isNotNull);
    });
  });

  test('balasan rusak tidak mengubah apa pun', () async {
    await jadwalRepo.buatJadwal(jam: '07:00');
    final server = ServerPalsu(jedaSegarkan: Duration.zero)
      ..penanganSinkron = (_) => {'jadwal': 'bukan daftar'};
    final klien = server.buatKlien(PenyimpananTokenMemori());
    await klien.simpanSesi(server.buatSesi());
    final rusak = LayananSinkron(db, klien, waktuSekarang: () => sekarang);

    await expectLater(rusak.sinkron(), throwsA(isA<KesalahanApi>()));
    expect(await antrean(), hasLength(1));
    expect(await sejak(), isNull);
  });

  test('ringkasan antrean memisahkan yang menunggu dan yang berhenti', () {
    AntreanKirimData e(int id, String data, {String? alasan, int jumlah = 0}) =>
        AntreanKirimData(
          id: id,
          jenis: 'log_minum',
          dataId: data,
          dibuatPada: waktuTes,
          alasanDitolak: alasan,
          jumlahDitolak: jumlah,
          ditolakPada: alasan == null ? null : waktuTes,
        );
    final r = ringkasAntrean([
      e(1, 'a'),
      e(2, 'a'),
      e(3, 'b', alasan: alasanDataTidakValid, jumlah: 1),
      e(4, 'c', alasan: alasanTanggalDiLuarJadwal, jumlah: 2),
      e(5, 'd', alasan: alasanTanggalDiLuarJadwal, jumlah: 5),
      e(6, 'e', alasan: 'alasan_baru_dari_server', jumlah: 1),
    ]);
    expect(r.belumTerkirim, 2); // a dan c
    expect(r.ditolak, 3); // b, d, e
  });
}
