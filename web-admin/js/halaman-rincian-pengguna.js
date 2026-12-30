// Rincian satu pengguna: data dari GET /admin/pengguna/{id},
// lalu riwayat per tanggal dari GET /admin/pengguna/{id}/riwayat.
// Id dari alamat diperiksa (UUID) sebelum dipakai; id yang tidak sah tidak
// pernah dikirim ke server. Tanpa nama asli dan tanpa kode responden.
// Hari minum, jenis kejadian, dan riwayat haid hanya
// ditampilkan: tidak ada tombol ubah atau hapus (admin hanya GET).

import { ambilRincianPengguna, ambilRiwayat } from './admin.js';
import { el, ikon } from './dom.js';
import {
  formatJam,
  formatZona,
  namaHariMinggu,
  formatPersen,
  formatSejak,
  formatTanggalPanjang,
  formatTanggalPendek,
  formatWaktuWib,
  idSah,
  kelompokkanPerHari,
  periksaRentang,
  rentangRiwayatBawaan,
  tanggalHariIni,
} from './format.js';
import { pesanRentang } from './halaman-kepatuhan.js';
import { daftarStatus } from './halaman-ringkasan.js';
import { Ikon, lencanaHaid, pilStatus } from './ikon.js';
import { pemuat } from './keadaan.js';
import { pasangPenyegaran } from './penyegar.js';
import { Teks } from './teks.js';

/**
 * @param {object} opsi
 * @param {import('./api.js').KlienApi} opsi.klien
 * @param {string} opsi.idPengguna id dari alamat, belum diperiksa
 * @param {object} [opsi.siklus] bila ada, rincian dan kejadian disegarkan
 *   otomatis tanpa mengubah rentang tanggal atau lipatan
 * @param {object} [opsi.lingkungan] pengganti pewaktu penyegar di tes
 */
export function buatRincianPengguna({ klien, idPengguna, siklus = null, lingkungan }) {
  const kembali = el(
    'a',
    { href: '#pengguna', class: 'tautan-kembali' },
    ikon(Ikon.kembali, 'ikon ikon-kecil'),
    Teks.kembaliKeDaftar,
  );
  const halaman = el('div', { class: 'halaman-lebar' }, kembali);

  if (!idSah(idPengguna)) {
    halaman.append(
      el('h1', {}, Teks.rincianJudul),
      el('p', { class: 'kartu kosong', role: 'alert' }, Teks.alamatTidakDikenal),
    );
    return halaman;
  }

  const isi = el('div', {});
  const wadahRiwayat = el('div', {});
  // Keadaan tampilan yang bertahan saat rincian disegarkan.
  const lipat = { terbuka: false };
  let segar = null;
  // Riwayat baru dibuat setelah rincian berhasil, agar pengguna yang
  // tidak ditemukan tidak menghasilkan dua pesan galat. Dibuat sekali
  // saja, di luar bagian yang disegarkan, sehingga isian rentang tanggal
  // tidak pernah dibangun ulang.
  let riwayat = null;
  const muat = pemuat(
    isi,
    () => ambilRincianPengguna(klien, idPengguna),
    (data) => {
      if (!riwayat) {
        riwayat = bagianRiwayat(klien, idPengguna, () => segar?.tandaiDiperbarui());
        wadahRiwayat.append(riwayat.elemen);
      }
      return tampilkanRincian(data, lipat);
    },
    { saatBerhasil: () => segar?.tandaiDiperbarui() },
  );
  if (siklus) {
    segar = pasangPenyegaran({
      segarkan: async () => gabungHasil([await muat.diam(), riwayat ? await riwayat.diam() : 'dilewati']),
      siklus,
      lingkungan,
    });
  }
  muat();
  halaman.append(...[segar?.elemen, isi, wadahRiwayat].filter(Boolean));
  return halaman;
}

/** Hasil penyegaran gabungan: berubah bila salah satu berubah. */
export function gabungHasil(daftar) {
  if (daftar.includes('berubah')) return 'berubah';
  if (daftar.includes('sama')) return 'sama';
  return 'dilewati';
}

