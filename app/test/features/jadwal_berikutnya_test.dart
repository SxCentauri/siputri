import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/kejadian_jadwal.dart';
import 'package:siputri/core/status_kejadian.dart';
import 'package:siputri/features/beranda/jadwal_berikutnya.dart';

import '../hari_haid_uji.dart';

void main() {
  // Kamis 10 Desember 2026 pukul 09:00 (jam dinding zona HP).
  final sekarang = DateTime(2026, 12, 10, 9, 0);

  JadwalUntukStatus jadwal(String jam, {int? hari = 4}) => JadwalUntukStatus(
    id: 'j-$jam',
    jam: jam,
    tanggalMulai: '2026-12-01',
    hariMinggu: hari,
  );

  KejadianMendatang? cari(
    List<JadwalUntukStatus> daftar, {
    HariHaid hariHaid = HariHaid.kosong,
    Set<String> tercatat = const {},
  }) => cariKejadianBerikutnya(
    daftarJadwal: daftar,
    hariHaid: hariHaid,
    tercatat: tercatat,
    sekarang: sekarang,
  );

  test('tanpa jadwal: tidak ada yang berikutnya', () {
    expect(cari([]), isNull);
  });

  test('hari minum hari ini, jam belum lewat: hari ini', () {
    final hasil = cari([jadwal('19:00')])!;
    expect((hasil.tanggal, hasil.jam), ('2026-12-10', '19:00'));
    expect(hasil.jenis, JenisKejadian.mingguan);
  });

  test('jam yang sama dengan sekarang masih dihitung hari ini', () {
    expect(cari([jadwal('09:00')])!.tanggal, '2026-12-10');
  });

  test('jam hari ini sudah lewat: minggu depan, bukan besok', () {
    final hasil = cari([jadwal('07:00')])!;
    expect((hasil.tanggal, hasil.jam), ('2026-12-17', '07:00'));
  });

  test('kejadian yang sudah dicatat dilewati', () {
    final hasil = cari(
      [jadwal('19:00')],
      tercatat: {kunciKejadian('j-19:00', '2026-12-10')},
    )!;
    expect((hasil.tanggal, hasil.jam), ('2026-12-17', '19:00'));
  });

  test('dua jadwal hari ini, satu dicatat: yang lain tetap berikutnya', () {
    final hasil = cari(
      [jadwal('18:00'), jadwal('19:00')],
      tercatat: {kunciKejadian('j-18:00', '2026-12-10')},
    )!;
    expect((hasil.tanggal, hasil.jam), ('2026-12-10', '19:00'));
  });

  test('hari minum lain: tanggal hari itu minggu ini', () {
    expect(cari([jadwal('07:00', hari: 1)])!.tanggal, '2026-12-14');
  });

  test('saat haid: besok, dengan jenis harian', () {
    final hasil = cari([
      jadwal('07:00'),
    ], hariHaid: hariHaidUji('2026-12-10', '2026-12-12'))!;
    expect(hasil.tanggal, '2026-12-11');
    expect(hasil.jenis, JenisKejadian.harian);
  });

  test('jadwal lama tanpa hari di luar haid: tidak ada', () {
    expect(cari([jadwal('07:00', hari: null)]), isNull);
  });

  test('daftar mendatang urut tanggal lalu jam', () {
    final daftar = daftarKejadianMendatang(
      daftarJadwal: [jadwal('19:00')],
      hariHaid: hariHaidUji('2026-12-11', '2026-12-11'),
      dariTanggal: '2026-12-10',
      jumlah: 3,
    );
    expect(
      [for (final k in daftar) '${k.tanggal} ${k.jenis.name}'],
      ['2026-12-10 mingguan', '2026-12-11 harian', '2026-12-17 mingguan'],
    );
  });
}
