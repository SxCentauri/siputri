package service

// Daftar dan masuk dengan nomor HP terhadap siputri_test.
// Dilewati bila TEST_DATABASE_URL kosong (penjaga ujidb).

import (
	"context"
	"errors"
	"testing"
	"time"

	"golang.org/x/crypto/bcrypt"

	"siputri/internal/repository"
	"siputri/internal/token"
	"siputri/internal/ujidb"
)

func TestAuthPostgresNomorHP(t *testing.T) {
	pool := ujidb.Pool(t)
	ctx := context.Background()
	pembuat := token.BaruPembuat(kunciTes, umurAccess, time.Now)
	layanan, err := baruAuth(repository.BaruAuthPostgres(pool), pembuat, umurRefresh, bcrypt.MinCost, time.Now)
	if err != nil {
		t.Fatal(err)
	}

	data, rincian := ValidasiDaftar("Contoh", "0812-3456-7890", sandiTes, true, "1.0")
	if len(rincian) > 0 {
		t.Fatalf("rincian = %v", rincian)
	}
	daftar, err := layanan.Daftar(ctx, data)
	if err != nil {
		t.Fatalf("Daftar: %v", err)
	}

	var tersimpan string
	var emailKosong bool
	if err := pool.QueryRow(ctx, `SELECT nomor_hp, email IS NULL FROM pengguna WHERE id = $1::uuid`,
		daftar.Pengguna.ID).Scan(&tersimpan, &emailKosong); err != nil {
		t.Fatal(ujidb.GalatAman(err))
	}
	if tersimpan != "+6281234567890" || !emailKosong {
		t.Errorf("tersimpan %q, email kosong %v", tersimpan, emailKosong)
	}

	t.Run("nomor sama bentuk lain ditolak", func(t *testing.T) {
		for _, bentuk := range []string{"081234567890", "6281234567890", "+62 812 3456 7890"} {
			d, _ := ValidasiDaftar("Lain", bentuk, sandiTes, true, "1.0")
			if _, err := layanan.Daftar(ctx, d); !errors.Is(err, ErrNomorHPSudahAda) {
				t.Errorf("%q: galat = %v, mau ErrNomorHPSudahAda", bentuk, err)
			}
		}
		var jumlah int
		_ = pool.QueryRow(ctx, `SELECT count(*) FROM pengguna`).Scan(&jumlah)
		if jumlah != 1 {
			t.Errorf("jumlah akun = %d, mau 1", jumlah)
		}
	})

	t.Run("masuk dengan bentuk nomor apa pun", func(t *testing.T) {
		for _, bentuk := range []string{"081234567890", "+6281234567890", "62 812-3456-7890"} {
			nomor, r := ValidasiMasuk(bentuk)
			if len(r) > 0 {
				t.Fatalf("%q: %v", bentuk, r)
			}
			h, err := layanan.Masuk(ctx, nomor, sandiTes)
			if err != nil || h.Pengguna.ID != daftar.Pengguna.ID || h.Pengguna.NomorHP != "+6281234567890" {
				t.Errorf("%q: hasil %+v, galat %v", bentuk, h.Pengguna, err)
			}
		}
	})

	t.Run("nomor tidak terdaftar dan sandi salah sama-sama ErrKredensialSalah", func(t *testing.T) {
		if _, err := layanan.Masuk(ctx, "+6281299999999", sandiTes); !errors.Is(err, ErrKredensialSalah) {
			t.Errorf("nomor tidak ada: %v", err)
		}
		if _, err := layanan.Masuk(ctx, "+6281234567890", "sandi-salah-999"); !errors.Is(err, ErrKredensialSalah) {
			t.Errorf("sandi salah: %v", err)
		}
	})
}

// atur-sandi di database asli: hash diganti, refresh token lama dicabut,
// sandi lama tidak berlaku, sandi baru berlaku.
func TestAuthPostgresAturSandi(t *testing.T) {
	pool := ujidb.Pool(t)
	ctx := context.Background()
	repo := repository.BaruAuthPostgres(pool)
	pembuat := token.BaruPembuat(kunciTes, umurAccess, time.Now)
	layanan, err := baruAuth(repo, pembuat, umurRefresh, bcrypt.MinCost, time.Now)
	if err != nil {
		t.Fatal(err)
	}
	data, _ := ValidasiDaftar("Contoh", "081234567890", sandiTes, true, "1.0")
	awal, err := layanan.Daftar(ctx, data)
	if err != nil {
		t.Fatalf("Daftar: %v", err)
	}

	const baru = "sandi-baru-db-123"
	pengatur := &PengaturSandi{repo: repo, biaya: bcrypt.MinCost, sekarang: time.Now}
	if _, err := pengatur.Atur(ctx, DataAturSandi{
		NomorHP: "+62 812-3456-7890", KataSandi: baru, UlangiKataSandi: baru,
	}); err != nil {
		t.Fatalf("Atur: %v", err)
	}

	if _, err := layanan.Segarkan(ctx, awal.RefreshToken); !errors.Is(err, ErrSesiTidakSah) {
		t.Errorf("refresh token lama masih berlaku: %v", err)
	}
	if _, err := layanan.Masuk(ctx, "+6281234567890", sandiTes); !errors.Is(err, ErrKredensialSalah) {
		t.Errorf("sandi lama masih berlaku: %v", err)
	}
	if _, err := layanan.Masuk(ctx, "+6281234567890", baru); err != nil {
		t.Errorf("sandi baru ditolak: %v", err)
	}
	if _, err := pengatur.Atur(ctx, DataAturSandi{
		NomorHP: "0812 0000 0000", KataSandi: baru, UlangiKataSandi: baru,
	}); !errors.Is(err, ErrPenggunaTidakAda) {
		t.Errorf("nomor tidak ada: %v", err)
	}
}
