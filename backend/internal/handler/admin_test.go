package handler

// Tes hak akses endpoint admin tanpa database: setiap rute /admin menolak
// tanpa token (401) dan peran pengguna (403), dan admin tidak punya jalan
// untuk mengubah data.

import (
	"context"
	"net/http"
	"strings"
	"testing"
	"time"

	"github.com/go-chi/chi/v5"

	"siputri/internal/service"
	"siputri/internal/token"
)

// adminPalsu meniru service.Laporan dan menghitung pemanggilan.
type adminPalsu struct {
	dipanggil int
}

func (a *adminPalsu) Ringkasan(context.Context, string) (service.Ringkasan, error) {
	a.dipanggil++
	return service.Ringkasan{Tanggal: "2026-12-05"}, nil
}

func (a *adminPalsu) DaftarPengguna(context.Context, string, int, int, service.Rentang, *bool) (service.HalamanPengguna, error) {
	a.dipanggil++
	return service.HalamanPengguna{Halaman: 1, PerHalaman: 20}, nil
}

func (a *adminPalsu) RincianPengguna(context.Context, string) (service.RincianPengguna, error) {
	a.dipanggil++
	return service.RincianPengguna{}, nil
}

func (a *adminPalsu) Riwayat(context.Context, string, service.Rentang) (service.Riwayat, error) {
	a.dipanggil++
	return service.Riwayat{}, nil
}

func (a *adminPalsu) Kepatuhan(context.Context, service.Rentang) (service.KepatuhanKeseluruhan, error) {
	a.dipanggil++
	return service.KepatuhanKeseluruhan{}, nil
}

func routerAdminTes(a *adminPalsu, s *sinkronPalsu) (http.Handler, *token.Pembuat) {
	pembuat := token.BaruPembuat(kunciTes, 15*time.Minute, nil)
	return Router(Dependensi{DB: &dbPalsu{}, Auth: &layananPalsu{}, Sinkron: s, Admin: a, Token: pembuat}), pembuat
}

// ruteAdmin mengumpulkan semua alamat GET di bawah /admin dari router,
// sehingga endpoint admin baru otomatis ikut diuji.
func ruteAdmin(t *testing.T, h http.Handler) []string {
	t.Helper()
	var daftar []string
	err := chi.Walk(h.(chi.Routes), func(metode, alamat string, _ http.Handler, _ ...func(http.Handler) http.Handler) error {
		alamat = strings.ReplaceAll(alamat, "/*/", "/")
		if metode == http.MethodGet && strings.HasPrefix(alamat, "/api/v1/admin/") && !strings.HasSuffix(alamat, "/*") {
			daftar = append(daftar, strings.ReplaceAll(alamat, "{id}", "00000000-0000-4000-8000-000000000001"))
		}
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}
	if len(daftar) < 5 {
		t.Fatalf("rute admin yang ditemukan hanya %v", daftar)
	}
	return daftar
}

// Baris keamanan 2: pengguna biasa ditolak di SEMUA /admin/*.
func TestAdminDitolakTanpaPeranAdmin(t *testing.T) {
	a := &adminPalsu{}
	r, pembuat := routerAdminTes(a, &sinkronPalsu{})
	tokPengguna := tokenUntuk(t, pembuat, "id-pengguna", token.PeranPengguna)
	alamat := append(ruteAdmin(t, r), "/api/v1/admin", "/api/v1/admin/tidak-ada")

	for _, al := range alamat {
		if rec := kirim(r, http.MethodGet, al, "", ""); rec.Code != http.StatusUnauthorized {
			t.Errorf("%s tanpa token: %d, mau 401", al, rec.Code)
		}
		rec := kirim(r, http.MethodGet, al, "", tokPengguna)
		if rec.Code != http.StatusForbidden {
			t.Errorf("%s dengan peran pengguna: %d, mau 403", al, rec.Code)
			continue
		}
		if k := bacaKesalahan(t, rec); k.Kesalahan.Kode != "DILARANG" {
			t.Errorf("%s: kode %q", al, k.Kesalahan.Kode)
		}
	}
	if a.dipanggil != 0 {
		t.Errorf("service admin terpanggil %d kali tanpa peran admin", a.dipanggil)
	}
}

func TestAdminBolehMembaca(t *testing.T) {
	a := &adminPalsu{}
	r, pembuat := routerAdminTes(a, &sinkronPalsu{})
	tokAdmin := tokenUntuk(t, pembuat, "id-admin", token.PeranAdmin)
	for _, al := range ruteAdmin(t, r) {
		if rec := kirim(r, http.MethodGet, al, "", tokAdmin); rec.Code != http.StatusOK {
			t.Errorf("%s dengan peran admin: %d: %s", al, rec.Code, rec.Body.String())
		}
	}
}

// Baris keamanan 3: admin tidak bisa mengubah log pengguna. Tidak ada
// metode selain GET di /admin, dan /sinkron menolak admin.
func TestAdminTidakBisaMengubah(t *testing.T) {
	a := &adminPalsu{}
	s := &sinkronPalsu{}
	r, pembuat := routerAdminTes(a, s)
	tokAdmin := tokenUntuk(t, pembuat, "id-admin", token.PeranAdmin)
	isi := `{"log_minum":[{"id":"x","status":"dilewati"}]}`

	for _, al := range ruteAdmin(t, r) {
		for _, metode := range []string{http.MethodPost, http.MethodPut, http.MethodPatch, http.MethodDelete} {
			rec := kirim(r, metode, al, isi, tokAdmin)
			if rec.Code != http.StatusNotFound {
				t.Errorf("%s %s: %d, mau 404", metode, al, rec.Code)
				continue
			}
			bacaKesalahan(t, rec)
		}
	}
	if a.dipanggil != 0 {
		t.Errorf("service admin terpanggil %d kali oleh metode pengubah", a.dipanggil)
	}

	if rec := kirim(r, http.MethodPost, "/api/v1/sinkron", isi, tokAdmin); rec.Code != http.StatusForbidden {
		t.Errorf("admin ke /sinkron: %d, mau 403", rec.Code)
	}
	if s.dipanggil != 0 {
		t.Error("service sinkron terpanggil dengan token admin")
	}
}

func TestAdminParameterTidakSah(t *testing.T) {
	a := &adminPalsu{}
	r, pembuat := routerAdminTes(a, &sinkronPalsu{})
	tokAdmin := tokenUntuk(t, pembuat, "id-admin", token.PeranAdmin)
	for _, al := range []string{
		"/api/v1/admin/pengguna?halaman=abc",
		"/api/v1/admin/pengguna?per_halaman=0",
		"/api/v1/admin/pengguna?halaman=-1",
		"/api/v1/admin/pengguna?sedang_haid=ya",
		"/api/v1/admin/pengguna?sedang_haid=1",
	} {
		rec := kirim(r, http.MethodGet, al, "", tokAdmin)
		if rec.Code != http.StatusBadRequest {
			t.Errorf("%s: %d, mau 400", al, rec.Code)
			continue
		}
		if k := bacaKesalahan(t, rec); k.Kesalahan.Kode != "VALIDASI_GAGAL" {
			t.Errorf("%s: kode %q", al, k.Kesalahan.Kode)
		}
	}
	if a.dipanggil != 0 {
		t.Error("service terpanggil walau parameter tidak sah")
	}
}
