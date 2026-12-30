import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/status_kejadian.dart';

import '../hari_haid_uji.dart';

void main() {
  const toleransi = Duration(hours: 3);
  const pagi = JadwalUntukStatus(
    id: 'pagi',
    jam: '07:00',
    tanggalMulai: '2026-12-01',
  );

  List<Kejadian> hitung({
    List<JadwalUntukStatus> jadwal = const [pagi],
    List<LogUntukStatus> log = const [],
    String dari = '2026-12-10',
    String sampai = '2026-12-10',
    required DateTime sekarang,
  }) {
    return hitungStatusKejadian(
      daftarJadwal: jadwal,
      daftarLog: log,
      hariHaid: setiapHari,
      dari: dari,
      sampai: sampai,
      sekarang: sekarang,
      toleransi: toleransi,
    );
  }

  StatusKejadian satuStatus(DateTime sekarang) =>
      hitung(sekarang: sekarang).single.status;

  group('status dari log', () {
    test('log diminum dan dilewati dipakai apa adanya', () {
      final hasil = hitung(
        dari: '2026-12-08',
        sampai: '2026-12-09',
        sekarang: DateTime(2026, 12, 10, 12),
        log: const [
          LogUntukStatus(
            jadwalId: 'pagi',
            tanggalTerjadwal: '2026-12-08',
            status: StatusKejadian.diminum,
          ),
          LogUntukStatus(
            jadwalId: 'pagi',
            tanggalTerjadwal: '2026-12-09',
            status: StatusKejadian.dilewati,
          ),
        ],
      );

      expect(hasil.map((k) => k.status), [
        StatusKejadian.diminum,
        StatusKejadian.dilewati,
      ]);
    });
  });

  group('batas toleransi 3 jam', () {
    test('sebelum jam jadwal: belum', () {
      expect(satuStatus(DateTime(2026, 12, 10, 6, 59)), StatusKejadian.belum);
    });

    test('tepat di batas 10:00: masih belum', () {
      expect(satuStatus(DateTime(2026, 12, 10, 10, 0)), StatusKejadian.belum);
    });

    test('satu menit setelah batas: terlewat', () {
      expect(
        satuStatus(DateTime(2026, 12, 10, 10, 1)),
        StatusKejadian.terlewat,
      );
    });

    test('toleransi adalah parameter, bukan angka tetap', () {
      final hasil = hitungStatusKejadian(
        daftarJadwal: const [pagi],
        daftarLog: const [],
        hariHaid: setiapHari,
        dari: '2026-12-10',
        sampai: '2026-12-10',
        sekarang: DateTime(2026, 12, 10, 8, 0),
        toleransi: const Duration(minutes: 30),
      );
      expect(hasil.single.status, StatusKejadian.terlewat);
    });
  });

  group('pergantian hari', () {
    const malam = JadwalUntukStatus(
      id: 'malam',
      jam: '22:00',
      tanggalMulai: '2026-12-01',
    );

    test('jadwal 22:00 masih belum pada 00:30 esok harinya', () {
      final hasil = hitung(
        jadwal: const [malam],
        dari: '2026-12-09',
        sampai: '2026-12-10',
        sekarang: DateTime(2026, 12, 10, 0, 30),
      );

      final kemarin = hasil.firstWhere((k) => k.tanggal == '2026-12-09');
      expect(kemarin.status, StatusKejadian.belum);
      final hariIni = hasil.firstWhere((k) => k.tanggal == '2026-12-10');
      expect(hariIni.status, StatusKejadian.belum);
    });

    test('jadwal 22:00 terlewat setelah 01:00 esok harinya', () {
      final hasil = hitung(
        jadwal: const [malam],
        dari: '2026-12-09',
        sampai: '2026-12-09',
        sekarang: DateTime(2026, 12, 10, 1, 1),
      );
      expect(hasil.single.status, StatusKejadian.terlewat);
    });

    test('tanggal yang sudah lama lewat tanpa log: terlewat', () {
      final hasil = hitung(
        dari: '2026-12-01',
        sampai: '2026-12-01',
        sekarang: DateTime(2026, 12, 10, 6),
      );
      expect(hasil.single.status, StatusKejadian.terlewat);
    });

    test('tanggal setelah hari ini tidak dihitung', () {
      final hasil = hitung(
        dari: '2026-12-10',
        sampai: '2026-12-12',
        sekarang: DateTime(2026, 12, 10, 12),
      );
      expect(hasil.map((k) => k.tanggal), ['2026-12-10']);
    });

    test('rentang melewati akhir bulan dan akhir tahun', () {
      final hasil = hitung(
        dari: '2026-12-30',
        sampai: '2027-01-02',
        sekarang: DateTime(2027, 1, 2, 12),
      );
      expect(hasil.map((k) => k.tanggal), [
        '2026-12-30',
        '2026-12-31',
        '2027-01-01',
        '2027-01-02',
      ]);
    });
  });

  test('jadwal yang ditutup di tengah rentang hanya dihitung sampai tanggal selesai', () {
    const ditutup = JadwalUntukStatus(
      id: 'lama',
      jam: '07:00',
      tanggalMulai: '2026-12-01',
      tanggalSelesai: '2026-12-05',
    );
    const pengganti = JadwalUntukStatus(
      id: 'baru',
      jam: '19:00',
      tanggalMulai: '2026-12-06',
    );

    final hasil = hitung(
      jadwal: const [ditutup, pengganti],
      dari: '2026-12-04',
      sampai: '2026-12-07',
      sekarang: DateTime(2026, 12, 10, 12),
    );

    expect(hasil.map((k) => '${k.tanggal} ${k.jadwalId}'), [
      '2026-12-04 lama',
      '2026-12-05 lama',
      '2026-12-06 baru',
      '2026-12-07 baru',
    ]);
  });

  test('dua jadwal pada hari yang sama dihitung terpisah', () {
    const malam = JadwalUntukStatus(
      id: 'malam',
      jam: '19:00',
      tanggalMulai: '2026-12-01',
    );

    final hasil = hitung(
      jadwal: const [malam, pagi],
      sekarang: DateTime(2026, 12, 10, 12),
      log: const [
        LogUntukStatus(
          jadwalId: 'pagi',
          tanggalTerjadwal: '2026-12-10',
          status: StatusKejadian.diminum,
        ),
      ],
    );

    expect(hasil, hasLength(2));
    expect(hasil[0].jadwalId, 'pagi', reason: 'diurutkan menurut jam');
    expect(hasil[0].status, StatusKejadian.diminum);
    expect(hasil[1].jadwalId, 'malam');
    expect(hasil[1].status, StatusKejadian.belum);
  });

  test('log untuk tanggal sebelum tanggal_mulai diabaikan', () {
    const mulaiTanggal5 = JadwalUntukStatus(
      id: 'pagi',
      jam: '07:00',
      tanggalMulai: '2026-12-05',
    );

    final hasil = hitung(
      jadwal: const [mulaiTanggal5],
      dari: '2026-12-04',
      sampai: '2026-12-05',
      sekarang: DateTime(2026, 12, 10, 12),
      log: const [
        LogUntukStatus(
          jadwalId: 'pagi',
          tanggalTerjadwal: '2026-12-04',
          status: StatusKejadian.diminum,
        ),
      ],
    );

    expect(hasil, hasLength(1));
    expect(hasil.single.tanggal, '2026-12-05');
    expect(hasil.single.status, StatusKejadian.terlewat);
  });

  test('jadwal yang dihapus tidak dihitung', () {
    const dihapus = JadwalUntukStatus(
      id: 'dihapus',
      jam: '12:00',
      tanggalMulai: '2026-12-01',
      dihapus: true,
    );

    final hasil = hitung(
      jadwal: const [pagi, dihapus],
      sekarang: DateTime(2026, 12, 10, 18),
    );

    expect(hasil.map((k) => k.jadwalId), ['pagi']);
  });

  group('masihDalamToleransi', () {
    test('sebelum dan tepat di batas: masih dalam toleransi', () {
      expect(
        masihDalamToleransi(
          '2026-12-10',
          '07:00',
          DateTime(2026, 12, 10, 10, 0),
          toleransi,
        ),
        isTrue,
      );
    });

    test('satu menit setelah batas: tidak lagi', () {
      expect(
        masihDalamToleransi(
          '2026-12-10',
          '07:00',
          DateTime(2026, 12, 10, 10, 1),
          toleransi,
        ),
        isFalse,
      );
    });

    test('batas jadwal malam jatuh esok harinya', () {
      expect(
        masihDalamToleransi(
          '2026-12-09',
          '22:00',
          DateTime(2026, 12, 10, 0, 30),
          toleransi,
        ),
        isTrue,
      );
    });
  });
}
