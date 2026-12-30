package handler

// Tes bahwa peran admin tidak bisa didapat lewat API: pendaftaran selalu
// menghasilkan peran pengguna, dan tidak ada rute pendaftaran admin.

import (
	"context"
	"encoding/json"
	"net/http"
	"strings"
	"testing"
	"time"

	"github.com/go-chi/chi/v5"

	"siputri/internal/repository"
	"siputri/internal/service"
	"siputri/internal/token"
)

// repoPencatat adalah repository palsu minimal yang mencatat isian
// BuatPengguna, untuk menguji jalur handler sampai service yang asli.
type repoPencatat struct {
	dibuat []repository.PenggunaBaru
}

func (r *repoPencatat) BuatPengguna(_ context.Context, b repository.PenggunaBaru) (repository.Pengguna, error) {
	r.dibuat = append(r.dibuat, b)
	return repository.Pengguna{ID: "id-baru", Nama: b.Nama, NomorHP: b.NomorHP, Peran: b.Peran, Aktif: true}, nil
}
func (r *repoPencatat) CariPenggunaNomorHP(context.Context, string) (repository.Pengguna, error) {
	return repository.Pengguna{}, repository.ErrTidakDitemukan
}
func (r *repoPencatat) GantiKataSandi(context.Context, string, string) error { return nil }
func (r *repoPencatat) CariPenggunaID(context.Context, string) (repository.Pengguna, error) {
	return repository.Pengguna{}, repository.ErrTidakDitemukan
}
func (r *repoPencatat) SimpanRefreshToken(context.Context, string, string, time.Time) error {
	return nil
}
func (r *repoPencatat) KunciRefreshToken(context.Context, string) (repository.RefreshToken, error) {
	return repository.RefreshToken{}, repository.ErrTidakDitemukan
}
func (r *repoPencatat) CabutRefreshToken(context.Context, string, time.Time) error { return nil }
func (r *repoPencatat) CabutSemuaRefreshToken(context.Context, string, time.Time) error {
	return nil
}
func (r *repoPencatat) Transaksi(_ context.Context, fn func(repository.Auth) error) error {
	return fn(r)
}

func TestDaftarTidakBisaMemilihPeranAdmin(t *testing.T) {
	repo := &repoPencatat{}
	pembuat := token.BaruPembuat(kunciTes, 15*time.Minute, nil)
	layanan, err := service.BaruAuth(repo, pembuat, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	r := Router(Dependensi{DB: &dbPalsu{}, Auth: layanan, Token: pembuat})

	isi := strings.Replace(daftarSah, `"setuju":true`, `"setuju":true,"peran":"admin","role":"admin"`, 1)
	rec := kirim(r, http.MethodPost, "/api/v1/auth/daftar", isi, "")
	if rec.Code != http.StatusCreated {
		t.Fatalf("status = %d: %s", rec.Code, rec.Body.String())
	}

	if len(repo.dibuat) != 1 || repo.dibuat[0].Peran != token.PeranPengguna {
		t.Fatalf("peran yang disimpan = %+v, mau pengguna", repo.dibuat)
	}
	var b balasanMasuk
	_ = json.Unmarshal(rec.Body.Bytes(), &b)
	if b.Pengguna.Peran != token.PeranPengguna {
		t.Errorf("peran di balasan = %q", b.Pengguna.Peran)
	}
	id, err := pembuat.Periksa(b.AccessToken)
	if err != nil || id.Peran != token.PeranPengguna {
		t.Errorf("peran di access token = %q (%v)", id.Peran, err)
	}
}

// Daftar semua rute dicocokkan dengan daftar yang diizinkan, sehingga rute
// baru (termasuk pendaftaran admin) tidak bisa muncul tanpa tes ini diubah.
func TestTidakAdaRutePendaftaranAdmin(t *testing.T) {
	r, _ := routerTes(&layananPalsu{})
	rute, ok := r.(chi.Routes)
	if !ok {
		t.Fatal("router bukan chi.Routes")
	}
	diizinkan := map[string]bool{
		"GET /api/v1/kesehatan":      true,
		"POST /api/v1/auth/daftar":   true,
		"POST /api/v1/auth/masuk":    true,
		"POST /api/v1/auth/segarkan": true,
		"POST /api/v1/auth/keluar":   true,
		"GET /api/v1/saya":           true,
		"POST /api/v1/sinkron":       true,
		// Admin hanya GET: tidak ada endpoint admin yang mengubah data.
		"GET /api/v1/admin/ringkasan":             true,
		"GET /api/v1/admin/kepatuhan":             true,
		"GET /api/v1/admin/pengguna":              true,
		"GET /api/v1/admin/pengguna/{id}":         true,
		"GET /api/v1/admin/pengguna/{id}/riwayat": true,
	}
	ditemukan := 0
	err := chi.Walk(rute, func(metode, alamat string, _ http.Handler, _ ...func(http.Handler) http.Handler) error {
		ditemukan++
		alamat = strings.ReplaceAll(alamat, "/*/", "/")
		if strings.HasPrefix(alamat, "/api/v1/admin/") && strings.HasSuffix(alamat, "/*") {
			// Penangkap /admin/*: hanya membalas 404 setelah
			// pemeriksaan token dan peran.
			return nil
		}
		if !diizinkan[metode+" "+alamat] {
			t.Errorf("rute tidak terduga: %s %s", metode, alamat)
		}
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	if ditemukan < len(diizinkan) {
		t.Errorf("hanya %d rute ditelusuri; tes ini tidak memeriksa apa-apa", ditemukan)
	}
}
