package middleware

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"siputri/internal/token"
)

var kunciTes = []byte("kunci-tes-0123456789-0123456789-xyz")

// tangkapIdentitas adalah handler akhir yang menyimpan identitas dari context.
func tangkapIdentitas(dapat *token.Identitas) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		id, ok := IdentitasDari(r.Context())
		if ok {
			*dapat = id
		}
		w.WriteHeader(http.StatusOK)
	})
}

func kodeKesalahan(t *testing.T, rec *httptest.ResponseRecorder) string {
	t.Helper()
	var isi struct {
		Kesalahan struct{ Kode, Pesan string } `json:"kesalahan"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &isi); err != nil {
		t.Fatalf("balasan bukan JSON kesalahan: %s", rec.Body.String())
	}
	return isi.Kesalahan.Kode
}

func TestAutentikasi(t *testing.T) {
	pembuat := token.BaruPembuat(kunciTes, 15*time.Minute, nil)
	sah, _ := pembuat.Terbitkan(token.Identitas{PenggunaID: "id-a", Peran: token.PeranPengguna})
	lain, _ := token.BaruPembuat([]byte("kunci-lain-0123456789-0123456789-xyz"), 15*time.Minute, nil).
		Terbitkan(token.Identitas{PenggunaID: "id-a", Peran: token.PeranAdmin})

	tes := []struct {
		nama   string
		header string
		mau    int
	}{
		{"tanpa header", "", http.StatusUnauthorized},
		{"bukan Bearer", "Basic abc", http.StatusUnauthorized},
		{"Bearer kosong", "Bearer ", http.StatusUnauthorized},
		{"token rusak", "Bearer bukan-token", http.StatusUnauthorized},
		{"tanda tangan salah", "Bearer " + lain, http.StatusUnauthorized},
		{"token sah", "Bearer " + sah, http.StatusOK},
		{"huruf kecil bearer", "bearer " + sah, http.StatusOK},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			var dapat token.Identitas
			h := Autentikasi(pembuat)(tangkapIdentitas(&dapat))
			req := httptest.NewRequest(http.MethodGet, "/saya", nil)
			if tt.header != "" {
				req.Header.Set("Authorization", tt.header)
			}
			rec := httptest.NewRecorder()
			h.ServeHTTP(rec, req)

			if rec.Code != tt.mau {
				t.Fatalf("status = %d, mau %d", rec.Code, tt.mau)
			}
			if tt.mau == http.StatusUnauthorized {
				if kode := kodeKesalahan(t, rec); kode != "TIDAK_TERAUTENTIKASI" {
					t.Errorf("kode = %q", kode)
				}
				return
			}
			if dapat.PenggunaID != "id-a" || dapat.Peran != token.PeranPengguna {
				t.Errorf("identitas di context = %+v", dapat)
			}
		})
	}
}

func TestWajibPeran(t *testing.T) {
	tes := []struct {
		nama  string
		peran string
		ada   bool
		mau   int
	}{
		{"admin boleh", token.PeranAdmin, true, http.StatusOK},
		{"pengguna ditolak 403", token.PeranPengguna, true, http.StatusForbidden},
		{"tanpa identitas 401", "", false, http.StatusUnauthorized},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			var dapat token.Identitas
			h := WajibPeran(token.PeranAdmin)(tangkapIdentitas(&dapat))
			req := httptest.NewRequest(http.MethodGet, "/admin/x", nil)
			if tt.ada {
				req = req.WithContext(DenganIdentitas(req.Context(), token.Identitas{PenggunaID: "id", Peran: tt.peran}))
			}
			rec := httptest.NewRecorder()
			h.ServeHTTP(rec, req)
			if rec.Code != tt.mau {
				t.Fatalf("status = %d, mau %d", rec.Code, tt.mau)
			}
			if tt.mau == http.StatusForbidden && kodeKesalahan(t, rec) != "DILARANG" {
				t.Error("kode bukan DILARANG")
			}
		})
	}
}
