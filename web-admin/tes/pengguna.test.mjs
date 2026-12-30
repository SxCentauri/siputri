// Tes halaman Pengguna: format, validasi id, halaman daftar, endpoint pengguna,
// penanganan galat, dan perilaku halaman Pengguna (DOM tiruan).

import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';

import { ambilDaftarPengguna, ambilRincianPengguna, ambilRiwayat, bacaPengguna } from '../js/admin.js';
import { JenisGalat, KlienApi } from '../js/api.js';
import {
  formatJam,
  formatSejak,
  formatWaktuWib,
  idSah,
  infoHalaman,
  kelompokkanPerHari,
  rentangRiwayatBawaan,
  tundaPanggil,
} from '../js/format.js';
import { ruteDariHash } from '../js/kerangka.js';
import { Sesi } from '../js/sesi.js';
import { pesanGalatData } from '../js/teks.js';
import { cariId, cariKelas, cariTag, pasangDomTiruan, semua, tunggu } from './dom-tiruan.mjs';

const ID_A = '0b5c2f9e-3d1a-4c6b-9e8f-1a2b3c4d5e6f';
const ID_B = '7f6e5d4c-3b2a-4190-8a7b-6c5d4e3f2a1b';

function barisPengguna(tambahan = {}) {
  return {
    id: ID_A,
    nama: 'Nama Asli Rahasia',
    nomor_hp: '+6281234567890',
    kode_responden: 'R-999',
    aktif: true,
    dibuat_pada: '2026-12-01T03:00:00Z',
    terakhir_sinkron: '2026-12-05T06:00:00Z',
    belum_sinkron: false,
    status_hari_ini: 'belum',
    hari_ini: { diminum: 0, dilewati: 0, belum: 1, terlewat: 0 },
    kepatuhan: { diminum: 25, dilewati: 1, belum: 1, terlewat: 3 },
    kepatuhan_persen: 86.2,
    sedang_haid: false,
    haid_hari_ke: null,
    ...tambahan,
  };
}

function halamanDaftar(data, tambahan = {}) {
  return { data, halaman: 1, per_halaman: 20, total: data.length, dari: null, sampai: null, ...tambahan };
}

/** Klien tiruan sederhana: mencatat jalur, menjawab lewat `jawab(jalur)`. */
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

/** KlienApi asli dengan fetch tiruan, untuk menguji status HTTP. */
function klienHttp(status, header = {}) {
  const penyimpanan = new Map();
  const sesi = new Sesi({
    getItem: (k) => penyimpanan.get(k) ?? null,
    setItem: (k, v) => penyimpanan.set(k, v),
    removeItem: (k) => penyimpanan.delete(k),
  });
  sesi.simpan({ accessToken: 'a', refreshToken: 'r', pengguna: { nomorHp: '+6281200000001', peran: 'admin' } });
  return new KlienApi({
    sesi,
    alamatDasar: 'http://server.tes',
    fetch: async () => {
      if (status === 'jaringan') throw new TypeError('Failed to fetch');
      return {
        status,
        headers: { get: (n) => header[n] ?? null },
        json: async () => ({ kesalahan: { kode: 'X', pesan: 'pesan server' } }),
      };
    },
  });
}

