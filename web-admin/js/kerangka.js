// Kerangka setelah masuk: kepala (merek dan Keluar), isi halaman, dan
// navigasi bawah tiga tab. Tab aktif disimpan di alamat (#ringkasan,
// #pengguna, #kepatuhan) sehingga muat ulang dan tombol Kembali tetap di
// tab yang sama. Hak akses tetap diperiksa server di setiap permintaan.

import { el, gantiIsi, ikon } from './dom.js';
import { Ikon } from './ikon.js';
import { samarkanNomorHp } from './nomor-hp.js';
import { buatHalamanKepatuhan } from './halaman-kepatuhan.js';
import { buatHalamanPengguna } from './halaman-pengguna.js';
import { buatHalamanRingkasan } from './halaman-ringkasan.js';
import { Teks } from './teks.js';

export const DaftarTab = Object.freeze([
  { id: 'ringkasan', judul: Teks.tabRingkasan, ikon: Ikon.beranda, buat: buatHalamanRingkasan },
  { id: 'pengguna', judul: Teks.tabPengguna, ikon: Ikon.profil, buat: buatHalamanPengguna },
  { id: 'kepatuhan', judul: Teks.tabKepatuhan, ikon: Ikon.rekap, buat: buatHalamanKepatuhan },
]);

/** Tab dari hash alamat; hash lain atau kosong berarti Ringkasan. */
export function tabDariHash(hash) {
  return ruteDariHash(hash).tab;
}

/**
 * Rute dari hash: tab dan, untuk "#pengguna/<id>", id pengguna apa
 * adanya. Id belum tentu sah; halaman Pengguna memeriksanya sebelum
 * dipakai (bukan UUID = tidak dikirim ke server).
 */
export function ruteDariHash(hash) {
  const [id, ...sisa] = String(hash ?? '').replace(/^#/, '').split('/');
  const tab = DaftarTab.find((t) => t.id === id) ?? DaftarTab[0];
  const idPengguna = tab.id === 'pengguna' && sisa.length > 0 ? decodeURIComponentAman(sisa.join('/')) : null;
  return { tab, idPengguna };
}

function decodeURIComponentAman(teks) {
  try {
    return decodeURIComponent(teks);
  } catch {
    return teks; // bukan id sah; halaman akan menolaknya
  }
}

/**
 * @param {object} opsi
 * @param {import('./api.js').KlienApi} opsi.klien
 * @param {() => void} opsi.saatKeluar
 * @returns {{elemen: HTMLElement, lepas: () => void}} lepas() melepas
 *   pendengar hashchange saat kerangka diganti halaman Masuk.
 */
export function buatKerangka({ klien, saatKeluar }) {
  const isi = el('main', { id: 'isi', class: 'isi-halaman', tabindex: '-1' });
  const tombolTab = new Map();

  // Siklus halaman: pembersih (misalnya penyegar otomatis)
  // dijalankan saat halaman diganti, saat Keluar, dan saat sesi berakhir.
  const siklus = buatSiklus();

  const tombolKeluar = el('button', { type: 'button', class: 'tombol-kedua' }, Teks.tombolKeluar);
  tombolKeluar.addEventListener('click', async () => {
    // Pewaktu berhenti lebih dulu agar tidak ada permintaan selama keluar.
    siklus.bersihkan();
    tombolKeluar.disabled = true;
    tombolKeluar.textContent = Teks.sedangKeluar;
    await klien.keluar();
    saatKeluar();
  });

  const navigasi = el('nav', { class: 'navigasi-bawah', 'aria-label': Teks.navigasiLabel });
  const daftar = el('ul', {});
  for (const tab of DaftarTab) {
    const tautan = el(
      'a',
      { href: `#${tab.id}`, class: 'tab' },
      el('span', { class: 'pil-tab' }, ikon(tab.ikon)),
      el('span', { class: 'label-tab' }, tab.judul),
    );
    tombolTab.set(tab.id, tautan);
    daftar.append(el('li', {}, tautan));
  }
  navigasi.append(daftar);

  // Nomor akun admin sendiri dari balasan masuk, tetap tersamar karena
  // layar bisa terlihat orang lain. Akun lama tanpa nomor: tanpa nomor.
  const nomorAdmin = samarkanNomorHp(klien.sesi.pengguna?.nomorHp) ?? Teks.tanpaNomorHp;

  const elemen = el(
    'div',
    { class: 'kerangka' },
    el(
      'header',
      { class: 'kepala halaman-lebar' },
      el(
        'div',
        { class: 'merek' },
        el('img', { src: 'gambar/logo.svg', alt: '', width: 26, height: 32 }),
        el('span', {}, Teks.judulAplikasi),
      ),
      tombolKeluar,
    ),
    el('p', { class: 'masuk-sebagai halaman-lebar' }, `${Teks.masukSebagai} ${nomorAdmin}`),
    isi,
    navigasi,
  );

  // Ingatan halaman selama kerangka ini hidup (misalnya pencarian dan
  // nomor halaman daftar pengguna). Hanya di memori; hilang saat keluar.
  const ingatan = {};
  let hashSekarang = null;
  function tampilkan(pindahFokus) {
    const { tab, idPengguna } = ruteDariHash(location.hash);
    const kunci = `${tab.id}/${idPengguna ?? ''}`;
    if (kunci === hashSekarang) return;
    hashSekarang = kunci;
    for (const [id, tautan] of tombolTab) {
      if (id === tab.id) tautan.setAttribute('aria-current', 'page');
      else tautan.removeAttribute('aria-current');
    }
    siklus.bersihkan();
    gantiIsi(isi, tab.buat({ klien, ingatan, idPengguna, siklus }));
    document.title = `${tab.judul} · ${Teks.judulAplikasi}`;
    // Pembaca layar dan papan ketik mulai dari isi halaman baru.
    if (pindahFokus) isi.focus({ preventScroll: true });
    window.scrollTo(0, 0);
  }

  const saatHashBerubah = () => tampilkan(true);
  window.addEventListener('hashchange', saatHashBerubah);
  tampilkan(false);

  return {
    elemen,
    lepas: () => {
      window.removeEventListener('hashchange', saatHashBerubah);
      siklus.bersihkan();
    },
  };
}

/**
 * Daftar pembersih halaman yang sedang tampil. saatLepas(f) mendaftarkan;
 * bersihkan() menjalankan semuanya sekali lalu mengosongkan daftar.
 */
export function buatSiklus() {
  let pembersih = [];
  return {
    saatLepas(f) {
      pembersih.push(f);
    },
    bersihkan() {
      const daftar = pembersih;
      pembersih = [];
      for (const f of daftar) f();
    },
    get jumlah() {
      return pembersih.length;
    },
  };
}
