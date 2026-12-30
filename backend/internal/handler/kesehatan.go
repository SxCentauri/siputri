// Package handler menerima permintaan HTTP dan menulis balasan.
package handler

import (
	"context"
	"log/slog"
	"net/http"
	"time"

	"siputri/internal/balasan"
)

// BatasWaktuKesehatan membatasi lama ping database pada /kesehatan, agar
// pemeriksa (misalnya pemantau server) cepat mendapat jawaban.
const BatasWaktuKesehatan = 2 * time.Second

// PemeriksaDatabase adalah kemampuan yang dibutuhkan handler kesehatan.
// Dipenuhi oleh repository.Database; di tes diganti versi palsu sehingga
// tes tidak butuh database sungguhan.
type PemeriksaDatabase interface {
	Periksa(ctx context.Context) error
}

// Kesehatan menangani GET /api/v1/kesehatan.
//
// Endpoint ini memanggil repository langsung tanpa service, karena tidak
// ada logika bisnis di dalamnya.
type Kesehatan struct {
	DB         PemeriksaDatabase
	BatasWaktu time.Duration
}

type balasanKesehatan struct {
	Status string `json:"status"`
}

func (h Kesehatan) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	ctx, batal := context.WithTimeout(r.Context(), h.BatasWaktu)
	defer batal()

	if err := h.DB.Periksa(ctx); err != nil {
		// Rincian hanya di log server; pemanggil menerima pesan umum.
		slog.Warn("pemeriksaan kesehatan gagal", "galat", err)
		balasan.Gagal(w, http.StatusServiceUnavailable,
			balasan.KodeLayananTidakTersedia, balasan.PesanLayananTidakTersedia)
		return
	}
	balasan.JSON(w, http.StatusOK, balasanKesehatan{Status: "baik"})
}
