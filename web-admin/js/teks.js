// Semua teks yang tampil di website admin, bahasa Indonesia sederhana
// (docs/06). Pesan server tidak ditampilkan apa adanya.

import { JenisGalat } from './api.js';

export const Teks = Object.freeze({
  judulAplikasi: 'SIPUTRI Admin',
  masukJudul: 'Masuk admin',
  masukSubjudul: 'Pantau pencatatan minum TTD responden.',
  nomorHp: 'Nomor HP',
  contohNomorHp: '0812 3456 7890',
  petunjukNomorHp: 'Boleh diawali 0812, 812, atau +62 812.',
  nomorHpTidakSah: 'Nomor HP belum benar. Contoh: 0812 3456 7890.',
  tanpaNomorHp: 'akun tanpa nomor HP',
  kataSandi: 'Kata sandi',
  tampilkanSandi: 'Tampilkan',
  sembunyikanSandi: 'Sembunyikan',
  labelTampilkanSandi: 'Tampilkan kata sandi',
  labelSembunyikanSandi: 'Sembunyikan kata sandi',
  tombolMasuk: 'Masuk',
  sedangMasuk: 'Sedang masuk…',
  isiNomorDanSandi: 'Isi nomor HP dan kata sandi.',
  memuatSesi: 'Memeriksa sesi…',

  // Navigasi bawah
  navigasiLabel: 'Menu utama',
  tabRingkasan: 'Ringkasan',
  tabPengguna: 'Pengguna',
  tabKepatuhan: 'Kepatuhan',

  // Status kejadian, sama dengan aplikasi (docs/06)
  statusDiminum: 'Sudah minum',
  statusTerlewat: 'Terlewat',
  statusDilewati: 'Dilewati',
  statusBelum: 'Belum',

  // Keadaan bersama
  memuatData: 'Memuat data…',
  cobaLagi: 'Coba lagi',
  catatanBelum: '"Belum" tidak ikut dihitung dalam kepatuhan.',
  tombolSegarkan: 'Segarkan',
  /** @param {string} jam */
  diperbaruiPukul: (jam) => `Diperbarui pukul ${jam} WIB`,
  belumBisaMemperbarui: 'Belum bisa memperbarui. Mencoba lagi.',

  ringkasanJudul: 'Ringkasan',
  ringkasanSubjudul: 'Pencatatan minum semua responden pada satu tanggal.',
  labelTanggal: 'Tanggal',
  jumlahPengguna: 'Pengguna terdaftar',
  kepatuhanTanggal: 'Kepatuhan pada tanggal ini',
  kejadianJudul: 'Jadwal minum pada tanggal ini',
  kejadianCatatan: 'Dihitung per jadwal minum, bukan per orang.',
  satuanJadwal:
    'Satu jadwal minum: sekali seminggu pada hari minum di luar haid, atau setiap hari saat haid (dihitung sejak haid dicatat).',
  sedangHaidTanggal: 'Sedang haid pada tanggal ini',
  sedangHaidCatatan: 'Jumlah pengguna, hanya angka.',
  tanpaPersen: 'Belum ada jadwal yang bisa dihitung.',
  tanpaPengguna: 'Belum ada pengguna yang mendaftar.',
  tanpaKejadian: 'Tidak ada jadwal minum pada tanggal ini.',
  sinkronJudul: 'Pengiriman data dari HP',
  labelBelumSinkron: 'pengguna belum mengirim data lebih dari 24 jam (atau belum pernah).',
  statusMungkinLama: 'Status mereka mungkin belum terbaru.', // Ringkasan: banyak pengguna
  statusnyaMungkinLama: 'Statusnya mungkin belum terbaru.', // rincian: satu pengguna
  semuaSinkron: 'Semua pengguna mengirim data dalam 24 jam terakhir.',

  penggunaJudul: 'Pengguna',
  penggunaSubjudul: 'Nomor HP ditampilkan tersamar. Nama asli tidak ditampilkan.',
  labelCari: 'Cari nomor HP',
  petunjukCari: 'Ketik sebagian nomor, misalnya 0812 atau 7890. Hasil muncul sendiri setelah berhenti mengetik.',
  saringHaid: 'Hanya yang sedang haid hari ini',
  tanpaPenggunaHaid: 'Tidak ada pengguna yang sedang haid hari ini.',
  /** @param {number | null} n */
  sedangHaidHariKe: (n) => (Number.isInteger(n) ? `Sedang haid · hari ke-${n}` : 'Sedang haid'),
  haidLewatBatas: 'Lebih dari 31 hari: mungkin lupa ditandai selesai.',
  tanpaNomorHpPengguna: 'Tanpa nomor HP (akun lama)',
  /** @param {string} awal @param {string} akhir @param {string} total */
  infoHalaman: (awal, akhir, total) => `Menampilkan ${awal}–${akhir} dari ${total} pengguna`,
  /** @param {number} h @param {number} n */
  halamanKe: (h, n) => `Halaman ${h} dari ${n}`,
  sebelumnya: 'Sebelumnya',
  berikutnya: 'Berikutnya',
  labelSebelumnya: 'Halaman sebelumnya',
  labelBerikutnya: 'Halaman berikutnya',
  navigasiHalaman: 'Halaman daftar pengguna',
  keHalamanPertama: 'Ke halaman pertama',
  halamanKosong: 'Halaman ini sudah kosong.',
  tanpaPenggunaCari: 'Tidak ada pengguna yang cocok dengan pencarian ini.',
  statusHariIni: 'Hari ini',
  tanpaJadwalHariIni: 'Tidak ada jadwal hari ini',
  kepatuhanSejakAwal: 'Kepatuhan sejak awal',
  nonaktif: 'Nonaktif',
  belumPernahSinkron: 'Belum pernah mengirim data',
  /** @param {string} sejak */
  sinkronLama: (sejak) => `Data terakhir diterima ${sejak}`,
  /** @param {string} sejak */
  sinkronTerakhir: (sejak) => `Data terakhir ${sejak}`,
  tandaBelumSinkron: 'Belum mengirim data lebih dari 24 jam',
  bukaRincian: 'Lihat rincian',

  kembaliKeDaftar: 'Kembali ke daftar',
  alamatTidakDikenal: 'Alamat pengguna ini tidak dikenal. Kembali ke daftar lalu pilih pengguna lagi.',
  rincianJudul: 'Rincian pengguna',
  pengirimanData: 'Pengiriman data dari HP',
  /** @param {string} waktu */
  diterimaPada: (waktu) => `Diterima ${waktu}.`,
  jadwalJudul: 'Hari minum TTD',
  tanpaJadwal: 'Pengguna ini belum punya jadwal.',
  /** @param {string} hari */
  setiapHari: (hari) => `Setiap ${hari}`,
  hariBelumDipilih: 'Hari belum dipilih',
  semuaJadwalDihapus: 'Semua jadwal pengguna ini sudah dihapus.',
  /** @param {number} n */
  tampilkanJadwalDihapus: (n) => `Tampilkan jadwal yang dihapus (${n})`,
  /** @param {number} n */
  sembunyikanJadwalDihapus: (n) => `Sembunyikan jadwal yang dihapus (${n})`,
  /** @param {string} zona */
  zonaWaktu: (zona) => `Zona waktu ${zona}`,
  jadwalCatatanHaid:
    'Di luar haid, TTD diminum sekali seminggu pada hari minum. Saat haid, setiap hari pada jam yang sama, dihitung sejak haid dicatat. Jadwal tanpa hari hanya dihitung saat haid.',
  jenisMingguan: 'Mingguan',
  jenisHarian: 'Saat haid',
  haidJudul: 'Riwayat haid',
  haidCatatan: 'Hanya tanggal yang dicatat responden di aplikasi. Data ini hanya untuk dilihat.',
  tanpaHaid: 'Belum ada catatan haid.',
  /** @param {string} t */
  haidMulai: (t) => `Mulai ${t}`,
  /** @param {string} t */
  haidSelesai: (t) => `Selesai ${t}`,
  haidBerlangsung: 'Masih berlangsung',
  /** @param {number} n */
  lamaHaid: (n) => `${n} hari`,
  /** @param {number} n */
  haidHariIni: (n) => `Hari ke-${n} hari ini`,
  /** @param {string} t */
  jadwalMulai: (t) => `Mulai ${t}`,
  /** @param {string} t */
  jadwalSelesai: (t) => `Selesai ${t}`,
  jadwalAktif: 'Berjalan',
  jadwalDihapus: 'Dihapus (tidak dihitung)',
  riwayatJudul: 'Kejadian jadwal',
  riwayatSubjudul: 'Bawaan 30 hari terakhir.',
  kepatuhanRiwayat: 'Kepatuhan pada rentang ini',
  tanpaRiwayat: 'Tidak ada jadwal minum pada rentang ini.',
  riwayatCatatan:
    'Mingguan: hari minum di luar haid. Saat haid: setiap hari selama haid. Jam memakai zona jadwal. Jadwal yang dihapus tidak ditampilkan dan tidak dihitung.',

  kepatuhanJudul: 'Kepatuhan',
  kepatuhanSubjudul: 'Kepatuhan semua responden pada rentang tanggal.',
  labelDari: 'Dari',
  labelSampai: 'Sampai',
  tombolTampilkan: 'Tampilkan',
  kepatuhanRentang: 'Kepatuhan keseluruhan',
  /** @param {number} n */
  penggunaTerhitung: (n) => `dari ${n} pengguna yang punya jadwal terhitung`,
  rumusKepatuhan: 'Sudah minum dibagi (Sudah minum + Dilewati + Terlewat), dihitung oleh server.',
  rentangFormat: 'Isi tanggal Dari dan Sampai dengan lengkap.',
  rentangUrutan: 'Tanggal Dari tidak boleh sesudah tanggal Sampai.',
  /** @param {number} maks */
  rentangPanjang: (maks) => `Rentang paling panjang ${maks} hari. Persempit tanggalnya.`,
  tanggalKosong: 'Pilih tanggal dengan lengkap.',

  masukSebagai: 'Masuk sebagai',
  tombolKeluar: 'Keluar',
  sedangKeluar: 'Sedang keluar…',
  sudahKeluar: 'Sudah keluar. Sampai jumpa.',
});

