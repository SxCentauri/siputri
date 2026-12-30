// Tes penyegaran otomatis: pewaktu 30 detik hanya saat tab
// terlihat, lanjut saat terlihat lagi dan saat koneksi pulih, jeda
// bertambah saat gagal, berhenti saat Keluar, dan keadaan tampilan
// (pencarian, saringan, halaman, rentang, lipatan, fokus) tidak berubah.

import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';

import { GalatApi, JenisGalat } from '../js/api.js';
import { formatJamDetikWib } from '../js/format.js';
import { INTERVAL_SEGAR_MS, JEDA_GAGAL_MS, buatPenyegar, jedaSesudahGagal } from '../js/penyegar.js';
import { ElemenTiruan, cariId, cariKelas, cariTag, pasangDomTiruan, tunggu } from './dom-tiruan.mjs';

/** Pewaktu tiruan: setTimeout dicatat, dijalankan saat jalankan(). */
function waktuTiruan() {
  const antrean = new Map();
  let n = 0;
  return {
    setTimeout: (f, ms) => (antrean.set(++n, { f, ms }), n),
    clearTimeout: (k) => antrean.delete(k),
    get jeda() {
      return [...antrean.values()].map((x) => x.ms);
    },
    async jalankan() {
      const semuaF = [...antrean.values()];
      antrean.clear();
      for (const x of semuaF) x.f();
      await tunggu();
    },
  };
}

/** document atau window tiruan dengan pendengar kejadian. */
function sasaranTiruan(tambahan = {}) {
  const pendengar = new Map();
  return {
    ...tambahan,
    pendengar,
    addEventListener: (j, f) => pendengar.set(j, f),
    removeEventListener: (j, f) => {
      if (pendengar.get(j) === f) pendengar.delete(j);
    },
    picu(j) {
      pendengar.get(j)?.();
    },
  };
}

function lingkunganTiruan() {
  return {
    waktu: waktuTiruan(),
    dokumen: sasaranTiruan({ visibilityState: 'visible' }),
    jendela: sasaranTiruan(),
    sekarang: () => new Date('2026-12-30T07:05:09Z'), // 14.05.09 WIB
  };
}

function penyegarUji(segarkan, lingkungan = lingkunganTiruan()) {
  const selesai = [];
  const p = buatPenyegar({ segarkan, saatSelesai: (k) => selesai.push(k.jenis), ...lingkungan });
  return { p, selesai, ...lingkungan };
}

