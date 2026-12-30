package handler

// Endpoint autentikasi (docs/05): /auth/daftar, /auth/masuk,
// /auth/segarkan, /auth/keluar, dan /saya.

import (
	"context"
	"encoding/json"
	"errors"
	"io"
	"log/slog"
	"net/http"
	"strings"
	"time"

	"siputri/internal/balasan"
	"siputri/internal/middleware"
	"siputri/internal/service"
)

// Batas isi permintaan. Batas isian pendaftaran ada di service.
const (
	panjangRefreshTokenMaks = 200
	ukuranBodyMaks          = 16 << 10 // 16 KB, jauh di atas isian yang wajar
)

// Pesan khusus autentikasi. Pesan gagal masuk SAMA untuk nomor HP yang
// tidak terdaftar dan kata sandi salah (docs/07).
const (
	PesanMasukGagal      = "Nomor HP atau kata sandi salah."
	PesanNomorHPSudahAda = "Nomor HP sudah terdaftar. Silakan masuk."
	pesanFormatTidakSah  = "Format permintaan tidak sesuai."
	pesanIsiTerlaluBesar = "Isi permintaan terlalu besar."
)

// LayananAuth adalah bagian service.Auth yang dipakai handler.
type LayananAuth interface {
	Daftar(ctx context.Context, d service.DataDaftar) (service.HasilMasuk, error)
	Masuk(ctx context.Context, nomorHP, kataSandi string) (service.HasilMasuk, error)
	Segarkan(ctx context.Context, refreshToken string) (service.HasilMasuk, error)
	Keluar(ctx context.Context, refreshToken string) error
	Saya(ctx context.Context, penggunaID string) (service.Profil, error)
}

// Auth menangani endpoint autentikasi.
type Auth struct {
	Layanan LayananAuth
}

// Bentuk JSON permintaan dan balasan.
type (
	permintaanDaftar struct {
		Nama             string `json:"nama"`
		NomorHP          string `json:"nomor_hp"`
		KataSandi        string `json:"kata_sandi"`
		Setuju           bool   `json:"setuju"`
		VersiPersetujuan string `json:"versi_persetujuan"`
	}
	permintaanMasuk struct {
		NomorHP   string `json:"nomor_hp"`
		KataSandi string `json:"kata_sandi"`
	}
	permintaanToken struct {
		RefreshToken string `json:"refresh_token"`
	}
	penggunaJSON struct {
		ID      string `json:"id"`
		Nama    string `json:"nama"`
		NomorHP string `json:"nomor_hp"`
		Peran   string `json:"peran"`
	}
	balasanMasuk struct {
		Pengguna     penggunaJSON `json:"pengguna"`
		AccessToken  string       `json:"access_token"`
		RefreshToken string       `json:"refresh_token"`
	}
	balasanSaya struct {
		ID              string     `json:"id"`
		Nama            string     `json:"nama"`
		NomorHP         string     `json:"nomor_hp"`
		Peran           string     `json:"peran"`
		TerakhirSinkron *time.Time `json:"terakhir_sinkron"`
		// PernahHaid: null bila belum dijawab.
		PernahHaid *bool `json:"pernah_haid"`
	}
)

// Daftar menangani POST /auth/daftar.
func (h Auth) Daftar(w http.ResponseWriter, r *http.Request) {
	var p permintaanDaftar
	if !bacaJSON(w, r, &p) {
		return
	}
	data, rincian := service.ValidasiDaftar(p.Nama, p.NomorHP, p.KataSandi, p.Setuju, p.VersiPersetujuan)
	if len(rincian) > 0 {
		balasan.GagalRinci(w, http.StatusBadRequest,
			balasan.KodeValidasiGagal, balasan.PesanValidasiGagal, rincian)
		return
	}
	hasil, err := h.Layanan.Daftar(r.Context(), data)
	if err != nil {
		tulisGalatAuth(w, err)
		return
	}
	balasan.JSON(w, http.StatusCreated, balasanMasukDari(hasil))
}

// Masuk menangani POST /auth/masuk.
func (h Auth) Masuk(w http.ResponseWriter, r *http.Request) {
	var p permintaanMasuk
	if !bacaJSON(w, r, &p) {
		return
	}
	// Nomor dinormalkan dulu agar 0812..., 62812..., dan +62812... masuk ke
	// akun yang sama. Nomor yang bentuknya tidak sah tidak mungkin terdaftar,
	// jadi menolaknya dengan 400 tidak membocorkan nomor mana yang terdaftar.
	nomorHP, rincian := service.ValidasiMasuk(p.NomorHP)
	if p.KataSandi == "" {
		rincian["kata_sandi"] = "wajib diisi"
	}
	if len(rincian) > 0 {
		balasan.GagalRinci(w, http.StatusBadRequest,
			balasan.KodeValidasiGagal, balasan.PesanValidasiGagal, rincian)
		return
	}
	hasil, err := h.Layanan.Masuk(r.Context(), nomorHP, p.KataSandi)
	if err != nil {
		tulisGalatAuth(w, err)
		return
	}
	balasan.JSON(w, http.StatusOK, balasanMasukDari(hasil))
}

