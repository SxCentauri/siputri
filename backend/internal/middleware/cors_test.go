package middleware

import (
	"net/http"
	"net/http/httptest"
	"testing"
)

const asalUji = "http://192.0.2.5:5500"

// tujuanUji mencatat apakah permintaan diteruskan ke handler berikutnya.
type tujuanUji struct{ dipanggil int }

func (t *tujuanUji) ServeHTTP(w http.ResponseWriter, _ *http.Request) {
	t.dipanggil++
	w.WriteHeader(http.StatusOK)
}

func permintaanCORS(metode, origin string, preflight bool) *http.Request {
	r := httptest.NewRequest(metode, "/api/v1/auth/masuk", nil)
	if origin != "" {
		r.Header.Set("Origin", origin)
	}
	if preflight {
		r.Header.Set("Access-Control-Request-Method", http.MethodPost)
		r.Header.Set("Access-Control-Request-Headers", "authorization, content-type")
	}
	return r
}

// Semua header CORS yang mungkin dipasang. Bila CORS mati atau origin
// tidak cocok, tidak boleh ada satu pun.
var headerCORS = []string{
	"Access-Control-Allow-Origin",
	"Access-Control-Allow-Methods",
	"Access-Control-Allow-Headers",
	"Access-Control-Expose-Headers",
	"Access-Control-Max-Age",
	"Access-Control-Allow-Credentials",
}

func tanpaHeaderCORS(t *testing.T, h http.Header) {
	t.Helper()
	for _, nama := range headerCORS {
		if v := h.Get(nama); v != "" {
			t.Errorf("header %s = %q, mau kosong", nama, v)
		}
	}
}

func TestCORSKosongTidakMenambahApaPun(t *testing.T) {
	tes := []struct {
		nama      string
		metode    string
		origin    string
		preflight bool
	}{
		{"permintaan biasa dari origin mana pun", http.MethodPost, asalUji, false},
		{"preflight diteruskan ke router, tidak dijawab", http.MethodOptions, asalUji, true},
		{"tanpa origin", http.MethodGet, "", false},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			tujuan := &tujuanUji{}
			rec := httptest.NewRecorder()
			CORS("")(tujuan).ServeHTTP(rec, permintaanCORS(tt.metode, tt.origin, tt.preflight))

			tanpaHeaderCORS(t, rec.Header())
			if v := rec.Header().Get("Vary"); v != "" {
				t.Errorf("Vary = %q, mau kosong saat CORS mati", v)
			}
			if tujuan.dipanggil != 1 {
				t.Errorf("handler dipanggil %d kali, mau 1", tujuan.dipanggil)
			}
		})
	}
}

func TestCORSOriginCocok(t *testing.T) {
	t.Run("permintaan biasa diberi izin origin", func(t *testing.T) {
		tujuan := &tujuanUji{}
		rec := httptest.NewRecorder()
		CORS(asalUji)(tujuan).ServeHTTP(rec, permintaanCORS(http.MethodPost, asalUji, false))

		h := rec.Header()
		if got := h.Get("Access-Control-Allow-Origin"); got != asalUji {
			t.Errorf("Allow-Origin = %q, mau %q", got, asalUji)
		}
		if got := h.Get("Access-Control-Expose-Headers"); got != "Retry-After" {
			t.Errorf("Expose-Headers = %q, mau Retry-After", got)
		}
		if got := h.Get("Vary"); got != "Origin" {
			t.Errorf("Vary = %q, mau Origin", got)
		}
		if got := h.Get("Access-Control-Allow-Credentials"); got != "" {
			t.Errorf("Allow-Credentials = %q, mau kosong (tanpa cookie)", got)
		}
		if tujuan.dipanggil != 1 {
			t.Errorf("handler dipanggil %d kali, mau 1", tujuan.dipanggil)
		}
	})

	t.Run("preflight dijawab 204 tanpa ke handler", func(t *testing.T) {
		tujuan := &tujuanUji{}
		rec := httptest.NewRecorder()
		CORS(asalUji)(tujuan).ServeHTTP(rec, permintaanCORS(http.MethodOptions, asalUji, true))

		if rec.Code != http.StatusNoContent {
			t.Errorf("status = %d, mau 204", rec.Code)
		}
		if tujuan.dipanggil != 0 {
			t.Errorf("handler dipanggil %d kali, mau 0", tujuan.dipanggil)
		}
		h := rec.Header()
		mau := map[string]string{
			"Access-Control-Allow-Origin":  asalUji,
			"Access-Control-Allow-Methods": "GET, POST",
			"Access-Control-Allow-Headers": "Authorization, Content-Type",
			"Access-Control-Max-Age":       "600",
		}
		for nama, nilai := range mau {
			if got := h.Get(nama); got != nilai {
				t.Errorf("%s = %q, mau %q", nama, got, nilai)
			}
		}
	})

	t.Run("OPTIONS tanpa Access-Control-Request-Method bukan preflight", func(t *testing.T) {
		tujuan := &tujuanUji{}
		rec := httptest.NewRecorder()
		CORS(asalUji)(tujuan).ServeHTTP(rec, permintaanCORS(http.MethodOptions, asalUji, false))
		if tujuan.dipanggil != 1 {
			t.Errorf("handler dipanggil %d kali, mau 1 (diteruskan ke router)", tujuan.dipanggil)
		}
		if got := rec.Header().Get("Access-Control-Allow-Methods"); got != "" {
			t.Errorf("Allow-Methods = %q, mau kosong", got)
		}
	})
}

func TestCORSOriginLainDitolak(t *testing.T) {
	origins := []struct{ nama, origin string }{
		{"origin lain", "http://192.0.2.6:5500"},
		{"port lain", "http://192.0.2.5:5501"},
		{"skema lain", "https://192.0.2.5:5500"},
		{"dengan garis miring", asalUji + "/"},
		{"null dari berkas lokal", "null"},
		{"tanpa origin", ""},
	}
	for _, o := range origins {
		for _, preflight := range []bool{false, true} {
			metode := http.MethodPost
			if preflight {
				metode = http.MethodOptions
			}
			t.Run(o.nama+" "+metode, func(t *testing.T) {
				tujuan := &tujuanUji{}
				rec := httptest.NewRecorder()
				CORS(asalUji)(tujuan).ServeHTTP(rec, permintaanCORS(metode, o.origin, preflight))

				tanpaHeaderCORS(t, rec.Header())
				// Tidak dijawab sendiri: router yang memutuskan, seperti
				// sebelum ada CORS.
				if tujuan.dipanggil != 1 {
					t.Errorf("handler dipanggil %d kali, mau 1", tujuan.dipanggil)
				}
			})
		}
	}
}
