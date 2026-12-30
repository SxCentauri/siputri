// Tes unit klien API website admin. Dijalankan dengan pengujian bawaan
// Node (tanpa pustaka): `node --test tes/` dari folder web-admin.
//
// Server dan sessionStorage diganti tiruan, sehingga tes tidak butuh
// backend atau peramban.

import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { GalatApi, JenisGalat, KlienApi, bacaRetryAfter } from '../js/api.js';
import { Sesi } from '../js/sesi.js';
import { pesanGalat } from '../js/teks.js';

const KUNCI = 'siputri-admin.refresh-token';

/** Tiruan sessionStorage. */
class PenyimpananTiruan {
  constructor(isi = {}) {
    this.isi = new Map(Object.entries(isi));
  }
  getItem(k) {
    return this.isi.has(k) ? this.isi.get(k) : null;
  }
  setItem(k, v) {
    this.isi.set(k, String(v));
  }
  removeItem(k) {
    this.isi.delete(k);
  }
}

/** Balasan tiruan dengan bentuk yang dipakai klien (status, headers, json). */
function balas(status, isi = null, header = {}) {
  return {
    status,
    headers: { get: (n) => header[n] ?? null },
    json: async () => {
      if (isi === null) throw new SyntaxError('kosong');
      return isi;
    },
  };
}

function hasilMasuk(peran, nomor = 1) {
  return {
    pengguna: { id: 'id-1', nama: 'Contoh', nomor_hp: '+6281200000001', peran },
    access_token: `access-${nomor}`,
    refresh_token: `refresh-${nomor}`,
  };
}

/**
 * Server tiruan: `rute` memetakan "METODE /jalur" ke fungsi
 * (permintaan) => balasan. Semua panggilan dicatat.
 */
function buatServer(rute) {
  const panggilan = [];
  const fetch = async (url, opsi) => {
    const jalur = url.replace(/^.*\/api\/v1/, '');
    const p = {
      url,
      jalur,
      metode: opsi.method,
      header: opsi.headers,
      isi: opsi.body ? JSON.parse(opsi.body) : undefined,
      opsi,
    };
    panggilan.push(p);
    const f = rute[`${opsi.method} ${jalur}`];
    if (!f) return balas(404, { kesalahan: { kode: 'TIDAK_DITEMUKAN' } });
    return f(p);
  };
  return { fetch, panggilan, ke: (jalur) => panggilan.filter((p) => p.jalur === jalur) };
}

function buatKlien(server, { refreshAwal = null, saatSesiBerakhir } = {}) {
  const penyimpanan = new PenyimpananTiruan(refreshAwal ? { [KUNCI]: refreshAwal } : {});
  const sesi = new Sesi(penyimpanan);
  const klien = new KlienApi({
    sesi,
    alamatDasar: 'http://api.test',
    fetch: server.fetch,
    saatSesiBerakhir,
  });
  return { klien, sesi, penyimpanan };
}

async function galatDari(janji) {
  try {
    await janji;
  } catch (e) {
    return e;
  }
  assert.fail('seharusnya melempar galat');
}

