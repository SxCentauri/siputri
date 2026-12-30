// Ikon garis dan tampilan status, disalin dari aplikasi
// (app/lib/core/ikon_siputri.dart, tampilan_status.dart; docs/06).
// Status selalu tampil dengan ikon dan tulisan, tidak dengan warna saja.

import { el, ikon } from './dom.js';
import { Teks } from './teks.js';

export const Ikon = Object.freeze({
  // Navigasi bawah
  beranda: [{ d: 'M3 11l9-8 9 8v9a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1z' }],
  profil: [{ lingkaran: [12, 8, 4] }, { d: 'M4 21c0-4 3.6-6.5 8-6.5s8 2.5 8 6.5' }],
  rekap: [{ d: 'M5 20v-8M12 20V5M19 20v-5' }],
  // Status
  centang: [{ d: 'M5 12.5l4.5 4.5L19 7.5' }],
  jam: [{ lingkaran: [12, 12, 9] }, { d: 'M12 7v5l3 2' }],
  titik: [{ lingkaran: [12, 12, 3], isi: true }],
  strip: [{ d: 'M5 12h14' }],
  // Sinkron (ikon kirim ulang di Profil aplikasi)
  sinkron: [{ d: 'M20 11a8 8 0 0 0-14-4M4 5v4h4M4 13a8 8 0 0 0 14 4M20 19v-4h-4' }],
  // Kembali dan buka rincian (aplikasi: kembali, chevronKanan)
  kembali: [{ d: 'M15 6l-6 6 6 6' }],
  chevronKanan: [{ d: 'M9 6l6 6-6 6' }],
  // Tetes untuk penanda haid (hiasan; artinya selalu ada di tulisan)
  tetes: [{ d: 'M12 3.5c-3.2 4.4-6 7.6-6 10.9a6 6 0 0 0 12 0c0-3.3-2.8-6.5-6-10.9z' }],
});

/** Lebih dari ini, periode terbuka mungkin lupa ditutup. */
export const HAID_HARI_MAKS = 31;

/**
 * Lencana "Sedang haid · hari ke-N" dengan ikon dan tulisan, bukan warna
 * saja. Null bila tidak sedang haid. Hari ke lebih dari 31 diberi kalimat
 * tambahan agar peneliti tahu responden mungkin lupa menandai selesai.
 */
export function lencanaHaid({ sedangHaid, haidHariKe }) {
  if (!sedangHaid) return null;
  const lewat = Number.isInteger(haidHariKe) && haidHariKe > HAID_HARI_MAKS;
  return el(
    'p',
    { class: `tanda tanda-haid${lewat ? ' perlu-perhatian' : ''}` },
    ikon(Ikon.tetes, 'ikon ikon-kecil'),
    el('span', {}, Teks.sedangHaidHariKe(haidHariKe)),
    lewat ? el('span', { class: 'catatan-tanda' }, Teks.haidLewatBatas) : null,
  );
}

/** Status kejadian: ikon, tulisan, dan kelas warna (gaya.css). */
export const TampilanStatus = Object.freeze({
  diminum: { ikon: Ikon.centang, tulisan: Teks.statusDiminum, kelas: 'status-diminum' },
  terlewat: { ikon: Ikon.jam, tulisan: Teks.statusTerlewat, kelas: 'status-terlewat' },
  dilewati: { ikon: Ikon.strip, tulisan: Teks.statusDilewati, kelas: 'status-dilewati' },
  belum: { ikon: Ikon.titik, tulisan: Teks.statusBelum, kelas: 'status-belum' },
});

/** Pil status kecil: ikon dan tulisan dalam satu kotak (docs/06). */
export function pilStatus(status) {
  const t = TampilanStatus[status];
  return el('span', { class: `pil-status ${t.kelas}` }, ikon(t.ikon, 'ikon ikon-kecil'), t.tulisan);
}

/** Bulatan ikon status (hiasan; tulisannya ada di sebelahnya). */
export function bulatanStatus(status) {
  const t = TampilanStatus[status];
  return el('span', { class: `bulatan-status ${t.kelas}` }, ikon(t.ikon));
}
