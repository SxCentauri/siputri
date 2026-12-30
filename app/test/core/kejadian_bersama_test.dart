import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/kejadian_jadwal.dart';
import 'package:siputri/core/status_kejadian.dart';
import 'package:siputri/core/zona_waktu.dart';

// Tes aturan kejadian jadwal dengan kasus bersama
// docs/kasus-uji/kejadian-jadwal.json. Tes Go memakai berkas yang sama,
// sehingga aplikasi dan server tidak bisa melenceng diam-diam.

void main() {
  // flutter test dijalankan dari folder app.
  final berkas = File('../docs/kasus-uji/kejadian-jadwal.json');
  final isi = jsonDecode(berkas.readAsStringSync()) as Map<String, dynamic>;
  final daftarKasus = (isi['kasus'] as List).cast<Map<String, dynamic>>();

  test('kasus bersama tidak kosong', () {
    expect(daftarKasus, isNotEmpty);
  });

  for (final kasus in daftarKasus) {
    test(kasus['nama'] as String, () {
      final saat = DateTime.parse(kasus['sekarang'] as String);
      final jadwal = [
        for (final j in (kasus['jadwal'] as List).cast<Map<String, dynamic>>())
          JadwalUntukStatus(
            id: j['id'] as String,
            jam: j['jam'] as String,
            tanggalMulai: j['tanggal_mulai'] as String,
            tanggalSelesai: j['tanggal_selesai'] as String?,
            hariMinggu: j['hari_minggu'] as int?,
            dihapus: j['dihapus'] as bool,
          ),
      ];
      final periode = [
        for (final p
            in (kasus['periode_haid'] as List).cast<Map<String, dynamic>>())
          PeriodeUntukKejadian(
            mulai: p['mulai'] as String,
            selesai: p['selesai'] as String?,
            dibuatPada: DateTime.parse(p['dibuat_pada'] as String),
            dihapus: p['dihapus'] as bool,
          ),
      ];
      final log = [
        for (final l in (kasus['log'] as List).cast<Map<String, dynamic>>())
          LogUntukStatus(
            jadwalId: l['jadwal_id'] as String,
            tanggalTerjadwal: l['tanggal'] as String,
            status: StatusKejadian.values.byName(l['status'] as String),
          ),
      ];

      // Semua jadwal kasus bersama memakai zona Asia/Jakarta.
      final hasil = hitungStatusKejadian(
        daftarJadwal: jadwal,
        daftarLog: log,
        dari: kasus['dari'] as String,
        sampai: kasus['sampai'] as String,
        hariHaid: HariHaid.dari(
          periode,
          hariIniWib: hariIniDiZona(saat, zonaHaid),
        ),
        sekarang: waktuDiZona(saat, 'Asia/Jakarta'),
        toleransi: toleransiTerlewat,
      );

      expect([
        for (final k in hasil)
          '${k.tanggal} ${k.jam} ${k.jadwalId} ${k.jenis.name} '
              '${k.status.name}',
      ], (kasus['kejadian'] as List).cast<String>());
    });
  }

  test('nomor hari ISO: Senin 1 sampai Minggu 7', () {
    expect(hariMingguDari('2026-12-14'), 1);
    expect(hariMingguDari('2026-12-16'), 3);
    expect(hariMingguDari('2026-12-20'), 7);
  });

  test('tanggal pencatatan memakai WIB, bukan zona HP', () {
    // 17.00 UTC = 00.00 WIB hari berikutnya.
    expect(tanggalPencatatanHaid(DateTime.utc(2026, 12, 15, 17)), '2026-12-16');
    expect(
      tanggalPencatatanHaid(DateTime.utc(2026, 12, 15, 16, 59)),
      '2026-12-15',
    );
  });
}
