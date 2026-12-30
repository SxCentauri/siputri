import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/kejadian_jadwal.dart';
import 'package:siputri/core/status_kejadian.dart';
import 'package:siputri/notifications/rencana_pengingat.dart';

import '../hari_haid_uji.dart';

/// 10 Desember 2026 pukul 09:00 WIB (Kamis).
final sekarangWib = DateTime.utc(2026, 12, 10, 2, 0);

JadwalUntukPengingat jadwal({
  String id = 'pagi',
  int nomor = 1,
  String jam = '07:00',
  String zona = 'Asia/Jakarta',
  String tanggalMulai = '2026-12-01',
  String? tanggalSelesai,
  int? hariMinggu,
  bool dihapus = false,
}) {
  return JadwalUntukPengingat(
    nomor: nomor,
    zonaWaktu: zona,
    jadwal: JadwalUntukStatus(
      id: id,
      jam: jam,
      tanggalMulai: tanggalMulai,
      tanggalSelesai: tanggalSelesai,
      hariMinggu: hariMinggu,
      dihapus: dihapus,
    ),
  );
}

List<RencanaPengingat> hitung(
  List<JadwalUntukPengingat> daftar, {
  DateTime? sekarang,
  Set<String> tercatat = const {},
  HariHaid? hariHaid,
}) {
  return hitungRencanaPengingat(
    daftarJadwal: daftar,
    kejadianTercatat: tercatat,
    // Bawaan: setiap hari adalah kejadian (seperti haid terus-menerus),
    // agar tes jendela, zona, dan ID tetap menguji setiap tanggal.
    // Aturan mingguan diuji di grup "aturan mingguan dan harian".
    hariHaid: hariHaid ?? setiapHari,
    sekarang: sekarang ?? sekarangWib,
  );
}

List<String> tanggalDari(List<RencanaPengingat> rencana) =>
    rencana.map((r) => r.tanggal).toList();

