// Panggilan endpoint admin yang dipakai halaman (docs/05). Bentuk balasan
// diperiksa di sini, sehingga halaman hanya menerima data yang sudah pasti
// bentuknya. Balasan yang tidak dikenali dianggap galat server.

import { GalatApi, JenisGalat } from './api.js';
import { idSah, persenDari, tanggalSah } from './format.js';
// persenDari hanya dipakai Ringkasan: balasan /admin/ringkasan tidak memuat
// persen. Kepatuhan dan riwayat memakai persen dari server apa adanya.
import { samarkanNomorHp } from './nomor-hp.js';

/**
 * GET /admin/ringkasan?tanggal=
 * Balasan server tidak memuat persen, jadi persen dihitung di sini dari
 * jumlah kejadian (belum tidak dihitung).
 */
export async function ambilRingkasan(klien, tanggal) {
  const data = await klien.minta(`/admin/ringkasan?${new URLSearchParams({ tanggal })}`);
  const kejadian = bacaJumlah(data?.kejadian);
  // sedang_haid hanya angka; server lama tanpa field: null (kartu
  // tidak ditampilkan).
  const sedangHaid = data?.sedang_haid ?? null;
  if (
    !kejadian ||
    !tanggalSah(data.tanggal) ||
    !bilanganCacah(data.jumlah_pengguna) ||
    !bilanganCacah(data.belum_sinkron_24_jam) ||
    !(sedangHaid === null || bilanganCacah(sedangHaid))
  ) {
    throw balasanTidakDikenal();
  }
  return {
    tanggal: data.tanggal,
    kejadian,
    jumlahPengguna: data.jumlah_pengguna,
    belumSinkron: data.belum_sinkron_24_jam,
    sedangHaid,
    persen: persenDari(data, kejadian),
  };
}

/**
 * GET /admin/kepatuhan?dari=&sampai=
 * Persen diambil dari server apa adanya (rumus di docs/02); peramban tidak
 * menghitung ulang.
 */
export async function ambilKepatuhan(klien, { dari, sampai }) {
  const data = await klien.minta(`/admin/kepatuhan?${new URLSearchParams({ dari, sampai })}`);
  const kejadian = bacaJumlah(data?.kejadian);
  if (!kejadian || !bilanganCacah(data.jumlah_pengguna) || !persenServerSah(data)) {
    throw balasanTidakDikenal();
  }
  return {
    dari,
    sampai,
    kejadian,
    jumlahPengguna: data.jumlah_pengguna,
    persen: data.kepatuhan_persen,
  };
}

/** kepatuhan_persen wajib ada: angka, atau null bila pembaginya nol. */
function persenServerSah(data) {
  if (!data || !Object.hasOwn(data, 'kepatuhan_persen')) return false;
  const persen = data.kepatuhan_persen;
  return persen === null || Number.isFinite(persen);
}

/** Jumlah per status: keempat angka wajib ada dan berupa bilangan cacah. */
export function bacaJumlah(j) {
  const kunci = ['diminum', 'dilewati', 'belum', 'terlewat'];
  if (!j || typeof j !== 'object' || !kunci.every((k) => bilanganCacah(j[k]))) return null;
  return { diminum: j.diminum, dilewati: j.dilewati, belum: j.belum, terlewat: j.terlewat };
}

// ---- Pengguna ----

/** Jumlah per halaman daftar pengguna (bawaan server, docs/05). */
export const PER_HALAMAN = 20;

/** Panjang pencarian paling banyak yang diterima server. */
export const CARI_MAKS = 100;

const STATUS = ['diminum', 'dilewati', 'belum', 'terlewat'];

/**
 * GET /admin/pengguna?cari=&halaman=&per_halaman=&sedang_haid=
 * `sedangHaid` true hanya mengirim saringan server; hasilnya tidak
 * disimpan di alamat halaman atau penyimpanan peramban.
 */
export async function ambilDaftarPengguna(klien, { cari = '', halaman = 1, sedangHaid = false } = {}) {
  const q = new URLSearchParams({ halaman: String(halaman), per_halaman: String(PER_HALAMAN) });
  const teks = cari.trim().slice(0, CARI_MAKS);
  if (teks) q.set('cari', teks);
  if (sedangHaid) q.set('sedang_haid', 'true');
  const data = await klien.minta(`/admin/pengguna?${q}`);
  if (
    !Array.isArray(data?.data) ||
    !bilanganCacah(data.total) ||
    !(Number.isInteger(data.halaman) && data.halaman >= 1) ||
    !(Number.isInteger(data.per_halaman) && data.per_halaman >= 1)
  ) {
    throw balasanTidakDikenal();
  }
  const pengguna = data.data.map(bacaPengguna);
  if (pengguna.includes(null)) throw balasanTidakDikenal();
  return { pengguna, total: data.total, halaman: data.halaman, perHalaman: data.per_halaman };
}

/**
 * GET /admin/pengguna/{id}. Id diperiksa lebih dulu agar tidak dikirim
 * apa adanya. Periode haid hanya tanggal dan hanya dibaca.
 */
export async function ambilRincianPengguna(klien, id) {
  if (!idSah(id)) throw new GalatApi(JenisGalat.TIDAK_DITEMUKAN);
  const data = await klien.minta(`/admin/pengguna/${encodeURIComponent(id)}`);
  const pengguna = bacaPengguna(data?.pengguna);
  const jadwal = Array.isArray(data?.jadwal) ? data.jadwal.map(bacaJadwal) : null;
  const periodeHaid = Array.isArray(data?.periode_haid) ? data.periode_haid.map(bacaPeriodeHaid) : null;
  if (!pengguna || !jadwal || jadwal.includes(null) || !periodeHaid || periodeHaid.includes(null)) {
    throw balasanTidakDikenal();
  }
  return { pengguna, jadwal, periodeHaid };
}