describe('format dan validasi', () => {
  it('idSah hanya menerima UUID', () => {
    assert.equal(idSah(ID_A), true);
    assert.equal(idSah(ID_A.toUpperCase()), true);
    for (const salah of ['', 'abc', `${ID_A}x`, `../${ID_A}`, '0b5c2f9e3d1a4c6b9e8f1a2b3c4d5e6f', null, 42, `${ID_A}/riwayat`]) {
      assert.equal(idSah(salah), false, String(salah));
    }
  });

  it('infoHalaman: halaman pertama, tengah, terakhir, dan di luar jangkauan', () => {
    assert.deepEqual(infoHalaman({ total: 45, halaman: 1, perHalaman: 20, jumlahData: 20 }), {
      jumlahHalaman: 3, awal: 1, akhir: 20, adaSebelum: false, adaSesudah: true, diLuarJangkauan: false,
    });
    const tengah = infoHalaman({ total: 45, halaman: 2, perHalaman: 20, jumlahData: 20 });
    assert.deepEqual([tengah.awal, tengah.akhir, tengah.adaSebelum, tengah.adaSesudah], [21, 40, true, true]);
    const akhir = infoHalaman({ total: 45, halaman: 3, perHalaman: 20, jumlahData: 5 });
    assert.deepEqual([akhir.awal, akhir.akhir, akhir.adaSesudah], [41, 45, false]);
    assert.equal(infoHalaman({ total: 45, halaman: 9, perHalaman: 20, jumlahData: 0 }).diLuarJangkauan, true);
    const kosong = infoHalaman({ total: 0, halaman: 1, perHalaman: 20, jumlahData: 0 });
    assert.deepEqual([kosong.jumlahHalaman, kosong.adaSesudah, kosong.diLuarJangkauan], [1, false, false]);
  });

  it('waktu sinkron ditulis dalam WIB dan selang waktunya', () => {
    assert.equal(formatWaktuWib('2026-12-05T06:00:00Z'), '5 Desember 2026 pukul 13.00 WIB');
    assert.equal(formatWaktuWib('2026-12-04T17:30:00Z'), '5 Desember 2026 pukul 00.30 WIB');
    assert.equal(formatWaktuWib('bukan waktu'), '–');
    const sekarang = new Date('2026-12-06T06:00:00Z');
    assert.equal(formatSejak('2026-12-06T05:59:40Z', sekarang), 'baru saja');
    assert.equal(formatSejak('2026-12-06T05:15:00Z', sekarang), '45 menit lalu');
    assert.equal(formatSejak('2026-12-06T01:00:00Z', sekarang), '5 jam lalu');
    assert.equal(formatSejak('2026-12-04T05:00:00Z', sekarang), '2 hari lalu');
  });

  it('jam dengan zona singkat', () => {
    assert.equal(formatJam('07:00', 'Asia/Jakarta'), '07:00 WIB');
    assert.equal(formatJam('19:30', 'Asia/Makassar'), '19:30 WITA');
    assert.equal(formatJam('06:00', 'Asia/Jayapura'), '06:00 WIT');
    assert.equal(formatJam('08:00', 'Europe/Amsterdam'), '08:00 Europe/Amsterdam');
  });

  it('riwayat dikelompokkan per hari, terbaru di atas, jam urut', () => {
    const hasil = kelompokkanPerHari([
      { tanggal: '2026-12-01', jam: '19:00', status: 'diminum' },
      { tanggal: '2026-12-03', jam: '07:00', status: 'terlewat' },
      { tanggal: '2026-12-01', jam: '07:00', status: 'dilewati' },
    ]);
    assert.deepEqual(hasil.map((h) => h.tanggal), ['2026-12-03', '2026-12-01']);
    assert.deepEqual(hasil[1].kejadian.map((k) => k.jam), ['07:00', '19:00']);
    assert.deepEqual(kelompokkanPerHari([]), []);
  });

  it('rentang riwayat bawaan 30 hari termasuk hari ini', () => {
    assert.deepEqual(rentangRiwayatBawaan('2026-12-06'), { dari: '2026-11-07', sampai: '2026-12-06' });
  });

  it('tundaPanggil hanya menjalankan panggilan terakhir setelah jeda', () => {
    const antrean = [];
    const waktu = {
      setTimeout: (f, ms) => antrean.push({ f, ms, batal: false }) - 1,
      clearTimeout: (n) => {
        if (n !== null && antrean[n]) antrean[n].batal = true;
      },
    };
    const dipanggil = [];
    const f = tundaPanggil((x) => dipanggil.push(x), 400, waktu);
    f('a');
    f('ab');
    f('abc');
    for (const t of antrean) if (!t.batal) t.f();
    assert.deepEqual(dipanggil, ['abc']);
    assert.equal(antrean[0].ms, 400);
  });

  it('rute hash: daftar, rincian, dan id yang di-encode', () => {
    assert.deepEqual(
      [ruteDariHash('#pengguna').tab.id, ruteDariHash('#pengguna').idPengguna],
      ['pengguna', null],
    );
    assert.equal(ruteDariHash(`#pengguna/${ID_A}`).idPengguna, ID_A);
    assert.equal(ruteDariHash('#pengguna/%3Cscript%3E').idPengguna, '<script>');
    assert.equal(ruteDariHash('#pengguna/%E0%A4%A').idPengguna, '%E0%A4%A');
    assert.equal(ruteDariHash(`#ringkasan/${ID_A}`).idPengguna, null);
  });
});