describe('pewaktu penyegaran', () => {
  it('memakai 30 detik dan jeda gagal yang bertambah', () => {
    assert.equal(INTERVAL_SEGAR_MS, 30_000);
    assert.deepEqual(JEDA_GAGAL_MS, [30_000, 60_000, 120_000, 300_000]);
    assert.deepEqual([1, 2, 3, 4, 5, 9].map(jedaSesudahGagal), [30_000, 60_000, 120_000, 300_000, 300_000, 300_000]);
  });

  it('menyegarkan tiap 30 detik saat tab terlihat', async () => {
    let n = 0;
    const { p, waktu } = penyegarUji(async () => n++);
    p.mulai();
    assert.deepEqual(waktu.jeda, [30_000]);
    assert.equal(n, 0, 'tidak langsung: muat awal dilakukan halaman');
    await waktu.jalankan();
    assert.equal(n, 1);
    assert.deepEqual(waktu.jeda, [30_000]);
    await waktu.jalankan();
    assert.equal(n, 2);
  });

  it('berhenti saat tab tersembunyi dan segera menyegarkan saat terlihat lagi', async () => {
    let n = 0;
    const { p, waktu, dokumen } = penyegarUji(async () => n++);
    p.mulai();
    dokumen.visibilityState = 'hidden';
    dokumen.picu('visibilitychange');
    assert.deepEqual(waktu.jeda, [], 'pewaktu dihapus');
    p.segarkanSekarang();
    await tunggu();
    assert.equal(n, 0, 'tidak ada permintaan saat tersembunyi');

    dokumen.visibilityState = 'visible';
    dokumen.picu('visibilitychange');
    await tunggu();
    assert.equal(n, 1, 'segera saat terlihat');
    assert.deepEqual(waktu.jeda, [30_000]);
  });

  it('mulai saat tab tersembunyi tidak memasang pewaktu', () => {
    const l = lingkunganTiruan();
    l.dokumen.visibilityState = 'hidden';
    const { p, waktu } = penyegarUji(async () => {}, l);
    p.mulai();
    assert.deepEqual(waktu.jeda, []);
  });

  it('koneksi pulih (online) langsung menyegarkan', async () => {
    let n = 0;
    const { p, jendela } = penyegarUji(async () => n++);
    p.mulai();
    jendela.picu('online');
    await tunggu();
    assert.equal(n, 1);
  });

  it('gagal: jeda bertambah, lalu kembali 30 detik setelah berhasil', async () => {
    let gagal = true;
    const { p, waktu, selesai } = penyegarUji(async () => {
      if (gagal) throw new GalatApi(JenisGalat.JARINGAN);
    });
    p.mulai();
    const jeda = [];
    for (let i = 0; i < 5; i++) {
      await waktu.jalankan();
      jeda.push(...waktu.jeda);
    }
    assert.deepEqual(jeda, [30_000, 60_000, 120_000, 300_000, 300_000]);
    gagal = false;
    await waktu.jalankan();
    assert.deepEqual(waktu.jeda, [30_000]);
    assert.deepEqual(selesai, ['gagal', 'gagal', 'gagal', 'gagal', 'gagal', 'berhasil']);
  });

  it('permintaan tidak menumpuk: satu penyegaran dalam satu waktu', async () => {
    let n = 0;
    let lepas;
    const { p, waktu } = penyegarUji(() => {
      n++;
      return new Promise((r) => (lepas = r));
    });
    p.mulai();
    p.segarkanSekarang();
    p.segarkanSekarang();
    await waktu.jalankan(); // tidak ada pewaktu selama berjalan
    assert.equal(n, 1);
    assert.deepEqual(waktu.jeda, []);
    lepas();
    await tunggu();
    assert.deepEqual(waktu.jeda, [30_000], 'pewaktu baru setelah selesai');
  });

  it('hentikan: pewaktu dan pendengar dilepas, hasil yang terlambat diabaikan', async () => {
    let lepas;
    const { p, waktu, dokumen, jendela, selesai } = penyegarUji(() => new Promise((r) => (lepas = r)));
    p.mulai();
    p.segarkanSekarang();
    p.hentikan();
    lepas();
    await tunggu();
    assert.deepEqual(waktu.jeda, []);
    assert.deepEqual(selesai, []);
    assert.equal(dokumen.pendengar.size, 0);
    assert.equal(jendela.pendengar.size, 0);
    assert.equal(p.aktif, false);
  });

  it('sesi berakhir: berhenti tanpa pesan (halaman Masuk sudah tampil)', async () => {
    const { p, waktu, selesai } = penyegarUji(async () => {
      throw new GalatApi(JenisGalat.SESI_BERAKHIR, { status: 401 });
    });
    p.mulai();
    await waktu.jalankan();
    assert.equal(p.aktif, false);
    assert.deepEqual(waktu.jeda, []);
    assert.deepEqual(selesai, []);
  });

  it('jam diperbarui ditulis WIB dengan detik', () => {
    assert.equal(formatJamDetikWib(new Date('2026-12-30T07:05:09Z')), '14.05.09');
    assert.equal(formatJamDetikWib(new Date('2026-12-30T17:00:00Z')), '00.00.00');
  });
});

// ---- Halaman dengan penyegaran (DOM tiruan) ----

const ID_A = '0b5c2f9e-3d1a-4c6b-9e8f-1a2b3c4d5e6f';
const ID_B = '7f6e5d4c-3b2a-4190-8a7b-6c5d4e3f2a1b';
const JUMLAH = { diminum: 1, dilewati: 0, belum: 0, terlewat: 0 };

function barisPengguna(tambahan = {}) {
  return {
    id: ID_A, nama: 'x', nomor_hp: '+6281234567890', kode_responden: null, aktif: true,
    dibuat_pada: '2026-12-01T03:00:00Z', terakhir_sinkron: '2026-12-30T06:00:00Z', belum_sinkron: false,
    status_hari_ini: 'belum', hari_ini: { diminum: 0, dilewati: 0, belum: 1, terlewat: 0 },
    kepatuhan: JUMLAH, kepatuhan_persen: 100, sedang_haid: false, haid_hari_ke: null, ...tambahan,
  };
}

