// Tab Pengguna: "#pengguna" menampilkan daftar, "#pengguna/<id>"
// menampilkan rincian satu pengguna.

import { buatDaftarPengguna } from './halaman-daftar-pengguna.js';
import { buatRincianPengguna } from './halaman-rincian-pengguna.js';

/**
 * @param {object} opsi
 * @param {import('./api.js').KlienApi} opsi.klien
 * @param {object} opsi.ingatan ingatan kerangka (pencarian dan halaman)
 * @param {string | null} opsi.idPengguna id dari alamat, belum diperiksa
 * @param {object} [opsi.siklus] untuk penyegaran otomatis
 */
export function buatHalamanPengguna({ klien, ingatan = {}, idPengguna = null, siklus = null }) {
  if (idPengguna !== null) return buatRincianPengguna({ klien, idPengguna, siklus });
  return buatDaftarPengguna({ klien, ingatan, siklus });
}