function tampilkanRincian({ pengguna: p, jadwal, periodeHaid }, lipat) {
  return [
    el('h1', { class: 'nomor-judul' }, p.nomorTersamar ?? Teks.tanpaNomorHpPengguna),
    p.aktif ? null : el('p', { class: 'tanda tanda-nonaktif' }, Teks.nonaktif),
    lencanaHaid(p),
    el(
      'div',
      { class: 'kisi-dua' },
      el(
        'section',
        { class: 'kartu kartu-angka' },
        el('p', { class: 'label-kartu' }, Teks.kepatuhanSejakAwal),
        el('p', { class: 'angka-besar' }, formatPersen(p.persen)),
        p.persen === null ? el('p', { class: 'catatan' }, Teks.tanpaPersen) : null,
      ),
      el(
        'section',
        { class: 'kartu kartu-angka' },
        el('p', { class: 'label-kartu' }, Teks.statusHariIni),
        p.statusHariIni ? pilStatus(p.statusHariIni) : el('p', {}, Teks.tanpaJadwalHariIni),
      ),
    ),
    daftarStatus(p.kepatuhan, ['diminum', 'dilewati', 'terlewat', 'belum']),
    el('p', { class: 'catatan' }, Teks.catatanBelum),
    kartuPengiriman(p),
    el('h2', { class: 'judul-bagian' }, Teks.jadwalJudul),
    daftarJadwal(jadwal, lipat),
    el('p', { class: 'catatan' }, Teks.jadwalCatatanHaid),
    el('h2', { class: 'judul-bagian' }, Teks.haidJudul),
    daftarHaid(periodeHaid, p),
    el('p', { class: 'catatan' }, Teks.haidCatatan),
  ].filter(Boolean);
}

/** Waktu terakhir sinkron, dengan tanda jelas bila lebih dari 24 jam. */
export function kartuPengiriman(p, sekarang = new Date()) {
  const kalimat = p.terakhirSinkron
    ? `${Teks.diterimaPada(formatWaktuWib(p.terakhirSinkron))} (${formatSejak(p.terakhirSinkron, sekarang)})`
    : Teks.belumPernahSinkron;
  return el(
    'section',
    { class: `kartu kartu-sinkron${p.belumSinkron ? ' perlu-perhatian' : ''}` },
    el('span', { class: 'bulatan-status bulatan-sinkron' }, ikon(Ikon.sinkron)),
    el(
      'div',
      {},
      el('p', { class: 'label-kartu' }, Teks.pengirimanData),
      p.belumSinkron ? el('p', {}, el('strong', {}, Teks.tandaBelumSinkron)) : null,
      el('p', { class: 'catatan' }, kalimat),
      p.belumSinkron ? el('p', { class: 'catatan' }, Teks.statusnyaMungkinLama) : null,
    ),
  );
}

/**
 * Hari minum TTD: hari mingguan, jam, zona, masa berlaku. Jadwal
 * yang berjalan atau selesai selalu terlihat; jadwal yang dihapus
 * dilipat di bawahnya (bawaan tertutup). Hanya tampilan: data tidak
 * diubah.
 */
export function daftarJadwal(jadwal, lipat = { terbuka: false }) {
  if (jadwal.length === 0) return el('p', { class: 'kartu kosong' }, Teks.tanpaJadwal);
  const terlihat = jadwal.filter((j) => !j.dihapusPada);
  const dihapus = jadwal.filter((j) => j.dihapusPada);

  const bagian = el(
    'div',
    { class: 'bagian-jadwal' },
    terlihat.length > 0 ? listJadwal(terlihat) : el('p', { class: 'kartu kosong' }, Teks.semuaJadwalDihapus),
  );
  if (dihapus.length > 0) bagian.append(...lipatanDihapus(dihapus, lipat));
  return bagian;
}

/**
 * Tombol buka-tutup dan daftar jadwal yang dihapus. Bawaan tertutup;
 * `lipat.terbuka` menyimpan pilihan admin agar tidak tertutup lagi saat
 * rincian disegarkan.
 */
