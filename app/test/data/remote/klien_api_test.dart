import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/remote/kesalahan_api.dart';
import 'package:siputri/data/remote/klien_api.dart';
import 'package:siputri/data/remote/model_auth.dart';
import 'package:siputri/data/remote/penyimpanan_token.dart';

import 'server_palsu.dart';

/// Isi `/sinkron` paling sederhana.
const isiKosong = {'sejak': null, 'jadwal': [], 'log_minum': []};

void main() {
  late ServerPalsu server;
  late PenyimpananTokenMemori penyimpanan;
  var jumlahBerakhir = 0;

  setUp(() {
    server = ServerPalsu();
    penyimpanan = PenyimpananTokenMemori();
    jumlahBerakhir = 0;
  });

  /// Klien yang sudah masuk, seperti setelah layar masuk berhasil.
  Future<KlienApi> klienMasuk() async {
    final klien = server.buatKlien(
      penyimpanan,
      saatBerakhir: () => jumlahBerakhir++,
    );
    await klien.simpanSesi(server.buatSesi());
    return klien;
  }

  group('antrean penyegaran token', () {
    test(
      'lima permintaan yang kena 401 bersamaan hanya memicu satu penyegaran',
      () async {
        final klien = await klienMasuk();
        final refreshAwal = penyimpanan.refreshToken;
        server.kedaluwarsakanAkses();

        final hasil = await Future.wait(
          List.generate(5, (_) => klien.sinkron(isiKosong)),
        );

        expect(hasil, hasLength(5));
        expect(server.jumlahSegarkan, 1);
        expect(server.jumlahSinkron, 5);
        expect(server.semuaSesiDicabut, isFalse);
        expect(penyimpanan.refreshToken, isNot(refreshAwal));
        expect(penyimpanan.refreshToken, server.refreshSah);
        expect(jumlahBerakhir, 0);
      },
    );

    test('aplikasi baru dibuka: menyegarkan sekali walau beberapa permintaan sekaligus', () async {
      // Sesi tersimpan dari pembukaan sebelumnya, access token belum ada.
      final sesi = server.buatSesi();
      penyimpanan.refreshToken = sesi.refreshToken;
      penyimpanan.pengguna = sesi.pengguna;
      final klien = server.buatKlien(penyimpanan);

      await Future.wait([
        klien.sinkron(isiKosong),
        klien.sinkron(isiKosong),
        klien.sinkron(isiKosong),
      ]);

      expect(server.jumlahSegarkan, 1);
      expect(server.jumlahSinkron, 3);
      expect(server.semuaSesiDicabut, isFalse);
    });

    test(
      'permintaan berikutnya memakai token baru tanpa menyegarkan lagi',
      () async {
        final klien = await klienMasuk();
        server.kedaluwarsakanAkses();
        await klien.sinkron(isiKosong);
        await klien.sinkron(isiKosong);
        expect(server.jumlahSegarkan, 1);
        expect(server.jumlahSinkron, 2);
      },
    );

    test(
      'penyegaran ditolak: sesi berakhir, token dihapus, tanpa mengulang',
      () async {
        final klien = await klienMasuk();
        server.kedaluwarsakanAkses();
        server.refreshSah = 'dicabut-admin';

        final hasil = await Future.wait(
          List.generate(3, (_) => _tangkap(klien.sinkron(isiKosong))),
        );

        for (final galat in hasil) {
          expect(galat?.jenis, JenisKesalahan.sesiBerakhir);
        }
        expect(server.jumlahSegarkan, 1);
        expect(penyimpanan.refreshToken, isNull);
        expect(jumlahBerakhir, greaterThanOrEqualTo(1));
      },
    );

    test('gagal jaringan saat menyegarkan: token tetap disimpan', () async {
      final klien = await klienMasuk();
      final refresh = penyimpanan.refreshToken;
      server.kedaluwarsakanAkses();
      server.segarkanPutus = true;

      final galat = await _tangkap(klien.sinkron(isiKosong));

      expect(galat?.jenis, JenisKesalahan.tanpaInternet);
      expect(penyimpanan.refreshToken, refresh);
      expect(jumlahBerakhir, 0);

      // Jaringan kembali: penyegaran berikutnya memakai token yang sama.
      server.segarkanPutus = false;
      await klien.sinkron(isiKosong);
      expect(server.semuaSesiDicabut, isFalse);
      expect(server.jumlahSegarkan, 2);
    });

    test('token baru pun ditolak: berhenti setelah satu ulangan', () async {
      final klien = await klienMasuk();
      server.kedaluwarsakanAkses();
      // Setiap kali penyegaran selesai, access token langsung ditolak lagi.
      server.setelahSegarkan = server.kedaluwarsakanAkses;

      final galat = await _tangkap(klien.sinkron(isiKosong));

      expect(galat?.jenis, JenisKesalahan.lainnya);
      expect(server.jumlahSegarkan, 1);
      expect(server.jumlahSinkron, 0);
      // Refresh token masih diterima server: sesi tidak dihapus.
      expect(penyimpanan.refreshToken, server.refreshSah);
      expect(jumlahBerakhir, 0);
    });
  });

  group('masuk dan keluar', () {
    test(
      '401 dari /auth/masuk berarti gagal masuk, bukan sesi berakhir',
      () async {
        final klien = server.buatKlien(
          penyimpanan,
          saatBerakhir: () => jumlahBerakhir++,
        );
        final galat = await _tangkap(klien.masuk('+6281234567890', 'salah'));
        expect(galat?.jenis, JenisKesalahan.gagalMasuk);
        expect(jumlahBerakhir, 0);
      },
    );

    test('masuk mengirim nomor_hp dan kata_sandi, tanpa email', () async {
      final klien = server.buatKlien(penyimpanan);
      final sesi = await klien.masuk(
        '+6281234567890',
        ServerPalsu.kataSandiBenar,
      );
      expect(server.isiMasuk.single, {
        'nomor_hp': '+6281234567890',
        'kata_sandi': ServerPalsu.kataSandiBenar,
      });
      expect(sesi.pengguna.nomorHp, '+6281234567890');
    });

    test('nomor tidak terdaftar: 401 sama dengan sandi salah', () async {
      final klien = server.buatKlien(
        penyimpanan,
        saatBerakhir: () => jumlahBerakhir++,
      );
      final galat = await _tangkap(
        klien.masuk('+6285711112222', ServerPalsu.kataSandiBenar),
      );
      expect(galat?.jenis, JenisKesalahan.gagalMasuk);
      expect(jumlahBerakhir, 0);
    });

    test('daftar mengirim nomor_hp; 409 berarti sudah terdaftar', () async {
      final klien = server.buatKlien(penyimpanan);
      final galat = await _tangkap(
        klien.daftar(
          const IsianDaftar(
            nama: 'Baru',
            nomorHp: ServerPalsu.nomorTerdaftar,
            kataSandi: 'kata-sandi-panjang',
            versiPersetujuan: 'draf-1',
          ),
        ),
      );
      expect(galat?.jenis, JenisKesalahan.sudahAda);
      final isi = server.isiDaftar.single;
      expect(isi['nomor_hp'], ServerPalsu.nomorTerdaftar);
      expect(isi.containsKey('email'), isFalse);
    });

    test('perbaruiPengguna membaca /saya dan menyimpannya', () async {
      final klien = await klienMasuk();
      penyimpanan.pengguna = const PenggunaMasuk(
        id: '11111111-1111-4111-8111-111111111111',
        nama: 'Contoh',
        nomorHp: '',
        peran: 'pengguna',
      );
      final baru = await klien.perbaruiPengguna();
      expect(baru.nomorHp, '+6281234567890');
      expect(penyimpanan.pengguna?.nomorHp, '+6281234567890');
      expect(penyimpanan.refreshToken, server.refreshSah);
      expect(server.jumlahSaya, 1);
    });

    test('keluar menghapus token di HP dan mencabutnya di server', () async {
      final klien = await klienMasuk();
      await klien.keluar();
      expect(penyimpanan.refreshToken, isNull);
      expect(server.refreshSah, isNull);
      expect(server.jumlahKeluar, 1);
    });

    test('keluar tanpa internet tetap menghapus token di HP', () async {
      final klien = await klienMasuk();
      server.keluarPutus = true;
      await klien.keluar();
      expect(penyimpanan.refreshToken, isNull);
    });
  });

  group('PenggunaMasuk dari JSON', () {
    test('balasan dengan nomor_hp', () {
      final p = PenggunaMasuk.dariJson({
        'id': 'a',
        'nama': 'N',
        'nomor_hp': '+6281234567890',
        'peran': 'pengguna',
      });
      expect(p.nomorHp, '+6281234567890');
      expect(p.kosongNomorHp, isFalse);
      expect(p.keJson()['nomor_hp'], '+6281234567890');
      expect(p.keJson().containsKey('email'), isFalse);
    });

    test('tanpa nomor_hp, null, atau kosong: nomor kosong, tidak galat', () {
      for (final json in <Map<String, dynamic>>[
        {'id': 'a', 'nama': 'N', 'peran': 'pengguna'},
        {'id': 'a', 'nama': 'N', 'nomor_hp': null, 'peran': 'pengguna'},
        {'id': 'a', 'nama': 'N', 'nomor_hp': '', 'peran': 'pengguna'},
      ]) {
        expect(PenggunaMasuk.dariJson(json).kosongNomorHp, isTrue);
      }
    });
  });

  group('PenyimpananTokenAman dan sesi lama', () {
    test('sesi lama berisi email tetap terbaca, nomor kosong', () async {
      FlutterSecureStorage.setMockInitialValues({
        'refresh_token': 'segar-lama',
        'pengguna': jsonEncode({
          'id': 'a',
          'nama': 'N',
          'email': 'lama@contoh.test',
          'peran': 'pengguna',
        }),
      });
      final aman = PenyimpananTokenAman();
      final p = await aman.bacaPengguna();
      expect(p?.id, 'a');
      expect(p?.kosongNomorHp, isTrue);
      expect(await aman.bacaRefreshToken(), 'segar-lama');
    });

    test('simpan lalu baca: nomor_hp tersimpan, tanpa email', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final aman = PenyimpananTokenAman();
      await aman.simpan('t', penggunaTes);
      expect((await aman.bacaPengguna())?.nomorHp, penggunaTes.nomorHp);
      final mentah = await const FlutterSecureStorage().read(key: 'pengguna');
      expect(mentah, isNot(contains('email')));
    });
  });
}

Future<KesalahanApi?> _tangkap(Future<Object?> f) async {
  try {
    await f;
    return null;
  } on KesalahanApi catch (e) {
    return e;
  }
}
