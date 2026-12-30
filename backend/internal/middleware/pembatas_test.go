package middleware

import (
	"net/http"
	"net/http/httptest"
	"testing"
	"time"
)

func TestPembatasIzinkan(t *testing.T) {
	kini := time.Date(2026, 12, 4, 7, 0, 0, 0, time.UTC)
	p := BaruPembatas(3, time.Minute, func() time.Time { return kini })

	for i := 1; i <= 3; i++ {
		if ok, _ := p.Izinkan("a"); !ok {
			t.Fatalf("permintaan ke-%d ditolak", i)
		}
	}
	ok, tunggu := p.Izinkan("a")
	if ok {
		t.Fatal("permintaan ke-4 seharusnya ditolak")
	}
	if tunggu != time.Minute {
		t.Errorf("tunggu = %v, mau 1m", tunggu)
	}
	if ok, _ := p.Izinkan("b"); !ok {
		t.Error("kunci lain ikut dibatasi")
	}

	kini = kini.Add(time.Minute)
	if ok, _ := p.Izinkan("a"); !ok {
		t.Error("setelah jendela berganti seharusnya boleh lagi")
	}
	// Catatan "b" yang sudah lewat jendela dibuang.
	if _, ada := p.catatan["b"]; ada {
		t.Error("catatan lama tidak dibersihkan")
	}
}

func TestBatasiPerIP(t *testing.T) {
	p := BaruPembatas(2, time.Minute, nil)
	h := BatasiPerIP(p)(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusOK)
	}))

	kirim := func(alamat string) *httptest.ResponseRecorder {
		req := httptest.NewRequest(http.MethodPost, "/api/v1/auth/masuk", nil)
		req.RemoteAddr = alamat
		// Header ini bisa dipalsukan klien, jadi harus diabaikan.
		req.Header.Set("X-Forwarded-For", alamat+"-palsu")
		rec := httptest.NewRecorder()
		h.ServeHTTP(rec, req)
		return rec
	}

	kirim("10.0.0.1:1111")
	kirim("10.0.0.1:2222") // port beda, IP sama
	rec := kirim("10.0.0.1:3333")
	if rec.Code != http.StatusTooManyRequests {
		t.Fatalf("status = %d, mau 429", rec.Code)
	}
	if kodeKesalahan(t, rec) != "TERLALU_BANYAK_PERCOBAAN" {
		t.Error("kode salah")
	}
	if rec.Header().Get("Retry-After") == "" {
		t.Error("Retry-After kosong")
	}
	if rec := kirim("10.0.0.2:1111"); rec.Code != http.StatusOK {
		t.Errorf("IP lain ikut dibatasi: %d", rec.Code)
	}
}