function lipatanDihapus(dihapus, lipat) {
  const daftar = listJadwal(dihapus, 'daftar-jadwal daftar-jadwal-dihapus');
  daftar.setAttribute('id', 'jadwal-dihapus');
  const tombol = el('button', {
    type: 'button',
    class: 'tombol-kedua tombol-lipat',
    'aria-controls': 'jadwal-dihapus',
    'data-kunci': 'lipat-dihapus',
  });
  function terapkan() {
    tombol.setAttribute('aria-expanded', String(lipat.terbuka));
    tombol.textContent = lipat.terbuka
      ? Teks.sembunyikanJadwalDihapus(dihapus.length)
      : Teks.tampilkanJadwalDihapus(dihapus.length);
    if (lipat.terbuka) daftar.removeAttribute('hidden');
    else daftar.setAttribute('hidden', '');
  }
  tombol.addEventListener('click', () => {
    lipat.terbuka = !lipat.terbuka;
    terapkan();
  });
  terapkan();
  return [tombol, daftar];
}

function listJadwal(jadwal, kelas = 'daftar-jadwal') {
  const daftar = el('ul', { class: kelas });
  for (const j of jadwal) {
    const hari = namaHariMinggu(j.hariMinggu);
    daftar.append(
      el(
        'li',
        { class: 'baris-jadwal' },
        el('strong', { class: 'hari-jadwal' }, hari ? Teks.setiapHari(hari) : Teks.hariBelumDipilih),
        el('strong', { class: 'jam-jadwal' }, formatJam(j.jam, j.zona)),
        el('span', { class: 'catatan' }, Teks.zonaWaktu(formatZona(j.zona))),
        el('span', {}, Teks.jadwalMulai(formatTanggalPendek(j.mulai))),
        el('span', { class: 'catatan' }, keadaanJadwal(j)),
      ),
    );
  }
  return daftar;
}

/**
 * Riwayat haid: mulai, selesai atau "Masih berlangsung", dan lama
 * hari. Untuk periode yang berlangsung, hari ke berapa diambil dari
 * `haid_hari_ke` server (hari ini WIB), tidak dihitung di peramban.
 */
export function daftarHaid(periode, p) {
  if (periode.length === 0) return el('p', { class: 'kartu kosong' }, Teks.tanpaHaid);
  const daftar = el('ul', { class: 'daftar-jadwal daftar-haid' });
  for (const h of periode) {
    const berlangsung = h.selesai === null;
    let lama = h.lamaHari ? Teks.lamaHaid(h.lamaHari) : null;
    if (berlangsung && p.sedangHaid && Number.isInteger(p.haidHariKe)) lama = Teks.haidHariIni(p.haidHariKe);
    daftar.append(
      el(
        'li',
        { class: 'baris-jadwal' },
        el('strong', {}, Teks.haidMulai(formatTanggalPendek(h.mulai))),
        el('span', {}, berlangsung ? Teks.haidBerlangsung : Teks.haidSelesai(formatTanggalPendek(h.selesai))),
        lama ? el('span', { class: 'catatan' }, lama) : null,
      ),
    );
  }
  return daftar;
}

/** Jadwal dihapus, sudah selesai, atau masih berjalan. */
export function keadaanJadwal(j) {
  if (j.dihapusPada) return Teks.jadwalDihapus;
  if (j.selesai) return Teks.jadwalSelesai(formatTanggalPendek(j.selesai));
  return Teks.jadwalAktif;
}

/**
 * Bagian riwayat: rentang dari-sampai (bawaan 30 hari) dan daftar per
 * hari. Mengembalikan {elemen, diam}; diam() menyegarkan dengan rentang
 * terakhir yang sah tanpa menyentuh isian tanggal.
 */
