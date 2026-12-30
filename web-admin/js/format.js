// Fungsi murni untuk tanggal, angka, persen, dan rentang. Tidak menyentuh
// DOM sehingga bisa dites dengan node --test.

/** Zona "hari ini" di server bila tanggal tidak diisi (docs/05). */
export const ZONA_BAWAAN = 'Asia/Jakarta';

/** Rentang paling panjang, dihitung termasuk tanggal awal dan akhir. */
export const RENTANG_HARI_MAKS = 366;

/** Bawaan halaman Kepatuhan: 7 hari terakhir termasuk hari ini. */
export const RENTANG_HARI_BAWAAN = 7;

const NAMA_BULAN = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];
const NAMA_HARI = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

/** Tanggal hari ini (YYYY-MM-DD) pada zona tertentu, sama dengan server. */
export function tanggalHariIni(sekarang = new Date(), zona = ZONA_BAWAAN) {
  // en-CA menghasilkan bentuk YYYY-MM-DD.
  return new Intl.DateTimeFormat('en-CA', {
    timeZone: zona,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).format(sekarang);
}

/** Benar bila teks berbentuk YYYY-MM-DD dan tanggalnya ada di kalender. */
export function tanggalSah(teks) {
  if (typeof teks !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(teks)) return false;
  const d = keUtc(teks);
  // Bulan 13 menghasilkan tanggal tidak sah; 30 Februari bergeser ke Maret.
  return !Number.isNaN(d.getTime()) && d.toISOString().slice(0, 10) === teks;
}

/** Menggeser tanggal sebanyak n hari (boleh negatif). */
export function geserTanggal(teks, n) {
  const d = keUtc(teks);
  d.setUTCDate(d.getUTCDate() + n);
  return d.toISOString().slice(0, 10);
}

/** Jumlah hari dari `dari` sampai `sampai`, termasuk keduanya. */
export function jumlahHari(dari, sampai) {
  return Math.round((keUtc(sampai) - keUtc(dari)) / 86_400_000) + 1;
}

/** "2026-12-05" menjadi "Sabtu, 5 Desember 2026". */
export function formatTanggalPanjang(teks) {
  if (!tanggalSah(teks)) return teks;
  const d = keUtc(teks);
  return `${NAMA_HARI[d.getUTCDay()]}, ${formatTanggalPendek(teks)}`;
}

/** "2026-12-05" menjadi "5 Desember 2026". */
export function formatTanggalPendek(teks) {
  if (!tanggalSah(teks)) return teks;
  const d = keUtc(teks);
  return `${d.getUTCDate()} ${NAMA_BULAN[d.getUTCMonth()]} ${d.getUTCFullYear()}`;
}

/** Bilangan bulat dengan pemisah ribuan titik: 1234 menjadi "1.234". */
export function formatAngka(n) {
  if (!Number.isFinite(n)) return '–';
  const tanda = n < 0 ? '-' : '';
  return tanda + String(Math.trunc(Math.abs(n))).replace(/\B(?=(\d{3})+(?!\d))/g, '.');
}

/** Persen satu desimal dengan koma: 86.25 menjadi "86,3%". Null menjadi "–". */
export function formatPersen(nilai) {
  if (nilai === null || nilai === undefined || !Number.isFinite(nilai)) return '–';
  return `${(Math.round(nilai * 10) / 10).toFixed(1).replace('.', ',')}%`;
}

/**
 * Kepatuhan = diminum / (diminum + dilewati + terlewat) x 100, satu desimal.
 * "Belum" tidak dihitung. Null bila pembaginya nol (docs/05).
 */
export function hitungPersen({ diminum = 0, dilewati = 0, terlewat = 0 } = {}) {
  const pembagi = diminum + dilewati + terlewat;
  if (pembagi === 0) return null;
  return Math.round((diminum / pembagi) * 1000) / 10;
}

/**
 * Persen dari server bila balasan memuatnya (termasuk null), selain itu
 * dihitung dari jumlah kejadian.
 */
export function persenDari(balasan, jumlah) {
  if (balasan && Object.hasOwn(balasan, 'kepatuhan_persen')) return balasan.kepatuhan_persen;
  return hitungPersen(jumlah);
}

/**
 * Memeriksa rentang sebelum meminta ke server. Mengembalikan null bila
 * sah, atau kunci masalahnya: 'format', 'urutan', 'terlalu_panjang'.
 */
export function periksaRentang(dari, sampai) {
  if (!tanggalSah(dari) || !tanggalSah(sampai)) return 'format';
  if (dari > sampai) return 'urutan';
  if (jumlahHari(dari, sampai) > RENTANG_HARI_MAKS) return 'terlalu_panjang';
  return null;
}

/** Rentang bawaan halaman Kepatuhan: 7 hari terakhir sampai hari ini. */
export function rentangBawaan(hariIni) {
  return { dari: geserTanggal(hariIni, -(RENTANG_HARI_BAWAAN - 1)), sampai: hariIni };
}

function keUtc(teks) {
  return new Date(`${teks}T00:00:00Z`);
}

// ---- Pengguna ----

/** Rentang bawaan riwayat pengguna: 30 hari sampai hari ini (docs/05). */
export const RIWAYAT_HARI_BAWAAN = 30;

/** Rentang bawaan riwayat: 30 hari terakhir termasuk hari ini. */
export function rentangRiwayatBawaan(hariIni) {
  return { dari: geserTanggal(hariIni, -(RIWAYAT_HARI_BAWAAN - 1)), sampai: hariIni };
}

const POLA_UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Benar bila teks berbentuk UUID; id dari alamat diperiksa sebelum dipakai. */
export function idSah(teks) {
  return typeof teks === 'string' && POLA_UUID.test(teks);
}

/**
 * Keterangan satu halaman daftar: nomor urut pertama dan terakhir yang
 * tampil, jumlah halaman, dan apakah ada halaman sebelum atau sesudahnya.
 */
export function infoHalaman({ total, halaman, perHalaman, jumlahData }) {
  const jumlahHalaman = Math.max(1, Math.ceil(total / perHalaman));
  const awal = jumlahData > 0 ? (halaman - 1) * perHalaman + 1 : 0;
  return {
    jumlahHalaman,
    awal,
    akhir: jumlahData > 0 ? awal + jumlahData - 1 : 0,
    adaSebelum: halaman > 1,
    adaSesudah: halaman < jumlahHalaman,
    // Halaman di luar jumlah data (misalnya data berkurang) dibalas kosong.
    diLuarJangkauan: jumlahData === 0 && total > 0,
  };
}

const ZONA_SINGKAT = { 'Asia/Jakarta': 'WIB', 'Asia/Makassar': 'WITA', 'Asia/Jayapura': 'WIT' };

/** Nama zona singkat Indonesia; zona lain ditampilkan apa adanya. */
export function zonaSingkat(zona) {
  return ZONA_SINGKAT[zona] ?? zona;
}

/** Zona untuk dibaca admin: "WIB (Asia/Jakarta)"; zona lain apa adanya. */
export function formatZona(zona) {
  const singkat = ZONA_SINGKAT[zona];
  return singkat ? `${singkat} (${zona})` : zona;
}

/** Nama hari untuk hari_minggu 1 (Senin) sampai 7 (Minggu). */
const HARI_MINGGU = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

/** 1 menjadi "Senin", 7 menjadi "Minggu"; selain 1-7 (termasuk null) null. */
export function namaHariMinggu(n) {
  return Number.isInteger(n) && n >= 1 && n <= 7 ? HARI_MINGGU[n - 1] : null;
}

/** Jam "07:00" ditampilkan apa adanya, sama dengan aplikasi. */
export function formatJam(jam, zona) {
  return zona ? `${jam} ${zonaSingkat(zona)}` : jam;
}

/** Waktu ISO (UTC) menjadi "5 Desember 2026 pukul 14.30 WIB". */
export function formatWaktuWib(iso) {
  const d = new Date(iso);
  if (typeof iso !== 'string' || Number.isNaN(d.getTime())) return '–';
  const bagian = Object.fromEntries(
    new Intl.DateTimeFormat('en-CA', {
      timeZone: ZONA_BAWAAN,
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      hourCycle: 'h23',
    })
      .formatToParts(d)
      .map((p) => [p.type, p.value]),
  );
  const tanggal = `${bagian.year}-${bagian.month}-${bagian.day}`;
  return `${formatTanggalPendek(tanggal)} pukul ${bagian.hour}.${bagian.minute} WIB`;
}

/** Jam, menit, detik WIB untuk "Diperbarui pukul 14.05.09". */
export function formatJamDetikWib(waktu) {
  const d = waktu instanceof Date ? waktu : new Date(waktu);
  if (Number.isNaN(d.getTime())) return '–';
  const bagian = Object.fromEntries(
    new Intl.DateTimeFormat('en-CA', {
      timeZone: ZONA_BAWAAN,
      hour: '2-digit',
      minute: '2-digit',
      second: '2-digit',
      hourCycle: 'h23',
    })
      .formatToParts(d)
      .map((p) => [p.type, p.value]),
  );
  return `${bagian.hour}.${bagian.minute}.${bagian.second}`;
}

/** Selang sejak waktu ISO: "baru saja", "5 menit lalu", "3 jam lalu", "2 hari lalu". */
export function formatSejak(iso, sekarang = new Date()) {
  const d = new Date(iso);
  if (typeof iso !== 'string' || Number.isNaN(d.getTime())) return '';
  const menit = Math.floor((sekarang - d) / 60_000);
  if (menit < 1) return 'baru saja';
  if (menit < 60) return `${menit} menit lalu`;
  const jam = Math.floor(menit / 60);
  if (jam < 24) return `${jam} jam lalu`;
  return `${Math.floor(jam / 24)} hari lalu`;
}

/**
 * Mengelompokkan kejadian riwayat per tanggal: tanggal terbaru di atas,
 * di dalam satu hari urut jam.
 */
export function kelompokkanPerHari(kejadian) {
  const peta = new Map();
  for (const k of kejadian) {
    if (!peta.has(k.tanggal)) peta.set(k.tanggal, []);
    peta.get(k.tanggal).push(k);
  }
  return [...peta.entries()]
    .sort(([a], [b]) => (a < b ? 1 : a > b ? -1 : 0))
    .map(([tanggal, isi]) => ({
      tanggal,
      kejadian: [...isi].sort((a, b) => (a.jam < b.jam ? -1 : a.jam > b.jam ? 1 : 0)),
    }));
}

/**
 * Menunda panggilan sampai tidak ada panggilan baru selama `ms`
 * (pencarian dikirim setelah admin berhenti mengetik).
 */
export function tundaPanggil(f, ms, waktu = globalThis) {
  let penanda = null;
  const tertunda = (...arg) => {
    waktu.clearTimeout(penanda);
    penanda = waktu.setTimeout(() => {
      penanda = null;
      f(...arg);
    }, ms);
  };
  tertunda.batal = () => {
    waktu.clearTimeout(penanda);
    penanda = null;
  };
  return tertunda;
}
