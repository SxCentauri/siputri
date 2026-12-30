// Penyimpanan sesi admin.
//
// - Access token hanya di memori: hilang saat halaman dimuat ulang, lalu
//   diminta lagi lewat refresh token.
// - Refresh token di sessionStorage: bertahan selama tab terbuka, hilang
//   saat tab ditutup, sehingga admin masuk lagi. Tidak memakai localStorage
//   yang bertahan lama (docs/07).
// - Data akun yang disimpan hanya nomor HP dan peran, juga hanya di memori.

const KUNCI_REFRESH = 'siputri-admin.refresh-token';

export class Sesi {
  /**
   * @param {Storage | null} penyimpanan sessionStorage, atau tiruan di tes.
   *   null bila peramban menolak penyimpanan (misalnya mode privat ketat).
   */
  constructor(penyimpanan) {
    this.penyimpanan = penyimpanan;
    this.accessToken = null;
    this.pengguna = null;
  }

  get refreshToken() {
    try {
      return this.penyimpanan?.getItem(KUNCI_REFRESH) ?? null;
    } catch {
      return null;
    }
  }

  /** Menyimpan hasil masuk atau segarkan. Refresh token disimpan lebih dulu. */
  simpan({ accessToken, refreshToken, pengguna }) {
    try {
      this.penyimpanan?.setItem(KUNCI_REFRESH, refreshToken);
    } catch {
      // Penyimpanan penuh atau ditolak: sesi tetap jalan sampai halaman
      // dimuat ulang.
    }
    this.accessToken = accessToken;
    this.pengguna = { nomorHp: pengguna.nomorHp, peran: pengguna.peran };
  }

  /** Menghapus semua token dan data akun (keluar atau sesi berakhir). */
  hapus() {
    try {
      this.penyimpanan?.removeItem(KUNCI_REFRESH);
    } catch {
      // Tidak ada yang bisa dilakukan; token di memori tetap dihapus.
    }
    this.accessToken = null;
    this.pengguna = null;
  }
}

/** sessionStorage peramban, atau null bila tidak bisa dipakai. */
export function penyimpananSesiPeramban() {
  try {
    return globalThis.sessionStorage ?? null;
  } catch {
    return null;
  }
}
