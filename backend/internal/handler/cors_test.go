package handler

import (
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"siputri/internal/token"
)

// Tes CORS lewat router asli: memastikan middleware terpasang sebelum
// routing (preflight OPTIONS tidak berakhir 404), dan bahwa hak akses
// tetap diperiksa walau origin diizinkan.

const asalWeb = "http://192.0.2.5:5500"

func routerCORS(asal string) http.Handler {
	pembuat := token.BaruPembuat(kunciTes, 15*time.Minute, nil)
	return Router(Dependensi{DB: &dbPalsu{}, Auth: &layananPalsu{}, Token: pembuat, CORSAsal: asal})
}

func kirimDenganOrigin(h http.Handler, metode, alamat, origin string, preflight bool) *httptest.ResponseRecorder {
	req := httptest.NewRequest(metode, alamat, nil)
	req.Header.Set("Origin", origin)
	if preflight {
		req.Header.Set("Access-Control-Request-Method", http.MethodGet)
		req.Header.Set("Access-Control-Request-Headers", "authorization")
	}
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)
	return rec
}

func TestRouterCORS(t *testing.T) {
	tes := []struct {
		nama       string
		asal       string
		metode     string
		alamat     string
		origin     string
		preflight  bool
		mauStatus  int
		mauIzinkan bool
	}{
		{
			nama: "CORS mati: preflight tidak dijawab, perilaku lama tetap (401 dari penjaga /admin)",
			asal: "", metode: http.MethodOptions, alamat: "/api/v1/admin/ringkasan",
			origin: asalWeb, preflight: true, mauStatus: http.StatusUnauthorized,
		},
		{
			nama: "CORS mati: GET tanpa header CORS",
			asal: "", metode: http.MethodGet, alamat: "/api/v1/kesehatan",
			origin: asalWeb, mauStatus: http.StatusOK,
		},
		{
			nama: "origin cocok: preflight ke endpoint admin dijawab 204",
			asal: asalWeb, metode: http.MethodOptions, alamat: "/api/v1/admin/ringkasan",
			origin: asalWeb, preflight: true, mauStatus: http.StatusNoContent, mauIzinkan: true,
		},
		{
			nama: "origin cocok: GET kesehatan diizinkan",
			asal: asalWeb, metode: http.MethodGet, alamat: "/api/v1/kesehatan",
			origin: asalWeb, mauStatus: http.StatusOK, mauIzinkan: true,
		},
		{
			nama: "origin cocok tanpa token: tetap 401 (CORS bukan hak akses)",
			asal: asalWeb, metode: http.MethodGet, alamat: "/api/v1/admin/ringkasan",
			origin: asalWeb, mauStatus: http.StatusUnauthorized, mauIzinkan: true,
		},
		{
			nama: "origin lain: preflight tidak dijawab",
			asal: asalWeb, metode: http.MethodOptions, alamat: "/api/v1/admin/ringkasan",
			origin: "http://evil.test", preflight: true, mauStatus: http.StatusUnauthorized,
		},
		{
			nama: "origin lain: GET tanpa header CORS",
			asal: asalWeb, metode: http.MethodGet, alamat: "/api/v1/kesehatan",
			origin: "http://evil.test", mauStatus: http.StatusOK,
		},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			rec := kirimDenganOrigin(routerCORS(tt.asal), tt.metode, tt.alamat, tt.origin, tt.preflight)
			if rec.Code != tt.mauStatus {
				t.Errorf("status = %d, mau %d", rec.Code, tt.mauStatus)
			}
			got := rec.Header().Get("Access-Control-Allow-Origin")
			if tt.mauIzinkan && got != tt.origin {
				t.Errorf("Allow-Origin = %q, mau %q", got, tt.origin)
			}
			if !tt.mauIzinkan && got != "" {
				t.Errorf("Allow-Origin = %q, mau kosong", got)
			}
		})
	}
}
