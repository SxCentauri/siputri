// Package balasan menulis balasan JSON, termasuk format kesalahan yang
// ditetapkan di docs/05-api.md. Dipakai oleh handler dan middleware agar
// semua balasan berbentuk sama.
package balasan

import (
	"encoding/json"
	"log/slog"
	"net/http"
)

// Kode kesalahan sesuai tabel di docs/05-api.md, beserta pesan umum yang
// aman dibaca pengguna.
const (
	KodeValidasiGagal         = "VALIDASI_GAGAL"
	KodeTidakTerautentikasi   = "TIDAK_TERAUTENTIKASI"
	KodeDilarang              = "DILARANG"
	KodeTidakDitemukan        = "TIDAK_DITEMUKAN"
	KodeSudahAda              = "SUDAH_ADA"
	KodeTerlaluBanyak         = "TERLALU_BANYAK_PERCOBAAN"
	KodeKesalahanServer       = "KESALAHAN_SERVER"
	KodeLayananTidakTersedia  = "LAYANAN_TIDAK_TERSEDIA"
	PesanValidasiGagal        = "Data yang dikirim belum sesuai. Periksa kembali isiannya."
	PesanTidakTerautentikasi  = "Sesi berakhir. Silakan masuk lagi."
	PesanDilarang             = "Anda tidak punya akses ke halaman ini."
	PesanTerlaluBanyak        = "Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi."
	PesanKesalahanServer      = "Terjadi kesalahan di server. Coba lagi nanti."
	PesanTidakDitemukan       = "Alamat tidak ditemukan."
	PesanLayananTidakTersedia = "Layanan sedang tidak tersedia. Coba lagi nanti."
)

// Kesalahan adalah isi bagian "kesalahan" pada balasan gagal.
type Kesalahan struct {
	Kode    string            `json:"kode"`
	Pesan   string            `json:"pesan"`
	Rincian map[string]string `json:"rincian,omitempty"`
}

type amplopKesalahan struct {
	Kesalahan Kesalahan `json:"kesalahan"`
}

// JSON menulis data sebagai JSON dengan status HTTP yang diberikan.
func JSON(w http.ResponseWriter, status int, data any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	if err := json.NewEncoder(w).Encode(data); err != nil {
		// Status sudah terkirim, jadi yang bisa dilakukan hanya mencatat.
		slog.Warn("gagal menulis balasan JSON", "galat", err)
	}
}

// Gagal menulis balasan kesalahan dalam format docs/05-api.md.
// Pesan harus aman dibaca pengguna; rincian internal hanya untuk log.
func Gagal(w http.ResponseWriter, status int, kode, pesan string) {
	JSON(w, status, amplopKesalahan{Kesalahan{Kode: kode, Pesan: pesan}})
}

// GagalRinci sama dengan Gagal, ditambah rincian per field (misalnya
// kesalahan validasi). Rincian juga harus aman dibaca pengguna.
func GagalRinci(w http.ResponseWriter, status int, kode, pesan string, rincian map[string]string) {
	JSON(w, status, amplopKesalahan{Kesalahan{Kode: kode, Pesan: pesan, Rincian: rincian}})
}
