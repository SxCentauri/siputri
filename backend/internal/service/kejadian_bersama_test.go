package service

// Tes aturan kejadian jadwal dengan kasus bersama
// docs/kasus-uji/kejadian-jadwal.json. Tes Dart memakai berkas yang sama,
// sehingga server dan aplikasi tidak bisa melenceng diam-diam.

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"reflect"
	"testing"
	"time"

	"siputri/internal/repository"
)

type kasusBersama struct {
	Nama     string `json:"nama"`
	Sekarang string `json:"sekarang"`
	Dari     string `json:"dari"`
	Sampai   string `json:"sampai"`
	Jadwal   []struct {
		ID             string  `json:"id"`
		Jam            string  `json:"jam"`
		ZonaWaktu      string  `json:"zona_waktu"`
		HariMinggu     *int    `json:"hari_minggu"`
		TanggalMulai   string  `json:"tanggal_mulai"`
		TanggalSelesai *string `json:"tanggal_selesai"`
		Dihapus        bool    `json:"dihapus"`
	} `json:"jadwal"`
	PeriodeHaid []struct {
		Mulai      string  `json:"mulai"`
		Selesai    *string `json:"selesai"`
		DibuatPada string  `json:"dibuat_pada"`
		Dihapus    bool    `json:"dihapus"`
	} `json:"periode_haid"`
	Log []struct {
		JadwalID string `json:"jadwal_id"`
		Tanggal  string `json:"tanggal"`
		Status   string `json:"status"`
	} `json:"log"`
	Kejadian []string `json:"kejadian"`
}

// bacaKasusBersama membaca berkas kasus dari folder docs di akar proyek.
func bacaKasusBersama(t *testing.T) []kasusBersama {
	t.Helper()
	isi, err := os.ReadFile(filepath.Join("..", "..", "..", "docs", "kasus-uji", "kejadian-jadwal.json"))
	if err != nil {
		t.Fatalf("membaca kasus bersama: %v", err)
	}
	var berkas struct {
		Kasus []kasusBersama `json:"kasus"`
	}
	if err := json.Unmarshal(isi, &berkas); err != nil {
		t.Fatalf("membaca JSON kasus bersama: %v", err)
	}
	if len(berkas.Kasus) == 0 {
		t.Fatal("kasus bersama kosong")
	}
	return berkas.Kasus
}

func waktuKasus(t *testing.T, s string) time.Time {
	t.Helper()
	w, err := time.Parse(time.RFC3339, s)
	if err != nil {
		t.Fatalf("waktu %q: %v", s, err)
	}
	return w
}

func TestKejadianKasusBersama(t *testing.T) {
	for _, k := range bacaKasusBersama(t) {
		t.Run(k.Nama, func(t *testing.T) {
			sekarang := waktuKasus(t, k.Sekarang)
			var jadwal []repository.Jadwal
			for _, j := range k.Jadwal {
				r := repository.Jadwal{
					ID: j.ID, Jam: j.Jam, ZonaWaktu: j.ZonaWaktu, HariMinggu: j.HariMinggu,
					TanggalMulai: j.TanggalMulai, TanggalSelesai: j.TanggalSelesai,
				}
				if j.Dihapus {
					r.DihapusPada = &sekarang
				}
				jadwal = append(jadwal, r)
			}
			var periode []repository.PeriodeHaid
			for _, p := range k.PeriodeHaid {
				r := repository.PeriodeHaid{Mulai: p.Mulai, Selesai: p.Selesai, DibuatPada: waktuKasus(t, p.DibuatPada)}
				if p.Dihapus {
					r.DihapusPada = &sekarang
				}
				periode = append(periode, r)
			}
			var log []repository.LogMinum
			for _, l := range k.Log {
				log = append(log, repository.LogMinum{JadwalID: l.JadwalID, TanggalTerjadwal: l.Tanggal, Status: l.Status})
			}

			hasil := HitungKejadian(jadwal, log, BaruHariHaid(periode, sekarang),
				k.Dari, k.Sampai, sekarang, ToleransiBawaan)
			got := []string{}
			for _, x := range hasil {
				jenis := "mingguan"
				if x.Harian {
					jenis = "harian"
				}
				got = append(got, fmt.Sprintf("%s %s %s %s %s", x.Tanggal, x.Jam, x.JadwalID, jenis, x.Status))
			}
			if !reflect.DeepEqual(got, k.Kejadian) {
				t.Errorf("kejadian:\n dapat %q\n mau   %q", got, k.Kejadian)
			}
		})
	}
}

func TestHariMinggu(t *testing.T) {
	tes := map[string]int{
		"2026-12-14": 1, // Senin
		"2026-12-16": 3, // Rabu
		"2026-12-20": 7, // Minggu
		"2027-01-01": 5, // Jumat
	}
	for tanggal, mau := range tes {
		if got := hariMinggu(tanggal); got != mau {
			t.Errorf("hariMinggu(%s) = %d, mau %d", tanggal, got, mau)
		}
	}
	for n, mau := range map[int]bool{0: false, 1: true, 7: true, 8: false} {
		if HariMingguSah(n) != mau {
			t.Errorf("HariMingguSah(%d) salah", n)
		}
	}
}
