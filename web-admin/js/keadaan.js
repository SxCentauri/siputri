// Keadaan memuat dan galat yang sama untuk setiap halaman data.

import { JenisGalat } from './api.js';
import { el } from './dom.js';
import { Teks, pesanGalatData } from './teks.js';

/** Teks memuat yang diumumkan pembaca layar. */
export function elemenMemuat() {
  return el('p', { class: 'keadaan', role: 'status' }, Teks.memuatData);
}

/** Kotak galat dengan tombol Coba lagi. */
export function elemenGalat(galat, cobaLagi) {
  const tombol = el('button', { type: 'button', class: 'tombol-kedua' }, Teks.cobaLagi);
  tombol.addEventListener('click', cobaLagi);
  return el(
    'div',
    { class: 'kotak-galat', role: 'alert' },
    el('p', {}, pesanGalatData(galat)),
    tombol,
  );
}

/**
 * Menjalankan muat() dan mengisi wadah dengan hasil tampil(data), dengan
 * keadaan memuat dan galat. Permintaan yang sudah tidak terbaru (admin
 * mengganti tanggal lagi) diabaikan.
 *
 * @param {object} [opsi]
 * @param {() => void} [opsi.saatBerhasil] dipanggil setelah data tampil
 * @returns {(() => Promise<void>) & {kosongkan: () => void, diam: () => Promise<'dilewati' | 'sama' | 'berubah'>}}
 *   fungsi untuk memuat ulang; kosongkan() menghapus hasil yang tampil dan
 *   membuat permintaan yang masih berjalan diabaikan; diam() menyegarkan
 *   tanpa teks memuat.
 */
export function pemuat(wadah, muat, tampil, { saatBerhasil = () => {} } = {}) {
  let nomor = 0;
  // 'kosong' (belum ada atau isian tidak sah), 'memuat', 'tampil', 'galat'
  let keadaan = 'kosong';
  let dataTerakhir = null;

  async function jalankan() {
    const nomorIni = ++nomor;
    keadaan = 'memuat';
    wadah.replaceChildren(elemenMemuat());
    wadah.setAttribute('aria-busy', 'true');
    try {
      const data = await muat();
      if (nomorIni !== nomor) return;
      dataTerakhir = JSON.stringify(data);
      keadaan = 'tampil';
      wadah.replaceChildren(...[tampil(data)].flat());
      saatBerhasil();
    } catch (galat) {
      if (nomorIni !== nomor) return;
      // Sesi berakhir: app.js sudah membawa ke halaman Masuk.
      if (galat?.jenis === JenisGalat.SESI_BERAKHIR) return;
      keadaan = 'galat';
      wadah.replaceChildren(elemenGalat(galat, jalankan));
    } finally {
      if (nomorIni === nomor) wadah.removeAttribute('aria-busy');
    }
  }
  // Dipakai saat isian tidak sah: hasil lama tidak boleh tampak seperti
  // hasil isian yang baru diketik.
  jalankan.kosongkan = () => {
    nomor++;
    keadaan = 'kosong';
    dataTerakhir = null;
    wadah.replaceChildren();
    wadah.removeAttribute('aria-busy');
  };
  /**
   * Penyegaran otomatis: tanpa teks memuat dan tanpa kotak galat.
   * Isi hanya diganti bila data berubah; fokus papan ketik dan posisi
   * gulir dipertahankan. Galat dilempar ke penyegar (data lama tetap).
   * Dilewati bila muat biasa sedang berjalan atau isian sedang tidak sah.
   */
  jalankan.diam = async () => {
    if (keadaan === 'memuat' || keadaan === 'kosong') return 'dilewati';
    const nomorIni = nomor;
    const data = await muat();
    // Admin memulai muat baru selama menunggu: hasil ini sudah lama.
    if (nomorIni !== nomor) return 'dilewati';
    const kunci = JSON.stringify(data);
    if (keadaan === 'tampil' && kunci === dataTerakhir) return 'sama';
    dataTerakhir = kunci;
    keadaan = 'tampil';
    gantiTanpaGangguan(wadah, () => [tampil(data)].flat());
    return 'berubah';
  };
  return jalankan;
}

/**
 * Mengganti isi wadah sambil menjaga fokus papan ketik (lewat atribut
 * data-kunci) dan posisi gulir halaman.
 */
export function gantiTanpaGangguan(wadah, buatIsi) {
  const aktif = globalThis.document?.activeElement;
  const kunciFokus = aktif && berisi(wadah, aktif) ? aktif.getAttribute?.('data-kunci') : null;
  const gulir = typeof globalThis.scrollY === 'number' ? globalThis.scrollY : null;

  wadah.replaceChildren(...buatIsi());

  if (kunciFokus) cariKunci(wadah, kunciFokus)?.focus?.({ preventScroll: true });
  if (gulir !== null && typeof globalThis.scrollTo === 'function' && globalThis.scrollY !== gulir) {
    globalThis.scrollTo(0, gulir);
  }
}

function berisi(akar, e) {
  for (let n = e; n; n = n.parentNode) if (n === akar) return true;
  return false;
}

/** Elemen turunan dengan data-kunci tertentu (tanpa querySelector agar bisa dites). */
export function cariKunci(akar, kunci) {
  for (const anak of akar.children ?? []) {
    if (anak.getAttribute?.('data-kunci') === kunci) return anak;
    const dalam = cariKunci(anak, kunci);
    if (dalam) return dalam;
  }
  return null;
}
