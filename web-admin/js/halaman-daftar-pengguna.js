// Daftar pengguna: pencarian, saringan sedang haid, halaman, dan
// satu kartu per pengguna. Pengguna dikenali dengan nomor HP tersamar; nama
// asli dan kode responden tidak ditampilkan.

import { ambilDaftarPengguna, CARI_MAKS } from './admin.js';
import { el, ikon } from './dom.js';
import { formatAngka, formatPersen, formatSejak, infoHalaman, tundaPanggil } from './format.js';
import { Ikon, lencanaHaid, pilStatus } from './ikon.js';
import { pemuat } from './keadaan.js';
import { pasangPenyegaran } from './penyegar.js';
import { Teks } from './teks.js';

/** Jeda setelah berhenti mengetik sebelum pencarian dikirim. */
export const JEDA_CARI_MS = 400;

/**
 * @param {object} opsi
 * @param {import('./api.js').KlienApi} opsi.klien
 * @param {object} opsi.ingatan pencarian dan halaman bertahan saat admin
 *   membuka rincian lalu kembali (hanya di memori)
 * @param {object} [opsi.waktu] pengganti setTimeout di tes
 * @param {object} [opsi.siklus] bila ada, daftar disegarkan otomatis tanpa
 * mengubah pencarian, saringan, atau halaman @param {object} [opsi.lingkungan]
 * pengganti pewaktu penyegar di tes
 */
export function buatDaftarPengguna({ klien, ingatan, waktu = globalThis, siklus = null, lingkungan }) {
  // Hanya di memori (bukan alamat atau penyimpanan peramban), termasuk
  // saringan haid yang termasuk data kesehatan.
  const keadaan = (ingatan.daftarPengguna ??= { cari: '', halaman: 1, sedangHaid: false });

  const isianCari = el('input', {
    type: 'search',
    id: 'cari-pengguna',
    value: keadaan.cari,
    maxlength: CARI_MAKS,
    autocomplete: 'off',
    spellcheck: 'false',
    'aria-describedby': 'petunjuk-cari',
  });
  // Tanpa aria-live di seluruh daftar agar pembaca layar tidak membacakan
  // semua kartu setiap kali mengetik; cukup baris keterangan (role=status).
  const hasil = el('div', { class: 'hasil' });

  let segar = null;
  const muat = pemuat(
    hasil,
    () => ambilDaftarPengguna(klien, keadaan),
    (data) => tampilkanDaftar(data, keadaan, pindahHalaman),
    { saatBerhasil: () => segar?.tandaiDiperbarui() },
  );
  // Memakai keadaan yang sama (cari, halaman, saringan); kolom cari dan
  // kotak centang tidak dibangun ulang.
  if (siklus) segar = pasangPenyegaran({ segarkan: () => muat.diam(), siklus, lingkungan });

  function pindahHalaman(nomor) {
    keadaan.halaman = nomor;
    muat();
  }

  // Pencarian baru selalu mulai dari halaman 1. Balasan pencarian lama
  // yang datang belakangan diabaikan oleh pemuat.
  const cariTertunda = tundaPanggil(() => pindahHalaman(1), JEDA_CARI_MS, waktu);
  isianCari.addEventListener('input', () => {
    keadaan.cari = isianCari.value;
    cariTertunda();
  });

  // Saringan "sedang haid" dikirim ke server agar halaman dan
  // total ikut tersaring; selalu mulai dari halaman 1.
  const saringHaid = el('input', { type: 'checkbox', id: 'saring-haid', checked: keadaan.sedangHaid });
  saringHaid.addEventListener('change', () => {
    keadaan.sedangHaid = Boolean(saringHaid.checked);
    cariTertunda.batal();
    pindahHalaman(1);
  });

  muat();

  return el(
    'div',
    { class: 'halaman-lebar' },
    el('h1', {}, Teks.penggunaJudul),
    el('p', { class: 'subjudul' }, Teks.penggunaSubjudul),
    segar?.elemen,
    el(
      'div',
      { class: 'kolom' },
      el('label', { for: 'cari-pengguna' }, Teks.labelCari),
      isianCari,
      el('p', { class: 'catatan', id: 'petunjuk-cari' }, Teks.petunjukCari),
    ),
    el('label', { class: 'pilihan-centang', for: 'saring-haid' }, saringHaid, el('span', {}, Teks.saringHaid)),
    hasil,
  );
}

