// Klien API website admin: satu pintu untuk semua panggilan ke server.
//
// Aturan penyegaran token (docs/05):
// - Penyegaran berjalan satu per satu (single-flight). Semua permintaan
//   yang kena 401 menunggu penyegaran yang sama.
// - Server mengganti refresh token setiap dipakai (rotation) dan mencabut
//   semua sesi bila token lama dipakai lagi (reuse detection). Karena itu
//   refresh token baru disimpan sebelum dipakai, dan token lama tidak
//   pernah dikirim dua kali dari tab ini.
// - Setiap permintaan diulang paling banyak sekali.
// - Penyegaran yang dibalas 401 mengakhiri sesi. Jaringan putus tidak
//   menghapus token, agar admin bisa mencoba lagi.
//
// Pesan dari server tidak ditampilkan apa adanya; yang dilempar
// adalah GalatApi dengan `jenis`, lalu halaman memilih kalimatnya.
// Tidak ada console.log: token dan data tidak boleh masuk konsol.

import { ALAMAT_API, BATAS_WAKTU_MS } from './konfigurasi.js';

export const JenisGalat = Object.freeze({
  JARINGAN: 'jaringan',
  KREDENSIAL: 'kredensial', // 401 dari /auth/masuk
  BUKAN_ADMIN: 'bukan_admin',
  SESI_BERAKHIR: 'sesi_berakhir',
  TERLALU_BANYAK: 'terlalu_banyak', // 429
  VALIDASI: 'validasi', // 400
  DILARANG: 'dilarang', // 403
  TIDAK_DITEMUKAN: 'tidak_ditemukan', // 404
  SERVER: 'server', // 5xx atau balasan yang tidak dikenali
});

export class GalatApi extends Error {
  /**
   * @param {string} jenis salah satu nilai JenisGalat
   * @param {{status?: number, tungguDetik?: number | null}} [rincian]
   */
  constructor(jenis, { status = 0, tungguDetik = null } = {}) {
    super(jenis);
    this.name = 'GalatApi';
    this.jenis = jenis;
    this.status = status;
    // Lama tunggu dari header Retry-After pada balasan 429, bila ada.
    this.tungguDetik = tungguDetik;
  }
}

const PERAN_ADMIN = 'admin';

export class KlienApi {
  /**
   * @param {object} opsi
   * @param {import('./sesi.js').Sesi} opsi.sesi
   * @param {string} [opsi.alamatDasar] alamat backend tanpa /api/v1
   * @param {typeof fetch} [opsi.fetch] diganti tiruan di tes
   * @param {number} [opsi.batasWaktuMs]
   * @param {() => void} [opsi.saatSesiBerakhir] dipanggil sekali setiap
   *   sesi diakhiri karena token ditolak server
   */
  constructor({
    sesi,
    alamatDasar = ALAMAT_API,
    fetch: ambil = (...a) => globalThis.fetch(...a),
    batasWaktuMs = BATAS_WAKTU_MS,
    saatSesiBerakhir = () => {},
  }) {
    this.sesi = sesi;
    this.alamatDasar = alamatDasar.replace(/\/+$/, '');
    this.ambil = ambil;
    this.batasWaktuMs = batasWaktuMs;
    this.saatSesiBerakhir = saatSesiBerakhir;
    /** @type {Promise<void> | null} */
    this.penyegaranBerjalan = null;
  }

  /**
   * Masuk dengan nomor HP dan kata sandi. `nomorHp` sudah dalam
   * bentuk E.164 (+628..., lihat nomor-hp.js). Hanya akun admin yang
   * diterima: akun lain ditolak, refresh token-nya langsung dicabut di
   * server, dan tidak ada token yang disimpan.
   */
  async masuk(nomorHp, kataSandi) {
    const r = await this.kirim('/auth/masuk', {
      metode: 'POST',
      isi: { nomor_hp: nomorHp, kata_sandi: kataSandi },
    });
    if (r.status !== 200) throw galatDari(r, { masuk: true });

    const hasil = bacaHasilMasuk(r.data);
    if (!hasil) throw new GalatApi(JenisGalat.SERVER, { status: r.status });
    if (hasil.pengguna.peran !== PERAN_ADMIN) {
      await this.cabutDiam(hasil.refreshToken);
      throw new GalatApi(JenisGalat.BUKAN_ADMIN, { status: r.status });
    }
    this.sesi.simpan(hasil);
    return this.sesi.pengguna;
  }

  /**
   * Dipakai saat halaman dibuka: bila ada refresh token di sessionStorage,
   * minta access token baru. Hasil false berarti belum ada sesi.
   */
  async pulihkan() {
    if (!this.sesi.refreshToken) return false;
    await this.segarkan();
    return true;
  }

  /**
   * Keluar: token di peramban dihapus lebih dulu, lalu refresh token
   * dicabut di server. Kegagalan jaringan tidak menghalangi keluar.
   */
  async keluar() {
    const rt = this.sesi.refreshToken;
    this.sesi.hapus();
    if (rt) await this.cabutDiam(rt);
  }

  /** Penyegaran satu per satu: pemanggil bersamaan berbagi janji yang sama. */
  segarkan() {
    if (!this.penyegaranBerjalan) {
      this.penyegaranBerjalan = this.segarkanSekali().finally(() => {
        this.penyegaranBerjalan = null;
      });
    }
    return this.penyegaranBerjalan;
  }