describe('masuk', () => {
  it('akun admin: refresh token di sessionStorage, access token hanya di memori', async () => {
    const server = buatServer({ 'POST /auth/masuk': () => balas(200, hasilMasuk('admin')) });
    const { klien, sesi, penyimpanan } = buatKlien(server);

    const pengguna = await klien.masuk('+6281200000001', 'rahasia-panjang');

    assert.deepEqual(pengguna, { nomorHp: '+6281200000001', peran: 'admin' });
    assert.equal(penyimpanan.getItem(KUNCI), 'refresh-1');
    assert.equal(sesi.accessToken, 'access-1');
    // Access token tidak pernah ditulis ke penyimpanan.
    assert.deepEqual([...penyimpanan.isi.values()], ['refresh-1']);
    assert.equal(server.panggilan[0].url, 'http://api.test/api/v1/auth/masuk');
    assert.deepEqual(server.panggilan[0].isi, {
      nomor_hp: '+6281200000001',
      kata_sandi: 'rahasia-panjang',
    });
    assert.equal(server.panggilan[0].opsi.credentials, 'omit');
  });

  it('balasan server lama (email tanpa nomor_hp) tidak diterima dan tidak disimpan', async () => {
    const lama = hasilMasuk('admin');
    lama.pengguna = { id: 'id-1', nama: 'Contoh', email: 'lama@contoh.test', peran: 'admin' };
    const server = buatServer({ 'POST /auth/masuk': () => balas(200, lama) });
    const { klien, penyimpanan } = buatKlien(server);
    const e = await galatDari(klien.masuk('+6281200000001', 'rahasia-panjang'));
    assert.equal(e.jenis, JenisGalat.SERVER);
    assert.equal(penyimpanan.getItem(KUNCI), null);
  });

  it('akun bukan admin ditolak, token tidak disimpan, dan dicabut di server', async () => {
    const server = buatServer({
      'POST /auth/masuk': () => balas(200, hasilMasuk('pengguna')),
      'POST /auth/keluar': () => balas(204),
    });
    const { klien, sesi, penyimpanan } = buatKlien(server);

    const e = await galatDari(klien.masuk('+6281200000002', 'sandi'));

    assert.equal(e.jenis, JenisGalat.BUKAN_ADMIN);
    assert.equal(penyimpanan.getItem(KUNCI), null);
    assert.equal(sesi.accessToken, null);
    assert.equal(sesi.pengguna, null);
    assert.deepEqual(server.ke('/auth/keluar')[0].isi, { refresh_token: 'refresh-1' });
  });

  it('bukan admin tetap ditolak walau pencabutan gagal karena jaringan', async () => {
    const server = buatServer({
      'POST /auth/masuk': () => balas(200, hasilMasuk('pengguna')),
      'POST /auth/keluar': () => {
        throw new TypeError('Failed to fetch');
      },
    });
    const { klien, penyimpanan } = buatKlien(server);
    const e = await galatDari(klien.masuk('+6281200000002', 'sandi'));
    assert.equal(e.jenis, JenisGalat.BUKAN_ADMIN);
    assert.equal(penyimpanan.getItem(KUNCI), null);
  });

  it('401 dari /auth/masuk berarti nomor HP atau kata sandi salah', async () => {
    const server = buatServer({
      'POST /auth/masuk': () =>
        balas(401, { kesalahan: { kode: 'TIDAK_TERAUTENTIKASI', pesan: 'Nomor HP atau kata sandi salah.' } }),
    });
    const { klien, penyimpanan } = buatKlien(server);
    const e = await galatDari(klien.masuk('+6281200000002', 'salah'));
    assert.equal(e.jenis, JenisGalat.KREDENSIAL);
    assert.equal(pesanGalat(e), 'Nomor HP atau kata sandi tidak cocok. Coba lagi.');
    assert.equal(penyimpanan.getItem(KUNCI), null);
  });

  it('429 membawa lama tunggu dari Retry-After', async () => {
    const server = buatServer({
      'POST /auth/masuk': () =>
        balas(429, { kesalahan: { kode: 'TERLALU_BANYAK_PERCOBAAN' } }, { 'Retry-After': '42' }),
    });
    const { klien } = buatKlien(server);
    const e = await galatDari(klien.masuk('+6281200000002', 'sandi'));
    assert.equal(e.jenis, JenisGalat.TERLALU_BANYAK);
    assert.equal(e.tungguDetik, 42);
    assert.match(pesanGalat(e), /42 detik/);
  });

  it('jaringan putus menjadi galat JARINGAN', async () => {
    const server = buatServer({
      'POST /auth/masuk': () => {
        throw new TypeError('Failed to fetch');
      },
    });
    const { klien } = buatKlien(server);
    const e = await galatDari(klien.masuk('+6281200000002', 'sandi'));
    assert.ok(e instanceof GalatApi);
    assert.equal(e.jenis, JenisGalat.JARINGAN);
  });

  it('server tidak menjawab dalam batas waktu menjadi galat JARINGAN', async () => {
    const fetch = (_url, opsi) =>
      new Promise((_, tolak) => opsi.signal.addEventListener('abort', () => tolak(new Error('abort'))));
    const klien = new KlienApi({
      sesi: new Sesi(new PenyimpananTiruan()),
      alamatDasar: '',
      fetch,
      batasWaktuMs: 10,
    });
    const e = await galatDari(klien.masuk('+6281200000002', 'sandi'));
    assert.equal(e.jenis, JenisGalat.JARINGAN);
  });

  it('balasan 200 dengan bentuk aneh tidak menyimpan apa pun', async () => {
    const server = buatServer({ 'POST /auth/masuk': () => balas(200, { pengguna: { peran: 'admin' } }) });
    const { klien, penyimpanan } = buatKlien(server);
    const e = await galatDari(klien.masuk('+6281200000002', 'sandi'));
    assert.equal(e.jenis, JenisGalat.SERVER);
    assert.equal(penyimpanan.getItem(KUNCI), null);
  });
});

