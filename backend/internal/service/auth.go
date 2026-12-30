// Package service berisi logika bisnis. Tidak mengenal HTTP.
package service

// Autentikasi (docs/07): daftar, masuk, segarkan, keluar.

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"log/slog"
	"time"

	"golang.org/x/crypto/bcrypt"

	"siputri/internal/repository"
	"siputri/internal/token"
)

// BiayaBcrypt sesuai docs/07.
const BiayaBcrypt = 12

// Galat yang diterjemahkan handler menjadi balasan HTTP.
var (
	// ErrKredensialSalah dipakai untuk nomor HP tidak ada, kata sandi salah,
	// dan akun nonaktif, supaya balasannya sama persis (docs/07).
	ErrKredensialSalah = errors.New("nomor HP atau kata sandi salah")
	// ErrSesiTidakSah dipakai untuk refresh token yang tidak dikenal,
	// kedaluwarsa, sudah dicabut, atau milik akun nonaktif.
	ErrSesiTidakSah = errors.New("sesi tidak sah")
	// ErrNomorHPSudahAda diteruskan dari repository (409).
	ErrNomorHPSudahAda = repository.ErrNomorHPSudahAda
	// ErrPenggunaTidakAda dipakai /saya bila akun pemilik token sudah tidak ada.
	ErrPenggunaTidakAda = errors.New("pengguna tidak ada")
)

// Profil adalah data akun yang boleh dikirim ke klien (tanpa hash).
type Profil struct {
	ID              string
	Nama            string
	NomorHP         string // E.164
	Peran           string
	TerakhirSinkron *time.Time
	PernahHaid      *bool // nil: belum dijawab
}

// HasilMasuk adalah balasan daftar, masuk, dan segarkan.
type HasilMasuk struct {
	Pengguna     Profil
	AccessToken  string
	RefreshToken string
}

// DataDaftar adalah isian pendaftaran yang sudah divalidasi handler.
type DataDaftar struct {
	Nama             string
	NomorHP          string // sudah dinormalkan (E.164)
	KataSandi        string
	VersiPersetujuan string
}

// PenerbitToken adalah bagian token.Pembuat yang dipakai service.
type PenerbitToken interface {
	Terbitkan(id token.Identitas) (string, error)
}

// Auth adalah service autentikasi.
type Auth struct {
	repo        repository.Auth
	token       PenerbitToken
	umurRefresh time.Duration
	sekarang    func() time.Time
	biaya       int    // biaya bcrypt; tes memakai nilai kecil agar cepat
	hashPalsu   []byte // dibandingkan bila nomor HP tidak ada (lihat Masuk)
	// bandingkan adalah bcrypt.CompareHashAndPassword. Dibuat field agar
	// tes bisa memastikan hash palsu benar-benar dibandingkan.
	bandingkan func(hash, kataSandi []byte) error
}

// BaruAuth membuat service autentikasi dengan bcrypt cost 12.
func BaruAuth(repo repository.Auth, penerbit PenerbitToken, umurRefresh time.Duration) (*Auth, error) {
	return baruAuth(repo, penerbit, umurRefresh, BiayaBcrypt, time.Now)
}

// baruAuth dipakai tes untuk memberi biaya bcrypt kecil dan jam palsu.
func baruAuth(repo repository.Auth, penerbit PenerbitToken, umurRefresh time.Duration,
	biaya int, sekarang func() time.Time) (*Auth, error) {
	hashPalsu, err := buatHashPalsu(biaya)
	if err != nil {
		return nil, err
	}
	return &Auth{
		repo: repo, token: penerbit, umurRefresh: umurRefresh,
		sekarang: sekarang, biaya: biaya, hashPalsu: hashPalsu,
		bandingkan: bcrypt.CompareHashAndPassword,
	}, nil
}

// buatHashPalsu membuat hash bcrypt dari teks acak dengan biaya yang sama
// seperti hash asli, sehingga membandingkannya memakan waktu yang sama.
func buatHashPalsu(biaya int) ([]byte, error) {
	acak := make([]byte, 32)
	if _, err := rand.Read(acak); err != nil {
		return nil, fmt.Errorf("membuat hash palsu: %w", err)
	}
	return bcrypt.GenerateFromPassword(acak[:24], biaya) // bcrypt maksimal 72 byte
}

// Daftar membuat akun peran "pengguna", mencatat persetujuan, lalu
// langsung memberi token agar pengguna tidak perlu masuk lagi.
func (s *Auth) Daftar(ctx context.Context, d DataDaftar) (HasilMasuk, error) {
	hash, err := hashKataSandi(d.KataSandi, s.biaya)
	if err != nil {
		return HasilMasuk{}, err
	}

	kini := s.sekarang()
	var hasil HasilMasuk
	err = s.repo.Transaksi(ctx, func(repo repository.Auth) error {
		p, err := repo.BuatPengguna(ctx, repository.PenggunaBaru{
			Nama:          d.Nama,
			NomorHP:       d.NomorHP,
			KataSandiHash: hash,
			// Peran ditetapkan di sini, tidak bisa dipilih lewat pendaftaran.
			Peran:            token.PeranPengguna,
			PersetujuanPada:  &kini,
			VersiPersetujuan: &d.VersiPersetujuan,
		})
		if err != nil {
			return err
		}
		hasil, err = s.terbitkanSesi(ctx, repo, p)
		return err
	})
	if err != nil {
		return HasilMasuk{}, err
	}
	return hasil, nil
}

// hashKataSandi membuat hash bcrypt. Dipakai pendaftaran dan buat-admin.
func hashKataSandi(kataSandi string, biaya int) (string, error) {
	hash, err := bcrypt.GenerateFromPassword([]byte(kataSandi), biaya)
	if err != nil {
		// Panjang sudah divalidasi; ini hanya pengaman. Galat bcrypt tidak
		// memuat kata sandi.
		return "", fmt.Errorf("membuat hash kata sandi: %w", err)
	}
	return string(hash), nil
}