  async segarkanSekali() {
    const rt = this.sesi.refreshToken;
    if (!rt) {
      this.akhiriSesi();
      throw new GalatApi(JenisGalat.SESI_BERAKHIR);
    }
    // Galat jaringan dilempar dari kirim() tanpa menyentuh token.
    const r = await this.kirim('/auth/segarkan', {
      metode: 'POST',
      isi: { refresh_token: rt },
    });

    if (r.status === 200) {
      const hasil = bacaHasilMasuk(r.data);
      if (!hasil) throw new GalatApi(JenisGalat.SERVER, { status: r.status });
      if (hasil.pengguna.peran !== PERAN_ADMIN) {
        // Peran berubah sejak masuk: jangan simpan token baru.
        await this.cabutDiam(hasil.refreshToken);
        this.akhiriSesi();
        throw new GalatApi(JenisGalat.BUKAN_ADMIN, { status: r.status });
      }
      this.sesi.simpan(hasil);
      return;
    }
    if (r.status === 401) {
      this.akhiriSesi();
      throw new GalatApi(JenisGalat.SESI_BERAKHIR, { status: r.status });
    }
    // 429 atau 5xx: token tetap, admin bisa mencoba lagi.
    throw galatDari(r);
  }

  /**
   * Permintaan bertoken ke API, mis. minta('/admin/ringkasan').
   * Mengembalikan isi JSON balasan 2xx.
   */
  async minta(jalur, { metode = 'GET', isi } = {}) {
    if (!this.sesi.accessToken) await this.segarkan();

    const dipakai = this.sesi.accessToken;
    let r = await this.kirim(jalur, { metode, isi, accessToken: dipakai });

    if (r.status === 401) {
      // Bila token sudah diganti permintaan lain selama menunggu, cukup
      // ulangi dengan token itu tanpa menyegarkan lagi.
      if (!this.sesi.accessToken || this.sesi.accessToken === dipakai) {
        await this.segarkan();
      }
      r = await this.kirim(jalur, {
        metode,
        isi,
        accessToken: this.sesi.accessToken,
      });
      if (r.status === 401) {
        this.akhiriSesi();
        throw new GalatApi(JenisGalat.SESI_BERAKHIR, { status: r.status });
      }
    }
    if (r.status >= 200 && r.status < 300) return r.data;
    throw galatDari(r);
  }

  /** Mencabut refresh token di server tanpa melempar galat. */
  async cabutDiam(refreshToken) {
    try {
      await this.kirim('/auth/keluar', {
        metode: 'POST',
        isi: { refresh_token: refreshToken },
      });
    } catch {
      // Jaringan putus: token akan kedaluwarsa sendiri di server.
    }
  }

  akhiriSesi() {
    this.sesi.hapus();
    this.saatSesiBerakhir();
  }

  /**
   * Satu permintaan HTTP. Mengembalikan {status, data, retryAfter} untuk
   * balasan apa pun dari server; melempar GalatApi JARINGAN bila server
   * tidak terjangkau atau melewati batas waktu.
   */
  async kirim(jalur, { metode = 'GET', isi, accessToken } = {}) {
    const header = { Accept: 'application/json' };
    if (isi !== undefined) header['Content-Type'] = 'application/json';
    if (accessToken) header.Authorization = `Bearer ${accessToken}`;

    const pembatal = new AbortController();
    const pengatur = setTimeout(() => pembatal.abort(), this.batasWaktuMs);
    let res;
    try {
      res = await this.ambil(`${this.alamatDasar}/api/v1${jalur}`, {
        method: metode,
        headers: header,
        body: isi === undefined ? undefined : JSON.stringify(isi),
        signal: pembatal.signal,
        // Token lewat header, bukan cookie.
        credentials: 'omit',
        cache: 'no-store',
      });
    } catch {
      throw new GalatApi(JenisGalat.JARINGAN);
    } finally {
      clearTimeout(pengatur);
    }

    let data = null;
    if (res.status !== 204) {
      try {
        data = await res.json();
      } catch {
        data = null;
      }
    }
    return { status: res.status, data, retryAfter: res.headers.get('Retry-After') };
  }
}

/** Mengubah balasan gagal menjadi GalatApi menurut status (docs/05). */
export function galatDari(r, { masuk = false } = {}) {
  const status = r.status;
  if (status === 400) return new GalatApi(JenisGalat.VALIDASI, { status });
  if (status === 401) {
    return new GalatApi(masuk ? JenisGalat.KREDENSIAL : JenisGalat.SESI_BERAKHIR, { status });
  }
  if (status === 403) return new GalatApi(JenisGalat.DILARANG, { status });
  if (status === 404) return new GalatApi(JenisGalat.TIDAK_DITEMUKAN, { status });
  if (status === 429) {
    return new GalatApi(JenisGalat.TERLALU_BANYAK, {
      status,
      tungguDetik: bacaRetryAfter(r.retryAfter),
    });
  }
  return new GalatApi(JenisGalat.SERVER, { status });
}

/** Retry-After berupa jumlah detik. Nilai lain diabaikan. */
export function bacaRetryAfter(nilai) {
  if (typeof nilai !== 'string' || !/^\d{1,6}$/.test(nilai.trim())) return null;
  return Number.parseInt(nilai.trim(), 10);
}

/** Memeriksa bentuk balasan masuk dan segarkan (docs/05). */
function bacaHasilMasuk(data) {
  const p = data?.pengguna;
  if (
    typeof data?.access_token !== 'string' ||
    typeof data?.refresh_token !== 'string' ||
    typeof p?.peran !== 'string' ||
    typeof p?.nomor_hp !== 'string'
  ) {
    return null;
  }
  return {
    accessToken: data.access_token,
    refreshToken: data.refresh_token,
    pengguna: { nomorHp: p.nomor_hp, peran: p.peran },
  };
}
