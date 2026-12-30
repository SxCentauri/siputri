package service

import (
	"context"
	"errors"
	"strings"
	"testing"

	"golang.org/x/crypto/bcrypt"

	"siputri/internal/repository"
	"siputri/internal/token"
)

const sandiAdminTes = "sandi-admin-tes-123"

func dataAdminSah() DataAdmin {
	return DataAdmin{
		Nama: " Admin Uji ", NomorHP: " 0811-1111-1111 ",
		KataSandi: sandiAdminTes, UlangiKataSandi: sandiAdminTes,
	}
}

func TestBaruPembuatAdminMemakaiBiaya12(t *testing.T) {
	if b := BaruPembuatAdmin(baruRepoPalsu()); b.biaya != BiayaBcrypt || BiayaBcrypt != 12 {
		t.Errorf("biaya bcrypt = %d, mau 12", b.biaya)
	}
}

func TestBuatAdmin(t *testing.T) {
	repo := baruRepoPalsu()
	b := &PembuatAdmin{repo: repo, biaya: bcrypt.MinCost}

	profil, err := b.Buat(context.Background(), dataAdminSah())
	if err != nil {
		t.Fatalf("galat: %v", err)
	}
	if profil.Peran != token.PeranAdmin || profil.NomorHP != "+6281111111111" || profil.Nama != "Admin Uji" {
		t.Errorf("profil = %+v", profil)
	}
	disimpan := repo.terakhir
	if disimpan.Peran != token.PeranAdmin {
		t.Errorf("peran tersimpan = %q, mau admin", disimpan.Peran)
	}
	if disimpan.PersetujuanPada != nil || disimpan.VersiPersetujuan != nil {
		t.Error("persetujuan admin seharusnya kosong")
	}
	if strings.Contains(disimpan.KataSandiHash, sandiAdminTes) ||
		bcrypt.CompareHashAndPassword([]byte(disimpan.KataSandiHash), []byte(sandiAdminTes)) != nil {
		t.Error("kata sandi tidak tersimpan sebagai hash bcrypt yang cocok")
	}
}

func TestBuatAdminDitolak(t *testing.T) {
	tes := []struct {
		nama     string
		ubah     func(*DataAdmin)
		mauField string // kosong berarti mau ErrNomorHPSudahAda
	}{
		{"sandi 11 karakter", func(d *DataAdmin) { d.KataSandi, d.UlangiKataSandi = "12345678901", "12345678901" }, "kata_sandi"},
		{"sandi tidak sama", func(d *DataAdmin) { d.UlangiKataSandi = "sandi-admin-tes-124" }, "kata_sandi"},
		{"sandi 73 byte", func(d *DataAdmin) { d.KataSandi = strings.Repeat("a", 73); d.UlangiKataSandi = d.KataSandi }, "kata_sandi"},
		{"nama kosong", func(d *DataAdmin) { d.Nama = "  " }, "nama"},
		{"nomor HP tidak valid", func(d *DataAdmin) { d.NomorHP = "021 1234 5678" }, "nomor_hp"},
		{"nomor HP kosong", func(d *DataAdmin) { d.NomorHP = "" }, "nomor_hp"},
		{"nomor HP kembar beda bentuk", func(d *DataAdmin) { d.NomorHP = "62 812 0000 0001" }, ""},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			repo := baruRepoPalsu()
			// Akun pengguna biasa yang nomornya sudah dipakai.
			_, _ = repo.BuatPengguna(context.Background(), repository.PenggunaBaru{
				Nama: "Responden", NomorHP: "+6281200000001", KataSandiHash: "x", Peran: token.PeranPengguna,
			})
			b := &PembuatAdmin{repo: repo, biaya: bcrypt.MinCost}
			d := dataAdminSah()
			tt.ubah(&d)

			_, err := b.Buat(context.Background(), d)
			if tt.mauField == "" {
				if !errors.Is(err, ErrNomorHPSudahAda) {
					t.Fatalf("galat = %v, mau ErrNomorHPSudahAda", err)
				}
				for _, p := range repo.pengguna {
					if p.Peran != token.PeranPengguna {
						t.Error("akun yang ada berubah peran")
					}
				}
			} else {
				var gv *GalatValidasi
				if !errors.As(err, &gv) || gv.Rincian[tt.mauField] == "" {
					t.Fatalf("galat = %v, mau rincian %q", err, tt.mauField)
				}
				if strings.Contains(err.Error(), d.KataSandi) {
					t.Error("pesan galat memuat kata sandi")
				}
			}
			if len(repo.pengguna) != 1 {
				t.Error("akun admin tetap dibuat walaupun ditolak")
			}
		})
	}
}
