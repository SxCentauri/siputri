package handler

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

// dbPalsu menggantikan database sungguhan di tes.
type dbPalsu struct {
	galat     error
	tunggu    bool // bila true, menunggu sampai batas waktu habis
	dipanggil int
}

func (d *dbPalsu) Periksa(ctx context.Context) error {
	d.dipanggil++
	if d.tunggu {
		<-ctx.Done()
		return ctx.Err()
	}
	return d.galat
}

type isiKesalahan struct {
	Kesalahan struct {
		Kode  string `json:"kode"`
		Pesan string `json:"pesan"`
	} `json:"kesalahan"`
}

func TestKesehatan(t *testing.T) {
	// Teks galat yang menyerupai galat database asli. Tidak boleh sampai
	// ke pemanggil.
	galatRahasia := errors.New("password authentication failed for user siputri_app")

	tes := []struct {
		nama      string
		db        *dbPalsu
		mauStatus int
		mauKode   string
	}{
		{nama: "database sehat", db: &dbPalsu{}, mauStatus: http.StatusOK},
		{
			nama:      "database gagal",
			db:        &dbPalsu{galat: galatRahasia},
			mauStatus: http.StatusServiceUnavailable,
			mauKode:   "LAYANAN_TIDAK_TERSEDIA",
		},
		{
			nama:      "database tidak menjawab sampai batas waktu",
			db:        &dbPalsu{tunggu: true},
			mauStatus: http.StatusServiceUnavailable,
			mauKode:   "LAYANAN_TIDAK_TERSEDIA",
		},
	}

	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			h := Kesehatan{DB: tt.db, BatasWaktu: 50 * time.Millisecond}
			rec := httptest.NewRecorder()
			req := httptest.NewRequest(http.MethodGet, "/api/v1/kesehatan", nil)

			mulai := time.Now()
			h.ServeHTTP(rec, req)
			if lama := time.Since(mulai); lama > time.Second {
				t.Errorf("handler terlalu lama (%v), batas waktu tidak dipakai", lama)
			}

			if rec.Code != tt.mauStatus {
				t.Fatalf("status = %d, mau %d", rec.Code, tt.mauStatus)
			}
			if tt.db.dipanggil != 1 {
				t.Errorf("database diperiksa %d kali, mau 1", tt.db.dipanggil)
			}
			if !strings.HasPrefix(rec.Header().Get("Content-Type"), "application/json") {
				t.Errorf("Content-Type = %q", rec.Header().Get("Content-Type"))
			}

			body := rec.Body.String()
			if tt.mauKode == "" {
				var isi struct{ Status string }
				if err := json.Unmarshal(rec.Body.Bytes(), &isi); err != nil {
					t.Fatalf("balasan bukan JSON: %v", err)
				}
				if isi.Status != "baik" {
					t.Errorf("status = %q, mau \"baik\"", isi.Status)
				}
				return
			}

			var isi isiKesalahan
			if err := json.Unmarshal(rec.Body.Bytes(), &isi); err != nil {
				t.Fatalf("balasan bukan JSON: %v", err)
			}
			if isi.Kesalahan.Kode != tt.mauKode {
				t.Errorf("kode = %q, mau %q", isi.Kesalahan.Kode, tt.mauKode)
			}
			if isi.Kesalahan.Pesan == "" {
				t.Error("pesan kosong")
			}
			for _, bocor := range []string{"password", "siputri_app", "deadline", "context"} {
				if strings.Contains(body, bocor) {
					t.Errorf("balasan membocorkan rincian %q: %s", bocor, body)
				}
			}
		})
	}
}

func TestRouter(t *testing.T) {
	r := Router(Dependensi{DB: &dbPalsu{}})

	t.Run("kesehatan di bawah /api/v1", func(t *testing.T) {
		rec := httptest.NewRecorder()
		r.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/api/v1/kesehatan", nil))
		if rec.Code != http.StatusOK {
			t.Errorf("status = %d, mau 200", rec.Code)
		}
	})

	t.Run("alamat tidak dikenal dibalas format kesalahan", func(t *testing.T) {
		rec := httptest.NewRecorder()
		r.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/tidak-ada", nil))
		if rec.Code != http.StatusNotFound {
			t.Fatalf("status = %d, mau 404", rec.Code)
		}
		var isi isiKesalahan
		if err := json.Unmarshal(rec.Body.Bytes(), &isi); err != nil {
			t.Fatalf("balasan bukan JSON: %v", err)
		}
		if isi.Kesalahan.Kode != "TIDAK_DITEMUKAN" {
			t.Errorf("kode = %q", isi.Kesalahan.Kode)
		}
	})
}
