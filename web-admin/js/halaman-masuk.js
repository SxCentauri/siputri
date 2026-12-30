// Halaman Masuk: nomor HP dan kata sandi, hanya untuk akun admin.
// Nomor dinormalkan ke +628... di sini (nomor-hp.js) sebelum dikirim.

import { JenisGalat } from './api.js';
import { el } from './dom.js';
import { PANJANG_ISIAN_MAKS, normalkanNomorHp } from './nomor-hp.js';
import { Teks, pesanGalat } from './teks.js';

/**
 * @param {object} opsi
 * @param {import('./api.js').KlienApi} opsi.klien
 * @param {() => void} opsi.saatBerhasil
 * @param {string} [opsi.pesanAwal] galat, mis. "Sesi berakhir..."
 * @param {string} [opsi.pesanInfo] keterangan netral, mis. "Sudah keluar..."
 * @param {(f: () => void) => void} [opsi.nanti] penunda (diganti di tes)
 */
export function buatHalamanMasuk({ klien, saatBerhasil, pesanAwal, pesanInfo, nanti = (f) => setTimeout(f, 0) }) {
  // Kolom tanpa atribut name dan form dengan method post: bila skrip gagal
  // dan form terkirim biasa, kata sandi tidak pernah masuk alamat URL.
  // CSP form-action 'none' juga menahan pengiriman itu.
  const kolomNomor = el('input', {
    id: 'nomor-hp',
    type: 'tel',
    autocomplete: 'username',
    inputmode: 'tel',
    autocapitalize: 'none',
    spellcheck: 'false',
    placeholder: Teks.contohNomorHp,
    required: true,
    maxlength: PANJANG_ISIAN_MAKS,
    'aria-describedby': 'petunjuk-nomor',
  });
  const kolomSandi = el('input', {
    id: 'kata-sandi',
    type: 'password',
    autocomplete: 'current-password',
    required: true,
    maxlength: 200,
  });
  const tombolLihat = el(
    'button',
    {
      type: 'button',
      class: 'tombol-teks tombol-lihat',
      'aria-controls': 'kata-sandi',
      'aria-label': Teks.labelTampilkanSandi,
    },
    Teks.tampilkanSandi,
  );
  const pesan = el('p', { class: 'pesan-galat', role: 'alert', id: 'pesan-masuk' });
  // Keterangan netral (bukan galat), misalnya sesudah keluar. role=status
  // dibacakan pembaca layar tanpa menyela seperti alert.
  const info = el('p', { class: 'pesan-info', role: 'status', id: 'info-masuk', hidden: true });
  const tombolMasuk = el('button', { type: 'submit', class: 'tombol-utama' }, Teks.tombolMasuk);

  tombolLihat.addEventListener('click', () => {
    const tampil = kolomSandi.type === 'password';
    kolomSandi.type = tampil ? 'text' : 'password';
    tombolLihat.textContent = tampil ? Teks.sembunyikanSandi : Teks.tampilkanSandi;
    tombolLihat.setAttribute(
      'aria-label',
      tampil ? Teks.labelSembunyikanSandi : Teks.labelTampilkanSandi,
    );
  });

  const form = el(
    'form',
    { class: 'kartu form-masuk', method: 'post', novalidate: true, 'aria-describedby': 'pesan-masuk' },
    el(
      'div',
      { class: 'kolom' },
      el('label', { for: 'nomor-hp' }, Teks.nomorHp),
      kolomNomor,
      el('p', { class: 'catatan', id: 'petunjuk-nomor' }, Teks.petunjukNomorHp),
    ),
    el(
      'div',
      { class: 'kolom' },
      el('label', { for: 'kata-sandi' }, Teks.kataSandi),
      el('div', { class: 'kolom-sandi' }, kolomSandi, tombolLihat),
    ),
    pesan,
    tombolMasuk,
  );

  function tampilkanPesan(teks) {
    pesan.textContent = teks ?? '';
    pesan.hidden = !teks;
  }
  tampilkanPesan(pesanAwal);

  function tampilkanInfo(teks) {
    info.textContent = teks ?? '';
    if (teks) info.removeAttribute('hidden');
    else info.setAttribute('hidden', '');
  }
  // Diisi sesudah halaman terpasang: wilayah status yang sudah ada di
  // halaman lebih andal diumumkan pembaca layar daripada yang lahir berisi.
  if (pesanInfo) nanti(() => tampilkanInfo(pesanInfo));

  let sedangBerjalan = false;
  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    if (sedangBerjalan) return;
    tampilkanInfo('');

    const isianNomor = kolomNomor.value.trim();
    const sandi = kolomSandi.value;
    if (!isianNomor || !sandi) {
      tampilkanPesan(Teks.isiNomorDanSandi);
      (isianNomor ? kolomSandi : kolomNomor).focus();
      return;
    }
    // Nomor yang bentuknya pasti salah tidak dikirim ke server. Pesan ini
    // hanya tentang bentuk nomor, jadi tidak membocorkan akun terdaftar.
    const nomorHp = normalkanNomorHp(isianNomor);
    if (!nomorHp) {
      tampilkanPesan(Teks.nomorHpTidakSah);
      kolomNomor.focus();
      return;
    }

    sedangBerjalan = true;
    tombolMasuk.disabled = true;
    tombolMasuk.textContent = Teks.sedangMasuk;
    tampilkanPesan('');
    try {
      await klien.masuk(nomorHp, sandi);
      kolomSandi.value = '';
      saatBerhasil();
    } catch (galat) {
      tampilkanPesan(pesanGalat(galat));
      if (galat?.jenis === JenisGalat.KREDENSIAL || galat?.jenis === JenisGalat.BUKAN_ADMIN) {
        kolomSandi.value = '';
        kolomSandi.focus();
      }
    } finally {
      sedangBerjalan = false;
      tombolMasuk.disabled = false;
      tombolMasuk.textContent = Teks.tombolMasuk;
    }
  });

  return el(
    'main',
    { class: 'halaman halaman-masuk' },
    el(
      'div',
      { class: 'merek' },
      el('img', { src: 'gambar/logo.svg', alt: '', width: 26, height: 32 }),
      el('span', {}, Teks.judulAplikasi),
    ),
    el('h1', {}, Teks.masukJudul),
    el('p', { class: 'subjudul' }, Teks.masukSubjudul),
    info,
    form,
  );
}