describe('endpoint pengguna', () => {
  it('daftar: cari dipangkas, halaman dan per_halaman dikirim, cari kosong tidak dikirim', async () => {
    const klien = klienTiruan(() => halamanDaftar([barisPengguna()]));
    await ambilDaftarPengguna(klien, { cari: '  uji@  ', halaman: 2 });
    await ambilDaftarPengguna(klien, { cari: '   ', halaman: 1 });
    assert.deepEqual(klien.jalur, [
      '/admin/pengguna?halaman=2&per_halaman=20&cari=uji%40',
      '/admin/pengguna?halaman=1&per_halaman=20',
    ]);
  });

  it('nama asli dan kode responden tidak disimpan', async () => {
    const klien = klienTiruan(() => halamanDaftar([barisPengguna()]));
    const hasil = await ambilDaftarPengguna(klien, {});
    const p = hasil.pengguna[0];
    assert.equal(p.nomorTersamar, '+62 812 **** 7890');
    // Nomor lengkap tidak disimpan sama sekali.
    assert.doesNotMatch(JSON.stringify(hasil), /81234567890|3456/);
    assert.equal('nama' in p, false);
    assert.equal('kode_responden' in p, false);
    assert.doesNotMatch(JSON.stringify(hasil), /Nama Asli Rahasia|R-999/);
  });

  it('baris berbentuk salah membuat seluruh balasan dianggap galat server', async () => {
    for (const salah of [
      { id: 'bukan-uuid' },
      { status_hari_ini: 'hilang' },
      { belum_sinkron: 'ya' },
      { kepatuhan_persen: '86' },
      { hari_ini: null },
      { nomor_hp: 5 },
      { nomor_hp: undefined },
      { sedang_haid: 'ya' },
      { sedang_haid: undefined },
      { sedang_haid: true, haid_hari_ke: null },
      { sedang_haid: true, haid_hari_ke: 0 },
      { sedang_haid: false, haid_hari_ke: 3 },
    ]) {
      assert.equal(bacaPengguna(barisPengguna(salah)), null, JSON.stringify(salah));
      const klien = klienTiruan(() => halamanDaftar([barisPengguna(salah)]));
      await assert.rejects(ambilDaftarPengguna(klien, {}), { jenis: JenisGalat.SERVER });
    }
    const klien = klienTiruan(() => ({ data: 'x', total: 1, halaman: 1, per_halaman: 20 }));
    await assert.rejects(ambilDaftarPengguna(klien, {}), { jenis: JenisGalat.SERVER });
  });

  it('rincian: id tidak sah tidak pernah dikirim ke server', async () => {
    const klien = klienTiruan(() => ({}));
    for (const salah of ['abc', `../admin/ringkasan`, `${ID_A}?x=1`]) {
      await assert.rejects(ambilRincianPengguna(klien, salah), { jenis: JenisGalat.TIDAK_DITEMUKAN });
      await assert.rejects(ambilRiwayat(klien, salah, { dari: '2026-12-01', sampai: '2026-12-02' }), {
        jenis: JenisGalat.TIDAK_DITEMUKAN,
      });
    }
    assert.deepEqual(klien.jalur, []);
  });

  it('rincian dan riwayat memakai jalur dan rentang yang benar', async () => {
    const klien = klienTiruan((j) =>
      j.includes('/riwayat')
        ? {
            pengguna_id: ID_A, dari: '2026-11-07', sampai: '2026-12-06',
            kejadian: [{ tanggal: '2026-12-01', jam: '07:00', zona_waktu: 'Asia/Jakarta', jadwal_id: ID_B, status: 'diminum' }],
            log_minum: [], jumlah: { diminum: 1, dilewati: 0, belum: 0, terlewat: 0 }, kepatuhan_persen: 100,
          }
        : {
            pengguna: barisPengguna(),
            jadwal: [{ id: ID_B, jam: '07:00', zona_waktu: 'Asia/Jakarta', hari_minggu: 1, tanggal_mulai: '2026-12-01', tanggal_selesai: null, dihapus_pada: null, dibuat_pada: 'x', diperbarui_pada: 'x' }],
            periode_haid: [{ mulai: '2026-11-01', selesai: '2026-11-05', lama_hari: 5 }],
          },
    );
    const rincian = await ambilRincianPengguna(klien, ID_A);
    const riwayat = await ambilRiwayat(klien, ID_A, { dari: '2026-11-07', sampai: '2026-12-06' });
    assert.deepEqual(klien.jalur, [`/admin/pengguna/${ID_A}`, `/admin/pengguna/${ID_A}/riwayat?dari=2026-11-07&sampai=2026-12-06`]);
    assert.equal(rincian.jadwal[0].zona, 'Asia/Jakarta');
    assert.equal(rincian.jadwal[0].hariMinggu, 1);
    assert.deepEqual(rincian.periodeHaid, [{ mulai: '2026-11-01', selesai: '2026-11-05', lamaHari: 5 }]);
    assert.equal(riwayat.persen, 100);
    assert.equal(riwayat.kejadian[0].status, 'diminum');
  });

  it('riwayat dengan status tidak dikenal dianggap galat server', async () => {
    const klien = klienTiruan(() => ({
      kejadian: [{ tanggal: '2026-12-01', jam: '07:00', zona_waktu: 'Asia/Jakarta', status: 'aneh' }],
      jumlah: { diminum: 0, dilewati: 0, belum: 0, terlewat: 0 }, kepatuhan_persen: null,
    }));
    await assert.rejects(ambilRiwayat(klien, ID_A, { dari: '2026-12-01', sampai: '2026-12-01' }), { jenis: JenisGalat.SERVER });
  });

  const kasus = [
    [400, JenisGalat.VALIDASI, /Tanggal yang dipilih/],
    [403, JenisGalat.DILARANG, /tidak punya akses/],
    [404, JenisGalat.TIDAK_DITEMUKAN, /Pengguna tidak ditemukan/],
    [429, JenisGalat.TERLALU_BANYAK, /15 detik/],
    [500, JenisGalat.SERVER, /kesalahan di server/],
    ['jaringan', JenisGalat.JARINGAN, /Tidak dapat terhubung/],
  ];
  for (const [status, jenis, pola] of kasus) {
    it(`galat ${status} pada rincian menjadi ${jenis}`, async () => {
      const klien = klienHttp(status, status === 429 ? { 'Retry-After': '15' } : {});
      const galat = await ambilRincianPengguna(klien, ID_A).catch((g) => g);
      assert.equal(galat.jenis, jenis);
      assert.match(pesanGalatData(galat), pola);
      assert.doesNotMatch(pesanGalatData(galat), /pesan server/);
    });
  }
});

