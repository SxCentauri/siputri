import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/remote/kesalahan_api.dart';
import 'package:siputri/data/remote/klien_api.dart';
import 'package:siputri/data/remote/kunci_penyegaran.dart';

import 'server_palsu.dart';

const isiKosong = {'sejak': null, 'jadwal': [], 'log_minum': []};

Future<JenisKesalahan?> jenisGalat(Future<Object?> kerja) async {
  try {
    await kerja;
    return null;
  } on KesalahanApi catch (e) {
    return e.jenis;
  }
}

/// Isolate lain: memegang kunci, melapor, lalu melepas setelah 300 md.
Future<void> _pegangKunci(SendPort lapor) =>
    const KunciPenyegaran().jalankan(() async {
      lapor.send('dipegang');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      lapor.send('dilepas');
    });

/// Pengaman token antara aplikasi utama dan isolate tombol notifikasi. Dua
/// klien di sini meniru keduanya: memori terpisah, penyimpanan token yang sama.
void main() {
  tearDown(() {
    expect(
      IsolateNameServer.lookupPortByName(KunciPenyegaran.nama),
      isNull,
      reason: 'kunci harus selalu dilepas',
    );
  });

  group('kunci', () {
    test('kerja bergantian, dan dilepas walau gagal', () async {
      const kunci = KunciPenyegaran(jedaPeriksa: Duration(milliseconds: 5));
      var berjalan = 0;
      var terbanyak = 0;
      Future<void> kerja() => kunci.jalankan(() async {
        berjalan++;
        if (berjalan > terbanyak) terbanyak = berjalan;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        berjalan--;
      });
      await expectLater(
        kunci.jalankan<void>(() async => throw StateError('gagal')),
        throwsStateError,
      );
      await Future.wait([kerja(), kerja(), kerja()]);
      expect(terbanyak, 1);
    });

    test('menunggu isolate lain yang benar-benar terpisah', () async {
      final kabar = ReceivePort();
      final urutan = <String>[];
      final dipegang = Completer<void>();
      kabar.listen((pesan) {
        urutan.add(pesan as String);
        if (!dipegang.isCompleted) dipegang.complete();
      });
      await Isolate.spawn(_pegangKunci, kabar.sendPort);
      await dipegang.future;
      await const KunciPenyegaran().jalankan(() async => urutan.add('utama'));
      expect(urutan, ['dipegang', 'dilepas', 'utama']);
      kabar.close();
    });

    test('pemegang yang sudah mati diambil alih', () async {
      final mati = ReceivePort();
      IsolateNameServer.registerPortWithName(
        mati.sendPort,
        KunciPenyegaran.nama,
      );
      mati.close();
      final hasil = await const KunciPenyegaran(
        batasJawab: Duration(milliseconds: 50),
      ).jalankan(() async => 'dapat');
      expect(hasil, 'dapat');
    });
  });

  group('dua klien, satu penyimpanan', () {
    late ServerPalsu server;
    late PenyimpananTokenMemori penyimpanan;
    late KlienApi utama;
    late KlienApi latar;
    var berakhir = 0;

    setUp(() {
      berakhir = 0;
      server = ServerPalsu();
      penyimpanan = PenyimpananTokenMemori();
      final sesi = server.buatSesi();
      penyimpanan
        ..refreshToken = sesi.refreshToken
        ..pengguna = sesi.pengguna;
      utama = server.buatKlien(penyimpanan, saatBerakhir: () => berakhir++);
      latar = server.buatKlien(penyimpanan, bolehAkhiriSesi: false);
    });

    test('menyegarkan bersamaan: bergantian, token lama tidak terpakai '
        'dua kali', () async {
      var terbanyak = 0;
      server.saatSegarkanMulai = (berjalan) {
        if (berjalan > terbanyak) terbanyak = berjalan;
      };
      // Balasan bisa 401 bila klien lain baru mengganti access token; klien
      // itu lalu menyegarkan lagi memakai refresh token terbaru.
      await Future.wait([
        jenisGalat(utama.sinkron(isiKosong)),
        jenisGalat(latar.sinkron(isiKosong)),
      ]);
      expect(terbanyak, 1);
      expect(server.semuaSesiDicabut, isFalse);
      expect(penyimpanan.refreshToken, server.refreshSah);
      expect(berakhir, 0);
    });

    test(
      'latar ditolak 401: sesi tetap; aplikasi utama yang mengakhiri',
      () async {
        server.refreshSah = 'dicabut-server';
        final token = penyimpanan.refreshToken;

        expect(
          await jenisGalat(latar.sinkron(isiKosong)),
          JenisKesalahan.sesiBerakhir,
        );
        expect(penyimpanan.refreshToken, token);
        expect(penyimpanan.pengguna, isNotNull);

        expect(
          await jenisGalat(utama.sinkron(isiKosong)),
          JenisKesalahan.sesiBerakhir,
        );
        expect(penyimpanan.refreshToken, isNull);
        expect(berakhir, 1);
      },
    );

    test('latar tanpa internet: sesi tetap dan masih bisa dipakai', () async {
      server.segarkanPutus = true;
      expect(
        await jenisGalat(latar.sinkron(isiKosong)),
        JenisKesalahan.tanpaInternet,
      );
      server.segarkanPutus = false;
      expect(await jenisGalat(utama.sinkron(isiKosong)), isNull);
      expect(berakhir, 0);
    });

    test('keluar selagi latar menyegarkan: sesi tidak hidup lagi', () async {
      final kiriman = jenisGalat(latar.sinkron(isiKosong));
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(server.jumlahSegarkan, 1);
      await utama.keluar();
      expect(await kiriman, JenisKesalahan.lainnya);
      expect(penyimpanan.refreshToken, isNull);
      expect(server.jumlahSinkron, 0);
    });
  });
}
