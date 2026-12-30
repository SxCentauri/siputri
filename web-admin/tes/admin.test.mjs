// Tes unit panggilan endpoint admin, kalimat galat halaman data, dan
// pemilihan tab. Server diganti tiruan lewat fetch.

import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { ambilKepatuhan, ambilRingkasan, bacaJumlah } from '../js/admin.js';
import { JenisGalat, KlienApi } from '../js/api.js';
import { pesanRentang } from '../js/halaman-kepatuhan.js';
import { tabDariHash } from '../js/kerangka.js';
import { Sesi } from '../js/sesi.js';
import { pesanGalatData } from '../js/teks.js';

class PenyimpananTiruan {
  constructor() {
    this.isi = new Map();
  }
  getItem(k) {
    return this.isi.get(k) ?? null;
  }
  setItem(k, v) {
    this.isi.set(k, String(v));
  }
  removeItem(k) {
    this.isi.delete(k);
  }
}

/** Klien bersesi admin; `jawab(jalur)` mengembalikan {status, isi, header}. */
function buatKlien(jawab) {
  const panggilan = [];
  const sesi = new Sesi(new PenyimpananTiruan());
  sesi.simpan({
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
    pengguna: { nomorHp: '+6281200000001', peran: 'admin' },
  });
  const klien = new KlienApi({
    sesi,
    alamatDasar: 'http://server.tes',
    fetch: async (url, opsi) => {
      const jalur = url.replace(/^.*\/api\/v1/, '');
      panggilan.push({ jalur, metode: opsi.method });
      const { status, isi = null, header = {} } = jawab(jalur);
      return {
        status,
        headers: { get: (n) => header[n] ?? null },
        json: async () => {
          if (isi === null) throw new SyntaxError('kosong');
          return isi;
        },
      };
    },
  });
  return { klien, panggilan };
}

const RINGKASAN = {
  tanggal: '2026-12-04',
  kejadian: { diminum: 18, dilewati: 1, belum: 4, terlewat: 3 },
  jumlah_pengguna: 20,
  belum_sinkron_24_jam: 2,
  sedang_haid: 3,
  periode_haid_tercatat: 41,
};

const KEPATUHAN = {
  dari: '2026-11-28',
  sampai: '2026-12-04',
  kejadian: { diminum: 120, dilewati: 4, belum: 6, terlewat: 20 },
  kepatuhan_persen: 83.3,
  jumlah_pengguna: 18,
};

describe('ambilRingkasan', () => {
  it('meminta tanggal yang dipilih dan menghitung persen tanpa Belum', async () => {
    const { klien, panggilan } = buatKlien(() => ({ status: 200, isi: RINGKASAN }));
    const hasil = await ambilRingkasan(klien, '2026-12-04');
    assert.deepEqual(panggilan, [{ jalur: '/admin/ringkasan?tanggal=2026-12-04', metode: 'GET' }]);
    assert.equal(hasil.jumlahPengguna, 20);
    assert.equal(hasil.belumSinkron, 2);
    assert.equal(hasil.sedangHaid, 3);
    assert.deepEqual(hasil.kejadian, RINGKASAN.kejadian);
    // 18 / (18 + 1 + 3) = 81,8 %; 4 belum tidak dihitung.
    assert.equal(hasil.persen, 81.8);
  });

  it('persen null bila semua kejadian masih Belum', async () => {
    const isi = { ...RINGKASAN, kejadian: { diminum: 0, dilewati: 0, belum: 3, terlewat: 0 } };
    const { klien } = buatKlien(() => ({ status: 200, isi }));
    assert.equal((await ambilRingkasan(klien, '2026-12-04')).persen, null);
  });

  it('balasan berbentuk salah menjadi galat server', async () => {
    for (const isi of [
      {},
      { ...RINGKASAN, kejadian: { diminum: 1 } },
      { ...RINGKASAN, jumlah_pengguna: '20' },
      { ...RINGKASAN, tanggal: 'kemarin' },
      { ...RINGKASAN, kejadian: { ...RINGKASAN.kejadian, belum: -1 } },
      { ...RINGKASAN, sedang_haid: '3' },
      { ...RINGKASAN, sedang_haid: -1 },
    ]) {
      const { klien } = buatKlien(() => ({ status: 200, isi }));
      await assert.rejects(ambilRingkasan(klien, '2026-12-04'), { jenis: JenisGalat.SERVER });
    }
  });
});