describe('halaman Pengguna (DOM tiruan)', () => {
  let lepas;
  let buatHalamanPengguna;
  let buatDaftarPengguna;
  before(async () => {
    lepas = pasangDomTiruan();
    ({ buatHalamanPengguna } = await import('../js/halaman-pengguna.js'));
    ({ buatDaftarPengguna } = await import('../js/halaman-daftar-pengguna.js'));
  });
  after(() => lepas());

  /** Pengatur waktu tiruan: jeda dijalankan saat jalankan() dipanggil. */
  function waktuTiruan() {
    const antrean = new Map();
    let n = 0;
    return {
      setTimeout: (f) => (antrean.set(++n, f), n),
      clearTimeout: (k) => antrean.delete(k),
      jalankan() {
        const semuaF = [...antrean.values()];
        antrean.clear();
        for (const f of semuaF) f();
      },
    };
  }

  it('menampilkan nomor tersamar, status berikon, kepatuhan, dan tanda belum sinkron; tanpa nama', async () => {
    const klien = klienTiruan(() =>
      halamanDaftar([
        barisPengguna(),
        barisPengguna({ id: ID_B, nomor_hp: null, belum_sinkron: true, terakhir_sinkron: null, status_hari_ini: null, aktif: false }),
      ]),
    );
    const halaman = buatHalamanPengguna({ klien, ingatan: {} });
    await tunggu();
    const teks = halaman.textContent;
    assert.match(teks, /\+62 812 \*\*\*\* 7890/);
    assert.doesNotMatch(teks, /81234567890/);
    assert.match(teks, /Tanpa nomor HP \(akun lama\)/);
    assert.doesNotMatch(teks, /email/i);
    assert.equal(cariKelas(halaman, 'tanda-haid').length, 0, 'tidak sedang haid: tanpa lencana');
    assert.match(teks, /Belum pernah mengirim data/);
    assert.match(teks, /Tidak ada jadwal hari ini/);
    assert.match(teks, /86,2%/);
    assert.match(teks, /Nonaktif/);
    assert.doesNotMatch(teks, /Nama Asli Rahasia|R-999/);
    // Status selalu dengan ikon dan tulisan.
    const pil = cariKelas(halaman, 'pil-status')[0];
    assert.equal(cariTag(pil, 'svg').length, 1);
    assert.equal(pil.textContent, 'Belum');
    // Tanda belum sinkron punya ikon.
    assert.equal(cariTag(cariKelas(halaman, 'tanda-sinkron')[0], 'svg').length, 1);
    // Kartu menautkan ke rincian.
    assert.equal(cariKelas(halaman, 'kartu-pengguna')[0].getAttribute('href'), `#pengguna/${ID_A}`);
  });

  it('pencarian ditunda dan balasan lama diabaikan', async () => {
    const tertunda = new Map();
    const klien = klienTiruan((j) => {
      if (!j.includes('cari=')) return halamanDaftar([barisPengguna()]);
      return new Promise((r) => tertunda.set(new URLSearchParams(j.split('?')[1]).get('cari'), r));
    });
    const waktu = waktuTiruan();
    const halaman = buatDaftarPengguna({ klien, ingatan: {}, waktu });
    await tunggu();
    const cari = cariId(halaman, 'cari-pengguna');

    cari.value = 'a';
    cari.picu('input');
    cari.value = 'ab';
    cari.picu('input');
    assert.equal(klien.jalur.length, 1, 'belum dikirim selama masih mengetik');
    waktu.jalankan();
    assert.equal(klien.jalur.length, 2);
    assert.match(klien.jalur[1], /cari=ab&|cari=ab$/);

    cari.value = 'abc';
    cari.picu('input');
    waktu.jalankan();
    // Balasan "abc" datang dulu, lalu balasan "ab" yang lama.
    tertunda.get('abc')(halamanDaftar([barisPengguna({ nomor_hp: '+6285700001111' })]));
    await tunggu();
    tertunda.get('ab')(halamanDaftar([barisPengguna({ nomor_hp: '+6285700002222' })]));
    await tunggu();
    assert.match(halaman.textContent, /\*\*\*\* 1111/);
    assert.doesNotMatch(halaman.textContent, /\*\*\*\* 2222/);
  });

  it('halaman berikutnya dan sebelumnya; pencarian kembali ke halaman 1', async () => {
    const klien = klienTiruan((j) => {
      const h = Number(new URLSearchParams(j.split('?')[1]).get('halaman'));
      const data = Array.from({ length: h < 3 ? 20 : 5 }, () => barisPengguna());
      return halamanDaftar(data, { halaman: h, total: 45 });
    });
    const ingatan = {};
    const waktu = waktuTiruan();
    const halaman = buatDaftarPengguna({ klien, ingatan, waktu });
    await tunggu();
    assert.match(halaman.textContent, /Menampilkan 1–20 dari 45 pengguna/);
    assert.match(halaman.textContent, /Halaman 1 dari 3/);
    const tombol = () => cariTag(cariKelas(halaman, 'navigasi-halaman')[0], 'button');
    assert.equal(tombol()[0].disabled, true, 'Sebelumnya mati di halaman 1');

    tombol()[1].click();
    await tunggu();
    assert.match(klien.jalur.at(-1), /halaman=2/);
    assert.match(halaman.textContent, /Menampilkan 21–40 dari 45/);
    assert.equal(ingatan.daftarPengguna.halaman, 2, 'halaman diingat saat kembali dari rincian');

    const cari = cariId(halaman, 'cari-pengguna');
    cari.value = 'x';
    cari.picu('input');
    waktu.jalankan();
    await tunggu();
    assert.match(klien.jalur.at(-1), /halaman=1/);
  });

  it('daftar kosong dan pencarian tanpa hasil', async () => {
    const kosong = buatDaftarPengguna({ klien: klienTiruan(() => halamanDaftar([])), ingatan: {} });
    await tunggu();
    assert.match(kosong.textContent, /Belum ada pengguna yang mendaftar/);
    const cari = buatDaftarPengguna({
      klien: klienTiruan(() => halamanDaftar([])),
      ingatan: { daftarPengguna: { cari: 'zzz', halaman: 1 } },
    });
    await tunggu();
    assert.match(cari.textContent, /Tidak ada pengguna yang cocok/);
  });

  it('galat daftar menampilkan pesan dan Coba lagi yang memuat ulang', async () => {
    let gagal = true;
    const klien = klienTiruan(() => {
      if (gagal) throw Object.assign(new Error('x'), { jenis: JenisGalat.JARINGAN });
      return halamanDaftar([barisPengguna()]);
    });
    const halaman = buatDaftarPengguna({ klien, ingatan: {} });
    await tunggu();
    assert.match(halaman.textContent, /Tidak dapat terhubung/);
    gagal = false;
    cariTag(cariKelas(halaman, 'kotak-galat')[0], 'button')[0].click();
    await tunggu();
    assert.match(halaman.textContent, /\+62 812 \*\*\*\* 7890/);
  });

  it('rincian dengan id tidak sah: pesan jelas tanpa permintaan', async () => {
    const klien = klienTiruan(() => ({}));
    const halaman = buatHalamanPengguna({ klien, idPengguna: '<img src=x onerror=alert(1)>' });
    await tunggu();
    assert.equal(klien.jalur.length, 0);
    assert.match(halaman.textContent, /Alamat pengguna ini tidak dikenal/);
    assert.equal(cariKelas(halaman, 'tautan-kembali')[0].getAttribute('href'), '#pengguna');
    // Teks berbahaya tidak pernah menjadi elemen.
    assert.equal(semua(halaman, (e) => e.tagName === 'IMG').length, 0);
  });

  it('rincian tidak ditemukan: satu pesan galat dan riwayat tidak diminta', async () => {
    const klien = klienTiruan(() => {
      throw Object.assign(new Error('x'), { jenis: JenisGalat.TIDAK_DITEMUKAN });
    });
    const halaman = buatHalamanPengguna({ klien, idPengguna: ID_A });
    await tunggu();
    assert.equal(cariKelas(halaman, 'kotak-galat').length, 1);
    assert.match(halaman.textContent, /Pengguna tidak ditemukan/);
    assert.equal(klien.jalur.length, 1);
  });

  it('rincian lengkap: jadwal, pengiriman data, dan riwayat per hari', async () => {
    const klien = klienTiruan((j) =>
      j.includes('/riwayat')
        ? {
            kejadian: [
              { tanggal: '2026-12-04', jam: '07:00', zona_waktu: 'Asia/Jakarta', status: 'terlewat', jenis: 'harian' },
              { tanggal: '2026-12-05', jam: '07:00', zona_waktu: 'Asia/Jakarta', status: 'diminum', jenis: 'mingguan' },
            ],
            jumlah: { diminum: 1, dilewati: 0, belum: 0, terlewat: 1 }, kepatuhan_persen: 50,
          }
        : {
            pengguna: barisPengguna({ belum_sinkron: true, terakhir_sinkron: '2026-12-03T06:00:00Z', sedang_haid: true, haid_hari_ke: 4 }),
            periode_haid: [
              { mulai: '2026-12-03', selesai: null, lama_hari: null },
              { mulai: '2026-11-01', selesai: '2026-11-05', lama_hari: 5 },
            ],
            jadwal: [
              { id: ID_B, jam: '07:00', zona_waktu: 'Asia/Jakarta', hari_minggu: 6, tanggal_mulai: '2026-12-01', tanggal_selesai: null, dihapus_pada: null },
              { id: ID_A, jam: '19:00', zona_waktu: 'Asia/Makassar', tanggal_mulai: '2026-11-01', tanggal_selesai: '2026-11-30', dihapus_pada: null },
              { id: ID_A, jam: '12:00', zona_waktu: 'Asia/Jakarta', tanggal_mulai: '2026-11-01', tanggal_selesai: null, dihapus_pada: '2026-11-02T00:00:00Z' },
            ],
          },
    );
    const halaman = buatHalamanPengguna({ klien, idPengguna: ID_A });
    await tunggu();
    await tunggu();
    const teks = halaman.textContent;
    assert.match(teks, /\+62 812 \*\*\*\* 7890/);
    assert.doesNotMatch(teks, /Nama Asli Rahasia|R-999/);
    assert.match(teks, /Belum mengirim data lebih dari 24 jam/);
    // Satu pengguna: "Statusnya", bukan "Status mereka" seperti di Ringkasan.
    assert.match(teks, /Statusnya mungkin belum terbaru\./);
    assert.doesNotMatch(teks, /Status mereka/);
    assert.match(teks, /3 Desember 2026 pukul 13\.00 WIB/);
    assert.match(teks, /07:00 WIB/);
    assert.match(teks, /19:00 WITA/);
    assert.match(teks, /Selesai 30 November 2026/);
    assert.match(teks, /Dihapus \(tidak dihitung\)/);
    assert.match(teks, /50,0%/);
    // Hari minum TTD: hari, jam, zona; jadwal lama tanpa hari.
    const barisJadwal = cariKelas(halaman, 'daftar-jadwal')[0].children.map((b) => b.textContent);
    assert.match(barisJadwal[0], /Setiap Sabtu07:00 WIBZona waktu WIB \(Asia\/Jakarta\)/);
    assert.match(barisJadwal[1], /Hari belum dipilih19:00 WITA/);
    // Lencana haid di judul rincian.
    assert.equal(cariKelas(halaman, 'tanda-haid')[0].textContent, 'Sedang haid · hari ke-4');
    // Riwayat haid: berlangsung memakai hari ke dari server, selesai memakai lama hari.
    const haid = cariKelas(halaman, 'daftar-haid')[0].children.map((b) => b.textContent);
    assert.deepEqual(haid, [
      'Mulai 3 Desember 2026Masih berlangsungHari ke-4 hari ini',
      'Mulai 1 November 2026Selesai 5 November 2026' + '5 hari',
    ]);
    // Data haid hanya dilihat: tombol hanya lipatan jadwal dihapus dan Tampilkan riwayat.
    const tombol = cariTag(halaman, 'button').map((b) => b.textContent);
    assert.deepEqual(tombol, ['Tampilkan jadwal yang dihapus (1)', 'Tampilkan']);
    // Label jenis kejadian dengan tulisan.
    const jenis = cariKelas(halaman, 'pil-jenis').map((j) => j.textContent);
    assert.deepEqual(jenis, ['Mingguan', 'Saat haid']);
    const hari = cariKelas(halaman, 'judul-hari').map((h) => h.textContent);
    assert.deepEqual(hari, ['Sabtu, 5 Desember 2026', 'Jumat, 4 Desember 2026']);
    assert.equal(klien.jalur.length, 2);
    assert.match(klien.jalur[1], /\/riwayat\?dari=\d{4}-\d{2}-\d{2}&sampai=\d{4}-\d{2}-\d{2}$/);
  });

  it('riwayat: rentang lebih dari 366 hari ditolak tanpa permintaan dan hasil lama hilang', async () => {
    const klien = klienTiruan((j) =>
      j.includes('/riwayat')
        ? { kejadian: [], jumlah: { diminum: 0, dilewati: 0, belum: 0, terlewat: 0 }, kepatuhan_persen: null }
        : { pengguna: barisPengguna(), jadwal: [], periode_haid: [] },
    );
    const halaman = buatHalamanPengguna({ klien, idPengguna: ID_A });
    await tunggu();
    await tunggu();
    // Data kosong: pesan jelas, tanpa galat.
    assert.match(halaman.textContent, /Pengguna ini belum punya jadwal\./);
    assert.match(halaman.textContent, /Belum ada catatan haid\./);
    assert.equal(cariKelas(halaman, 'tanda-haid').length, 0);
    const bagian = cariKelas(halaman, 'bagian-riwayat')[0];
    assert.match(bagian.textContent, /Tidak ada jadwal minum pada rentang ini/);
    cariId(halaman, 'riwayat-dari').value = '2020-01-01';
    cariTag(bagian, 'form')[0].picu('submit');
    assert.match(bagian.textContent, /Rentang paling panjang 366 hari/);
    assert.equal(cariKelas(bagian, 'hasil')[0].textContent, '');
    assert.equal(klien.jalur.length, 2);
  });
});

