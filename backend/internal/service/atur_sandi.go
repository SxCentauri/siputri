package service

// Penggantian kata sandi untuk perintah cmd/atur-sandi. Tidak ada
// endpoint API yang memanggil ini: tanpa SMS atau OTP, server tidak bisa
// memastikan pemilik nomor, jadi lupa sandi diurus pengembang atau admin
// yang memegang akses server, setelah memastikan orangnya secara langsung.

import (
	"context"
	"errors"
	"time"

	"siputri/internal/repository"
)

// DataAturSandi adalah isian perintah atur-sandi.
type DataAturSandi struct {
	NomorHP         string // boleh bentuk apa pun yang diterima NormalkanNomorHP
	KataSandi       string
	UlangiKataSandi string
}

// PengaturSandi mengganti kata sandi satu akun.
type PengaturSandi struct {
	repo     repository.Auth
	biaya    int // biaya bcrypt; tes memakai nilai kecil agar cepat
	sekarang func() time.Time
}

// BaruPengaturSandi membuat PengaturSandi dengan bcrypt cost 12.
func BaruPengaturSandi(repo repository.Auth) *PengaturSandi {
	return &PengaturSandi{repo: repo, biaya: BiayaBcrypt, sekarang: time.Now}
}

// Cari mencari akun dari nomor HP, agar perintah bisa menunjukkan peran
// akun dan panjang sandi minimalnya sebelum sandi diketik. Nomor tidak sah:
// GalatValidasi. Tidak ada akun: ErrPenggunaTidakAda.
func (a *PengaturSandi) Cari(ctx context.Context, nomorHP string) (Profil, error) {
	nomor, rincian := ValidasiMasuk(nomorHP)
	if len(rincian) > 0 {
		return Profil{}, &GalatValidasi{Rincian: rincian}
	}
	p, err := a.repo.CariPenggunaNomorHP(ctx, nomor)
	if errors.Is(err, repository.ErrTidakDitemukan) {
		return Profil{}, ErrPenggunaTidakAda
	}
	if err != nil {
		return Profil{}, err
	}
	return profilDari(p), nil
}

// Atur memvalidasi isian, mengganti hash kata sandi, dan mencabut semua
// refresh token akun itu dalam satu transaksi, sehingga semua HP atau tab
// yang masih masuk harus masuk lagi dengan sandi baru. Panjang minimal
// mengikuti peran: 12 untuk admin, 8 untuk pengguna.
func (a *PengaturSandi) Atur(ctx context.Context, d DataAturSandi) (Profil, error) {
	profil, err := a.Cari(ctx, d.NomorHP)
	if err != nil {
		return Profil{}, err
	}

	rincian := map[string]string{}
	periksaKataSandi(d.KataSandi, KataSandiMinimal(profil.Peran), rincian)
	if _, ada := rincian["kata_sandi"]; !ada && d.KataSandi != d.UlangiKataSandi {
		rincian["kata_sandi"] = "kedua kata sandi tidak sama"
	}
	if len(rincian) > 0 {
		return Profil{}, &GalatValidasi{Rincian: rincian}
	}

	hash, err := hashKataSandi(d.KataSandi, a.biaya)
	if err != nil {
		return Profil{}, err
	}
	err = a.repo.Transaksi(ctx, func(repo repository.Auth) error {
		if err := repo.GantiKataSandi(ctx, profil.ID, hash); err != nil {
			return err
		}
		return repo.CabutSemuaRefreshToken(ctx, profil.ID, a.sekarang())
	})
	if errors.Is(err, repository.ErrTidakDitemukan) {
		return Profil{}, ErrPenggunaTidakAda
	}
	if err != nil {
		return Profil{}, err
	}
	return profil, nil
}
