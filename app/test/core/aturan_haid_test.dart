import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/aturan_haid.dart';

void main() {
  const hariIni = '2026-12-10';

  group('periksaMulaiHaid', () {
    JenisKesalahanHaid? mulai(String t, [List<RentangHaid> lain = const []]) =>
        periksaMulaiHaid(mulai: t, hariIni: hariIni, lain: lain);

    test('hari ini dan tanggal lalu sah, tanpa batas mundur 3 hari', () {
      expect(mulai(hariIni), isNull);
      expect(mulai('2026-12-09'), isNull);
      expect(mulai('2026-12-01'), isNull, reason: '9 hari lalu tetap boleh');
    });

    test('tanggal yang belum tiba ditolak', () {
      expect(mulai('2026-12-11'), JenisKesalahanHaid.tanggalMasaDepan);
    });

    test(
      'mulai lebih dari 31 hari lalu ditolak karena sudah melewati batas',
      () {
        // 10 Nov sampai 10 Des = 31 hari termasuk keduanya: masih boleh.
        expect(mulai('2026-11-10'), isNull);
        expect(mulai('2026-11-09'), JenisKesalahanHaid.terlaluLama);
      },
    );

    test('hanya satu haid berjalan', () {
      expect(
        mulai(hariIni, [const RentangHaid('2026-12-05', null)]),
        JenisKesalahanHaid.sudahAdaPeriodeBerjalan,
      );
    });

    test(
      'tidak boleh bertumpang tindih atau bersentuhan di hari yang sama',
      () {
        const lama = RentangHaid('2026-12-01', '2026-12-05');
        expect(
          mulai('2026-12-05', [lama]),
          JenisKesalahanHaid.bertumpangTindih,
        );
        expect(
          mulai('2026-12-03', [lama]),
          JenisKesalahanHaid.bertumpangTindih,
        );
        expect(
          mulai('2026-11-28', [lama]),
          JenisKesalahanHaid.bertumpangTindih,
          reason: 'haid baru berjalan tanpa batas, menutupi periode sesudahnya',
        );
        expect(mulai('2026-12-06', [lama]), isNull);
      },
    );
  });

  group('periksaSelesaiHaid', () {
    JenisKesalahanHaid? selesai(
      String mulai,
      String tanggal, [
      List<RentangHaid> lain = const [],
    ]) => periksaSelesaiHaid(
      mulai: mulai,
      selesai: tanggal,
      hariIni: hariIni,
      lain: lain,
    );

    test('selesai hari ini atau sama dengan mulai sah', () {
      expect(selesai('2026-12-08', hariIni), isNull);
      expect(selesai(hariIni, hariIni), isNull);
    });

    test('selesai sebelum mulai ditolak', () {
      expect(
        selesai('2026-12-08', '2026-12-07'),
        JenisKesalahanHaid.selesaiSebelumMulai,
      );
    });

    test('selesai di masa depan ditolak', () {
      expect(
        selesai('2026-12-08', '2026-12-11'),
        JenisKesalahanHaid.tanggalMasaDepan,
      );
    });

    test('batas 31 hari termasuk mulai dan selesai', () {
      expect(selesai('2026-11-10', hariIni), isNull);
      expect(selesai('2026-11-09', hariIni), JenisKesalahanHaid.terlaluLama);
    });

    test('tumpang tindih dengan periode lain ditolak', () {
      expect(
        selesai('2026-12-01', '2026-12-06', [
          const RentangHaid('2026-12-06', '2026-12-07'),
        ]),
        JenisKesalahanHaid.bertumpangTindih,
      );
    });
  });

  test('hari ke dan lama hari menghitung hari mulai sebagai hari ke-1', () {
    expect(hariKeHaid('2026-12-10', '2026-12-10'), 1);
    expect(hariKeHaid('2026-12-08', '2026-12-10'), 3);
    expect(lamaHariHaid('2026-11-30', '2026-12-02'), 3);
  });

  test('lembar "masih berlangsung" muncul setelah lewat ambang', () {
    expect(ambangTanyaHaidMasihBerlangsung, 10);
    // Hari ke-10: belum ditanya. Hari ke-11: ditanya.
    expect(perluTanyaMasihBerlangsung('2026-12-01', '2026-12-10'), isFalse);
    expect(perluTanyaMasihBerlangsung('2026-11-30', '2026-12-10'), isTrue);
  });

  test('adalahHariHaid memakai hari ini untuk periode yang berjalan', () {
    const daftar = [
      RentangHaid('2026-11-01', '2026-11-05'),
      RentangHaid('2026-12-08', null),
    ];
    expect(adalahHariHaid('2026-11-05', daftar, hariIni), isTrue);
    expect(adalahHariHaid('2026-11-06', daftar, hariIni), isFalse);
    expect(adalahHariHaid('2026-12-09', daftar, hariIni), isTrue);
    expect(adalahHariHaid('2026-12-11', daftar, hariIni), isFalse);
  });
}