function tampilkanDaftar(data, keadaan, pindahHalaman) {
  const info = infoHalaman({
    total: data.total,
    halaman: data.halaman,
    perHalaman: data.perHalaman,
    jumlahData: data.pengguna.length,
  });

  if (data.total === 0) {
    const pesan = keadaan.cari.trim()
      ? Teks.tanpaPenggunaCari
      : keadaan.sedangHaid
        ? Teks.tanpaPenggunaHaid
        : Teks.tanpaPengguna;
    return el('p', { class: 'kartu kosong', role: 'status' }, pesan);
  }
  if (info.diLuarJangkauan) {
    const tombol = el('button', { type: 'button', class: 'tombol-kedua' }, Teks.keHalamanPertama);
    tombol.addEventListener('click', () => pindahHalaman(1));
    return el('div', { class: 'kartu kosong' }, el('p', {}, Teks.halamanKosong), tombol);
  }

  const daftar = el('ul', { class: 'daftar-pengguna' });
  for (const p of data.pengguna) daftar.append(el('li', {}, kartuPengguna(p)));

  return [
    el(
      'p',
      { class: 'catatan info-halaman', role: 'status' },
      Teks.infoHalaman(formatAngka(info.awal), formatAngka(info.akhir), formatAngka(data.total)),
    ),
    daftar,
    navigasiHalaman(data.halaman, info, pindahHalaman),
  ];
}

/** Satu kartu pengguna; seluruh kartu adalah tautan ke rinciannya. */
export function kartuPengguna(p, sekarang = new Date()) {
  return el(
    'a',
    // data-kunci: fokus papan ketik kembali ke kartu yang sama setelah
    // penyegaran otomatis.
    { class: 'kartu kartu-pengguna', href: `#pengguna/${encodeURIComponent(p.id)}`, 'data-kunci': `pengguna-${p.id}` },
    el(
      'div',
      { class: 'isi-kartu-pengguna' },
      el('p', { class: 'nomor-pengguna' }, p.nomorTersamar ?? Teks.tanpaNomorHpPengguna),
      p.aktif ? null : el('p', { class: 'tanda tanda-nonaktif' }, Teks.nonaktif),
      lencanaHaid(p),
      el(
        'p',
        { class: 'baris-info' },
        el('span', { class: 'label-info' }, `${Teks.statusHariIni}:`),
        ' ',
        p.statusHariIni ? pilStatus(p.statusHariIni) : el('span', {}, Teks.tanpaJadwalHariIni),
      ),
      el(
        'p',
        { class: 'baris-info' },
        el('span', { class: 'label-info' }, `${Teks.kepatuhanSejakAwal}:`),
        ' ',
        el('strong', {}, formatPersen(p.persen)),
      ),
      tandaSinkron(p, sekarang),
    ),
    ikon(Ikon.chevronKanan, 'ikon ikon-buka'),
  );
}

/**
 * Keterangan pengiriman data. Bila belum sinkron lebih dari 24 jam,
 * tampil sebagai tanda berikon dan berkalimat, bukan warna saja.
 */
export function tandaSinkron(p, sekarang = new Date()) {
  if (!p.belumSinkron) {
    return el('p', { class: 'catatan' }, Teks.sinkronTerakhir(formatSejak(p.terakhirSinkron, sekarang)));
  }
  const kalimat = p.terakhirSinkron
    ? Teks.sinkronLama(formatSejak(p.terakhirSinkron, sekarang))
    : Teks.belumPernahSinkron;
  return el(
    'p',
    { class: 'tanda tanda-sinkron' },
    ikon(Ikon.sinkron, 'ikon ikon-kecil'),
    el('span', {}, kalimat),
  );
}

function navigasiHalaman(halaman, info, pindahHalaman) {
  const sebelum = el(
    'button',
    { type: 'button', class: 'tombol-kedua', 'aria-label': Teks.labelSebelumnya, disabled: !info.adaSebelum, 'data-kunci': 'sebelumnya' },
    Teks.sebelumnya,
  );
  const sesudah = el(
    'button',
    { type: 'button', class: 'tombol-kedua', 'aria-label': Teks.labelBerikutnya, disabled: !info.adaSesudah, 'data-kunci': 'berikutnya' },
    Teks.berikutnya,
  );
  sebelum.addEventListener('click', () => pindahHalaman(halaman - 1));
  sesudah.addEventListener('click', () => pindahHalaman(halaman + 1));
  return el(
    'nav',
    { class: 'navigasi-halaman', 'aria-label': Teks.navigasiHalaman },
    sebelum,
    el('span', { class: 'nomor-halaman' }, Teks.halamanKe(halaman, info.jumlahHalaman)),
    sesudah,
  );
}