// Segarkan menangani POST /auth/segarkan.
func (h Auth) Segarkan(w http.ResponseWriter, r *http.Request) {
	rt, ok := bacaRefreshToken(w, r)
	if !ok {
		return
	}
	hasil, err := h.Layanan.Segarkan(r.Context(), rt)
	if err != nil {
		tulisGalatAuth(w, err)
		return
	}
	balasan.JSON(w, http.StatusOK, balasanMasukDari(hasil))
}

// Keluar menangani POST /auth/keluar. Selalu 204 bila format benar, juga
// untuk token yang tidak dikenal, agar aman diulang.
func (h Auth) Keluar(w http.ResponseWriter, r *http.Request) {
	rt, ok := bacaRefreshToken(w, r)
	if !ok {
		return
	}
	if err := h.Layanan.Keluar(r.Context(), rt); err != nil {
		tulisGalatAuth(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

// Saya menangani GET /saya. pengguna_id diambil dari access token di
// context, tidak pernah dari isi permintaan.
func (h Auth) Saya(w http.ResponseWriter, r *http.Request) {
	id, ok := middleware.IdentitasDari(r.Context())
	if !ok {
		balasan.Gagal(w, http.StatusUnauthorized,
			balasan.KodeTidakTerautentikasi, balasan.PesanTidakTerautentikasi)
		return
	}
	p, err := h.Layanan.Saya(r.Context(), id.PenggunaID)
	if err != nil {
		tulisGalatAuth(w, err)
		return
	}
	var sinkron *time.Time
	if p.TerakhirSinkron != nil {
		utc := p.TerakhirSinkron.UTC()
		sinkron = &utc
	}
	balasan.JSON(w, http.StatusOK, balasanSaya{
		ID: p.ID, Nama: p.Nama, NomorHP: p.NomorHP, Peran: p.Peran, TerakhirSinkron: sinkron,
		PernahHaid: p.PernahHaid,
	})
}

// bacaRefreshToken membaca {"refresh_token": "..."} dan memeriksa panjangnya.
func bacaRefreshToken(w http.ResponseWriter, r *http.Request) (string, bool) {
	var p permintaanToken
	if !bacaJSON(w, r, &p) {
		return "", false
	}
	rt := strings.TrimSpace(p.RefreshToken)
	if rt == "" || len(rt) > panjangRefreshTokenMaks {
		balasan.GagalRinci(w, http.StatusBadRequest, balasan.KodeValidasiGagal,
			balasan.PesanValidasiGagal, map[string]string{"refresh_token": "wajib diisi"})
		return "", false
	}
	return rt, true
}

// bacaJSON membaca isi permintaan JSON dengan batas ukuran bawaan. Bila
// gagal, balasan 400 sudah ditulis dan hasilnya false.
func bacaJSON(w http.ResponseWriter, r *http.Request, tujuan any) bool {
	return bacaJSONBatas(w, r, tujuan, ukuranBodyMaks)
}

// bacaJSONBatas sama dengan bacaJSON dengan batas ukuran sendiri.
func bacaJSONBatas(w http.ResponseWriter, r *http.Request, tujuan any, batas int64) bool {
	dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, batas))
	if err := dec.Decode(tujuan); err != nil {
		var terlaluBesar *http.MaxBytesError
		pesan := pesanFormatTidakSah
		if errors.As(err, &terlaluBesar) {
			pesan = pesanIsiTerlaluBesar
		}
		balasan.Gagal(w, http.StatusBadRequest, balasan.KodeValidasiGagal, pesan)
		return false
	}
	// Tolak isi tambahan setelah objek JSON pertama.
	if err := dec.Decode(&struct{}{}); !errors.Is(err, io.EOF) {
		balasan.Gagal(w, http.StatusBadRequest, balasan.KodeValidasiGagal, pesanFormatTidakSah)
		return false
	}
	return true
}

// tulisGalatAuth menerjemahkan galat service menjadi balasan HTTP. Galat
// tak terduga dicatat (sudah tanpa data pribadi) dan dibalas pesan umum.
func tulisGalatAuth(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, service.ErrKredensialSalah):
		balasan.Gagal(w, http.StatusUnauthorized, balasan.KodeTidakTerautentikasi, PesanMasukGagal)
	case errors.Is(err, service.ErrSesiTidakSah), errors.Is(err, service.ErrPenggunaTidakAda):
		balasan.Gagal(w, http.StatusUnauthorized,
			balasan.KodeTidakTerautentikasi, balasan.PesanTidakTerautentikasi)
	case errors.Is(err, service.ErrNomorHPSudahAda):
		balasan.Gagal(w, http.StatusConflict, balasan.KodeSudahAda, PesanNomorHPSudahAda)
	default:
		slog.Error("galat autentikasi", "galat", err)
		balasan.Gagal(w, http.StatusInternalServerError,
			balasan.KodeKesalahanServer, balasan.PesanKesalahanServer)
	}
}

func balasanMasukDari(h service.HasilMasuk) balasanMasuk {
	return balasanMasuk{
		Pengguna: penggunaJSON{
			ID: h.Pengguna.ID, Nama: h.Pengguna.Nama,
			NomorHP: h.Pengguna.NomorHP, Peran: h.Pengguna.Peran,
		},
		AccessToken:  h.AccessToken,
		RefreshToken: h.RefreshToken,
	}
}