describe('penyegaran token', () => {
  it('beberapa permintaan 401 bersamaan hanya memicu satu /auth/segarkan', async () => {
    let nomor = 1;
    const server = buatServer({
      'POST /auth/segarkan': async (p) => {
        assert.equal(p.isi.refresh_token, `refresh-${nomor}`);
        await new Promise((r) => setTimeout(r, 5));
        nomor += 1;
        return balas(200, hasilMasuk('admin', nomor));
      },
      'GET /admin/ringkasan': (p) =>
        p.header.Authorization === `Bearer access-${nomor}` && nomor > 1
          ? balas(200, { ok: true })
          : balas(401, { kesalahan: { kode: 'TIDAK_TERAUTENTIKASI' } }),
    });
    const { klien, sesi, penyimpanan } = buatKlien(server, { refreshAwal: 'refresh-1' });
    sesi.accessToken = 'access-lama';

    const hasil = await Promise.all([1, 2, 3].map(() => klien.minta('/admin/ringkasan')));

    assert.deepEqual(hasil, [{ ok: true }, { ok: true }, { ok: true }]);
    assert.equal(server.ke('/auth/segarkan').length, 1);
    // Rotation: token baru tersimpan, token lama tidak dikirim lagi.
    assert.equal(penyimpanan.getItem(KUNCI), 'refresh-2');
    assert.equal(sesi.accessToken, 'access-2');
  });

  it('penyegaran berikutnya memakai refresh token yang baru (tidak memakai ulang token lama)', async () => {
    const dikirim = [];
    let nomor = 1;
    const server = buatServer({
      'POST /auth/segarkan': (p) => {
        dikirim.push(p.isi.refresh_token);
        nomor += 1;
        return balas(200, hasilMasuk('admin', nomor));
      },
    });
    const { klien } = buatKlien(server, { refreshAwal: 'refresh-1' });
    await klien.segarkan();
    await klien.segarkan();
    assert.deepEqual(dikirim, ['refresh-1', 'refresh-2']);
  });

  it('halaman dimuat ulang: access token diminta lagi sebelum permintaan pertama', async () => {
    const server = buatServer({
      'POST /auth/segarkan': () => balas(200, hasilMasuk('admin', 2)),
      'GET /saya': (p) =>
        p.header.Authorization === 'Bearer access-2' ? balas(200, { peran: 'admin' }) : balas(401),
    });
    const { klien } = buatKlien(server, { refreshAwal: 'refresh-1' });
    assert.deepEqual(await klien.minta('/saya'), { peran: 'admin' });
    assert.deepEqual(
      server.panggilan.map((p) => p.jalur),
      ['/auth/segarkan', '/saya'],
    );
  });

  it('segarkan dibalas 401: sesi dihapus dan pemberitahuan dipanggil sekali', async () => {
    let berakhir = 0;
    const server = buatServer({
      'POST /auth/segarkan': () => balas(401, { kesalahan: { kode: 'TIDAK_TERAUTENTIKASI' } }),
      'GET /admin/ringkasan': () => balas(401),
    });
    const { klien, sesi, penyimpanan } = buatKlien(server, {
      refreshAwal: 'refresh-1',
      saatSesiBerakhir: () => (berakhir += 1),
    });
    sesi.accessToken = 'access-lama';

    const hasil = await Promise.allSettled([1, 2].map(() => klien.minta('/admin/ringkasan')));

    for (const h of hasil) assert.equal(h.reason.jenis, JenisGalat.SESI_BERAKHIR);
    assert.equal(server.ke('/auth/segarkan').length, 1);
    assert.equal(berakhir, 1);
    assert.equal(penyimpanan.getItem(KUNCI), null);
    assert.equal(sesi.accessToken, null);
  });

  it('jaringan putus saat menyegarkan: token tetap disimpan', async () => {
    const server = buatServer({
      'POST /auth/segarkan': () => {
        throw new TypeError('Failed to fetch');
      },
    });
    const { klien, penyimpanan } = buatKlien(server, { refreshAwal: 'refresh-1' });
    const e = await galatDari(klien.pulihkan());
    assert.equal(e.jenis, JenisGalat.JARINGAN);
    assert.equal(penyimpanan.getItem(KUNCI), 'refresh-1');
  });

  it('server bermasalah (500) saat menyegarkan: token tetap disimpan', async () => {
    const server = buatServer({ 'POST /auth/segarkan': () => balas(500) });
    const { klien, penyimpanan } = buatKlien(server, { refreshAwal: 'refresh-1' });
    const e = await galatDari(klien.segarkan());
    assert.equal(e.jenis, JenisGalat.SERVER);
    assert.equal(penyimpanan.getItem(KUNCI), 'refresh-1');
  });

  it('permintaan diulang paling banyak sekali', async () => {
    const server = buatServer({
      'POST /auth/segarkan': () => balas(200, hasilMasuk('admin', 2)),
      'GET /admin/ringkasan': () => balas(401),
    });
    const { klien, sesi } = buatKlien(server, { refreshAwal: 'refresh-1' });
    sesi.accessToken = 'access-lama';

    const e = await galatDari(klien.minta('/admin/ringkasan'));

    assert.equal(e.jenis, JenisGalat.SESI_BERAKHIR);
    assert.equal(server.ke('/admin/ringkasan').length, 2);
    assert.equal(server.ke('/auth/segarkan').length, 1);
  });

  it('peran berubah menjadi bukan admin saat menyegarkan: sesi diakhiri', async () => {
    const server = buatServer({
      'POST /auth/segarkan': () => balas(200, hasilMasuk('pengguna', 2)),
      'POST /auth/keluar': () => balas(204),
    });
    const { klien, penyimpanan } = buatKlien(server, { refreshAwal: 'refresh-1' });
    const e = await galatDari(klien.pulihkan());
    assert.equal(e.jenis, JenisGalat.BUKAN_ADMIN);
    assert.equal(penyimpanan.getItem(KUNCI), null);
    assert.deepEqual(server.ke('/auth/keluar')[0].isi, { refresh_token: 'refresh-2' });
  });

  it('pulihkan tanpa refresh token: belum ada sesi, tanpa permintaan', async () => {
    const server = buatServer({});
    const { klien } = buatKlien(server);
    assert.equal(await klien.pulihkan(), false);
    assert.equal(server.panggilan.length, 0);
  });

  it('403 dan 404 dipetakan ke jenisnya tanpa mengakhiri sesi', async () => {
    const server = buatServer({
      'GET /admin/a': () => balas(403),
      'GET /admin/b': () => balas(404),
    });
    const { klien, sesi, penyimpanan } = buatKlien(server, { refreshAwal: 'refresh-1' });
    sesi.accessToken = 'access-1';
    assert.equal((await galatDari(klien.minta('/admin/a'))).jenis, JenisGalat.DILARANG);
    assert.equal((await galatDari(klien.minta('/admin/b'))).jenis, JenisGalat.TIDAK_DITEMUKAN);
    assert.equal(penyimpanan.getItem(KUNCI), 'refresh-1');
  });
});

