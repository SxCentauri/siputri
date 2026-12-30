// Tes perilaku halaman dengan DOM tiruan (tes/dom-tiruan.mjs).

import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';

import { cariId, cariKelas, cariTag, pasangDomTiruan, tunggu } from './dom-tiruan.mjs';

let lepas;
before(() => {
  lepas = pasangDomTiruan();
});
after(() => lepas());

const { buatHalamanKepatuhan } = await import('../js/halaman-kepatuhan.js');
const { buatHalamanRingkasan } = await import('../js/halaman-ringkasan.js');

const JUMLAH = { diminum: 3, dilewati: 0, belum: 1, terlewat: 1 };

/** Klien tiruan: setiap permintaan dicatat dan dijawab `jawab(jalur)`. */
function klienTiruan(jawab) {
  const jalur = [];
  return {
    jalur,
    minta: async (j) => {
      jalur.push(j);
      return jawab(j);
    },
  };
}

describe('halaman Kepatuhan: validasi rentang', () => {
  it('rentang tidak sah menyembunyikan hasil rentang sebelumnya', async () => {
    const klien = klienTiruan(() => ({ dari: null, sampai: null, kejadian: JUMLAH, kepatuhan_persen: 75, jumlah_pengguna: 2 }));
    const halaman = buatHalamanKepatuhan({ klien });
    await tunggu();
    const hasil = cariKelas(halaman, 'hasil')[0];
    assert.match(hasil.textContent, /75,0%/);

    cariId(halaman, 'kepatuhan-dari').value = '2025-01-01';
    cariTag(halaman, 'form')[0].picu('submit');

    assert.equal(hasil.textContent, '', 'hasil lama harus hilang');
    assert.match(cariKelas(halaman, 'pesan-isian')[0].textContent, /366 hari/);
    assert.equal(klien.jalur.length, 1, 'tidak ada permintaan baru');
  });

  it('balasan yang datang setelah rentang dinyatakan tidak sah diabaikan', async () => {
    let lepasJawaban;
    const klien = klienTiruan(
      () => new Promise((r) => {
        lepasJawaban = () => r({ dari: null, sampai: null, kejadian: JUMLAH, kepatuhan_persen: 75, jumlah_pengguna: 2 });
      }),
    );
    const halaman = buatHalamanKepatuhan({ klien });
    cariId(halaman, 'kepatuhan-sampai').value = '';
    cariTag(halaman, 'form')[0].picu('submit');
    lepasJawaban();
    await tunggu();
    const hasil = cariKelas(halaman, 'hasil')[0];
    assert.equal(hasil.textContent, '');
    assert.equal(hasil.hasAttribute('aria-busy'), false);
  });

  it('rentang sah berikutnya menampilkan hasil lagi', async () => {
    const klien = klienTiruan(() => ({ dari: null, sampai: null, kejadian: JUMLAH, kepatuhan_persen: 60, jumlah_pengguna: 2 }));
    const halaman = buatHalamanKepatuhan({ klien });
    await tunggu();
    const dari = cariId(halaman, 'kepatuhan-dari');
    const sampai = cariId(halaman, 'kepatuhan-sampai');
    dari.value = '2026-12-05';
    sampai.value = '2026-12-01';
    cariTag(halaman, 'form')[0].picu('submit');
    assert.equal(cariKelas(halaman, 'hasil')[0].textContent, '');

    dari.value = '2026-12-01';
    sampai.value = '2026-12-05';
    cariTag(halaman, 'form')[0].picu('submit');
    await tunggu();
    assert.match(cariKelas(halaman, 'hasil')[0].textContent, /60,0%/);
    assert.equal(cariKelas(halaman, 'pesan-isian')[0].textContent, '');
    assert.equal(klien.jalur.at(-1), '/admin/kepatuhan?dari=2026-12-01&sampai=2026-12-05');
  });
});

describe('halaman Ringkasan: kartu belum sinkron', () => {
  it('tetap memakai "Status mereka" karena menyangkut banyak pengguna', async () => {
    const klien = klienTiruan(() => ({ tanggal: '2026-12-05', kejadian: JUMLAH, jumlah_pengguna: 4, belum_sinkron_24_jam: 2 }));
    const halaman = buatHalamanRingkasan({ klien });
    await tunggu();
    assert.match(halaman.textContent, /Status mereka mungkin belum terbaru\./);
  });
});

describe('halaman Ringkasan: tanggal dikosongkan', () => {
  it('menyembunyikan hasil tanggal sebelumnya tanpa permintaan baru', async () => {
    const klien = klienTiruan(() => ({ tanggal: '2026-12-05', kejadian: JUMLAH, jumlah_pengguna: 4, belum_sinkron_24_jam: 0 }));
    const halaman = buatHalamanRingkasan({ klien });
    await tunggu();
    const hasil = cariKelas(halaman, 'hasil')[0];
    assert.match(hasil.textContent, /75,0%/);

    const tanggal = cariId(halaman, 'tanggal-ringkasan');
    tanggal.value = '';
    tanggal.picu('change');
    assert.equal(hasil.textContent, '');
    assert.equal(klien.jalur.length, 1);
  });
});

describe('halaman Ringkasan: sedang haid', () => {
  const dasar = {
    tanggal: '2026-12-04',
    kejadian: JUMLAH,
    jumlah_pengguna: 5,
    belum_sinkron_24_jam: 0,
  };

  it('menampilkan jumlah yang sedang haid sebagai angka saja', async () => {
    const klien = klienTiruan(() => ({ ...dasar, sedang_haid: 2, periode_haid_tercatat: 9 }));
    const halaman = buatHalamanRingkasan({ klien });
    await tunggu();
    const kartu = cariKelas(halaman, 'kartu-angka').find((k) => /Sedang haid pada tanggal ini/.test(k.textContent));
    assert.ok(kartu, 'kartu sedang haid ada');
    assert.match(kartu.textContent, /^Sedang haid pada tanggal ini2Jumlah pengguna, hanya angka\.$/);
    assert.match(halaman.textContent, /setiap hari saat haid/);
  });

  it('nol tetap ditampilkan; server tanpa field tidak menampilkan kartu', async () => {
    let isi = { ...dasar, sedang_haid: 0 };
    const klien = klienTiruan(() => isi);
    let halaman = buatHalamanRingkasan({ klien });
    await tunggu();
    assert.match(halaman.textContent, /Sedang haid pada tanggal ini0/);

    isi = { ...dasar };
    halaman = buatHalamanRingkasan({ klien });
    await tunggu();
    assert.doesNotMatch(halaman.textContent, /Sedang haid/);
  });
});

describe('halaman Kepatuhan: satuan kejadian', () => {
  it('menjelaskan satuan mingguan dan harian saat haid, persen dari server', async () => {
    const klien = klienTiruan(() => ({ dari: null, sampai: null, kejadian: JUMLAH, kepatuhan_persen: 61.5, jumlah_pengguna: 2 }));
    const halaman = buatHalamanKepatuhan({ klien });
    await tunggu();
    const teks = halaman.textContent;
    assert.match(teks, /61,5%/);
    assert.match(teks, /sekali seminggu pada hari minum di luar haid, atau setiap hari saat haid/);
    assert.match(teks, /dihitung oleh server/);
  });
});