void main() {
  group('aturan mingguan dan harian', () {
    test('di luar haid: hanya hari minum mingguan', () {
      final rencana = hitung([
        jadwal(jam: '19:00', hariMinggu: 4),
      ], hariHaid: HariHaid.kosong);
      expect(tanggalDari(rencana), ['2026-12-10', '2026-12-17']);
    });

    test('jadwal tanpa hari dan tanpa haid: tidak ada pengingat', () {
      expect(
        hitung([jadwal(jam: '19:00')], hariHaid: HariHaid.kosong),
        isEmpty,
      );
    });

    test('saat haid: harian di jam yang sama, lalu kembali mingguan', () {
      final rencana = hitung([
        jadwal(jam: '19:00', hariMinggu: 4),
      ], hariHaid: hariHaidUji('2026-12-10', '2026-12-13'));
      expect(tanggalDari(rencana), [
        '2026-12-10',
        '2026-12-11',
        '2026-12-12',
        '2026-12-13',
        '2026-12-17',
      ]);
      expect(rencana.every((r) => r.waktu.hour == 19), isTrue);
    });

    test('jadwal tanpa hari tetap harian saat haid', () {
      final rencana = hitung([
        jadwal(jam: '19:00'),
      ], hariHaid: hariHaidUji('2026-12-11', '2026-12-12'));
      expect(tanggalDari(rencana), ['2026-12-11', '2026-12-12']);
    });
  });

  group('jendela 14 hari', () {
    test('jam yang belum lewat: hari ini sampai 13 hari ke depan', () {
      final rencana = hitung([jadwal(jam: '19:00')]);

      expect(rencana, hasLength(14));
      expect(rencana.first.tanggal, '2026-12-10');
      expect(rencana.last.tanggal, '2026-12-23');
    });

    test('jam hari ini yang sudah lewat tidak dijadwalkan', () {
      final rencana = hitung([jadwal(jam: '07:00')]);

      expect(rencana, hasLength(13));
      expect(rencana.first.tanggal, '2026-12-11');
    });

    test('waktu yang tepat sama dengan sekarang tidak dijadwalkan', () {
      final rencana = hitung([jadwal(jam: '09:00')]);

      expect(rencana.first.tanggal, '2026-12-11');
    });

    test('waktu tampil memakai jam jadwal di zonanya', () {
      final rencana = hitung([jadwal(jam: '19:00')]);

      // 19:00 WIB = 12:00 UTC.
      expect(rencana.first.waktu.toUtc(), DateTime.utc(2026, 12, 10, 12));
    });
  });

  group('pergantian hari', () {
    // 10 Desember 23:30 WIB.
    final larutMalam = DateTime.utc(2026, 12, 10, 16, 30);

    test('jadwal 23:45 masih dijadwalkan hari ini', () {
      final rencana = hitung([jadwal(jam: '23:45')], sekarang: larutMalam);
      expect(rencana.first.tanggal, '2026-12-10');
    });

    test('jadwal 00:15 dimulai besok', () {
      final rencana = hitung([jadwal(jam: '00:15')], sekarang: larutMalam);
      expect(rencana.first.tanggal, '2026-12-11');
      expect(rencana.last.tanggal, '2026-12-23');
    });

    test('rentang melewati akhir tahun', () {
      final rencana = hitung([
        jadwal(jam: '19:00'),
      ], sekarang: DateTime.utc(2026, 12, 25, 2));
      expect(tanggalDari(rencana), contains('2026-12-31'));
      expect(tanggalDari(rencana), contains('2027-01-01'));
      expect(rencana.last.tanggal, '2027-01-07');
    });
  });

  group('masa berlaku jadwal', () {
    test(
      'jadwal yang ditutup di tengah rentang berhenti di tanggal selesai',
      () {
        final rencana = hitung([
          jadwal(jam: '19:00', tanggalSelesai: '2026-12-15'),
        ]);
        expect(tanggalDari(rencana), [
          '2026-12-10',
          '2026-12-11',
          '2026-12-12',
          '2026-12-13',
          '2026-12-14',
          '2026-12-15',
        ]);
      },
    );

    test('jadwal yang mulai nanti dijadwalkan sejak tanggal mulainya', () {
      final rencana = hitung([
        jadwal(jam: '19:00', tanggalMulai: '2026-12-20'),
      ]);
      expect(rencana.first.tanggal, '2026-12-20');
      expect(rencana, hasLength(4));
    });

    test('jadwal yang dihapus tidak dijadwalkan', () {
      final rencana = hitung([jadwal(jam: '19:00', dihapus: true)]);
      expect(rencana, isEmpty);
    });
  });

  test('dua jadwal sehari dijadwalkan terpisah dan berurutan', () {
    final rencana = hitung([
      jadwal(id: 'malam', nomor: 2, jam: '19:00'),
      jadwal(id: 'siang', nomor: 1, jam: '12:00'),
    ]);

    expect(rencana, hasLength(28));
    expect(rencana[0].jadwalId, 'siang');
    expect(rencana[1].jadwalId, 'malam');
    expect(rencana[0].tanggal, rencana[1].tanggal);
  });

  test('kejadian yang sudah punya log dilewati', () {
    final rencana = hitung(
      [jadwal(jam: '19:00')],
      tercatat: {
        kunciKejadian('pagi', '2026-12-10'),
        kunciKejadian('pagi', '2026-12-12'),
      },
    );

    expect(tanggalDari(rencana), isNot(contains('2026-12-10')));
    expect(tanggalDari(rencana), isNot(contains('2026-12-12')));
    expect(tanggalDari(rencana), contains('2026-12-11'));
    expect(rencana, hasLength(12));
  });

  group('zona waktu', () {
    test('jadwal WITA memakai jam setempat, bukan WIB', () {
      // 06:30 WITA = 05:30 WIB, 10 Desember.
      final rencana = hitung([
        jadwal(jam: '07:00', zona: 'Asia/Makassar'),
      ], sekarang: DateTime.utc(2026, 12, 9, 22, 30));

      expect(rencana.first.tanggal, '2026-12-10');
      // 07:00 WITA = 23:00 UTC hari sebelumnya.
      expect(rencana.first.waktu.toUtc(), DateTime.utc(2026, 12, 9, 23));
    });

    test('"hari ini" dihitung pada zona jadwal', () {
      // 23:00 WIB tanggal 10, tetapi sudah 01:00 WIT tanggal 11.
      final sekarang = DateTime.utc(2026, 12, 10, 16);
      final rencana = hitung([
        jadwal(id: 'wib', nomor: 1, jam: '07:00'),
        jadwal(id: 'wit', nomor: 2, jam: '07:00', zona: 'Asia/Jayapura'),
      ], sekarang: sekarang);

      final wib = rencana.where((r) => r.jadwalId == 'wib').toList();
      final wit = rencana.where((r) => r.jadwalId == 'wit').toList();
      expect(wib.last.tanggal, '2026-12-23');
      expect(wit.last.tanggal, '2026-12-24');
    });

    test('zona yang tidak dikenal memakai Asia/Jakarta', () {
      final rencana = hitung([jadwal(jam: '19:00', zona: 'Bukan/Zona')]);
      expect(rencana.first.waktu.toUtc(), DateTime.utc(2026, 12, 10, 12));
    });
  });

  group('ID notifikasi', () {
    test('sama untuk jadwal dan tanggal yang sama', () {
      expect(idNotifikasi(3, '2026-12-10'), idNotifikasi(3, '2026-12-10'));
    });

    test('tidak bentrok antar jadwal dan antar tanggal', () {
      final rencana = hitung([
        for (var n = 1; n <= 20; n++)
          jadwal(
            id: 'j$n',
            nomor: n,
            jam: '${(n % 24).toString().padLeft(2, '0')}:30',
          ),
      ]);
      final semuaId = rencana.map((r) => r.id).toList();
      expect(semuaId.toSet(), hasLength(semuaId.length));
    });

    test('tetap di bawah batas bilangan bulat 32-bit Android', () {
      expect(idNotifikasi(214747, '2046-12-31'), lessThan(2147483647));
    });

    test('tidak pernah sama dengan ID notifikasi uji', () {
      expect(idNotifikasi(1, '2020-01-01'), greaterThan(idNotifikasiUji));
    });

    test('nomor jadwal atau tanggal di luar batas ditolak', () {
      expect(() => idNotifikasi(214748, '2026-12-10'), throwsRangeError);
      expect(() => idNotifikasi(1, '2019-12-31'), throwsRangeError);
      expect(() => idNotifikasi(1, '2047-12-31'), throwsRangeError);
    });
  });

  test('jumlah notifikasi dibatasi agar tidak melewati batas Android', () {
    final banyak = [
      for (var n = 1; n <= 40; n++)
        jadwal(
          id: 'j$n',
          nomor: n,
          jam:
              '${(n % 24).toString().padLeft(2, '0')}:${(n % 60).toString().padLeft(2, '0')}',
        ),
    ];
    expect(hitung(banyak), hasLength(batasNotifikasi));
  });
}
