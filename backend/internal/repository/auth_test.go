package repository

// Tes penyimpanan autentikasi terhadap siputri_test (TEST_DATABASE_URL),
// dengan penjaga yang sama seperti tes migrasi: kosong = dilewati, nama
// database lain = gagal. Tabel dibuat dari berkas migrasi lalu dihapus lagi.

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	"golang.org/x/crypto/bcrypt"

	"siputri/internal/token"
	"siputri/internal/ujidb"
)

func siapkanAuthPostgres(t *testing.T) *AuthPostgres {
	t.Helper()
	return BaruAuthPostgres(ujidb.Pool(t)) // melewati atau gagal sesuai penjaga
}

func TestAuthPostgres(t *testing.T) {
	repo := siapkanAuthPostgres(t)
	ctx := context.Background()
	kini := time.Now().UTC().Truncate(time.Microsecond)

	const sandi = "sandi-tes-repository"
	versi := "1.0"
	hashSandi, err := bcrypt.GenerateFromPassword([]byte(sandi), bcrypt.MinCost)
	if err != nil {
		t.Fatal(err)
	}
	p, err := repo.BuatPengguna(ctx, PenggunaBaru{
		Nama: "Contoh", NomorHP: "+6281200000001", KataSandiHash: string(hashSandi),
		Peran: token.PeranPengguna, PersetujuanPada: &kini, VersiPersetujuan: &versi,
	})
	if err != nil {
		t.Fatalf("BuatPengguna: %v", err)
	}
	if p.ID == "" || p.Peran != token.PeranPengguna || !p.Aktif {
		t.Errorf("pengguna baru = %+v", p)
	}

	t.Run("nomor HP kembar ditolak", func(t *testing.T) {
		_, err := repo.BuatPengguna(ctx, PenggunaBaru{
			Nama: "Lain", NomorHP: "+6281200000001", KataSandiHash: string(hashSandi),
			Peran: token.PeranPengguna, PersetujuanPada: &kini, VersiPersetujuan: &versi,
		})
		if !errors.Is(err, ErrNomorHPSudahAda) {
			t.Errorf("galat = %v, mau ErrNomorHPSudahAda", err)
		}
	})

	t.Run("email tidak diisi lagi", func(t *testing.T) {
		var adaEmail bool
		if err := repo.q.QueryRow(ctx, `SELECT email IS NOT NULL FROM pengguna WHERE id = $1::uuid`, p.ID).Scan(&adaEmail); err != nil || adaEmail {
			t.Errorf("email terisi = %v, galat %v", adaEmail, err)
		}
	})

	t.Run("cari nomor HP", func(t *testing.T) {
		got, err := repo.CariPenggunaNomorHP(ctx, "+6281200000001")
		if err != nil || got.ID != p.ID || got.NomorHP != "+6281200000001" {
			t.Errorf("hasil = %+v, galat %v", got, err)
		}
		if _, err := repo.CariPenggunaNomorHP(ctx, "+6281299999999"); !errors.Is(err, ErrTidakDitemukan) {
			t.Errorf("galat = %v, mau ErrTidakDitemukan", err)
		}
		if _, err := repo.CariPenggunaID(ctx, "bukan-uuid"); !errors.Is(err, ErrTidakDitemukan) {
			t.Errorf("id bukan UUID: galat = %v, mau ErrTidakDitemukan", err)
		}
	})

	asli, hash, err := token.BuatRefreshToken()
	if err != nil {
		t.Fatal(err)
	}
	if err := repo.SimpanRefreshToken(ctx, p.ID, hash, kini.Add(time.Hour)); err != nil {
		t.Fatalf("SimpanRefreshToken: %v", err)
	}

	t.Run("hanya hash yang tersimpan", func(t *testing.T) {
		// Seluruh isi baris dijadikan teks, lalu dicari token aslinya.
		var baris, hashTersimpan string
		err := repo.q.QueryRow(ctx,
			`SELECT r::text, token_hash FROM refresh_token r WHERE pengguna_id = $1::uuid`, p.ID,
		).Scan(&baris, &hashTersimpan)
		if err != nil {
			t.Fatal(err)
		}
		if strings.Contains(baris, asli) {
			t.Fatal("refresh token asli tersimpan di tabel")
		}
		if hashTersimpan != token.HashRefreshToken(asli) {
			t.Error("token_hash bukan hash SHA-256 dari token")
		}

		var barisPengguna string
		if err := repo.q.QueryRow(ctx, `SELECT u::text FROM pengguna u WHERE id = $1::uuid`, p.ID).
			Scan(&barisPengguna); err != nil {
			t.Fatal(err)
		}
		if strings.Contains(barisPengguna, sandi) {
			t.Fatal("kata sandi asli tersimpan di tabel pengguna")
		}
	})

	t.Run("transaksi gagal dibatalkan", func(t *testing.T) {
		galatSengaja := errors.New("sengaja")
		err := repo.Transaksi(ctx, func(r Auth) error {
			if err := r.CabutRefreshToken(ctx, hash, kini); err != nil {
				return err
			}
			return galatSengaja
		})
		if !errors.Is(err, galatSengaja) {
			t.Fatalf("galat = %v", err)
		}
		rt, err := repo.KunciRefreshToken(ctx, hash)
		if err != nil || rt.DicabutPada != nil {
			t.Errorf("pencabutan seharusnya dibatalkan: %+v %v", rt, err)
		}
	})

	t.Run("kunci, cabut, dan cabut semua", func(t *testing.T) {
		err := repo.Transaksi(ctx, func(r Auth) error {
			rt, err := r.KunciRefreshToken(ctx, hash)
			if err != nil {
				return err
			}
			if rt.PenggunaID != p.ID || rt.DicabutPada != nil {
				t.Errorf("token = %+v", rt)
			}
			return r.CabutRefreshToken(ctx, hash, kini)
		})
		if err != nil {
			t.Fatal(err)
		}
		rt, _ := repo.KunciRefreshToken(ctx, hash)
		if rt.DicabutPada == nil {
			t.Fatal("token tidak dicabut")
		}

		_, hash2, _ := token.BuatRefreshToken()
		_, hash3, _ := token.BuatRefreshToken()
		_ = repo.SimpanRefreshToken(ctx, p.ID, hash2, kini.Add(time.Hour))
		_ = repo.SimpanRefreshToken(ctx, p.ID, hash3, kini.Add(time.Hour))
		if err := repo.CabutSemuaRefreshToken(ctx, p.ID, kini); err != nil {
			t.Fatal(err)
		}
		var aktif int
		_ = repo.q.QueryRow(ctx,
			`SELECT count(*) FROM refresh_token WHERE pengguna_id = $1::uuid AND dicabut_pada IS NULL`, p.ID,
		).Scan(&aktif)
		if aktif != 0 {
			t.Errorf("masih %d token aktif", aktif)
		}
		if _, err := repo.KunciRefreshToken(ctx, "hash-tidak-ada"); !errors.Is(err, ErrTidakDitemukan) {
			t.Errorf("galat = %v, mau ErrTidakDitemukan", err)
		}
	})

	t.Run("ganti kata sandi", func(t *testing.T) {
		if err := repo.GantiKataSandi(ctx, p.ID, "hash-baru"); err != nil {
			t.Fatal(err)
		}
		got, err := repo.CariPenggunaID(ctx, p.ID)
		if err != nil || got.KataSandiHash != "hash-baru" {
			t.Errorf("hash = %q, galat %v", got.KataSandiHash, err)
		}
		err = repo.GantiKataSandi(ctx, "00000000-0000-4000-8000-0000000000ff", "x")
		if !errors.Is(err, ErrTidakDitemukan) {
			t.Errorf("akun tidak ada: galat = %v, mau ErrTidakDitemukan", err)
		}
	})

	t.Run("akun lama tanpa nomor HP tetap terbaca", func(t *testing.T) {
		var id string
		if err := repo.q.QueryRow(ctx, `INSERT INTO pengguna (nama, email, kata_sandi_hash)
			VALUES ('Lama', 'lama@contoh.test', 'x') RETURNING id::text`).Scan(&id); err != nil {
			t.Fatal(err)
		}
		got, err := repo.CariPenggunaID(ctx, id)
		if err != nil || got.NomorHP != "" {
			t.Errorf("hasil = %+v, galat %v", got, err)
		}
	})
}
