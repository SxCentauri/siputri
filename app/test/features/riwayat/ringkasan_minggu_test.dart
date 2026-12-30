import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/status_kejadian.dart';
import 'package:siputri/features/riwayat/ringkasan_bulan.dart';

import '../../hari_haid_uji.dart';

void main() {
  group('rentangMinggu (Senin sampai Minggu)', () {
    test('hari Kamis', () {
      // 10 Desember 2026 hari Kamis.
      expect(rentangMinggu('2026-12-10'), ('2026-12-07', '2026-12-13'));
    });

    test('hari Senin dan hari Minggu masuk minggu yang sama', () {
      expect(rentangMinggu('2026-12-07'), ('2026-12-07', '2026-12-13'));
      expect(rentangMinggu('2026-12-13'), ('2026-12-07', '2026-12-13'));
    });

    test('melewati pergantian bulan dan tahun', () {
      // 1 Januari 2027 hari Jumat.
      expect(rentangMinggu('2027-01-01'), ('2026-12-28', '2027-01-03'));
    });
  });

  group('hitungRingkasanRentang untuk satu minggu', () {
    // Kamis 10 Desember 2026 pukul 09:00 (jam dinding zona HP).
    final sekarang = DateTime(2026, 12, 10, 9, 0);
    const toleransi = Duration(hours: 3);

    RingkasanRentang hitung(List<LogUntukStatus> log) => hitungRingkasanRentang(
      dari: '2026-12-07',
      sampai: '2026-12-13',
      daftarJadwal: [
        JadwalUntukStatus(id: 'a', jam: '07:00', tanggalMulai: '2026-12-07'),
      ],
      daftarLog: log,
      hariHaid: setiapHari,
      sekarang: sekarang,
      toleransi: toleransi,
    );

    LogUntukStatus diminum(String tanggal) => LogUntukStatus(
      jadwalId: 'a',
      tanggalTerjadwal: tanggal,
      status: StatusKejadian.diminum,
    );

    test('aturan status dan kepatuhan sama dengan Riwayat bulanan', () {
      final r = hitung([diminum('2026-12-07'), diminum('2026-12-08')]);

      // Senin dan Selasa diminum, Rabu terlewat, Kamis 07:00 masih dalam
      // toleransi (belum). Jumat sampai Minggu belum tiba.
      expect(r.jumlahStatus(StatusKejadian.diminum), 2);
      expect(r.jumlahStatus(StatusKejadian.terlewat), 1);
      expect(r.jumlahStatus(StatusKejadian.belum), 1);
      expect(r.statusPada('2026-12-09'), StatusKejadian.terlewat);
      expect(r.statusPada('2026-12-10'), StatusKejadian.belum);
      expect(r.statusPada('2026-12-11'), isNull);

      // "Belum" tidak ikut dihitung: 2 dari 3.
      expect(r.pembagi, 3);
      expect(r.kepatuhan, closeTo(2 / 3, 1e-9));
    });

    test('hasil sama dengan ringkasan bulan untuk tanggal yang sama', () {
      final log = [diminum('2026-12-07')];
      final minggu = hitung(log);
      final bulan = hitungRingkasanBulan(
        tahun: 2026,
        bulan: 12,
        daftarJadwal: [
          JadwalUntukStatus(id: 'a', jam: '07:00', tanggalMulai: '2026-12-07'),
        ],
        daftarLog: log,
        hariHaid: setiapHari,
        sekarang: sekarang,
        toleransi: toleransi,
      );
      for (var hari = 7; hari <= 13; hari++) {
        final t = '2026-12-$hari';
        expect(minggu.statusPada(t), bulan.statusPada(t), reason: t);
      }
      expect(minggu.kepatuhan, bulan.kepatuhan);
    });
  });
}
