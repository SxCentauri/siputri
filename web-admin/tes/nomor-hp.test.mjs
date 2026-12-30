// Tes nomor HP website admin: normalisasi isian Masuk ke E.164 (aturan
// sama dengan server, ditambah awalan "8"), penyamaran nomor, dan halaman Masuk
// dengan nomor HP (DOM tiruan).

import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';

import { normalkanNomorHp, nomorE164Sah, samarkanNomorHp } from '../js/nomor-hp.js';
import { cariId, cariKelas, cariTag, pasangDomTiruan, tunggu } from './dom-tiruan.mjs';

describe('normalkanNomorHp', () => {
  const diterima = [
    ['0812 3456 7890', '+6281234567890'],
    ['0812-3456-7890', '+6281234567890'],
    ['081234567890', '+6281234567890'],
    ['812 3456 7890', '+6281234567890'],
    ['81234567890', '+6281234567890'],
    ['6281234567890', '+6281234567890'],
    ['+62 812 3456 7890', '+6281234567890'],
    ['+6281234567890', '+6281234567890'],
    ['  0812 3456 7890  ', '+6281234567890'],
    ['0812345678', '+62812345678'], // terpendek
    ['0812345678901', '+62812345678901'], // terpanjang
  ];
  for (const [isian, hasil] of diterima) {
    it(`"${isian}" menjadi ${hasil}`, () => {
      assert.equal(normalkanNomorHp(isian), hasil);
    });
  }

  const ditolak = [
    '',
    '   ',
    '081234567', // terlalu pendek
    '08123456789012', // terlalu panjang
    '021 1234 5678', // telepon rumah
    '0801 2345 6789', // awalan 080
    '+62 0812 3456 7890',
    '+1 202 555 0100', // negara lain
    '0812.3456.7890',
    '(0812) 3456 7890',
    '0812+34567890',
    '08l2 3456 7890', // huruf l
    '０８１２３４５６７８９０', // angka bukan ASCII
    '0812 3456 7890 1234 5678 9', // lebih dari 25 karakter
    null,
    undefined,
    81234567890,
  ];
  for (const isian of ditolak) {
    it(`menolak ${JSON.stringify(isian)}`, () => {
      assert.equal(normalkanNomorHp(isian), null);
    });
  }
});

describe('samarkanNomorHp', () => {
  it('menampilkan tiga angka awal dan empat angka akhir', () => {
    assert.equal(samarkanNomorHp('+6281234567890'), '+62 812 **** 7890');
  });

  it('nomor terpendek dan terpanjang tetap memakai "****" yang sama panjang', () => {
    assert.equal(samarkanNomorHp('+62812345678'), '+62 812 **** 5678');
    assert.equal(samarkanNomorHp('+62812345678901'), '+62 812 **** 8901');
  });

  it('angka tengah tidak pernah tampil', () => {
    const tampil = samarkanNomorHp('+6285799990001');
    assert.equal(tampil, '+62 857 **** 0001');
    assert.doesNotMatch(tampil, /9999/);
  });

  it('kosong, null, dan bentuk asing menjadi null (nomor mentah tidak ditampilkan)', () => {
    for (const nomor of [null, undefined, '', '081234567890', '+6281', 'bukan nomor', 6281234567890]) {
      assert.equal(samarkanNomorHp(nomor), null, String(nomor));
    }
  });

  it('nomorE164Sah hanya menerima bentuk tersimpan server', () => {
    assert.equal(nomorE164Sah('+6281234567890'), true);
    assert.equal(nomorE164Sah('6281234567890'), false);
    assert.equal(nomorE164Sah('+6280234567890'), false);
  });
});

