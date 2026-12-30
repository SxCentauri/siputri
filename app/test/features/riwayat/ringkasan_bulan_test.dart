import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/format_waktu.dart';
import 'package:siputri/core/status_kejadian.dart';
import 'package:siputri/features/riwayat/ringkasan_bulan.dart';

import '../../hari_haid_uji.dart';

void main() {
  const toleransi = Duration(hours: 3);
  // Jam dinding zona HP: 10 Desember 2026 pukul 09:00.
  final sekarang = DateTime(2026, 12, 10, 9, 0);

  RingkasanBulan hitung({
    int tahun = 2026,
    int bulan = 12,
    required List<JadwalUntukStatus> jadwal,
    List<LogUntukStatus> log = const [],
    DateTime? pada,
  }) {
    return hitungRingkasanBulan(
      tahun: tahun,
      bulan: bulan,
      daftarJadwal: jadwal,
      daftarLog: log,
      hariHaid: setiapHari,
      sekarang: pada ?? sekarang,
      toleransi: toleransi,
    );
  }

  LogUntukStatus diminum(String jadwalId, String tanggal) => LogUntukStatus(
    jadwalId: jadwalId,
    tanggalTerjadwal: tanggal,
    status: StatusKejadian.diminum,
  );

  Kejadian kejadian(StatusKejadian status) => Kejadian(
    jadwalId: 'a',
    tanggal: '2026-12-10',
    jam: '07:00',
    status: status,
  );

  group('rentangBulan', () {
    test('Desember 31 hari', () {
      expect(rentangBulan(2026, 12), ('2026-12-01', '2026-12-31'));
    });

    test('Februari tahun kabisat 29 hari', () {
      expect(rentangBulan(2028, 2), ('2028-02-01', '2028-02-29'));
    });
  });

  group('statusHari (status terburuk)', () {
    test('tanpa kejadian: null', () {
      expect(statusHari(const []), isNull);
    });

    test('semua diminum: diminum', () {
      expect(
        statusHari([
          kejadian(StatusKejadian.diminum),
          kejadian(StatusKejadian.diminum),
        ]),
        StatusKejadian.diminum,
      );
    });

    test('urutan terlewat, belum, dilewati, diminum', () {
      expect(
        statusHari([
          kejadian(StatusKejadian.diminum),
          kejadian(StatusKejadian.dilewati),
        ]),
        StatusKejadian.dilewati,
      );
      expect(
        statusHari([
          kejadian(StatusKejadian.dilewati),
          kejadian(StatusKejadian.belum),
        ]),
        StatusKejadian.belum,
      );
      expect(
        statusHari([
          kejadian(StatusKejadian.belum),
          kejadian(StatusKejadian.terlewat),
        ]),
        StatusKejadian.terlewat,
      );
    });
  });

  group('kepatuhan', () {
    test('tanpa jadwal: pembagi nol, kepatuhan null (belum ada data)', () {
      final r = hitung(jadwal: const []);

      expect(r.kosong, isTrue);
      expect(r.pembagi, 0);
      expect(r.kepatuhan, isNull);
    });

    test('hanya kejadian belum: pembagi nol, bukan 0%', () {
      // Jadwal baru hari ini jam 19:00, sekarang 09:00.
      final r = hitung(
        jadwal: const [
          JadwalUntukStatus(id: 'a', jam: '19:00', tanggalMulai: '2026-12-10'),
        ],
      );

      expect(r.kosong, isFalse);
      expect(r.jumlahStatus(StatusKejadian.belum), 1);
      expect(r.kepatuhan, isNull);
    });

    test('diminum dibagi diminum + dilewati + terlewat', () {
      final r = hitung(
        jadwal: const [
          JadwalUntukStatus(id: 'a', jam: '07:00', tanggalMulai: '2026-12-07'),
        ],
        log: [
          diminum('a', '2026-12-07'),
          diminum('a', '2026-12-08'),
          const LogUntukStatus(
            jadwalId: 'a',
            tanggalTerjadwal: '2026-12-09',
            status: StatusKejadian.dilewati,
          ),
        ],
        // 10 Des 11:00: kejadian 10 Des 07:00 sudah terlewat.
        pada: DateTime(2026, 12, 10, 11, 0),
      );

      expect(r.jumlahStatus(StatusKejadian.diminum), 2);
      expect(r.jumlahStatus(StatusKejadian.dilewati), 1);
      expect(r.jumlahStatus(StatusKejadian.terlewat), 1);
      expect(r.pembagi, 4);
      expect(r.kepatuhan, 0.5);
    });
  });

  test('hari sebelum tanggal mulai tidak terlewat dan tidak dihitung', () {
    final r = hitung(
      jadwal: const [
        JadwalUntukStatus(id: 'a', jam: '07:00', tanggalMulai: '2026-12-08'),
      ],
    );

    for (var hari = 1; hari <= 7; hari++) {
      final tanggal = '2026-12-0$hari';
      expect(r.statusPada(tanggal), isNull, reason: tanggal);
    }
    expect(r.statusPada('2026-12-08'), StatusKejadian.terlewat);
    expect(r.kejadianPerHari.keys.first, '2026-12-08');
    // 8 dan 9 terlewat; 10 Des 07:00 masih belum pada 09:00.
    expect(r.pembagi, 2);
  });

  test('tanggal yang belum tiba tidak punya status', () {
    final r = hitung(
      jadwal: const [
        JadwalUntukStatus(id: 'a', jam: '07:00', tanggalMulai: '2026-12-01'),
      ],
    );

    expect(r.statusPada('2026-12-11'), isNull);
    expect(r.kejadianPerHari.keys.last, '2026-12-10');
  });

  test('jadwal ditutup di tengah bulan lalu diganti jam lain', () {
    // Jam diubah: jadwal 07:00 berlaku 1-5 Des, jadwal 08:00 mulai 6 Des.
    final r = hitung(
      jadwal: const [
        JadwalUntukStatus(
          id: 'lama',
          jam: '07:00',
          tanggalMulai: '2026-12-01',
          tanggalSelesai: '2026-12-05',
        ),
        JadwalUntukStatus(id: 'baru', jam: '08:00', tanggalMulai: '2026-12-06'),
      ],
      log: [
        for (var hari = 1; hari <= 3; hari++) diminum('lama', '2026-12-0$hari'),
        for (var hari = 6; hari <= 10; hari++)
          diminum('baru', tanggalKeTeks(DateTime(2026, 12, hari))),
      ],
    );

    // Setiap hari tepat satu kejadian, tidak ganda di hari pergantian.
    for (final daftar in r.kejadianPerHari.values) {
      expect(daftar, hasLength(1));
    }
    expect(r.kejadianPerHari['2026-12-05']!.single.jadwalId, 'lama');
    expect(r.kejadianPerHari['2026-12-06']!.single.jadwalId, 'baru');
    expect(r.jumlahStatus(StatusKejadian.diminum), 8);
    expect(r.jumlahStatus(StatusKejadian.terlewat), 2);
    expect(r.kepatuhan, 0.8);
  });

  test('dua jadwal sehari dihitung terpisah', () {
    final r = hitung(
      jadwal: const [
        JadwalUntukStatus(id: 'pagi', jam: '07:00', tanggalMulai: '2026-12-09'),
        JadwalUntukStatus(
          id: 'malam',
          jam: '19:00',
          tanggalMulai: '2026-12-09',
        ),
      ],
      log: [diminum('pagi', '2026-12-09'), diminum('pagi', '2026-12-10')],
    );

    expect(r.kejadianPerHari['2026-12-09'], hasLength(2));
    // 9 Des: pagi diminum, malam terlewat. 10 Des: pagi diminum, malam belum.
    expect(r.statusPada('2026-12-09'), StatusKejadian.terlewat);
    expect(r.statusPada('2026-12-10'), StatusKejadian.belum);
    expect(r.jumlahStatus(StatusKejadian.diminum), 2);
    expect(r.jumlahStatus(StatusKejadian.terlewat), 1);
    expect(r.jumlahStatus(StatusKejadian.belum), 1);
    expect(r.kepatuhan, closeTo(2 / 3, 1e-9));
  });

  group('pergantian bulan', () {
    const malam = JadwalUntukStatus(
      id: 'malam',
      jam: '22:00',
      tanggalMulai: '2026-11-28',
    );
    // 1 Desember pukul 00:30: kejadian 30 Nov 22:00 masih dalam toleransi.
    final lewatTengahMalam = DateTime(2026, 12, 1, 0, 30);

    test('kejadian malam terakhir bulan lalu masih belum', () {
      final november = hitung(
        bulan: 11,
        jadwal: const [malam],
        log: [diminum('malam', '2026-12-01')],
        pada: lewatTengahMalam,
      );

      expect(november.statusPada('2026-11-30'), StatusKejadian.belum);
      // 28 dan 29 Nov terlewat; 30 Nov belum tidak masuk pembagi.
      expect(november.pembagi, 2);
      expect(november.kepatuhan, 0);
      // Log 1 Desember tidak ikut dihitung di November.
      expect(november.jumlahStatus(StatusKejadian.diminum), 0);
    });

    test('bulan baru hanya berisi tanggal bulan itu', () {
      final desember = hitung(
        jadwal: const [malam],
        log: [diminum('malam', '2026-11-30')],
        pada: lewatTengahMalam,
      );

      expect(desember.kejadianPerHari.keys, ['2026-12-01']);
      expect(desember.statusPada('2026-12-01'), StatusKejadian.belum);
      expect(desember.kepatuhan, isNull);
    });
  });
}
