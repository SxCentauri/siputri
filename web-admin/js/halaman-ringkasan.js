// Halaman Ringkasan: angka satu tanggal dari GET /admin/ringkasan.

import { ambilRingkasan } from './admin.js';
import { el, ikon } from './dom.js';
import { formatAngka, formatPersen, formatTanggalPanjang, tanggalHariIni, tanggalSah } from './format.js';
import { Ikon, TampilanStatus, bulatanStatus } from './ikon.js';
import { pemuat } from './keadaan.js';
import { pasangPenyegaran } from './penyegar.js';
import { Teks } from './teks.js';

/** Urutan kartu status: yang perlu perhatian lebih dulu sesudah diminum. */
const URUTAN_STATUS = ['diminum', 'terlewat', 'dilewati', 'belum'];

/**
 * @param {object} opsi
 * @param {import('./api.js').KlienApi} opsi.klien
 * @param {{saatLepas: Function}} [opsi.siklus] bila ada, data disegarkan
 *   otomatis
 * @param {object} [opsi.lingkungan] pengganti pewaktu di tes
 */
export function buatHalamanRingkasan({ klien, siklus = null, lingkungan }) {
  const hariIni = tanggalHariIni();
  const pilihTanggal = el('input', {
    type: 'date',
    id: 'tanggal-ringkasan',
    value: hariIni,
    max: hariIni,
    required: true,
  });
  const pesanIsian = el('p', { class: 'pesan-isian', role: 'alert' });
  // Tanpa aria-live: penyegaran otomatis tidak boleh membuat pembaca layar
  // membacakan ulang seluruh hasil; yang diumumkan hanya baris "Diperbarui".
  const hasil = el('div', { class: 'hasil' });

  let segar = null;
  const muat = pemuat(
    hasil,
    () => ambilRingkasan(klien, pilihTanggal.value),
    (data) => tampilkanRingkasan(data),
    { saatBerhasil: () => segar?.tandaiDiperbarui() },
  );
  if (siklus) segar = pasangPenyegaran({ segarkan: () => muat.diam(), siklus, lingkungan });

  pilihTanggal.addEventListener('change', () => {
    // Pemilih tanggal yang dikosongkan tidak dikirim ke server.
    if (!tanggalSah(pilihTanggal.value)) {
      pesanIsian.textContent = Teks.tanggalKosong;
      muat.kosongkan(); // hasil tanggal sebelumnya tidak boleh tetap tampil
      return;
    }
    pesanIsian.textContent = '';
    muat();
  });

  muat();

  return el(
    'div',
    { class: 'halaman-lebar' },
    el('h1', {}, Teks.ringkasanJudul),
    el('p', { class: 'subjudul' }, Teks.ringkasanSubjudul),
    segar?.elemen,
    el(
      'div',
      { class: 'kolom kolom-tanggal' },
      el('label', { for: 'tanggal-ringkasan' }, Teks.labelTanggal),
      pilihTanggal,
      pesanIsian,
    ),
    hasil,
  );
}

function tampilkanRingkasan(data) {
  const { kejadian } = data;
  const totalKejadian = kejadian.diminum + kejadian.dilewati + kejadian.belum + kejadian.terlewat;

  const bagian = [
    el('h2', { class: 'judul-hasil' }, formatTanggalPanjang(data.tanggal)),
    el(
      'div',
      { class: 'kisi-dua' },
      kartuAngka(Teks.jumlahPengguna, formatAngka(data.jumlahPengguna)),
      kartuAngka(
        Teks.kepatuhanTanggal,
        formatPersen(data.persen),
        data.persen === null ? Teks.tanpaPersen : null,
      ),
    ),
  ];

  if (data.jumlahPengguna === 0) {
    bagian.push(el('p', { class: 'kartu kosong' }, Teks.tanpaPengguna));
  } else {
    bagian.push(kartuSinkron(data.belumSinkron));
    // Data haid hanya sebagai angka; tidak ada daftar nama.
    if (data.sedangHaid !== null) {
      bagian.push(kartuAngka(Teks.sedangHaidTanggal, formatAngka(data.sedangHaid), Teks.sedangHaidCatatan));
    }
    bagian.push(
      el('h2', { class: 'judul-bagian' }, Teks.kejadianJudul),
      totalKejadian === 0
        ? el('p', { class: 'kartu kosong' }, Teks.tanpaKejadian)
        : daftarStatus(kejadian),
      el('p', { class: 'catatan' }, `${Teks.kejadianCatatan} ${Teks.satuanJadwal} ${Teks.catatanBelum}`),
    );
  }
  return bagian;
}

function kartuAngka(label, angka, catatan = null) {
  return el(
    'section',
    { class: 'kartu kartu-angka' },
    el('p', { class: 'label-kartu' }, label),
    el('p', { class: 'angka-besar' }, angka),
    catatan ? el('p', { class: 'catatan' }, catatan) : null,
  );
}

/** Empat status dengan ikon, tulisan, dan jumlahnya. */
export function daftarStatus(kejadian, urutan = URUTAN_STATUS) {
  const daftar = el('ul', { class: 'daftar-status' });
  for (const status of urutan) {
    const t = TampilanStatus[status];
    daftar.append(
      el(
        'li',
        { class: 'baris-status' },
        bulatanStatus(status),
        el('span', { class: 'nama-status' }, t.tulisan),
        el('span', { class: 'jumlah-status' }, formatAngka(kejadian[status])),
      ),
    );
  }
  return daftar;
}

/** Kartu belum sinkron: tanda jelas dengan ikon dan kalimat, bukan warna saja. */
function kartuSinkron(jumlah) {
  const ada = jumlah > 0;
  return el(
    'section',
    { class: `kartu kartu-sinkron${ada ? ' perlu-perhatian' : ''}` },
    el('span', { class: 'bulatan-status bulatan-sinkron' }, ikon(Ikon.sinkron)),
    el(
      'div',
      {},
      el('p', { class: 'label-kartu' }, Teks.sinkronJudul),
      ada
        ? el(
            'p',
            {},
            el('strong', { class: 'angka-sedang' }, formatAngka(jumlah)),
            ' ',
            Teks.labelBelumSinkron,
          )
        : null,
      el('p', { class: 'catatan' }, ada ? Teks.statusMungkinLama : Teks.semuaSinkron),
    ),
  );
}
