import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/pemilik_data_repository.dart';
import 'package:siputri/data/local/periode_haid_repository.dart';
import 'package:siputri/data/local/profil_pengguna_repository.dart';
import 'package:siputri/data/remote/kesalahan_api.dart';
import 'package:siputri/data/sync/aturan_antrean.dart';
import 'package:siputri/data/sync/layanan_sinkron.dart';

import '../../bantuan_tes.dart';
import '../remote/server_palsu.dart';
import 'server_sinkron_palsu.dart';

// Sinkron kalender haid lewat /sinkron.
void main() {
  late AppDatabase db;
  late ServerSinkronPalsu server;
  late LayananSinkron layanan;
  late PeriodeHaidRepository haid;
  late ProfilPenggunaRepository profil;
  late DateTime sekarang;
  final akun = penggunaTes.id;

  setUp(() async {
    db = buatDatabaseTes();
    sekarang = waktuTes;
    server = ServerSinkronPalsu();
    final srv = ServerPalsu(jedaSegarkan: Duration.zero)
      ..penanganSinkron = server.tangani;
    final klien = srv.buatKlien(PenyimpananTokenMemori());
    await klien.simpanSesi(srv.buatSesi());
    layanan = LayananSinkron(
      db,
      klien,
      waktuSekarang: () => sekarang,
      zonaPerangkat: 'Asia/Makassar',
    );
    haid = PeriodeHaidRepository(
      db,
      waktuSekarang: () => sekarang,
      zonaPerangkat: 'Asia/Jakarta',
    );
    profil = ProfilPenggunaRepository(db, waktuSekarang: () => sekarang);
    await PemilikDataRepository(db).setelPemilik(akun);
  });

  tearDown(() => db.close());

  Future<List<AntreanKirimData>> antrean() => db.select(db.antreanKirim).get();

  Map<String, dynamic> periodeServer(
    String id,
    String mulai,
    String? selesai, {
    String? dihapus,
  }) => {
    'id': id,
    'mulai': mulai,
    'selesai': selesai,
    'dihapus_pada': dihapus,
    'dibuat_pada': '2026-12-01T01:00:00Z',
    'diperbarui_pada': '2026-12-01T01:00:00Z',
  };

  test('periode terkirim dengan zona HP, antrean bersih', () async {
    final id = await haid.mulaiHaid(akun, '2026-12-08');

    final hasil = await layanan.sinkron();

    final kiriman = server.permintaan.single['periode_haid'] as List;
    final p = kiriman.single as Map<String, dynamic>;
    expect(p['id'], id);
    expect(p['mulai'], '2026-12-08');
    expect(p['selesai'], isNull);
    expect(p['zona_waktu'], 'Asia/Makassar');
    expect(p['dihapus_pada'], isNull);
    expect(server.periode[id]!['mulai'], '2026-12-08');
    expect(hasil.terkirim, 1);
    expect(await antrean(), isEmpty);
  });

  test(
    'tanpa data haid, permintaan tidak membawa periode dan profil',
    () async {
      await layanan.sinkron();
      final isi = server.permintaan.single;
      expect(isi.containsKey('periode_haid'), isFalse);
      expect(isi.containsKey('profil'), isFalse);
    },
  );

  test('offline: mulai dan selesai terkirim setelah tersambung', () async {
    server.putusSetelahSimpan = true;
    await haid.mulaiHaid(akun, '2026-12-08');
    await expectLater(layanan.sinkron(), throwsA(isA<KesalahanApi>()));
    sekarang = sekarang.add(const Duration(hours: 1));
    await haid.selesaiHaid(akun, '2026-12-10');

    await layanan.sinkron();
    await layanan.sinkron();

    expect(server.periode, hasLength(1), reason: 'id dari HP, tanpa ganda');
    expect(server.periode.values.single['selesai'], '2026-12-10');
    expect(await antrean(), isEmpty);
    expect(await db.select(db.periodeHaid).get(), hasLength(1));
  });

  test(
    'gagal sebagian: yang diterima selesai, yang ditolak ditandai',
    () async {
      final a = await haid.mulaiHaid(akun, '2026-12-01');
      await haid.selesaiHaid(akun, '2026-12-03');
      final b = await haid.mulaiHaid(akun, '2026-12-08');
      server.tolak[b] = 'data_tidak_valid';

      final hasil = await layanan.sinkron();

      expect(server.periode.keys, [a]);
      expect(hasil.terkirim, 1);
      expect(hasil.ditolak, 1);
      final sisa = (await antrean()).single;
      expect(sisa.dataId, b);
      expect(sisa.alasanDitolak, 'data_tidak_valid');
      expect(sudahBerhenti(sisa), isTrue);
      // Data di HP tidak dibuang.
      expect((await haid.periodeBerjalan(akun))!.id, b);
    },
  );

  test('tanggal_masa_depan dicoba lagi setelah jeda, seperti log', () async {
    // Jam server masih 9 Des, HP sudah 10 Des.
    server.hariIniServer = '2026-12-09';
    final id = await haid.mulaiHaid(akun, '2026-12-10');

    await layanan.sinkron();
    final ditolak = (await antrean()).single;
    expect(ditolak.alasanDitolak, alasanTanggalMasaDepan);
    expect(sudahBerhenti(ditolak), isFalse);

    server.hariIniServer = '2026-12-10';
    sekarang = sekarang.add(jedaCobaLagi);
    await layanan.sinkron();
    expect(server.periode.keys, [id]);
    expect(await antrean(), isEmpty);
  });

  test(
    'bertumpang tindih: data server dipakai, periode HP disembunyikan',
    () async {
      // HP lain sudah mencatat haid yang masih berjalan.
      server.simpanPeriode(periodeServer('lain-1', '2026-12-07', null));
      final lokal = await haid.mulaiHaid(akun, '2026-12-09');

      final hasil = await layanan.sinkron();

      expect(hasil.ditolak, 1);
      final berjalan = await haid.periodeBerjalan(akun);
      expect(berjalan!.id, 'lain-1');
      expect(await haid.riwayatPeriode(akun), hasLength(1));
      final barisLokal = await (db.select(
        db.periodeHaid,
      )..where((t) => t.id.equals(lokal))).getSingle();
      expect(barisLokal.dihapusPada, isNotNull);
      // Tetap tercatat sebagai "tidak diterima server", tidak dikirim lagi.
      final sisa = (await antrean()).single;
      expect(sisa.alasanDitolak, alasanPeriodeBertumpangTindih);
      await layanan.sinkron();
      expect(server.permintaan.last.containsKey('periode_haid'), isFalse);
    },
  );

  test(
    'dibuat lalu dibatalkan sebelum terkirim: server tidak menyimpan',
    () async {
      final id = await haid.mulaiHaid(akun, '2026-12-09');
      await haid.batalkanPeriode(akun, id);

      await layanan.sinkron();

      expect(server.periode, isEmpty);
      expect(await antrean(), isEmpty);
    },
  );

  test('masuk di HP baru: periode diambil lagi tanpa ganda', () async {
    server.simpanPeriode(periodeServer('p-1', '2026-11-01', '2026-11-05'));
    server.simpanPeriode(periodeServer('p-2', '2026-12-08', null));
    server.simpanPeriode(
      periodeServer(
        'p-3',
        '2026-10-01',
        '2026-10-02',
        dihapus: '2026-10-03T00:00:00Z',
      ),
    );

    final hasil = await layanan.sinkron();
    await layanan.sinkron();
    await layanan.sinkron();

    expect(hasil.periodeDiterapkan, 2, reason: 'yang dihapus tidak dibawa');
    final semua = await db.select(db.periodeHaid).get();
    expect(semua.map((p) => p.id).toSet(), {'p-1', 'p-2'});
    expect(semua.every((p) => p.penggunaId == akun), isTrue);
    expect((await haid.periodeBerjalan(akun))!.id, 'p-2');
    expect(await antrean(), isEmpty, reason: 'data server tidak dikirim balik');
  });

  test('penghapusan dari HP lain ikut menghapus di HP ini', () async {
    server.simpanPeriode(periodeServer('p-1', '2026-12-08', null));
    await layanan.sinkron();
    expect(await haid.periodeBerjalan(akun), isNotNull);

    server.simpanPeriode({
      ...periodeServer('p-1', '2026-12-08', null),
      'dihapus_pada': '2026-12-10T01:00:00Z',
      'diperbarui_pada': '2026-12-10T01:00:00Z',
    });
    await layanan.sinkron();

    expect(await haid.periodeBerjalan(akun), isNull);
  });

  test('perubahan HP yang belum terkirim tidak ditimpa balasan', () async {
    server.simpanPeriode(periodeServer('p-1', '2026-12-08', null));
    await layanan.sinkron();
    await haid.selesaiHaid(akun, '2026-12-10');
    // Perubahan tertahan (ditolak sementara) lalu server membalas versinya.
    server.tolak['p-1'] = alasanTanggalMasaDepan;
    await layanan.sinkron();
    server.tolak.remove('p-1');
    // Sinkron penuh (seperti setelah migrasi versi 4): server mengirim versi
    // lama p-1, tetapi perubahan HP masih menunggu dicoba lagi (jeda belum
    // lewat, jadi tidak ikut terkirim). Versi HP tetap dipakai.
    await db.customStatement('UPDATE pengaturan_sinkron SET sejak = NULL');
    await layanan.sinkron();
    expect(
      (server.permintaan.last['periode_haid'] as List?) ?? const [],
      isEmpty,
    );
    final baris = await (db.select(
      db.periodeHaid,
    )..where((t) => t.id.equals('p-1'))).getSingle();
    expect(baris.selesai, '2026-12-10');
  });

  group('profil', () {
    test('jawaban terkirim lalu antrean bersih', () async {
      await profil.simpanPernahHaid(akun, true);

      await layanan.sinkron();

      final kiriman = server.permintaan.single['profil'] as Map;
      expect(kiriman['pernah_haid'], isTrue);
      expect(kiriman['diperbarui_pada'], waktuTes.toIso8601String());
      expect(server.profil['pernah_haid'], isTrue);
      expect(await antrean(), isEmpty);
    });

    test('jawaban dari server diterapkan di HP baru', () async {
      server.profil = {
        'pernah_haid': false,
        'diperbarui_pada': '2026-12-01T00:00:00Z',
      };

      await layanan.sinkron();

      final p = await profil.baca(akun);
      expect(p!.pernahHaid, isFalse);
      expect(p.kartuTanyaDitutup, isFalse);
    });

    test('jawaban HP yang belum terkirim tidak ditimpa', () async {
      server.profil = {
        'pernah_haid': false,
        'diperbarui_pada': '2026-12-01T00:00:00Z',
      };
      await profil.simpanPernahHaid(akun, true);

      await layanan.sinkron();

      expect((await profil.baca(akun))!.pernahHaid, isTrue);
      expect(server.profil['pernah_haid'], isTrue);
    });

    test('profil ditolak memakai id kosong dan ditandai', () async {
      await profil.simpanPernahHaid(akun, true);
      final palsu = _ServerTolakProfil(server);
      final srv = ServerPalsu(jedaSegarkan: Duration.zero)
        ..penanganSinkron = palsu.tangani;
      final klien = srv.buatKlien(PenyimpananTokenMemori());
      await klien.simpanSesi(srv.buatSesi());
      final l = LayananSinkron(db, klien, waktuSekarang: () => sekarang);

      final hasil = await l.sinkron();

      expect(hasil.ditolak, 1);
      final sisa = (await antrean()).single;
      expect(sisa.jenis, 'profil');
      expect(sisa.alasanDitolak, 'data_tidak_valid');
    });
  });

  test('pengguna kedua tidak menerima data haid pemilik lama', () async {
    server.simpanPeriode(periodeServer('p-1', '2026-12-08', null));
    await layanan.sinkron();

    // Akun lain hanya bisa masuk setelah "Hapus data di HP ini".
    await PemilikDataRepository(db).hapusSemuaData();

    expect(await db.select(db.periodeHaid).get(), isEmpty);
    expect(await db.select(db.profilPengguna).get(), isEmpty);
    expect(await haid.riwayatPeriode(akun), isEmpty);
  });
}

/// Server yang selalu menolak `profil` dengan `id` kosong (docs/05).
class _ServerTolakProfil {
  _ServerTolakProfil(this._dasar);

  final ServerSinkronPalsu _dasar;

  Future<Map<String, dynamic>> tangani(Map<String, dynamic> isi) async {
    final tanpaProfil = {...isi}..remove('profil');
    final balasan = await _dasar.tangani(tanpaProfil);
    return {
      ...balasan,
      'ditolak': [
        ...(balasan['ditolak'] as List),
        {'jenis': 'profil', 'id': '', 'alasan': 'data_tidak_valid'},
      ],
    };
  }
}
