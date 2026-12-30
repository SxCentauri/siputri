package service

// Pembuatan akun admin untuk perintah cmd/buat-admin. Tidak ada
// endpoint API yang memanggil ini: admin tidak bisa didaftarkan lewat API
// (docs/07).

import (
	"context"
	"sort"
	"strings"

	"siputri/internal/repository"
	"siputri/internal/token"
)

// GalatValidasi berisi rincian isian yang salah per field. Rincian tidak
// memuat nilai isian, jadi aman dicetak.
type GalatValidasi struct {
	Rincian map[string]string
}

func (g *GalatValidasi) Error() string {
	bagian := make([]string, 0, len(g.Rincian))
	for field, pesan := range g.Rincian {
		bagian = append(bagian, field+": "+pesan)
	}
	sort.Strings(bagian) // urutan tetap agar mudah dibaca dan diuji
	return "isian tidak valid (" + strings.Join(bagian, "; ") + ")"
}

// PembuatAdmin membuat akun berperan admin.
type PembuatAdmin struct {
	repo  repository.Auth
	biaya int // biaya bcrypt; tes memakai nilai kecil agar cepat
}

// BaruPembuatAdmin membuat PembuatAdmin dengan bcrypt cost 12, sama
// dengan pendaftaran.
func BaruPembuatAdmin(repo repository.Auth) *PembuatAdmin {
	return &PembuatAdmin{repo: repo, biaya: BiayaBcrypt}
}

// Buat memvalidasi isian, membuat hash kata sandi, lalu menyimpan akun
// dengan peran admin. Nomor HP yang sudah dipakai akun mana pun ditolak
// dengan ErrNomorHPSudahAda; akun yang ada tidak diubah. Kolom persetujuan dibiarkan
// kosong karena admin bukan responden.
func (b *PembuatAdmin) Buat(ctx context.Context, d DataAdmin) (Profil, error) {
	d, rincian := ValidasiAdmin(d)
	if len(rincian) > 0 {
		return Profil{}, &GalatValidasi{Rincian: rincian}
	}
	hash, err := hashKataSandi(d.KataSandi, b.biaya)
	if err != nil {
		return Profil{}, err
	}
	p, err := b.repo.BuatPengguna(ctx, repository.PenggunaBaru{
		Nama:          d.Nama,
		NomorHP:       d.NomorHP,
		KataSandiHash: hash,
		Peran:         token.PeranAdmin,
	})
	if err != nil {
		return Profil{}, err
	}
	return profilDari(p), nil
}