function klienTiruan(jawab) {
  const jalur = [];
  return { jalur, minta: async (j) => (jalur.push(j), jawab(j)) };
}

function siklusTiruan() {
  const pembersih = [];
  return { pembersih, saatLepas: (f) => pembersih.push(f), bersihkan: () => pembersih.splice(0).forEach((f) => f()) };
}

describe('halaman dengan penyegaran otomatis', () => {
  let lepasDom;
  before(() => {
    lepasDom = pasangDomTiruan();
  });
  after(() => lepasDom());

  it('Ringkasan: baris "Diperbarui" role=status, isi tidak diganti bila data sama', async () => {
    const { buatHalamanRingkasan } = await import('../js/halaman-ringkasan.js');
    let isi = { tanggal: '2026-12-30', kejadian: JUMLAH, jumlah_pengguna: 3, belum_sinkron_24_jam: 0, sedang_haid: 1 };
    const l = lingkunganTiruan();
    const siklus = siklusTiruan();
    const halaman = buatHalamanRingkasan({ klien: klienTiruan(() => isi), siklus, lingkungan: l });
    await tunggu();
    const status = cariKelas(halaman, 'info-segar')[0];
    assert.equal(status.getAttribute('role'), 'status');
    assert.equal(status.textContent, 'Diperbarui pukul 14.05.09 WIB');
    const hasil = cariKelas(halaman, 'hasil')[0];
    assert.equal(hasil.getAttribute('aria-live'), null, 'hasil tidak dibacakan ulang');
    const anakLama = hasil.childNodes[0];

    await l.waktu.jalankan();
    assert.equal(hasil.childNodes[0], anakLama, 'data sama: isi tidak diganti');

    isi = { ...isi, jumlah_pengguna: 4 };
    await l.waktu.jalankan();
    assert.notEqual(hasil.childNodes[0], anakLama);
    assert.match(hasil.textContent, /4/);
    assert.equal(cariTag(halaman, 'button').filter((b) => b.textContent === 'Segarkan').length, 1);
  });

  it('gagal: pesan netral, data lama tetap tampil, tanpa kotak galat', async () => {
    const { buatHalamanKepatuhan } = await import('../js/halaman-kepatuhan.js');
    let gagal = false;
    const l = lingkunganTiruan();
    const halaman = buatHalamanKepatuhan({
      klien: klienTiruan(() => {
        if (gagal) throw new GalatApi(JenisGalat.JARINGAN);
        return { dari: null, sampai: null, kejadian: JUMLAH, kepatuhan_persen: 100, jumlah_pengguna: 1 };
      }),
      siklus: siklusTiruan(),
      lingkungan: l,
    });
    await tunggu();
    gagal = true;
    await l.waktu.jalankan();
    assert.equal(cariKelas(halaman, 'info-segar')[0].textContent, 'Belum bisa memperbarui. Mencoba lagi.');
    assert.match(cariKelas(halaman, 'info-segar')[0].className, /segar-gagal/);
    assert.match(cariKelas(halaman, 'hasil')[0].textContent, /100,0%/);
    assert.equal(cariKelas(halaman, 'kotak-galat').length, 0);
    assert.deepEqual(l.waktu.jeda, [30_000]);
    await l.waktu.jalankan();
    assert.deepEqual(l.waktu.jeda, [60_000], 'jeda bertambah');
  });

  it('Kepatuhan: isian tanggal yang sedang diketik tidak disentuh; rentang terakhir yang sah dipakai', async () => {
    const { buatHalamanKepatuhan } = await import('../js/halaman-kepatuhan.js');
    const klien = klienTiruan(() => ({ dari: null, sampai: null, kejadian: JUMLAH, kepatuhan_persen: 100, jumlah_pengguna: 1 }));
    const l = lingkunganTiruan();
    const halaman = buatHalamanKepatuhan({ klien, siklus: siklusTiruan(), lingkungan: l });
    await tunggu();
    cariId(halaman, 'kepatuhan-dari').value = '2026-12-01';
    cariId(halaman, 'kepatuhan-sampai').value = '2026-12-10';
    cariTag(halaman, 'form')[0].picu('submit');
    await tunggu();
    cariId(halaman, 'kepatuhan-dari').value = '2026-12-0'; // sedang diketik
    await l.waktu.jalankan();
    assert.equal(klien.jalur.at(-1), '/admin/kepatuhan?dari=2026-12-01&sampai=2026-12-10');
    assert.equal(cariId(halaman, 'kepatuhan-dari').value, '2026-12-0');
  });

  it('Kepatuhan: rentang yang dinyatakan tidak sah tidak disegarkan', async () => {
    const { buatHalamanKepatuhan } = await import('../js/halaman-kepatuhan.js');
    const klien = klienTiruan(() => ({ dari: null, sampai: null, kejadian: JUMLAH, kepatuhan_persen: 100, jumlah_pengguna: 1 }));
    const l = lingkunganTiruan();
    const halaman = buatHalamanKepatuhan({ klien, siklus: siklusTiruan(), lingkungan: l });
    await tunggu();
    cariId(halaman, 'kepatuhan-sampai').value = '';
    cariTag(halaman, 'form')[0].picu('submit');
    const jumlah = klien.jalur.length;
    await l.waktu.jalankan();
    assert.equal(klien.jalur.length, jumlah);
    assert.equal(cariKelas(halaman, 'hasil')[0].textContent, '');
  });

  it('Daftar: pencarian, saringan, dan halaman tidak direset; fokus kembali ke kartu yang sama', async () => {
    const { buatDaftarPengguna } = await import('../js/halaman-daftar-pengguna.js');
    let nomor = '+6281234567890';
    const klien = klienTiruan(() => ({
      data: [barisPengguna({ nomor_hp: nomor, sedang_haid: true, haid_hari_ke: 2 })],
      halaman: 2, per_halaman: 20, total: 21, dari: null, sampai: null,
    }));
    const ingatan = { daftarPengguna: { cari: '0812', halaman: 2, sedangHaid: true } };
    const l = lingkunganTiruan();
    const halaman = buatDaftarPengguna({ klien, ingatan, waktu: { setTimeout: () => 0, clearTimeout: () => {} }, siklus: siklusTiruan(), lingkungan: l });
    await tunggu();
    const kolomCari = cariId(halaman, 'cari-pengguna');
    const centang = cariId(halaman, 'saring-haid');
    kolomCari.value = '0812';

    // Kartu sedang difokus papan ketik.
    const kartuLama = cariKelas(halaman, 'kartu-pengguna')[0];
    const difokus = [];
    const fokusAsli = ElemenTiruan.prototype.focus;
    ElemenTiruan.prototype.focus = function () {
      difokus.push(this);
    };
    globalThis.document.activeElement = kartuLama;
    try {
      nomor = '+6281234560000'; // data berubah
      await l.waktu.jalankan();
    } finally {
      ElemenTiruan.prototype.focus = fokusAsli;
      delete globalThis.document.activeElement;
    }

    assert.equal(klien.jalur.at(-1), '/admin/pengguna?halaman=2&per_halaman=20&cari=0812&sedang_haid=true');
    assert.equal(cariId(halaman, 'cari-pengguna'), kolomCari, 'kolom cari tidak dibangun ulang');
    assert.equal(kolomCari.value, '0812');
    assert.equal(cariId(halaman, 'saring-haid'), centang);
    assert.deepEqual(ingatan.daftarPengguna, { cari: '0812', halaman: 2, sedangHaid: true });
    const kartuBaru = cariKelas(halaman, 'kartu-pengguna')[0];
    assert.notEqual(kartuBaru, kartuLama);
    assert.match(kartuBaru.textContent, /\*\*\*\* 0000/);
    assert.deepEqual(difokus, [kartuBaru], 'fokus pindah ke kartu baru yang sama');
  });

  it('Rincian: lipatan terbuka dan rentang kejadian tetap; dua permintaan per penyegaran', async () => {
    const { buatRincianPengguna } = await import('../js/halaman-rincian-pengguna.js');
    let jam = '07:00';
    const klien = klienTiruan((j) =>
      j.includes('/riwayat')
        ? { kejadian: [{ tanggal: '2026-12-01', jam, zona_waktu: 'Asia/Jakarta', status: 'diminum', jenis: 'mingguan' }], jumlah: JUMLAH, kepatuhan_persen: 100 }
        : {
            pengguna: barisPengguna(),
            jadwal: [
              { id: ID_B, jam: '07:00', zona_waktu: 'Asia/Jakarta', hari_minggu: 1, tanggal_mulai: '2026-12-01', tanggal_selesai: null, dihapus_pada: null },
              { id: ID_A, jam, zona_waktu: 'Asia/Jakarta', hari_minggu: 2, tanggal_mulai: '2026-11-01', tanggal_selesai: null, dihapus_pada: '2026-11-02T00:00:00Z' },
            ],
            periode_haid: [],
          },
    );
    const l = lingkunganTiruan();
    const halaman = buatRincianPengguna({ klien, idPengguna: ID_A, siklus: siklusTiruan(), lingkungan: l });
    await tunggu();
    await tunggu();

    cariKelas(halaman, 'tombol-lipat')[0].click();
    const isianDari = cariId(halaman, 'riwayat-dari');
    isianDari.value = '2026-11-15';
    cariId(halaman, 'riwayat-sampai').value = '2026-12-05';
    cariTag(cariKelas(halaman, 'bagian-riwayat')[0], 'form')[0].picu('submit');
    await tunggu();
    isianDari.value = '2026-11-1'; // sedang diketik, belum dikirim

    const sebelum = klien.jalur.length;
    jam = '08:00';
    await l.waktu.jalankan();
    await tunggu();
    const baru = klien.jalur.slice(sebelum);
    assert.equal(baru.length, 2);
    assert.equal(baru[1], `/admin/pengguna/${ID_A}/riwayat?dari=2026-11-15&sampai=2026-12-05`);
    assert.equal(cariId(halaman, 'riwayat-dari'), isianDari, 'isian rentang tidak dibangun ulang');
    assert.equal(isianDari.value, '2026-11-1');
    const tombol = cariKelas(halaman, 'tombol-lipat')[0];
    assert.equal(tombol.getAttribute('aria-expanded'), 'true', 'lipatan tetap terbuka');
    assert.equal(cariId(halaman, 'jadwal-dihapus').hasAttribute('hidden'), false);
    assert.match(halaman.textContent, /08:00 WIB/);
    assert.equal(cariKelas(halaman, 'bagian-riwayat').length, 1);
  });

  it('Keluar dan pindah halaman: siklus menghentikan semua pewaktu', async () => {
    const { buatSiklus } = await import('../js/kerangka.js');
    const { buatHalamanRingkasan } = await import('../js/halaman-ringkasan.js');
    const siklus = buatSiklus();
    const l = lingkunganTiruan();
    const klien = klienTiruan(() => ({ tanggal: '2026-12-30', kejadian: JUMLAH, jumlah_pengguna: 1, belum_sinkron_24_jam: 0 }));
    buatHalamanRingkasan({ klien, siklus, lingkungan: l });
    await tunggu();
    assert.deepEqual(l.waktu.jeda, [30_000]);
    assert.equal(siklus.jumlah, 1);
    siklus.bersihkan();
    assert.deepEqual(l.waktu.jeda, []);
    assert.equal(l.dokumen.pendengar.size, 0);
    assert.equal(l.jendela.pendengar.size, 0);
    assert.equal(siklus.jumlah, 0);
    const jumlah = klien.jalur.length;
    l.dokumen.picu('visibilitychange');
    l.jendela.picu('online');
    await tunggu();
    assert.equal(klien.jalur.length, jumlah, 'tidak ada permintaan setelah berhenti');
  });

  it('tanpa siklus (tes lama, halaman lepas): tidak ada pewaktu dan tanpa baris Segarkan', async () => {
    const { buatHalamanRingkasan } = await import('../js/halaman-ringkasan.js');
    const halaman = buatHalamanRingkasan({
      klien: klienTiruan(() => ({ tanggal: '2026-12-30', kejadian: JUMLAH, jumlah_pengguna: 1, belum_sinkron_24_jam: 0 })),
    });
    await tunggu();
    assert.equal(cariKelas(halaman, 'baris-segar').length, 0);
  });
});