describe('daftar pengguna: haid', () => {
  let lepas;
  let buatDaftarPengguna;
  before(async () => {
    lepas = pasangDomTiruan();
    ({ buatDaftarPengguna } = await import('../js/halaman-daftar-pengguna.js'));
  });
  after(() => lepas());

  it('bacaPengguna membawa sedang haid dan hari ke', () => {
    const p = bacaPengguna(barisPengguna({ sedang_haid: true, haid_hari_ke: 3 }));
    assert.equal(p.sedangHaid, true);
    assert.equal(p.haidHariKe, 3);
    const q = bacaPengguna(barisPengguna());
    assert.equal(q.sedangHaid, false);
    assert.equal(q.haidHariKe, null);
  });

  it('lencana "Sedang haid · hari ke-N" dengan ikon dan tulisan', async () => {
    const { kartuPengguna } = await import('../js/halaman-daftar-pengguna.js');
    const kartu = kartuPengguna(bacaPengguna(barisPengguna({ sedang_haid: true, haid_hari_ke: 3 })));
    const lencana = cariKelas(kartu, 'tanda-haid');
    assert.equal(lencana.length, 1);
    assert.equal(lencana[0].textContent, 'Sedang haid · hari ke-3');
    assert.equal(cariTag(lencana[0], 'svg').length, 1, 'ada ikon, bukan warna saja');
    assert.equal(lencana[0].className.includes('perlu-perhatian'), false);
  });

  it('lebih dari 31 hari diberi kalimat tambahan', async () => {
    const { kartuPengguna } = await import('../js/halaman-daftar-pengguna.js');
    const kartu = kartuPengguna(bacaPengguna(barisPengguna({ sedang_haid: true, haid_hari_ke: 40 })));
    const lencana = cariKelas(kartu, 'tanda-haid')[0];
    assert.match(lencana.textContent, /hari ke-40/);
    assert.match(lencana.textContent, /mungkin lupa ditandai selesai/);
    assert.ok(lencana.className.includes('perlu-perhatian'));
    // Tepat 31 hari belum diberi tanda tambahan.
    const batas = kartuPengguna(bacaPengguna(barisPengguna({ sedang_haid: true, haid_hari_ke: 31 })));
    assert.doesNotMatch(batas.textContent, /mungkin lupa/);
  });

  it('saringan "sedang haid" dikirim ke server, mulai dari halaman 1, dan hanya di memori', async () => {
    const klien = klienTiruan((j) =>
      j.includes('sedang_haid=true')
        ? halamanDaftar([barisPengguna({ sedang_haid: true, haid_hari_ke: 2 })])
        : halamanDaftar([barisPengguna()], { total: 45 }),
    );
    const ingatan = {};
    const halaman = buatDaftarPengguna({ klien, ingatan, waktu: waktuTiruanSederhana() });
    await tunggu();
    ingatan.daftarPengguna.halaman = 3;
    const centang = cariId(halaman, 'saring-haid');
    assert.equal(centang.getAttribute('type'), 'checkbox');
    centang.checked = true;
    centang.picu('change');
    await tunggu();
    assert.equal(klien.jalur.at(-1), '/admin/pengguna?halaman=1&per_halaman=20&sedang_haid=true');
    assert.match(halaman.textContent, /Sedang haid · hari ke-2/);
    assert.deepEqual(ingatan.daftarPengguna, { cari: '', halaman: 1, sedangHaid: true });

    centang.checked = false;
    centang.picu('change');
    await tunggu();
    assert.equal(klien.jalur.at(-1), '/admin/pengguna?halaman=1&per_halaman=20');
  });

  it('saringan tanpa hasil memakai kalimat khusus', async () => {
    const klien = klienTiruan(() => halamanDaftar([]));
    const halaman = buatDaftarPengguna({
      klien,
      ingatan: { daftarPengguna: { cari: '', halaman: 1, sedangHaid: true } },
      waktu: waktuTiruanSederhana(),
    });
    await tunggu();
    assert.match(halaman.textContent, /Tidak ada pengguna yang sedang haid hari ini\./);
  });
});