describe('keluar', () => {
  it('menghapus token lalu mencabut refresh token di server', async () => {
    const server = buatServer({ 'POST /auth/keluar': () => balas(204) });
    const { klien, sesi, penyimpanan } = buatKlien(server, { refreshAwal: 'refresh-1' });
    sesi.accessToken = 'access-1';

    await klien.keluar();

    assert.equal(penyimpanan.getItem(KUNCI), null);
    assert.equal(sesi.accessToken, null);
    assert.deepEqual(server.ke('/auth/keluar')[0].isi, { refresh_token: 'refresh-1' });
    // Keluar tanpa access token.
    assert.equal(server.ke('/auth/keluar')[0].header.Authorization, undefined);
  });

  it('jaringan putus tetap menghapus token di peramban', async () => {
    const server = buatServer({
      'POST /auth/keluar': () => {
        throw new TypeError('Failed to fetch');
      },
    });
    const { klien, penyimpanan } = buatKlien(server, { refreshAwal: 'refresh-1' });
    await klien.keluar();
    assert.equal(penyimpanan.getItem(KUNCI), null);
  });
});

describe('bacaRetryAfter', () => {
  for (const [nilai, mau] of [
    ['30', 30],
    [' 5 ', 5],
    ['0', 0],
    [null, null],
    ['', null],
    ['-1', null],
    ['1.5', null],
    ['Wed, 21 Oct 2026 07:28:00 GMT', null],
  ]) {
    it(`${JSON.stringify(nilai)} -> ${mau}`, () => assert.equal(bacaRetryAfter(nilai), mau));
  }
});

describe('pesanGalat', () => {
  it('setiap jenis punya kalimat bahasa Indonesia, tanpa pesan server', () => {
    for (const jenis of Object.values(JenisGalat)) {
      const teks = pesanGalat(new GalatApi(jenis));
      assert.equal(typeof teks, 'string');
      assert.ok(teks.length > 10, jenis);
    }
    assert.equal(pesanGalat(undefined), 'Terjadi kesalahan di server. Coba lagi nanti.');
  });
});
