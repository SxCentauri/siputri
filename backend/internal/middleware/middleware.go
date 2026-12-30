// Package middleware berisi lapisan yang membungkus semua permintaan.
package middleware

import (
	"log/slog"
	"net/http"
	"time"

	"siputri/internal/balasan"
)

// Pemulih menangkap panic agar server tidak mati dan klien menerima
// balasan 500 dengan pesan umum (docs/05-api.md).
func Pemulih(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		defer func() {
			if p := recover(); p != nil {
				if p == http.ErrAbortHandler {
					panic(p) // Sinyal khusus net/http, biarkan lewat.
				}
				slog.Error("panic saat menangani permintaan",
					"metode", r.Method, "jalur", r.URL.Path, "panic", p)
				balasan.Gagal(w, http.StatusInternalServerError,
					balasan.KodeKesalahanServer, balasan.PesanKesalahanServer)
			}
		}()
		next.ServeHTTP(w, r)
	})
}

// Pencatat mencatat setiap permintaan: metode, jalur, status, dan durasi.
// Query string, header, dan isi permintaan sengaja tidak dicatat karena
// bisa memuat token atau data pengguna.
func Pencatat(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		mulai := time.Now()
		rw := &perekamStatus{ResponseWriter: w, status: http.StatusOK}
		next.ServeHTTP(rw, r)
		slog.Info("permintaan",
			"metode", r.Method,
			"jalur", r.URL.Path,
			"status", rw.status,
			"durasi_ms", time.Since(mulai).Milliseconds(),
		)
	})
}

// perekamStatus menyimpan status HTTP yang ditulis handler untuk dicatat.
type perekamStatus struct {
	http.ResponseWriter
	status int
}

func (p *perekamStatus) WriteHeader(status int) {
	p.status = status
	p.ResponseWriter.WriteHeader(status)
}