// Masuk memeriksa nomor HP (sudah dinormalkan) dan kata sandi.
//
// Bila nomor tidak ada, kata sandi tetap dibandingkan dengan hash palsu.
// Tanpa itu, balasan untuk nomor tidak terdaftar jauh lebih cepat
// (tanpa bcrypt), sehingga orang bisa menebak nomor mana yang terdaftar
// dari lamanya balasan.
func (s *Auth) Masuk(ctx context.Context, nomorHP, kataSandi string) (HasilMasuk, error) {
	p, err := s.repo.CariPenggunaNomorHP(ctx, nomorHP)
	if errors.Is(err, repository.ErrTidakDitemukan) {
		_ = s.bandingkan(s.hashPalsu, []byte(kataSandi))
		return HasilMasuk{}, ErrKredensialSalah
	}
	if err != nil {
		return HasilMasuk{}, err
	}

	if s.bandingkan([]byte(p.KataSandiHash), []byte(kataSandi)) != nil {
		return HasilMasuk{}, ErrKredensialSalah
	}
	// Akun nonaktif diperiksa SETELAH bcrypt agar waktunya sama.
	if !p.Aktif {
		return HasilMasuk{}, ErrKredensialSalah
	}
	return s.terbitkanSesi(ctx, s.repo, p)
}

// Segarkan menukar refresh token dengan pasangan token baru (rotasi).
//
// Token lama langsung dicabut. Bila token yang SUDAH dicabut dipakai lagi,
// kemungkinan token itu dicuri: semua refresh token pengguna itu dicabut
// sehingga pencuri maupun pemilik harus masuk lagi.
func (s *Auth) Segarkan(ctx context.Context, refreshToken string) (HasilMasuk, error) {
	hashLama := token.HashRefreshToken(refreshToken)
	var (
		hasil        HasilMasuk
		dipakaiUlang bool
		pemilikID    string
	)

	err := s.repo.Transaksi(ctx, func(repo repository.Auth) error {
		lama, err := repo.KunciRefreshToken(ctx, hashLama)
		if errors.Is(err, repository.ErrTidakDitemukan) {
			return ErrSesiTidakSah
		}
		if err != nil {
			return err
		}

		kini := s.sekarang()
		if lama.DicabutPada != nil {
			// Pencabutan harus tetap tersimpan, jadi transaksi tidak
			// digagalkan; galat dikembalikan setelah transaksi selesai.
			dipakaiUlang, pemilikID = true, lama.PenggunaID
			return repo.CabutSemuaRefreshToken(ctx, lama.PenggunaID, kini)
		}
		if !kini.Before(lama.KedaluwarsaPada) {
			return ErrSesiTidakSah
		}

		p, err := repo.CariPenggunaID(ctx, lama.PenggunaID)
		if errors.Is(err, repository.ErrTidakDitemukan) {
			return ErrSesiTidakSah
		}
		if err != nil {
			return err
		}
		if !p.Aktif {
			return ErrSesiTidakSah
		}
		if err := repo.CabutRefreshToken(ctx, hashLama, kini); err != nil {
			return err
		}
		hasil, err = s.terbitkanSesi(ctx, repo, p)
		return err
	})
	if err != nil {
		return HasilMasuk{}, err
	}
	if dipakaiUlang {
		// Hanya id pengguna yang dicatat, tanpa token atau hash.
		slog.Warn("refresh token yang sudah dicabut dipakai lagi; semua sesi pengguna dicabut",
			"pengguna_id", pemilikID)
		return HasilMasuk{}, ErrSesiTidakSah
	}
	return hasil, nil
}

// Keluar mencabut refresh token. Token yang tidak dikenal atau sudah
// dicabut tidak dianggap galat, agar keluar aman diulang.
func (s *Auth) Keluar(ctx context.Context, refreshToken string) error {
	return s.repo.CabutRefreshToken(ctx, token.HashRefreshToken(refreshToken), s.sekarang())
}

// Saya mengembalikan profil pemilik access token.
func (s *Auth) Saya(ctx context.Context, penggunaID string) (Profil, error) {
	p, err := s.repo.CariPenggunaID(ctx, penggunaID)
	if errors.Is(err, repository.ErrTidakDitemukan) {
		return Profil{}, ErrPenggunaTidakAda
	}
	if err != nil {
		return Profil{}, err
	}
	return profilDari(p), nil
}

// terbitkanSesi membuat access token dan refresh token baru untuk p, lalu
// menyimpan hash refresh token-nya.
func (s *Auth) terbitkanSesi(ctx context.Context, repo repository.Auth, p repository.Pengguna) (HasilMasuk, error) {
	access, err := s.token.Terbitkan(token.Identitas{PenggunaID: p.ID, Peran: p.Peran})
	if err != nil {
		return HasilMasuk{}, err
	}
	refresh, hash, err := token.BuatRefreshToken()
	if err != nil {
		return HasilMasuk{}, err
	}
	if err := repo.SimpanRefreshToken(ctx, p.ID, hash, s.sekarang().Add(s.umurRefresh)); err != nil {
		return HasilMasuk{}, err
	}
	return HasilMasuk{Pengguna: profilDari(p), AccessToken: access, RefreshToken: refresh}, nil
}

func profilDari(p repository.Pengguna) Profil {
	return Profil{
		ID: p.ID, Nama: p.Nama, NomorHP: p.NomorHP, Peran: p.Peran,
		TerakhirSinkron: p.TerakhirSinkron, PernahHaid: p.PernahHaid,
	}
}
