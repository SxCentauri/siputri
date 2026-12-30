package service

import (
	"reflect"
	"testing"
	"time"

	"siputri/internal/repository"
)

func TestSedangHaidPada(t *testing.T) {
	s := func(v string) *string { return &v }
	dihapus := time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC)
	periode := []repository.PeriodeHaid{
		{Mulai: "2026-12-03"},                                                  // terbuka
		{Mulai: "2026-11-01", Selesai: s("2026-11-05")},                        // selesai
		{Mulai: "2026-10-01", Selesai: s("2026-10-03"), DihapusPada: &dihapus}, // dihapus
	}
	tes := []struct {
		tanggal string
		sedang  bool
		hariKe  int
	}{
		{"2026-12-03", true, 1},
		{"2026-12-05", true, 3},
		{"2027-01-10", true, 39}, // periode terbuka yang lupa ditutup tetap terlihat
		{"2026-12-02", false, 0},
		{"2026-11-01", true, 1},
		{"2026-11-05", true, 5}, // hari selesai ikut dihitung
		{"2026-11-06", false, 0},
		{"2026-10-02", false, 0}, // periode yang dihapus diabaikan
		{"2024-02-28", false, 0},
	}
	for _, tt := range tes {
		sedang, hariKe := SedangHaidPada(periode, tt.tanggal)
		if sedang != tt.sedang || (sedang && *hariKe != tt.hariKe) || (!sedang && hariKe != nil) {
			t.Errorf("%s: sedang %v hari ke %v; mau %v %d", tt.tanggal, sedang, hariKe, tt.sedang, tt.hariKe)
		}
	}
	if sedang, _ := SedangHaidPada(nil, "2026-12-05"); sedang {
		t.Error("tanpa periode dianggap sedang haid")
	}
}

func TestRiwayatHaidDari(t *testing.T) {
	s := func(v string) *string { return &v }
	n := func(v int) *int { return &v }
	dihapus := time.Date(2026, 12, 1, 0, 0, 0, 0, time.UTC)
	hasil := riwayatHaidDari([]repository.PeriodeHaid{
		{ID: "x", Mulai: "2026-12-03"},
		{ID: "y", Mulai: "2026-02-27", Selesai: s("2026-03-02")}, // melewati akhir Februari
		{ID: "z", Mulai: "2026-10-01", Selesai: s("2026-10-01")},
		{ID: "w", Mulai: "2026-09-01", Selesai: s("2026-09-03"), DihapusPada: &dihapus},
	})
	mau := []RiwayatHaid{
		{Mulai: "2026-12-03"},
		{Mulai: "2026-02-27", Selesai: s("2026-03-02"), LamaHari: n(4)},
		{Mulai: "2026-10-01", Selesai: s("2026-10-01"), LamaHari: n(1)},
	}
	if !reflect.DeepEqual(hasil, mau) {
		t.Errorf("riwayat = %+v", hasil)
	}
	if kosong := riwayatHaidDari(nil); kosong == nil || len(kosong) != 0 {
		t.Error("riwayat kosong harus [] bukan nil")
	}
}
