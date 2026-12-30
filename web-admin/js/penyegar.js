// Penyegaran otomatis halaman admin.
//
// - Setiap 30 detik, hanya saat tab terlihat (document.visibilityState).
//   Tab tersembunyi: pewaktu berhenti. Tab terlihat lagi atau koneksi
//   pulih (kejadian "online"): segera menyegarkan.
// - Satu penyegaran berjalan dalam satu waktu; pewaktu berikutnya baru
//   dipasang setelah yang ini selesai, jadi permintaan tidak menumpuk.
// - Gagal: data lama tetap tampil, kalimat netral, jeda bertambah
//   (30 detik, 1, 2, lalu 5 menit). Berhasil: jeda kembali 30 detik.
// - Sesi berakhir (401 yang tidak bisa disegarkan): berhenti; app.js
//   sudah membawa ke halaman Masuk.
// - hentikan() melepas pewaktu dan pendengar (pindah halaman, Keluar).
//
// Satu halaman paling banyak 2 permintaan per penyegaran (rincian dan
// riwayat), jadi 4 per menit per tab; batas server 120 per menit per
// akun.

import { JenisGalat } from './api.js';
import { el } from './dom.js';
import { formatJamDetikWib } from './format.js';
import { Teks } from './teks.js';

export const INTERVAL_SEGAR_MS = 30_000;

/** Jeda setelah gagal ke-1, ke-2, ...; yang terakhir dipakai seterusnya. */
export const JEDA_GAGAL_MS = Object.freeze([30_000, 60_000, 120_000, 300_000]);

/** Jeda sebelum percobaan berikutnya setelah `gagalBeruntun` kegagalan. */
export function jedaSesudahGagal(gagalBeruntun) {
  const i = Math.min(Math.max(gagalBeruntun, 1), JEDA_GAGAL_MS.length) - 1;
  return JEDA_GAGAL_MS[i];
}

/**
 * @param {object} opsi
 * @param {() => Promise<unknown>} opsi.segarkan memuat ulang data halaman
 * @param {(keadaan: {jenis: 'berhasil' | 'gagal', waktu?: Date, hasil?: unknown}) => void} [opsi.saatSelesai]
 * @param {{setTimeout: Function, clearTimeout: Function}} [opsi.waktu]
 * @param {{visibilityState?: string, addEventListener?: Function, removeEventListener?: Function}} [opsi.dokumen]
 * @param {{addEventListener?: Function, removeEventListener?: Function}} [opsi.jendela]
 * @param {() => Date} [opsi.sekarang]
 */
export function buatPenyegar({
  segarkan,
  saatSelesai = () => {},
  waktu = globalThis,
  dokumen = globalThis.document,
  jendela = globalThis,
  sekarang = () => new Date(),
}) {
  let penanda = null;
  let berjalan = false;
  let berhenti = true;
  let gagalBeruntun = 0;

  const terlihat = () => (dokumen?.visibilityState ?? 'visible') === 'visible';

  function batalPewaktu() {
    if (penanda !== null) waktu.clearTimeout(penanda);
    penanda = null;
  }

  function jadwalkan(ms) {
    batalPewaktu();
    if (berhenti || !terlihat()) return;
    penanda = waktu.setTimeout(() => {
      penanda = null;
      jalankan();
    }, ms);
  }

  async function jalankan() {
    if (berhenti || berjalan || !terlihat()) return;
    batalPewaktu();
    berjalan = true;
    try {
      const hasil = await segarkan();
      if (berhenti) return;
      gagalBeruntun = 0;
      saatSelesai({ jenis: 'berhasil', waktu: sekarang(), hasil });
      jadwalkan(INTERVAL_SEGAR_MS);
    } catch (galat) {
      if (berhenti) return;
      if (galat?.jenis === JenisGalat.SESI_BERAKHIR) {
        hentikan();
        return;
      }
      gagalBeruntun++;
      saatSelesai({ jenis: 'gagal' });
      jadwalkan(jedaSesudahGagal(gagalBeruntun));
    } finally {
      berjalan = false;
    }
  }

  const saatVisibilitas = () => {
    if (terlihat()) jalankan();
    else batalPewaktu();
  };
  const saatOnline = () => jalankan();

  function mulai() {
    if (!berhenti) return;
    berhenti = false;
    dokumen?.addEventListener?.('visibilitychange', saatVisibilitas);
    jendela?.addEventListener?.('online', saatOnline);
    jadwalkan(INTERVAL_SEGAR_MS);
  }

  function hentikan() {
    berhenti = true;
    batalPewaktu();
    dokumen?.removeEventListener?.('visibilitychange', saatVisibilitas);
    jendela?.removeEventListener?.('online', saatOnline);
  }

  return {
    mulai,
    hentikan,
    /** Tombol Segarkan: segera, kecuali sedang berjalan. */
    segarkanSekarang: jalankan,
    get aktif() {
      return !berhenti;
    },
    get adaPewaktu() {
      return penanda !== null;
    },
  };
}

/**
 * Baris "Diperbarui pukul HH.MM.SS" (role=status, satu-satunya wilayah
 * yang diumumkan) dan tombol Segarkan, beserta penyegarnya. Penyegar
 * dihentikan lewat siklus.saatLepas() saat halaman diganti atau Keluar.
 *
 * @param {object} opsi
 * @param {() => Promise<unknown>} opsi.segarkan
 * @param {{saatLepas: (f: () => void) => void}} opsi.siklus
 * @param {object} [opsi.lingkungan] pengganti waktu, dokumen, jendela,
 *   sekarang di tes
 */
export function pasangPenyegaran({ segarkan, siklus, lingkungan = {} }) {
  const teks = el('p', { class: 'info-segar', role: 'status' });
  const tombol = el('button', { type: 'button', class: 'tombol-kedua tombol-segar' }, Teks.tombolSegarkan);
  const sekarang = lingkungan.sekarang ?? (() => new Date());

  function tandaiDiperbarui(waktu = sekarang()) {
    teks.textContent = Teks.diperbaruiPukul(formatJamDetikWib(waktu));
    teks.setAttribute('class', 'info-segar');
  }
  function tandaiGagal() {
    teks.textContent = Teks.belumBisaMemperbarui;
    teks.setAttribute('class', 'info-segar segar-gagal');
  }

  const penyegar = buatPenyegar({
    segarkan,
    // 'dilewati': tidak ada data baru yang diminta (misalnya isian tanggal
    // sedang tidak sah), jadi waktu "Diperbarui" tidak diubah.
    saatSelesai: (k) => {
      if (k.jenis === 'gagal') tandaiGagal();
      else if (k.hasil !== 'dilewati') tandaiDiperbarui(k.waktu);
    },
    ...lingkungan,
    sekarang,
  });
  tombol.addEventListener('click', () => penyegar.segarkanSekarang());
  siklus.saatLepas(() => penyegar.hentikan());
  penyegar.mulai();

  return {
    elemen: el('div', { class: 'baris-segar' }, teks, tombol),
    penyegar,
    /** Dipanggil halaman setelah muat biasa (bukan penyegaran) berhasil. */
    tandaiDiperbarui,
  };
}