function waktuTiruanSederhana() {
  return { setTimeout: () => 0, clearTimeout: () => {} };
}

describe('rincian: hari minum, jenis kejadian, dan haid', () => {
  before(() => {
    lepasDom = pasangDomTiruan();
  });
  after(() => lepasDom());
  let lepasDom;

  const rincianDasar = (tambahan = {}) => ({ pengguna: barisPengguna(), jadwal: [], periode_haid: [], ...tambahan });

  it('hari_minggu di luar 1-7 dan periode haid berbentuk salah dianggap galat server', async () => {
    const jadwal = { id: ID_B, jam: '07:00', zona_waktu: 'Asia/Jakarta', tanggal_mulai: '2026-12-01', tanggal_selesai: null, dihapus_pada: null };
    for (const salah of [
      { jadwal: [{ ...jadwal, hari_minggu: 0 }] },
      { jadwal: [{ ...jadwal, hari_minggu: 8 }] },
      { jadwal: [{ ...jadwal, hari_minggu: '1' }] },
      { periode_haid: null },
      { periode_haid: undefined },
      { periode_haid: [{ mulai: '2026-13-01', selesai: null, lama_hari: null }] },
      { periode_haid: [{ mulai: '2026-12-01', selesai: null, lama_hari: 0 }] },
    ]) {
      const klien = klienTiruan(() => rincianDasar(salah));
      await assert.rejects(ambilRincianPengguna(klien, ID_A), { jenis: JenisGalat.SERVER }, JSON.stringify(salah));
    }
  });

  it('jadwal tanpa hari_minggu (lama) dibaca sebagai hari belum dipilih', async () => {
    const klien = klienTiruan(() =>
      rincianDasar({ jadwal: [{ id: ID_B, jam: '07:00', zona_waktu: 'Asia/Jakarta', tanggal_mulai: '2026-12-01', tanggal_selesai: null, dihapus_pada: null }] }),
    );
    const r = await ambilRincianPengguna(klien, ID_A);
    assert.equal(r.jadwal[0].hariMinggu, null);
  });

  it('jenis kejadian: mingguan, harian, kosong, atau tidak dikenal', async () => {
    const kejadian = (jenis) => ({ tanggal: '2026-12-01', jam: '07:00', zona_waktu: 'Asia/Jakarta', status: 'diminum', jenis });
    const balasan = (k) => ({ kejadian: [k], jumlah: { diminum: 1, dilewati: 0, belum: 0, terlewat: 0 }, kepatuhan_persen: 100 });
    const rentang = { dari: '2026-12-01', sampai: '2026-12-01' };
    assert.equal((await ambilRiwayat(klienTiruan(() => balasan(kejadian('mingguan'))), ID_A, rentang)).kejadian[0].jenis, 'mingguan');
    assert.equal((await ambilRiwayat(klienTiruan(() => balasan(kejadian('harian'))), ID_A, rentang)).kejadian[0].jenis, 'harian');
    assert.equal((await ambilRiwayat(klienTiruan(() => balasan(kejadian(undefined))), ID_A, rentang)).kejadian[0].jenis, null);
    await assert.rejects(ambilRiwayat(klienTiruan(() => balasan(kejadian('bulanan'))), ID_A, rentang), { jenis: JenisGalat.SERVER });

    const { labelJenis } = await import('../js/halaman-rincian-pengguna.js');
    assert.equal(labelJenis('mingguan').textContent, 'Mingguan');
    assert.equal(labelJenis('harian').textContent, 'Saat haid');
    assert.equal(labelJenis(null), null);
  });

  it('nama hari dan zona waktu', async () => {
    const { namaHariMinggu, formatZona } = await import('../js/format.js');
    assert.deepEqual([1, 2, 3, 4, 5, 6, 7].map(namaHariMinggu), ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu']);
    for (const salah of [0, 8, null, undefined, '1', 1.5]) assert.equal(namaHariMinggu(salah), null);
    assert.equal(formatZona('Asia/Jayapura'), 'WIT (Asia/Jayapura)');
    assert.equal(formatZona('Europe/London'), 'Europe/London');
  });

  it('periode berlangsung tanpa hari ke dari server tidak menebak jumlah hari', async () => {
    const { daftarHaid } = await import('../js/halaman-rincian-pengguna.js');
    const daftar = daftarHaid([{ mulai: '2026-12-03', selesai: null, lamaHari: null }], { sedangHaid: false, haidHariKe: null });
    assert.equal(daftar.textContent, 'Mulai 3 Desember 2026Masih berlangsung');
  });
});

describe('riwayat: persen dari server', () => {
  const rentang = { dari: '2026-12-01', sampai: '2026-12-01' };
  const isi = { kejadian: [], jumlah: { diminum: 3, dilewati: 0, belum: 0, terlewat: 1 } };

  it('persen server dipakai apa adanya', async () => {
    const r = await ambilRiwayat(klienTiruan(() => ({ ...isi, kepatuhan_persen: 70 })), ID_A, rentang);
    assert.equal(r.persen, 70);
  });

  it('tanpa kepatuhan_persen dianggap galat server', async () => {
    await assert.rejects(ambilRiwayat(klienTiruan(() => isi), ID_A, rentang), { jenis: JenisGalat.SERVER });
  });
});

describe('rincian: jadwal yang dihapus dilipat', () => {
  let lepasDom;
  before(() => {
    lepasDom = pasangDomTiruan();
  });
  after(() => lepasDom());

  const jadwal = (tambahan) => ({ hariMinggu: 1, jam: '07:00', zona: 'Asia/Jakarta', mulai: '2026-12-01', selesai: null, dihapusPada: null, ...tambahan });

  it('jadwal berjalan di atas, yang dihapus tertutup di bawah tombol berjumlah', async () => {
    const { daftarJadwal } = await import('../js/halaman-rincian-pengguna.js');
    const bagian = daftarJadwal([
      jadwal({ jam: '12:00', dihapusPada: '2026-12-02T00:00:00Z' }),
      jadwal({}),
      jadwal({ jam: '19:00', dihapusPada: '2026-12-03T00:00:00Z' }),
      jadwal({ jam: '06:00', selesai: '2026-11-30' }),
    ]);
    const [atas, tombol, lipatan] = bagian.children;
    assert.equal(atas.tagName, 'UL');
    assert.equal(atas.children.length, 2, 'berjalan dan selesai tetap terlihat');
    assert.doesNotMatch(atas.textContent, /Dihapus/);
    assert.equal(tombol.tagName, 'BUTTON');
    assert.equal(tombol.textContent, 'Tampilkan jadwal yang dihapus (2)');
    assert.equal(tombol.getAttribute('aria-expanded'), 'false');
    assert.equal(tombol.getAttribute('aria-controls'), 'jadwal-dihapus');
    assert.match(tombol.className, /tombol-kedua/);
    assert.equal(lipatan.getAttribute('id'), 'jadwal-dihapus');
    assert.equal(lipatan.hasAttribute('hidden'), true, 'bawaan tertutup');
    assert.equal(lipatan.children.length, 2);
    assert.match(lipatan.textContent, /Dihapus \(tidak dihitung\)/);

    tombol.click();
    assert.equal(lipatan.hasAttribute('hidden'), false);
    assert.equal(tombol.getAttribute('aria-expanded'), 'true');
    assert.equal(tombol.textContent, 'Sembunyikan jadwal yang dihapus (2)');

    tombol.click();
    assert.equal(lipatan.hasAttribute('hidden'), true);
    assert.equal(tombol.textContent, 'Tampilkan jadwal yang dihapus (2)');
  });

  it('tanpa jadwal dihapus: tanpa tombol lipatan', async () => {
    const { daftarJadwal } = await import('../js/halaman-rincian-pengguna.js');
    const bagian = daftarJadwal([jadwal({})]);
    assert.equal(cariTag(bagian, 'button').length, 0);
  });

  it('semua jadwal dihapus: kalimat jelas di atas, daftar tetap terlipat', async () => {
    const { daftarJadwal } = await import('../js/halaman-rincian-pengguna.js');
    const bagian = daftarJadwal([jadwal({ dihapusPada: '2026-12-02T00:00:00Z' })]);
    assert.equal(bagian.children[0].textContent, 'Semua jadwal pengguna ini sudah dihapus.');
    assert.equal(bagian.children[1].textContent, 'Tampilkan jadwal yang dihapus (1)');
    assert.equal(bagian.children[2].hasAttribute('hidden'), true);
  });
});
