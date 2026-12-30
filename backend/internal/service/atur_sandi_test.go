package service

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	"golang.org/x/crypto/bcrypt"

	"siputri/internal/repository"
	"siputri/internal/token"
)

// siapkanAturSandi membuat satu akun pengguna dan satu akun admin, masing-
// masing dengan dua refresh token aktif.
func siapkanAturSandi(t *testing.T) (*repoPalsu, *PengaturSandi) {
	t.Helper()
	repo := baruRepoPalsu()
	ctx := context.Background()
	for _, b := range []repository.PenggunaBaru{
		{Nama: "Responden", NomorHP: "+6281234567890", KataSandiHash: "hash-lama", Peran: token.PeranPengguna},
		{Nama: "Admin", NomorHP: "+6281111111111", KataSandiHash: "hash-lama", Peran: token.PeranAdmin},
	} {
		p, err := repo.BuatPengguna(ctx, b)
		if err != nil {
			t.Fatal(err)
		}
		_ = repo.SimpanRefreshToken(ctx, p.ID, "rt1-"+p.ID, time.Now().Add(time.Hour))
		_ = repo.SimpanRefreshToken(ctx, p.ID, "rt2-"+p.ID, time.Now().Add(time.Hour))
	}
	kini := time.Date(2026, 12, 12, 8, 0, 0, 0, time.UTC)
	return repo, &PengaturSandi{repo: repo, biaya: bcrypt.MinCost, sekarang: func() time.Time { return kini }}
}

func TestBaruPengaturSandiMemakaiBiaya12(t *testing.T) {
	if a := BaruPengaturSandi(baruRepoPalsu()); a.biaya != 12 || a.sekarang == nil {
		t.Errorf("biaya = %d", a.biaya)
	}
}

func TestAturSandiBerhasil(t *testing.T) {
	repo, a := siapkanAturSandi(t)
	const baru = "sandi-baru-123"

	// Bentuk nomor lain tetap menemukan akun yang sama.
	profil, err := a.Atur(context.Background(), DataAturSandi{
		NomorHP: "0812-3456-7890", KataSandi: baru, UlangiKataSandi: baru,
	})
	if err != nil {
		t.Fatalf("galat: %v", err)
	}
	if profil.NomorHP != "+6281234567890" || profil.Peran != token.PeranPengguna {
		t.Errorf("profil = %+v", profil)
	}
	p := repo.pengguna[profil.ID]
	if bcrypt.CompareHashAndPassword([]byte(p.KataSandiHash), []byte(baru)) != nil ||
		strings.Contains(p.KataSandiHash, baru) {
		t.Error("hash baru tidak cocok dengan sandi baru")
	}
	for hash, rt := range repo.token {
		milikPengguna := rt.PenggunaID == profil.ID
		if milikPengguna && rt.DicabutPada == nil {
			t.Errorf("token %s milik pengguna belum dicabut", hash)
		}
		if !milikPengguna && rt.DicabutPada != nil {
			t.Errorf("token %s milik akun lain ikut dicabut", hash)
		}
	}
}

func TestAturSandiDitolak(t *testing.T) {
	tes := []struct {
		nama     string
		data     DataAturSandi
		mauField string // kosong berarti mau ErrPenggunaTidakAda
	}{
		{"nomor tidak sah", DataAturSandi{NomorHP: "021 1234 5678", KataSandi: "sandi-baru-123", UlangiKataSandi: "sandi-baru-123"}, "nomor_hp"},
		{"nomor tidak terdaftar", DataAturSandi{NomorHP: "0812 9999 9999", KataSandi: "sandi-baru-123", UlangiKataSandi: "sandi-baru-123"}, ""},
		{"pengguna sandi 7 karakter", DataAturSandi{NomorHP: "081234567890", KataSandi: "1234567", UlangiKataSandi: "1234567"}, "kata_sandi"},
		{"admin sandi 11 karakter", DataAturSandi{NomorHP: "081111111111", KataSandi: "12345678901", UlangiKataSandi: "12345678901"}, "kata_sandi"},
		{"sandi tidak sama", DataAturSandi{NomorHP: "081234567890", KataSandi: "sandi-baru-123", UlangiKataSandi: "sandi-baru-124"}, "kata_sandi"},
		{"sandi 73 byte", DataAturSandi{NomorHP: "081234567890", KataSandi: strings.Repeat("a", 73), UlangiKataSandi: strings.Repeat("a", 73)}, "kata_sandi"},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			repo, a := siapkanAturSandi(t)
			_, err := a.Atur(context.Background(), tt.data)
			if tt.mauField == "" {
				if !errors.Is(err, ErrPenggunaTidakAda) {
					t.Fatalf("galat = %v, mau ErrPenggunaTidakAda", err)
				}
			} else {
				var gv *GalatValidasi
				if !errors.As(err, &gv) || gv.Rincian[tt.mauField] == "" {
					t.Fatalf("galat = %v, mau rincian %q", err, tt.mauField)
				}
				if strings.Contains(err.Error(), tt.data.KataSandi) {
					t.Error("pesan galat memuat kata sandi")
				}
			}
			for _, p := range repo.pengguna {
				if p.KataSandiHash != "hash-lama" {
					t.Error("kata sandi berubah walaupun ditolak")
				}
			}
			for _, rt := range repo.token {
				if rt.DicabutPada != nil {
					t.Error("token dicabut walaupun ditolak")
				}
			}
		})
	}
}

func TestAturSandiAdminCukup12(t *testing.T) {
	_, a := siapkanAturSandi(t)
	if _, err := a.Atur(context.Background(), DataAturSandi{
		NomorHP: "+6281111111111", KataSandi: "123456789012", UlangiKataSandi: "123456789012",
	}); err != nil {
		t.Errorf("sandi admin 12 karakter ditolak: %v", err)
	}
}
