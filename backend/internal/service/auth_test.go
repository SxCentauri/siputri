package service

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"maps"
	"strings"
	"testing"
	"time"

	"golang.org/x/crypto/bcrypt"

	"siputri/internal/repository"
	"siputri/internal/token"
)

// repoPalsu menyimpan data di memori dan meniru transaksi: bila fn gagal,
// isi dikembalikan seperti sebelum transaksi.
type repoPalsu struct {
	pengguna map[string]repository.Pengguna     // per id
	token    map[string]repository.RefreshToken // per hash
	nomor    int
	terakhir repository.PenggunaBaru // isian BuatPengguna terakhir
}

func baruRepoPalsu() *repoPalsu {
	return &repoPalsu{
		pengguna: map[string]repository.Pengguna{},
		token:    map[string]repository.RefreshToken{},
	}
}

func (r *repoPalsu) Transaksi(_ context.Context, fn func(repository.Auth) error) error {
	salinPengguna, salinToken := maps.Clone(r.pengguna), maps.Clone(r.token)
	if err := fn(r); err != nil {
		r.pengguna, r.token = salinPengguna, salinToken
		return err
	}
	return nil
}

func (r *repoPalsu) BuatPengguna(_ context.Context, b repository.PenggunaBaru) (repository.Pengguna, error) {
	for _, p := range r.pengguna {
		// Sama seperti indeks unik: nomor sudah dinormalkan, jadi cukup
		// dibandingkan apa adanya.
		if p.NomorHP == b.NomorHP {
			return repository.Pengguna{}, repository.ErrNomorHPSudahAda
		}
	}
	r.nomor++
	r.terakhir = b
	p := repository.Pengguna{
		ID: fmt.Sprintf("id-%d", r.nomor), Nama: b.Nama, NomorHP: b.NomorHP,
		KataSandiHash: b.KataSandiHash, Peran: b.Peran, Aktif: true,
	}
	r.pengguna[p.ID] = p
	return p, nil
}

func (r *repoPalsu) CariPenggunaNomorHP(_ context.Context, nomorHP string) (repository.Pengguna, error) {
	for _, p := range r.pengguna {
		if p.NomorHP == nomorHP {
			return p, nil
		}
	}
	return repository.Pengguna{}, repository.ErrTidakDitemukan
}

func (r *repoPalsu) GantiKataSandi(_ context.Context, id, hash string) error {
	p, ada := r.pengguna[id]
	if !ada {
		return repository.ErrTidakDitemukan
	}
	p.KataSandiHash = hash
	r.pengguna[id] = p
	return nil
}

func (r *repoPalsu) CariPenggunaID(_ context.Context, id string) (repository.Pengguna, error) {
	if p, ada := r.pengguna[id]; ada {
		return p, nil
	}
	return repository.Pengguna{}, repository.ErrTidakDitemukan
}

func (r *repoPalsu) SimpanRefreshToken(_ context.Context, penggunaID, hash string, kedaluwarsa time.Time) error {
	r.nomor++
	r.token[hash] = repository.RefreshToken{
		ID: fmt.Sprintf("rt-%d", r.nomor), PenggunaID: penggunaID, KedaluwarsaPada: kedaluwarsa,
	}
	return nil
}

func (r *repoPalsu) KunciRefreshToken(_ context.Context, hash string) (repository.RefreshToken, error) {
	if t, ada := r.token[hash]; ada {
		return t, nil
	}
	return repository.RefreshToken{}, repository.ErrTidakDitemukan
}

func (r *repoPalsu) CabutRefreshToken(_ context.Context, hash string, pada time.Time) error {
	if t, ada := r.token[hash]; ada && t.DicabutPada == nil {
		t.DicabutPada = &pada
		r.token[hash] = t
	}
	return nil
}

func (r *repoPalsu) CabutSemuaRefreshToken(_ context.Context, penggunaID string, pada time.Time) error {
	for h, t := range r.token {
		if t.PenggunaID == penggunaID && t.DicabutPada == nil {
			t.DicabutPada = &pada
			r.token[h] = t
		}
	}
	return nil
}

// tokenAktif menghitung refresh token yang belum dicabut milik pengguna.
func (r *repoPalsu) tokenAktif(penggunaID string) int {
	n := 0
	for _, t := range r.token {
		if t.PenggunaID == penggunaID && t.DicabutPada == nil {
			n++
		}
	}
	return n
}

// Perlengkapan tes.

