// Nomor HP akun. Fungsi murni tanpa DOM agar bisa dites
// dengan node --test.
//
// - normalkanNomorHp: isian admin di halaman Masuk menjadi bentuk E.164
//   (+628...), sama dengan aturan server (backend/internal/service/
// nomor_hp.go). Website juga menerima awalan "8" tanpa 0; server sendiri tidak
// menerimanya, jadi
//   nomor selalu dikirim dalam bentuk +628....
// - samarkanNomorHp: nomor dari server ditampilkan tersamar, misalnya
//   "+62 812 **** 7890". Nomor lengkap tidak pernah ditaruh di halaman.

/** Isian mentah paling panjang, sama dengan server. */
export const PANJANG_ISIAN_MAKS = 25;

/** Bentuk tersimpan di server: +62, angka 8, angka 1-9, lalu 7-10 angka. */
const POLA_E164 = /^\+628[1-9][0-9]{7,10}$/;

/**
 * "0812 3456 7890", "812-3456-7890", "62812...", "+62 812..." menjadi
 * "+6281234567890". Spasi dan tanda hubung boleh; tanda lain, huruf,
 * telepon rumah, dan nomor negara lain menghasilkan null.
 */
export function normalkanNomorHp(isian) {
  if (typeof isian !== 'string') return null;
  const teks = isian.trim();
  if (teks === '' || teks.length > PANJANG_ISIAN_MAKS) return null;
  const rapi = teks.replace(/[ -]/g, '');

  let nasional; // angka sesudah kode negara, mulai dengan 8
  if (rapi.startsWith('+62')) nasional = rapi.slice(3);
  else if (rapi.startsWith('62')) nasional = rapi.slice(2);
  else if (rapi.startsWith('0')) nasional = rapi.slice(1);
  else if (rapi.startsWith('8')) nasional = rapi;
  else return null;

  const nomor = `+62${nasional}`;
  return POLA_E164.test(nomor) ? nomor : null;
}

/** Benar bila teks sudah berbentuk E.164 yang disimpan server. */
export function nomorE164Sah(teks) {
  return typeof teks === 'string' && POLA_E164.test(teks);
}

/**
 * "+6281234567890" menjadi "+62 812 **** 7890": tiga angka pertama
 * sesudah +62 dan empat angka terakhir; sisanya selalu ditulis "****"
 * agar panjang nomor juga tidak terlihat. Null bila nomor kosong atau
 * bentuknya tidak dikenal (nomor mentah tidak pernah ditampilkan).
 */
export function samarkanNomorHp(nomor) {
  if (!nomorE164Sah(nomor)) return null;
  const nasional = nomor.slice(3);
  return `+62 ${nasional.slice(0, 3)} **** ${nasional.slice(-4)}`;
}
