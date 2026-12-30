// Halaman Kepatuhan: kepatuhan keseluruhan pada rentang tanggal
// dari GET /admin/kepatuhan. Balasan server hanya berisi jumlah untuk
// seluruh rentang, tanpa rincian per hari, jadi tidak ada grafik harian.
// Persen diambil dari server, tidak dihitung ulang di peramban.

import { ambilKepatuhan } from './admin.js';
import { el } from './dom.js';
import {
  RENTANG_HARI_MAKS,
  formatAngka,
  formatPersen,
  formatTanggalPendek,
  periksaRentang,
  rentangBawaan,
  tanggalHariIni,
} from './format.js';
import { daftarStatus } from './halaman-ringkasan.js';
import { pemuat } from './keadaan.js';
import { pasangPenyegaran } from './penyegar.js';
import { Teks } from './teks.js';

/** Kalimat untuk hasil periksaRentang (validasi sebelum meminta). */
export function pesanRentang(masalah) {
  switch (masalah) {
    case 'format':
      return Teks.rentangFormat;
    case 'urutan':
      return Teks.rentangUrutan;
    case 'terlalu_panjang':
      return Teks.rentangPanjang(RENTANG_HARI_MAKS);
    default:
      return '';
  }
}

/**
 * @param {object} opsi
 * @param {import('./api.js').KlienApi} opsi.klien
 * @param {{saatLepas: Function}} [opsi.siklus] bila ada, data disegarkan
 *   otomatis dengan rentang terakhir yang sah
 * @param {object} [opsi.lingkungan] pengganti pewaktu di tes
 */
export function buatHalamanKepatuhan({ klien, siklus = null, lingkungan }) {
  const hariIni = tanggalHariIni();
  const bawaan = rentangBawaan(hariIni);

  const isianDari = el('input', { type: 'date', id: 'kepatuhan-dari', value: bawaan.dari, max: hariIni, required: true });
  const isianSampai = el('input', { type: 'date', id: 'kepatuhan-sampai', value: bawaan.sampai, max: hariIni, required: true });
  const pesanIsian = el('p', { class: 'pesan-isian', role: 'alert' });
  const tombol = el('button', { type: 'submit', class: 'tombol-utama' }, Teks.tombolTampilkan);
  // Tanpa aria-live: hanya baris "Diperbarui" yang diumumkan.
  const hasil = el('div', { class: 'hasil' });

  // Rentang yang terakhir lolos validasi; dipakai juga oleh Coba lagi.
  let rentang = bawaan;
  let segar = null;
  const muat = pemuat(hasil, () => ambilKepatuhan(klien, rentang), tampilkanKepatuhan, {
    saatBerhasil: () => segar?.tandaiDiperbarui(),
  });
  // Penyegaran memakai `rentang` terakhir yang sah; isian tanggal yang
  // sedang diketik tidak disentuh.
  if (siklus) segar = pasangPenyegaran({ segarkan: () => muat.diam(), siklus, lingkungan });

  const formulir = el(
    'form',
    { class: 'form-rentang', novalidate: true },
    el(
      'div',
      { class: 'baris-tanggal' },
      el('div', { class: 'kolom' }, el('label', { for: 'kepatuhan-dari' }, Teks.labelDari), isianDari),
      el('div', { class: 'kolom' }, el('label', { for: 'kepatuhan-sampai' }, Teks.labelSampai), isianSampai),
    ),
    pesanIsian,
    tombol,
  );

  formulir.addEventListener('submit', (e) => {
    e.preventDefault();
    const dicoba = { dari: isianDari.value, sampai: isianSampai.value };
    const masalah = periksaRentang(dicoba.dari, dicoba.sampai);
    if (masalah) {
      // Tidak ada permintaan ke server untuk rentang yang pasti ditolak,
      // dan hasil rentang sebelumnya disembunyikan.
      pesanIsian.textContent = pesanRentang(masalah);
      muat.kosongkan();
      return;
    }
    pesanIsian.textContent = '';
    rentang = dicoba;
    muat();
  });

  muat();

  return el(
    'div',
    { class: 'halaman-lebar' },
    el('h1', {}, Teks.kepatuhanJudul),
    el('p', { class: 'subjudul' }, Teks.kepatuhanSubjudul),
    segar?.elemen,
    formulir,
    hasil,
  );
}

function tampilkanKepatuhan(data) {
  const judulRentang =
    data.dari === data.sampai
      ? formatTanggalPendek(data.dari)
      : `${formatTanggalPendek(data.dari)} – ${formatTanggalPendek(data.sampai)}`;
  return [
    el('h2', { class: 'judul-hasil' }, judulRentang),
    el(
      'section',
      { class: 'kartu kartu-angka' },
      el('p', { class: 'label-kartu' }, Teks.kepatuhanRentang),
      el('p', { class: 'angka-besar' }, formatPersen(data.persen)),
      el(
        'p',
        { class: 'catatan' },
        data.persen === null ? Teks.tanpaPersen : Teks.penggunaTerhitung(formatAngka(data.jumlahPengguna)),
      ),
    ),
    daftarStatus(data.kejadian, ['diminum', 'dilewati', 'terlewat', 'belum']),
    el('p', { class: 'catatan' }, Teks.satuanJadwal),
    el('p', { class: 'catatan' }, `${Teks.rumusKepatuhan} ${Teks.catatanBelum}`),
  ];
}