function bagianRiwayat(klien, id, saatBerhasil) {
  const hariIni = tanggalHariIni();
  const bawaan = rentangRiwayatBawaan(hariIni);
  const isianDari = el('input', { type: 'date', id: 'riwayat-dari', value: bawaan.dari, max: hariIni, required: true });
  const isianSampai = el('input', { type: 'date', id: 'riwayat-sampai', value: bawaan.sampai, max: hariIni, required: true });
  const pesanIsian = el('p', { class: 'pesan-isian', role: 'alert' });
  const hasil = el('div', { class: 'hasil' });

  let rentang = bawaan;
  const muat = pemuat(hasil, () => ambilRiwayat(klien, id, rentang), tampilkanRiwayat, { saatBerhasil });

  const formulir = el(
    'form',
    { class: 'form-rentang', novalidate: true },
    el(
      'div',
      { class: 'baris-tanggal' },
      el('div', { class: 'kolom' }, el('label', { for: 'riwayat-dari' }, Teks.labelDari), isianDari),
      el('div', { class: 'kolom' }, el('label', { for: 'riwayat-sampai' }, Teks.labelSampai), isianSampai),
    ),
    pesanIsian,
    el('button', { type: 'submit', class: 'tombol-utama' }, Teks.tombolTampilkan),
  );
  formulir.addEventListener('submit', (e) => {
    e.preventDefault();
    const dicoba = { dari: isianDari.value, sampai: isianSampai.value };
    const masalah = periksaRentang(dicoba.dari, dicoba.sampai);
    if (masalah) {
      // Sama dengan Kepatuhan: tanpa permintaan, hasil lama disembunyikan.
      pesanIsian.textContent = pesanRentang(masalah);
      muat.kosongkan();
      return;
    }
    pesanIsian.textContent = '';
    rentang = dicoba;
    muat();
  });

  muat();

  const elemen = el(
    'section',
    { class: 'bagian-riwayat', 'aria-labelledby': 'judul-riwayat' },
    el('h2', { class: 'judul-bagian', id: 'judul-riwayat' }, Teks.riwayatJudul),
    el('p', { class: 'catatan' }, Teks.riwayatSubjudul),
    formulir,
    hasil,
  );
  return { elemen, diam: () => muat.diam() };
}

function tampilkanRiwayat(data) {
  const ringkas = el(
    'section',
    { class: 'kartu kartu-angka' },
    el('p', { class: 'label-kartu' }, Teks.kepatuhanRiwayat),
    el('p', { class: 'angka-besar' }, formatPersen(data.persen)),
    el(
      'p',
      { class: 'catatan' },
      `${formatTanggalPendek(data.dari)} – ${formatTanggalPendek(data.sampai)}`,
    ),
  );
  if (data.kejadian.length === 0) {
    return [ringkas, el('p', { class: 'kartu kosong' }, Teks.tanpaRiwayat)];
  }
  return [ringkas, daftarPerHari(data.kejadian), el('p', { class: 'catatan' }, Teks.riwayatCatatan)];
}

/** Label jenis kejadian dengan tulisan (bukan warna saja); null bila tidak ada. */
export function labelJenis(jenis) {
  if (jenis === 'mingguan') return el('span', { class: 'pil-jenis' }, Teks.jenisMingguan);
  if (jenis === 'harian') return el('span', { class: 'pil-jenis pil-jenis-haid' }, Teks.jenisHarian);
  return null;
}

/** Riwayat sebagai daftar per hari (terbaru di atas), status dengan ikon dan tulisan. */
export function daftarPerHari(kejadian) {
  const daftar = el('ol', { class: 'daftar-hari' });
  for (const hari of kelompokkanPerHari(kejadian)) {
    const baris = el('ul', { class: 'kejadian-hari' });
    for (const k of hari.kejadian) {
      baris.append(
        el(
          'li',
          { class: 'baris-kejadian' },
          el('span', { class: 'kiri-kejadian' }, el('span', { class: 'jam-kejadian' }, formatJam(k.jam, k.zona)), labelJenis(k.jenis)),
          pilStatus(k.status),
        ),
      );
    }
    daftar.append(el('li', { class: 'kartu hari' }, el('h3', { class: 'judul-hari' }, formatTanggalPanjang(hari.tanggal)), baris));
  }
  return daftar;
}
