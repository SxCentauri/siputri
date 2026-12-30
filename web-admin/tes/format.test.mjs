// Tes unit format tanggal, angka, persen, dan validasi rentang.

import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import {
  RENTANG_HARI_MAKS,
  formatAngka,
  formatPersen,
  formatTanggalPanjang,
  formatTanggalPendek,
  geserTanggal,
  hitungPersen,
  jumlahHari,
  periksaRentang,
  persenDari,
  rentangBawaan,
  tanggalHariIni,
  tanggalSah,
} from '../js/format.js';

describe('tanggal', () => {
  it('hari ini dihitung pada WIB, sama dengan server', () => {
    // 4 Des 2026 pukul 18.30 UTC = 5 Des 2026 pukul 01.30 WIB.
    assert.equal(tanggalHariIni(new Date('2026-12-04T18:30:00Z')), '2026-12-05');
    assert.equal(tanggalHariIni(new Date('2026-12-04T16:59:59Z')), '2026-12-04');
  });

  it('tanggalSah menolak bentuk salah dan tanggal yang tidak ada', () => {
    assert.equal(tanggalSah('2026-12-05'), true);
    assert.equal(tanggalSah('2028-02-29'), true);
    for (const salah of ['', '2026-2-5', '2026-13-01', '2026-02-30', '2027-02-29', '05-12-2026', null, undefined, 20261205]) {
      assert.equal(tanggalSah(salah), false, String(salah));
    }
  });

  it('geserTanggal melewati akhir bulan dan tahun', () => {
    assert.equal(geserTanggal('2026-12-31', 1), '2027-01-01');
    assert.equal(geserTanggal('2026-03-01', -1), '2026-02-28');
    assert.equal(geserTanggal('2026-12-05', -6), '2026-11-29');
  });

  it('jumlahHari menghitung kedua ujung', () => {
    assert.equal(jumlahHari('2026-12-05', '2026-12-05'), 1);
    assert.equal(jumlahHari('2026-11-29', '2026-12-05'), 7);
    assert.equal(jumlahHari('2025-12-06', '2026-12-06'), 366);
  });

  it('format tanggal berbahasa Indonesia', () => {
    assert.equal(formatTanggalPanjang('2026-12-05'), 'Sabtu, 5 Desember 2026');
    assert.equal(formatTanggalPanjang('2027-01-01'), 'Jumat, 1 Januari 2027');
    assert.equal(formatTanggalPendek('2026-08-17'), '17 Agustus 2026');
    assert.equal(formatTanggalPendek('bukan'), 'bukan');
  });
});

describe('angka dan persen', () => {
  it('formatAngka memakai titik ribuan', () => {
    assert.equal(formatAngka(0), '0');
    assert.equal(formatAngka(999), '999');
    assert.equal(formatAngka(1234), '1.234');
    assert.equal(formatAngka(1234567), '1.234.567');
    assert.equal(formatAngka(Number.NaN), '–');
  });

  it('formatPersen satu desimal dengan koma', () => {
    assert.equal(formatPersen(86.2), '86,2%');
    assert.equal(formatPersen(100), '100,0%');
    assert.equal(formatPersen(0), '0,0%');
    assert.equal(formatPersen(57.14), '57,1%');
    assert.equal(formatPersen(null), '–');
    assert.equal(formatPersen(undefined), '–');
  });

  it('hitungPersen tidak menghitung Belum', () => {
    assert.equal(hitungPersen({ diminum: 1, dilewati: 1, belum: 50, terlewat: 2 }), 25);
    assert.equal(hitungPersen({ diminum: 4, dilewati: 1, belum: 0, terlewat: 2 }), 57.1);
    assert.equal(hitungPersen({ diminum: 2, dilewati: 0, belum: 0, terlewat: 1 }), 66.7);
  });

  it('hitungPersen null bila pembagi nol, walau ada Belum', () => {
    assert.equal(hitungPersen({ diminum: 0, dilewati: 0, belum: 4, terlewat: 0 }), null);
    assert.equal(hitungPersen({}), null);
  });

  it('persenDari memakai nilai server bila ada, termasuk null', () => {
    const jumlah = { diminum: 1, dilewati: 0, belum: 0, terlewat: 1 };
    assert.equal(persenDari({ kepatuhan_persen: 83.3 }, jumlah), 83.3);
    assert.equal(persenDari({ kepatuhan_persen: null }, jumlah), null);
    assert.equal(persenDari({}, jumlah), 50);
  });
});

describe('rentang', () => {
  it('rentang bawaan 7 hari terakhir termasuk hari ini', () => {
    assert.deepEqual(rentangBawaan('2026-12-05'), { dari: '2026-11-29', sampai: '2026-12-05' });
    assert.equal(jumlahHari('2026-11-29', '2026-12-05'), 7);
  });

  it('rentang sah', () => {
    assert.equal(periksaRentang('2026-12-05', '2026-12-05'), null);
    assert.equal(periksaRentang('2025-12-06', '2026-12-06'), null); // tepat 366 hari
  });

  it('rentang salah ditolak sebelum meminta', () => {
    assert.equal(RENTANG_HARI_MAKS, 366);
    assert.equal(periksaRentang('', '2026-12-05'), 'format');
    assert.equal(periksaRentang('2026-12-05', '2026-02-30'), 'format');
    assert.equal(periksaRentang('2026-12-06', '2026-12-05'), 'urutan');
    assert.equal(periksaRentang('2025-12-05', '2026-12-06'), 'terlalu_panjang'); // 367 hari
  });
});
