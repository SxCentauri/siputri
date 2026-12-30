// Titik masuk website admin: memilih halaman Masuk atau kerangka admin
// (Ringkasan, Pengguna, Kepatuhan).

import { JenisGalat, KlienApi } from './api.js';
import { el, gantiIsi } from './dom.js';
import { buatHalamanMasuk } from './halaman-masuk.js';
import { buatKerangka } from './kerangka.js';
import { Sesi, penyimpananSesiPeramban } from './sesi.js';
import { Teks, pesanGalat } from './teks.js';

const wadah = document.getElementById('aplikasi');
const sesi = new Sesi(penyimpananSesiPeramban());
const klien = new KlienApi({
  sesi,
  // Token ditolak server di tengah pemakaian: kembali ke Masuk.
  saatSesiBerakhir: () => tampilkanMasuk(pesanGalat({ jenis: JenisGalat.SESI_BERAKHIR })),
});

// Kerangka yang sedang tampil, agar pendengarnya dilepas saat keluar.
let kerangka = null;

function lepasKerangka() {
  kerangka?.lepas();
  kerangka = null;
}

/**
 * @param {string} [pesanAwal] galat (gaya galat, role=alert)
 * @param {string} [pesanInfo] keterangan netral (role=status)
 */
function tampilkanMasuk(pesanAwal, pesanInfo) {
  lepasKerangka();
  gantiIsi(wadah, buatHalamanMasuk({ klien, saatBerhasil: tampilkanAdmin, pesanAwal, pesanInfo }));
  document.title = `${Teks.masukJudul} · ${Teks.judulAplikasi}`;
  document.getElementById('nomor-hp')?.focus();
}

function tampilkanAdmin() {
  lepasKerangka();
  kerangka = buatKerangka({ klien, saatKeluar: () => tampilkanMasuk(undefined, Teks.sudahKeluar) });
  gantiIsi(wadah, kerangka.elemen);
}

async function mulai() {
  if (!sesi.refreshToken) {
    tampilkanMasuk();
    return;
  }
  // Halaman dimuat ulang dalam tab yang sama: access token hilang dari
  // memori, minta yang baru lewat refresh token.
  gantiIsi(wadah, el('p', { class: 'memuat', role: 'status' }, Teks.memuatSesi));
  try {
    await klien.pulihkan();
    tampilkanAdmin();
  } catch (galat) {
    // Sesi berakhir sudah menampilkan Masuk lewat saatSesiBerakhir.
    if (galat?.jenis !== JenisGalat.SESI_BERAKHIR) tampilkanMasuk(pesanGalat(galat));
  }
}

mulai();
