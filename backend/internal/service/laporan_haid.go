package service

// Bagian periode haid pada laporan admin. Hanya membaca dan hanya
// tanggal. Periode haid kini juga memengaruhi kejadian (lihat
// BaruHariHaid di kejadian.go).

import (
	"time"

	"siputri/internal/repository"
)

// RiwayatHaid adalah satu periode haid yang boleh dilihat admin: hanya
// tanggal dan lamanya, tanpa id dan waktu pencatatan.
type RiwayatHaid struct {
	Mulai   string
	Selesai *string
	// LamaHari: jumlah hari, mulai dan selesai ikut dihitung. nil bila
	// periode masih berjalan.
	LamaHari *int
}

// SedangHaidPada memeriksa apakah tanggal (YYYY-MM-DD) jatuh di dalam salah
// satu periode yang tidak dihapus: mulai <= tanggal dan (selesai kosong atau
// selesai >= tanggal). Bila ya, hariKe adalah hari ke berapa dari mulai
// periode itu (hari mulai = 1). Aturan yang sama dipakai filter
// ?sedang_haid= di repository.
func SedangHaidPada(periode []repository.PeriodeHaid, tanggal string) (sedang bool, hariKe *int) {
	for _, p := range periode {
		if p.DihapusPada != nil || p.Mulai > tanggal || (p.Selesai != nil && *p.Selesai < tanggal) {
			continue
		}
		n := selisihHari(p.Mulai, tanggal) + 1
		return true, &n
	}
	return false, nil
}

// riwayatHaidDari mengubah periode menjadi bentuk yang dilihat admin.
// Periode yang dihapus dilewati.
func riwayatHaidDari(periode []repository.PeriodeHaid) []RiwayatHaid {
	hasil := []RiwayatHaid{}
	for _, p := range periode {
		if p.DihapusPada != nil {
			continue
		}
		r := RiwayatHaid{Mulai: p.Mulai, Selesai: p.Selesai}
		if p.Selesai != nil {
			n := selisihHari(p.Mulai, *p.Selesai) + 1
			r.LamaHari = &n
		}
		hasil = append(hasil, r)
	}
	return hasil
}

// selisihHari menghitung jumlah hari dari a ke b (keduanya YYYY-MM-DD).
// Dihitung pada UTC agar tidak terpengaruh pergantian jam musim panas.
func selisihHari(a, b string) int {
	ta, _ := time.Parse(formatTanggal, a)
	tb, _ := time.Parse(formatTanggal, b)
	return int(tb.Sub(ta).Hours() / 24)
}

// kelompokkanHaid mengelompokkan periode per pengguna.
func kelompokkanHaid(periode []repository.PeriodeHaid) map[string][]repository.PeriodeHaid {
	hasil := map[string][]repository.PeriodeHaid{}
	for _, p := range periode {
		hasil[p.PenggunaID] = append(hasil[p.PenggunaID], p)
	}
	return hasil
}