/** Kalimat untuk GalatApi, dipilih dari jenisnya (docs/05, docs/06). */
export function pesanGalat(galat) {
  switch (galat?.jenis) {
    case JenisGalat.KREDENSIAL:
      return 'Nomor HP atau kata sandi tidak cocok. Coba lagi.';
    case JenisGalat.BUKAN_ADMIN:
      return 'Akun ini bukan akun admin. Website ini hanya untuk pengelola SIPUTRI; responden memakai aplikasi di HP.';
    case JenisGalat.TERLALU_BANYAK:
      return galat.tungguDetik
        ? `Terlalu banyak percobaan. Coba lagi dalam ${galat.tungguDetik} detik.`
        : 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
    case JenisGalat.JARINGAN:
      return 'Tidak dapat terhubung ke server. Periksa koneksi internet lalu coba lagi.';
    case JenisGalat.SESI_BERAKHIR:
      return 'Sesi berakhir. Silakan masuk lagi.';
    case JenisGalat.VALIDASI:
      // 400 dari /auth/masuk hanya tentang bentuk nomor (docs/05).
      return 'Nomor HP belum benar. Contoh: 0812 3456 7890.';
    case JenisGalat.DILARANG:
      return 'Akun ini tidak punya akses ke halaman ini.';
    default:
      return 'Terjadi kesalahan di server. Coba lagi nanti.';
  }
}

/**
 * Kalimat galat untuk halaman data (Ringkasan, Kepatuhan). Berbeda dengan
 * halaman Masuk: 400 berarti isian tanggal ditolak, 403 berarti akun ini
 * bukan admin lagi.
 */
export function pesanGalatData(galat) {
  switch (galat?.jenis) {
    case JenisGalat.VALIDASI:
      return 'Tanggal yang dipilih tidak bisa dipakai. Periksa lagi tanggalnya.';
    case JenisGalat.DILARANG:
      return 'Akun ini tidak punya akses ke data admin. Keluar lalu masuk dengan akun admin.';
    case JenisGalat.TIDAK_DITEMUKAN:
      return 'Pengguna tidak ditemukan. Kembali ke daftar lalu pilih lagi.';
    default:
      return pesanGalat(galat);
  }
}