var kunciTes = []byte("kunci-tes-0123456789-0123456789-xyz")

const (
	sandiTes    = "rahasia-tes-123"
	nomorHPTes  = "+6281234567890"
	umurRefresh = 30 * 24 * time.Hour
	umurAccess  = 15 * time.Minute
)

type perlengkapan struct {
	repo    *repoPalsu
	layanan *Auth
	pembuat *token.Pembuat
	majukan func(time.Duration)
}

func siapkan(t *testing.T) perlengkapan {
	t.Helper()
	kini := time.Date(2026, 12, 4, 7, 0, 0, 0, time.UTC)
	sekarang := func() time.Time { return kini }
	majukan := func(d time.Duration) { kini = kini.Add(d) }

	repo := baruRepoPalsu()
	pembuat := token.BaruPembuat(kunciTes, umurAccess, sekarang)
	// bcrypt.MinCost agar tes cepat; nilai asli (12) diuji terpisah.
	layanan, err := baruAuth(repo, pembuat, umurRefresh, bcrypt.MinCost, sekarang)
	if err != nil {
		t.Fatal(err)
	}
	return perlengkapan{repo: repo, layanan: layanan, pembuat: pembuat, majukan: majukan}
}

func (p perlengkapan) daftar(t *testing.T) HasilMasuk {
	t.Helper()
	h, err := p.layanan.Daftar(context.Background(), DataDaftar{
		Nama: "Contoh", NomorHP: nomorHPTes, KataSandi: sandiTes, VersiPersetujuan: "1.0",
	})
	if err != nil {
		t.Fatalf("daftar: %v", err)
	}
	return h
}

func TestBaruAuthMemakaiBiaya12(t *testing.T) {
	layanan, err := BaruAuth(baruRepoPalsu(), token.BaruPembuat(kunciTes, umurAccess, nil), umurRefresh)
	if err != nil {
		t.Fatal(err)
	}
	if layanan.biaya != 12 {
		t.Errorf("biaya bcrypt = %d, mau 12", layanan.biaya)
	}
	if biaya, _ := bcrypt.Cost(layanan.hashPalsu); biaya != 12 {
		t.Errorf("biaya hash palsu = %d, mau 12 agar waktunya sama dengan hash asli", biaya)
	}
}

func TestDaftar(t *testing.T) {
	p := siapkan(t)
	h := p.daftar(t)

	if h.AccessToken == "" || h.RefreshToken == "" {
		t.Fatal("token kosong")
	}
	id, err := p.pembuat.Periksa(h.AccessToken)
	if err != nil || id.PenggunaID != h.Pengguna.ID || id.Peran != token.PeranPengguna {
		t.Errorf("access token tidak memuat pengguna_id dan peran yang benar: %+v %v", id, err)
	}

	disimpan := p.repo.pengguna[h.Pengguna.ID]
	if disimpan.KataSandiHash == sandiTes || strings.Contains(disimpan.KataSandiHash, sandiTes) {
		t.Fatal("kata sandi tersimpan apa adanya")
	}
	if bcrypt.CompareHashAndPassword([]byte(disimpan.KataSandiHash), []byte(sandiTes)) != nil {
		t.Error("hash bcrypt tidak cocok dengan kata sandi")
	}

	// Refresh token hanya tersimpan sebagai hash.
	for hash := range p.repo.token {
		if hash == h.RefreshToken {
			t.Fatal("refresh token tersimpan apa adanya")
		}
	}
	if _, ada := p.repo.token[token.HashRefreshToken(h.RefreshToken)]; !ada {
		t.Error("hash refresh token tidak tersimpan")
	}
}

func TestDaftarSelaluPeranPengguna(t *testing.T) {
	p := siapkan(t)
	h := p.daftar(t)
	if p.repo.terakhir.Peran != token.PeranPengguna || h.Pengguna.Peran != token.PeranPengguna {
		t.Fatalf("peran = %q / %q, mau pengguna", p.repo.terakhir.Peran, h.Pengguna.Peran)
	}
	if p.repo.terakhir.PersetujuanPada == nil || p.repo.terakhir.VersiPersetujuan == nil ||
		*p.repo.terakhir.VersiPersetujuan != "1.0" {
		t.Error("persetujuan pendaftaran tidak tersimpan")
	}
}