describe('halaman Masuk dengan nomor HP', () => {
  let lepas;
  before(() => {
    lepas = pasangDomTiruan();
  });
  after(() => lepas());

  async function buat({ gagal = null } = {}) {
    const { buatHalamanMasuk } = await import('../js/halaman-masuk.js');
    const dikirim = [];
    let berhasil = 0;
    const klien = {
      masuk: async (nomor, sandi) => {
        dikirim.push({ nomor, sandi });
        if (gagal) throw gagal;
      },
    };
    const halaman = buatHalamanMasuk({ klien, saatBerhasil: () => berhasil++ });
    return { halaman, dikirim, berhasil: () => berhasil };
  }

  it('kolom nomor HP memakai papan ketik telepon, tanpa kolom email', async () => {
    const { halaman } = await buat();
    const kolom = cariId(halaman, 'nomor-hp');
    assert.equal(kolom.getAttribute('type'), 'tel');
    assert.equal(kolom.getAttribute('inputmode'), 'tel');
    assert.equal(cariId(halaman, 'email'), null);
    assert.doesNotMatch(halaman.textContent, /email/i);
  });

  it('nomor ditulis 08... dikirim sebagai +628...', async () => {
    const { halaman, dikirim, berhasil } = await buat();
    cariId(halaman, 'nomor-hp').value = '0812 3456 7890';
    cariId(halaman, 'kata-sandi').value = 'rahasia-panjang';
    cariTag(halaman, 'form')[0].picu('submit');
    await tunggu();
    assert.deepEqual(dikirim, [{ nomor: '+6281234567890', sandi: 'rahasia-panjang' }]);
    assert.equal(berhasil(), 1);
  });

  it('nomor yang bentuknya salah tidak dikirim ke server', async () => {
    const { halaman, dikirim } = await buat();
    cariId(halaman, 'nomor-hp').value = '021 1234 5678';
    cariId(halaman, 'kata-sandi').value = 'rahasia-panjang';
    cariTag(halaman, 'form')[0].picu('submit');
    await tunggu();
    assert.equal(dikirim.length, 0);
    assert.equal(cariKelas(halaman, 'pesan-galat')[0].textContent, 'Nomor HP belum benar. Contoh: 0812 3456 7890.');
  });

  it('nomor atau sandi kosong meminta keduanya diisi', async () => {
    const { halaman, dikirim } = await buat();
    cariTag(halaman, 'form')[0].picu('submit');
    await tunggu();
    assert.equal(dikirim.length, 0);
    assert.equal(cariKelas(halaman, 'pesan-galat')[0].textContent, 'Isi nomor HP dan kata sandi.');
  });

  it('nomor tidak terdaftar dan sandi salah memakai kalimat yang sama', async () => {
    const { JenisGalat, GalatApi } = await import('../js/api.js');
    const { halaman } = await buat({ gagal: new GalatApi(JenisGalat.KREDENSIAL, { status: 401 }) });
    cariId(halaman, 'nomor-hp').value = '0812 3456 7890';
    cariId(halaman, 'kata-sandi').value = 'salah-sandi';
    cariTag(halaman, 'form')[0].picu('submit');
    await tunggu();
    assert.equal(cariKelas(halaman, 'pesan-galat')[0].textContent, 'Nomor HP atau kata sandi tidak cocok. Coba lagi.');
    assert.equal(cariId(halaman, 'kata-sandi').value, '', 'sandi dikosongkan');
  });
});

describe('halaman Masuk: pesan sudah keluar (netral)', () => {
  let lepas;
  before(() => {
    lepas = pasangDomTiruan();
  });
  after(() => lepas());

  const klien = { masuk: async () => {} };

  it('tampil di kotak info role=status, bukan kotak galat', async () => {
    const { buatHalamanMasuk } = await import('../js/halaman-masuk.js');
    const tertunda = [];
    const halaman = buatHalamanMasuk({
      klien,
      saatBerhasil: () => {},
      pesanInfo: 'Sudah keluar. Sampai jumpa.',
      nanti: (f) => tertunda.push(f),
    });
    const info = cariKelas(halaman, 'pesan-info')[0];
    const galat = cariKelas(halaman, 'pesan-galat')[0];
    assert.equal(info.getAttribute('role'), 'status');
    // Wilayah status sudah ada di halaman sebelum diisi, lalu diisi.
    assert.equal(info.textContent, '');
    tertunda.forEach((f) => f());
    assert.equal(info.textContent, 'Sudah keluar. Sampai jumpa.');
    assert.equal(info.hasAttribute('hidden'), false);
    assert.equal(galat.textContent, '');
    assert.equal(galat.getAttribute('role'), 'alert');
  });

  it('info hilang saat mencoba masuk; galat tetap memakai kotak galat', async () => {
    const { buatHalamanMasuk } = await import('../js/halaman-masuk.js');
    const halaman = buatHalamanMasuk({ klien, saatBerhasil: () => {}, pesanInfo: 'Sudah keluar. Sampai jumpa.', nanti: (f) => f() });
    cariTag(halaman, 'form')[0].picu('submit');
    await tunggu();
    assert.equal(cariKelas(halaman, 'pesan-info')[0].hasAttribute('hidden'), true);
    assert.equal(cariKelas(halaman, 'pesan-galat')[0].textContent, 'Isi nomor HP dan kata sandi.');
  });

  it('pesan awal galat (sesi berakhir) tetap di kotak galat', async () => {
    const { buatHalamanMasuk } = await import('../js/halaman-masuk.js');
    const halaman = buatHalamanMasuk({ klien, saatBerhasil: () => {}, pesanAwal: 'Sesi berakhir. Silakan masuk lagi.' });
    assert.equal(cariKelas(halaman, 'pesan-galat')[0].textContent, 'Sesi berakhir. Silakan masuk lagi.');
    assert.equal(cariKelas(halaman, 'pesan-info')[0].hasAttribute('hidden'), true);
  });
});