describe('ambilKepatuhan', () => {
  it('mengirim dari dan sampai, memakai persen dari server', async () => {
    const { klien, panggilan } = buatKlien(() => ({ status: 200, isi: KEPATUHAN }));
    const hasil = await ambilKepatuhan(klien, { dari: '2026-11-28', sampai: '2026-12-04' });
    assert.equal(panggilan[0].jalur, '/admin/kepatuhan?dari=2026-11-28&sampai=2026-12-04');
    assert.equal(hasil.persen, 83.3);
    assert.equal(hasil.jumlahPengguna, 18);
    assert.deepEqual(hasil.kejadian, KEPATUHAN.kejadian);
  });

  it('persen null dari server tetap null', async () => {
    const isi = { ...KEPATUHAN, kepatuhan_persen: null, kejadian: { diminum: 0, dilewati: 0, belum: 0, terlewat: 0 } };
    const { klien } = buatKlien(() => ({ status: 200, isi }));
    assert.equal((await ambilKepatuhan(klien, { dari: '2026-12-01', sampai: '2026-12-01' })).persen, null);
  });

  it('persen tidak dihitung ulang di peramban: angka server dipakai apa adanya', async () => {
    // Jumlah ini memberi 120 / 144 = 83,3%, tetapi server berkata 80.
    const { klien } = buatKlien(() => ({ status: 200, isi: { ...KEPATUHAN, kepatuhan_persen: 80 } }));
    assert.equal((await ambilKepatuhan(klien, { dari: '2026-12-01', sampai: '2026-12-01' })).persen, 80);
  });

  it('balasan tanpa kepatuhan_persen ditolak, tidak dihitung sendiri', async () => {
    const { kepatuhan_persen: _, ...tanpaPersen } = KEPATUHAN;
    const { klien } = buatKlien(() => ({ status: 200, isi: tanpaPersen }));
    await assert.rejects(ambilKepatuhan(klien, { dari: '2026-12-01', sampai: '2026-12-01' }), {
      jenis: JenisGalat.SERVER,
    });
  });

  it('persen yang bukan angka ditolak', async () => {
    const { klien } = buatKlien(() => ({ status: 200, isi: { ...KEPATUHAN, kepatuhan_persen: '83' } }));
    await assert.rejects(ambilKepatuhan(klien, { dari: '2026-12-01', sampai: '2026-12-01' }), {
      jenis: JenisGalat.SERVER,
    });
  });
});

describe('galat dari endpoint admin', () => {
  const kasus = [
    [400, JenisGalat.VALIDASI, 'Tanggal yang dipilih tidak bisa dipakai'],
    [403, JenisGalat.DILARANG, 'tidak punya akses ke data admin'],
    [404, JenisGalat.TIDAK_DITEMUKAN, 'tidak ditemukan'],
    [429, JenisGalat.TERLALU_BANYAK, 'Coba lagi dalam 30 detik'],
    [500, JenisGalat.SERVER, 'kesalahan di server'],
  ];
  for (const [status, jenis, potongan] of kasus) {
    it(`${status} menjadi ${jenis} dengan kalimat yang sesuai`, async () => {
      const { klien } = buatKlien(() => ({
        status,
        isi: { kesalahan: { kode: 'X', pesan: 'pesan server' } },
        header: status === 429 ? { 'Retry-After': '30' } : {},
      }));
      const galat = await ambilRingkasan(klien, '2026-12-04').catch((g) => g);
      assert.equal(galat.jenis, jenis);
      assert.match(pesanGalatData(galat), new RegExp(potongan));
      // Pesan server tidak pernah ditampilkan apa adanya.
      assert.doesNotMatch(pesanGalatData(galat), /pesan server/);
    });
  }

  it('jaringan putus menjadi galat jaringan', async () => {
    const { klien } = buatKlien(() => {
      throw new TypeError('Failed to fetch');
    });
    const galat = await ambilKepatuhan(klien, { dari: '2026-12-01', sampai: '2026-12-04' }).catch((g) => g);
    assert.equal(galat.jenis, JenisGalat.JARINGAN);
    assert.match(pesanGalatData(galat), /Tidak dapat terhubung/);
  });

  it('401 yang tidak bisa disegarkan mengakhiri sesi', async () => {
    const { klien, panggilan } = buatKlien((jalur) =>
      jalur === '/auth/segarkan' ? { status: 401, isi: {} } : { status: 401, isi: {} },
    );
    let berakhir = 0;
    klien.saatSesiBerakhir = () => berakhir++;
    const galat = await ambilRingkasan(klien, '2026-12-04').catch((g) => g);
    assert.equal(galat.jenis, JenisGalat.SESI_BERAKHIR);
    assert.equal(berakhir, 1);
    assert.equal(klien.sesi.refreshToken, null);
    assert.ok(panggilan.some((p) => p.jalur === '/auth/segarkan'));
  });
});

describe('pembantu halaman', () => {
  it('bacaJumlah butuh keempat status berupa bilangan cacah', () => {
    assert.deepEqual(bacaJumlah({ diminum: 1, dilewati: 0, belum: 2, terlewat: 3, lain: 9 }), {
      diminum: 1,
      dilewati: 0,
      belum: 2,
      terlewat: 3,
    });
    assert.equal(bacaJumlah({ diminum: 1, dilewati: 0, belum: 2 }), null);
    assert.equal(bacaJumlah({ diminum: 1.5, dilewati: 0, belum: 2, terlewat: 0 }), null);
    assert.equal(bacaJumlah(null), null);
  });

  it('pesan validasi rentang', () => {
    assert.match(pesanRentang('format'), /lengkap/);
    assert.match(pesanRentang('urutan'), /tidak boleh sesudah/);
    assert.match(pesanRentang('terlalu_panjang'), /366 hari/);
  });

  it('tab dari hash alamat, bawaan Ringkasan', () => {
    assert.equal(tabDariHash('#kepatuhan').id, 'kepatuhan');
    assert.equal(tabDariHash('#pengguna').id, 'pengguna');
    assert.equal(tabDariHash('').id, 'ringkasan');
    assert.equal(tabDariHash('#tidak-ada').id, 'ringkasan');
    assert.equal(tabDariHash(undefined).id, 'ringkasan');
  });
});