// Nomor yang sama ditulis dengan bentuk lain (0812-..., 62812...) harus
// ditolak, karena validasi menormalkannya ke bentuk tersimpan yang sama.
func TestDaftarNomorHPKembar(t *testing.T) {
	p := siapkan(t)
	p.daftar(t)
	jumlahToken := len(p.repo.token)

	for _, bentuk := range []string{"0812-3456-7890", "6281234567890", "+62 812 3456 7890"} {
		data, rincian := ValidasiDaftar("Lain", bentuk, sandiTes, true, "1.0")
		if len(rincian) > 0 {
			t.Fatalf("%q: rincian = %v", bentuk, rincian)
		}
		_, err := p.layanan.Daftar(context.Background(), data)
		if !errors.Is(err, ErrNomorHPSudahAda) {
			t.Fatalf("%q: galat = %v, mau ErrNomorHPSudahAda", bentuk, err)
		}
	}
	if len(p.repo.pengguna) != 1 || len(p.repo.token) != jumlahToken {
		t.Error("pendaftaran gagal tetap menyimpan data")
	}
}

func TestMasuk(t *testing.T) {
	p := siapkan(t)
	daftar := p.daftar(t)

	t.Run("kata sandi benar", func(t *testing.T) {
		h, err := p.layanan.Masuk(context.Background(), nomorHPTes, sandiTes)
		if err != nil {
			t.Fatalf("galat: %v", err)
		}
		if h.Pengguna.ID != daftar.Pengguna.ID || h.AccessToken == "" || h.RefreshToken == "" {
			t.Errorf("hasil masuk tidak lengkap: %+v", h.Pengguna)
		}
	})

	t.Run("kata sandi salah", func(t *testing.T) {
		if _, err := p.layanan.Masuk(context.Background(), nomorHPTes, "salah-sandi-123"); !errors.Is(err, ErrKredensialSalah) {
			t.Errorf("galat = %v, mau ErrKredensialSalah", err)
		}
	})

	t.Run("bentuk nomor lain masuk ke akun yang sama", func(t *testing.T) {
		nomor, rincian := ValidasiMasuk("0812 3456 7890")
		if len(rincian) > 0 {
			t.Fatalf("rincian = %v", rincian)
		}
		h, err := p.layanan.Masuk(context.Background(), nomor, sandiTes)
		if err != nil || h.Pengguna.ID != daftar.Pengguna.ID {
			t.Errorf("hasil = %+v, galat %v", h.Pengguna, err)
		}
	})

	t.Run("nomor tidak ada tetap membandingkan hash palsu", func(t *testing.T) {
		var dibandingkan [][]byte
		asli := p.layanan.bandingkan
		p.layanan.bandingkan = func(hash, sandi []byte) error {
			dibandingkan = append(dibandingkan, hash)
			return asli(hash, sandi)
		}
		defer func() { p.layanan.bandingkan = asli }()

		_, err := p.layanan.Masuk(context.Background(), "+6281299999999", sandiTes)
		if !errors.Is(err, ErrKredensialSalah) {
			t.Fatalf("galat = %v, mau ErrKredensialSalah (sama dengan sandi salah)", err)
		}
		if len(dibandingkan) != 1 || !bytes.Equal(dibandingkan[0], p.layanan.hashPalsu) {
			t.Error("bcrypt tidak dijalankan untuk nomor yang tidak ada; waktu balasan bisa membocorkan nomor terdaftar")
		}
	})

	t.Run("akun nonaktif", func(t *testing.T) {
		pg := p.repo.pengguna[daftar.Pengguna.ID]
		pg.Aktif = false
		p.repo.pengguna[pg.ID] = pg
		defer func() { pg.Aktif = true; p.repo.pengguna[pg.ID] = pg }()

		if _, err := p.layanan.Masuk(context.Background(), nomorHPTes, sandiTes); !errors.Is(err, ErrKredensialSalah) {
			t.Errorf("galat = %v, mau ErrKredensialSalah", err)
		}
	})
}

func TestSegarkanRotasi(t *testing.T) {
	p := siapkan(t)
	awal := p.daftar(t)

	baru, err := p.layanan.Segarkan(context.Background(), awal.RefreshToken)
	if err != nil {
		t.Fatalf("segarkan: %v", err)
	}
	if baru.RefreshToken == awal.RefreshToken {
		t.Error("refresh token tidak diganti")
	}
	if _, err := p.pembuat.Periksa(baru.AccessToken); err != nil {
		t.Errorf("access token baru tidak sah: %v", err)
	}
	lama := p.repo.token[token.HashRefreshToken(awal.RefreshToken)]
	if lama.DicabutPada == nil {
		t.Error("token lama tidak dicabut")
	}
	if n := p.repo.tokenAktif(awal.Pengguna.ID); n != 1 {
		t.Errorf("token aktif = %d, mau 1", n)
	}

	// Token baru bisa dipakai lagi.
	if _, err := p.layanan.Segarkan(context.Background(), baru.RefreshToken); err != nil {
		t.Errorf("token hasil rotasi ditolak: %v", err)
	}
}