/** GET /admin/pengguna/{id}/riwayat?dari=&sampai= */
export async function ambilRiwayat(klien, id, { dari, sampai }) {
  if (!idSah(id)) throw new GalatApi(JenisGalat.TIDAK_DITEMUKAN);
  const q = new URLSearchParams({ dari, sampai });
  const data = await klien.minta(`/admin/pengguna/${encodeURIComponent(id)}/riwayat?${q}`);
  const jumlah = bacaJumlah(data?.jumlah);
  const kejadian = Array.isArray(data?.kejadian) ? data.kejadian.map(bacaKejadian) : null;
  if (!jumlah || !kejadian || kejadian.includes(null) || !persenServerSah(data)) {
    throw balasanTidakDikenal();
  }
  return { dari, sampai, kejadian, jumlah, persen: data.kepatuhan_persen };
}

/**
 * Satu baris pengguna. Hanya kolom yang ditampilkan yang disimpan: nama
 * asli dan kode responden sengaja dibuang,
 * dan nomor HP langsung disamarkan sehingga nomor lengkap tidak pernah
 * ada di memori halaman. `nomorTersamar` null untuk akun lama
 * tanpa nomor. Haid hanya sebagai tanda dan hari ke berapa.
 */
export function bacaPengguna(p) {
  if (!p || typeof p !== 'object') return null;
  const hariIni = bacaJumlah(p.hari_ini);
  const kepatuhan = bacaJumlah(p.kepatuhan);
  const persen = p.kepatuhan_persen;
  if (
    !idSah(p.id) ||
    !(p.nomor_hp === null || typeof p.nomor_hp === 'string') ||
    typeof p.sedang_haid !== 'boolean' ||
    !(p.sedang_haid ? hariKeSah(p.haid_hari_ke) : p.haid_hari_ke === null || p.haid_hari_ke === undefined) ||
    typeof p.aktif !== 'boolean' ||
    typeof p.belum_sinkron !== 'boolean' ||
    !(p.terakhir_sinkron === null || typeof p.terakhir_sinkron === 'string') ||
    !(p.status_hari_ini === null || STATUS.includes(p.status_hari_ini)) ||
    !(persen === null || Number.isFinite(persen)) ||
    !hariIni ||
    !kepatuhan
  ) {
    return null;
  }
  return {
    id: p.id,
    nomorTersamar: samarkanNomorHp(p.nomor_hp),
    sedangHaid: p.sedang_haid,
    haidHariKe: p.sedang_haid ? p.haid_hari_ke : null,
    aktif: p.aktif,
    terakhirSinkron: p.terakhir_sinkron,
    belumSinkron: p.belum_sinkron,
    statusHariIni: p.status_hari_ini,
    hariIni,
    kepatuhan,
    persen,
  };
}

/** Jenis kejadian: mingguan, atau harian pada hari haid yang dihitung. */
export const JENIS_KEJADIAN = ['mingguan', 'harian'];

function bacaJadwal(j) {
  // Kosong berarti jadwal lama tanpa hari (hanya dihitung saat haid).
  const hari = j?.hari_minggu ?? null;
  if (
    !j ||
    !(hari === null || (Number.isInteger(hari) && hari >= 1 && hari <= 7)) ||
    typeof j.id !== 'string' ||
    typeof j.jam !== 'string' ||
    typeof j.zona_waktu !== 'string' ||
    !tanggalSah(j.tanggal_mulai) ||
    !(j.tanggal_selesai === null || tanggalSah(j.tanggal_selesai)) ||
    !(j.dihapus_pada === null || typeof j.dihapus_pada === 'string')
  ) {
    return null;
  }
  return {
    hariMinggu: hari,
    jam: j.jam,
    zona: j.zona_waktu,
    mulai: j.tanggal_mulai,
    selesai: j.tanggal_selesai,
    dihapusPada: j.dihapus_pada,
  };
}

/** Satu periode haid: mulai, selesai (null = masih berlangsung), lama hari. */
export function bacaPeriodeHaid(h) {
  if (
    !h ||
    !tanggalSah(h.mulai) ||
    !(h.selesai === null || tanggalSah(h.selesai)) ||
    !(h.lama_hari === null || (Number.isInteger(h.lama_hari) && h.lama_hari >= 1))
  ) {
    return null;
  }
  return { mulai: h.mulai, selesai: h.selesai, lamaHari: h.lama_hari };
}

function bacaKejadian(k) {
  // Server versi lama tidak mengirim jenis: tampil tanpa label.
  const jenis = k?.jenis ?? null;
  if (
    !k ||
    !(jenis === null || JENIS_KEJADIAN.includes(jenis)) ||
    !tanggalSah(k.tanggal) ||
    typeof k.jam !== 'string' ||
    typeof k.zona_waktu !== 'string' ||
    !STATUS.includes(k.status)
  ) {
    return null;
  }
  return { tanggal: k.tanggal, jam: k.jam, zona: k.zona_waktu, status: k.status, jenis };
}

function hariKeSah(n) {
  return Number.isInteger(n) && n >= 1;
}

function bilanganCacah(n) {
  return Number.isInteger(n) && n >= 0;
}

function balasanTidakDikenal() {
  return new GalatApi(JenisGalat.SERVER, { status: 200 });
}
