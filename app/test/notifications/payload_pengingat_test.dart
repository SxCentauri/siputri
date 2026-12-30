import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/kejadian_jadwal.dart';
import 'package:siputri/core/status_kejadian.dart';
import 'package:siputri/notifications/payload_pengingat.dart';
import 'package:siputri/notifications/rencana_pengingat.dart';

import '../hari_haid_uji.dart';

void main() {
  group('payload', () {
    test('bolak-balik teks', () {
      const asli = PayloadPengingat(
        jadwalId: 'abc-123',
        tanggal: '2026-12-10',
        ke: 2,
      );

      final hasil = PayloadPengingat.dariTeks(asli.keTeks())!;

      expect(hasil.jadwalId, 'abc-123');
      expect(hasil.tanggal, '2026-12-10');
      expect(hasil.ke, 2);
      expect(asli.keTeks(), 'abc-123|2026-12-10|2');
    });

    test('bentuk yang tidak dikenal menghasilkan null', () {
      for (final teks in [
        null,
        '',
        'abc|2026-12-10',
        '|2026-12-10|0',
        'abc|10-12-2026|0',
        'abc|2026-12-10|x',
        'abc|2026-12-10|-1',
      ]) {
        expect(PayloadPengingat.dariTeks(teks), isNull, reason: '$teks');
      }
    });

    test('ID tunda selalu negatif dari ID pengingat asli', () {
      expect(idTunda(1234567), -1234567);
      expect(idTunda(-1234567), -1234567);
    });
  });

  group('tunda masih berlaku', () {
    const jadwal = JadwalUntukPengingat(
      nomor: 1,
      zonaWaktu: 'Asia/Jakarta',
      jadwal: JadwalUntukStatus(
        id: 'j1',
        jam: '07:00',
        tanggalMulai: '2026-12-01',
        hariMinggu: 4,
      ),
    );
    const tunda = PayloadPengingat(
      jadwalId: 'j1',
      tanggal: '2026-12-10',
      ke: 1,
    );

    test('berlaku bila jadwal aktif dan kejadian belum dicatat', () {
      expect(
        tundaMasihBerlaku(
          tunda,
          daftarJadwal: [jadwal],
          kejadianTercatat: {},
          hariHaid: HariHaid.kosong,
        ),
        isTrue,
      );
    });

    test('tidak berlaku bila kejadian sudah dicatat', () {
      expect(
        tundaMasihBerlaku(
          tunda,
          daftarJadwal: [jadwal],
          kejadianTercatat: {kunciKejadian('j1', '2026-12-10')},
          hariHaid: HariHaid.kosong,
        ),
        isFalse,
      );
    });

    test('tidak berlaku bila tanggal itu bukan kejadian lagi', () {
      // Kejadian harian 11 Desember (Jumat) karena haid; haid lalu dihapus.
      const tundaJumat = PayloadPengingat(
        jadwalId: 'j1',
        tanggal: '2026-12-11',
        ke: 1,
      );
      expect(
        tundaMasihBerlaku(
          tundaJumat,
          daftarJadwal: [jadwal],
          kejadianTercatat: {},
          hariHaid: hariHaidUji('2026-12-11', '2026-12-11'),
        ),
        isTrue,
      );
      expect(
        tundaMasihBerlaku(
          tundaJumat,
          daftarJadwal: [jadwal],
          kejadianTercatat: {},
          hariHaid: HariHaid.kosong,
        ),
        isFalse,
      );
    });

    test('tidak berlaku bila jadwal sudah dihapus', () {
      expect(
        tundaMasihBerlaku(
          tunda,
          daftarJadwal: [],
          kejadianTercatat: {},
          hariHaid: HariHaid.kosong,
        ),
        isFalse,
      );
    });
  });
}