func TestSegarkanTokenLamaDipakaiUlang(t *testing.T) {
	p := siapkan(t)
	awal := p.daftar(t)
	// Sesi kedua (misalnya HP lain) milik pengguna yang sama.
	lain, err := p.layanan.Masuk(context.Background(), nomorHPTes, sandiTes)
	if err != nil {
		t.Fatal(err)
	}
	baru, err := p.layanan.Segarkan(context.Background(), awal.RefreshToken)
	if err != nil {
		t.Fatal(err)
	}

	_, err = p.layanan.Segarkan(context.Background(), awal.RefreshToken)
	if !errors.Is(err, ErrSesiTidakSah) {
		t.Fatalf("galat = %v, mau ErrSesiTidakSah", err)
	}
	if n := p.repo.tokenAktif(awal.Pengguna.ID); n != 0 {
		t.Fatalf("masih ada %d token aktif; seluruh rangkaian seharusnya dicabut", n)
	}
	for _, rt := range []string{baru.RefreshToken, lain.RefreshToken} {
		if _, err := p.layanan.Segarkan(context.Background(), rt); !errors.Is(err, ErrSesiTidakSah) {
			t.Errorf("token lain pengguna itu masih bisa dipakai: %v", err)
		}
	}
}

func TestSegarkanDitolak(t *testing.T) {
	t.Run("token tidak dikenal", func(t *testing.T) {
		p := siapkan(t)
		p.daftar(t)
		if _, err := p.layanan.Segarkan(context.Background(), "token-karangan"); !errors.Is(err, ErrSesiTidakSah) {
			t.Errorf("galat = %v", err)
		}
	})

	t.Run("token kedaluwarsa", func(t *testing.T) {
		p := siapkan(t)
		h := p.daftar(t)
		p.majukan(umurRefresh)
		if _, err := p.layanan.Segarkan(context.Background(), h.RefreshToken); !errors.Is(err, ErrSesiTidakSah) {
			t.Errorf("galat = %v", err)
		}
	})

	t.Run("akun nonaktif", func(t *testing.T) {
		p := siapkan(t)
		h := p.daftar(t)
		pg := p.repo.pengguna[h.Pengguna.ID]
		pg.Aktif = false
		p.repo.pengguna[pg.ID] = pg
		if _, err := p.layanan.Segarkan(context.Background(), h.RefreshToken); !errors.Is(err, ErrSesiTidakSah) {
			t.Errorf("galat = %v", err)
		}
	})
}

func TestKeluar(t *testing.T) {
	p := siapkan(t)
	h := p.daftar(t)

	if err := p.layanan.Keluar(context.Background(), h.RefreshToken); err != nil {
		t.Fatalf("keluar: %v", err)
	}
	if p.repo.tokenAktif(h.Pengguna.ID) != 0 {
		t.Error("token tidak dicabut")
	}
	// Diulang, atau dengan token karangan, tetap tanpa galat.
	if err := p.layanan.Keluar(context.Background(), h.RefreshToken); err != nil {
		t.Errorf("keluar kedua: %v", err)
	}
	if err := p.layanan.Keluar(context.Background(), "token-karangan"); err != nil {
		t.Errorf("keluar token karangan: %v", err)
	}
	if _, err := p.layanan.Segarkan(context.Background(), h.RefreshToken); !errors.Is(err, ErrSesiTidakSah) {
		t.Errorf("token setelah keluar masih bisa dipakai: %v", err)
	}
}

func TestSaya(t *testing.T) {
	p := siapkan(t)
	h := p.daftar(t)

	profil, err := p.layanan.Saya(context.Background(), h.Pengguna.ID)
	if err != nil || profil.NomorHP != nomorHPTes || profil.Peran != token.PeranPengguna {
		t.Errorf("profil = %+v, galat %v", profil, err)
	}
	if _, err := p.layanan.Saya(context.Background(), "id-tidak-ada"); !errors.Is(err, ErrPenggunaTidakAda) {
		t.Errorf("galat = %v, mau ErrPenggunaTidakAda", err)
	}
}
