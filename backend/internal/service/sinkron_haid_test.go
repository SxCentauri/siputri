package service

// Tes aturan sinkron periode haid dan pernah_haid dengan
// repository palsu. Jam palsu: 5 Des 2026 10.00 WIB (lihat
// baruRepoSinkronPalsu), jadi "hari ini" WIB = 2026-12-05, sedangkan di
// America/Los_Angeles masih 2026-12-04.

import (
	"context"
	"errors"
	"fmt"
	"reflect"
	"testing"

	"siputri/internal/repository"
)

const (
	haidA1 = "55555555-5555-4555-8555-555555555551"
	haidA2 = "55555555-5555-4555-8555-555555555552"
	haidA3 = "55555555-5555-4555-8555-555555555553"
)

func haidContoh(id, mulai string, selesai *string) PeriodeHaidMasuk {
	return PeriodeHaidMasuk{
		ID: id, Mulai: mulai, Selesai: selesai, ZonaWaktu: "Asia/Jakarta",
		DibuatPada: "2026-12-01T01:00:00Z", DiperbaruiPada: "2026-12-01T01:00:00Z",
	}
}

func adaHaid(h HasilSinkron, id string) (repository.PeriodeHaid, bool) {
	for _, p := range h.PeriodeHaid {
		if p.ID == id {
			return p, true
		}
	}
	return repository.PeriodeHaid{}, false
}

func kirimHaid(t *testing.T, s *Sinkron, pengguna string, haid ...PeriodeHaidMasuk) HasilSinkron {
	t.Helper()
	return sinkronkan(t, s, pengguna, PermintaanSinkron{PeriodeHaid: haid})
}

// TestSinkronHaidValidasi memeriksa aturan isi dan tanggal satu periode
// baru pada akun kosong.
func TestSinkronHaidValidasi(t *testing.T) {
	ubah := func(f func(*PeriodeHaidMasuk)) PeriodeHaidMasuk {
		p := haidContoh(haidA1, "2026-12-01", nil)
		f(&p)
		return p
	}
	tes := []struct {
		nama   string
		item   PeriodeHaidMasuk
		alasan string // kosong berarti diterima
	}{
		{"periode terbuka hari ini diterima", ubah(func(p *PeriodeHaidMasuk) { p.Mulai = "2026-12-05" }), ""},
		{"periode selesai diterima", ubah(func(p *PeriodeHaidMasuk) { p.Selesai = teks("2026-12-04") }), ""},
		{"satu hari (mulai = selesai) diterima", ubah(func(p *PeriodeHaidMasuk) { p.Selesai = teks("2026-12-01") }), ""},
		{"31 hari diterima", ubah(func(p *PeriodeHaidMasuk) { p.Mulai, p.Selesai = "2026-11-01", teks("2026-12-01") }), ""},
		{"catatan lama yang terlambat tetap diterima (tanpa batas mundur)",
			ubah(func(p *PeriodeHaidMasuk) { p.Mulai, p.Selesai = "2025-01-10", teks("2025-01-15") }), ""},
		{"32 hari ditolak", ubah(func(p *PeriodeHaidMasuk) { p.Mulai, p.Selesai = "2026-10-31", teks("2026-12-01") }),
			AlasanDataTidakValid},
		{"selesai sebelum mulai ditolak", ubah(func(p *PeriodeHaidMasuk) { p.Selesai = teks("2026-11-30") }),
			AlasanDataTidakValid},
		{"mulai besok ditolak", ubah(func(p *PeriodeHaidMasuk) { p.Mulai = "2026-12-06" }), AlasanTanggalMasaDepan},
		{"selesai besok ditolak", ubah(func(p *PeriodeHaidMasuk) { p.Selesai = teks("2026-12-06") }), AlasanTanggalMasaDepan},
		{"hari ini WIB masih besok di Los Angeles ditolak", ubah(func(p *PeriodeHaidMasuk) {
			p.Mulai, p.ZonaWaktu = "2026-12-05", "America/Los_Angeles"
		}), AlasanTanggalMasaDepan},
		{"id bukan UUID ditolak", ubah(func(p *PeriodeHaidMasuk) { p.ID = "bukan-uuid" }), AlasanDataTidakValid},
		{"tanggal tidak ada ditolak", ubah(func(p *PeriodeHaidMasuk) { p.Mulai = "2026-02-30" }), AlasanDataTidakValid},
		{"zona kosong ditolak", ubah(func(p *PeriodeHaidMasuk) { p.ZonaWaktu = "" }), AlasanDataTidakValid},
		{"zona tidak dikenal ditolak", ubah(func(p *PeriodeHaidMasuk) { p.ZonaWaktu = "Bulan/Purnama" }), AlasanDataTidakValid},
		{"waktu tanpa zona ditolak", ubah(func(p *PeriodeHaidMasuk) { p.DiperbaruiPada = "2026-12-01T01:00:00" }),
			AlasanDataTidakValid},
		{"dihapus_pada rusak ditolak", ubah(func(p *PeriodeHaidMasuk) { p.DihapusPada = teks("kemarin") }),
			AlasanDataTidakValid},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			repo := baruRepoSinkronPalsu(penggunaA)
			h := kirimHaid(t, BaruSinkron(repo), penggunaA, tt.item)
			if tt.alasan == "" {
				if len(h.Ditolak) != 0 || len(repo.haid) != 1 {
					t.Fatalf("ditolak = %+v, tersimpan %d", h.Ditolak, len(repo.haid))
				}
				if _, ada := adaHaid(h, tt.item.ID); !ada {
					t.Error("periode baru tidak ada di balasan")
				}
				return
			}
			if len(h.Ditolak) != 1 || h.Ditolak[0].Alasan != tt.alasan || h.Ditolak[0].Jenis != JenisPeriodeHaid {
				t.Errorf("ditolak = %+v, mau satu %s", h.Ditolak, tt.alasan)
			}
			if len(repo.haid) != 0 {
				t.Error("periode yang ditolak tersimpan")
			}
		})
	}
}

func TestSinkronHaidIdempoten(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA)
	s := BaruSinkron(repo)
	kiriman := []PeriodeHaidMasuk{
		haidContoh(haidA1, "2026-11-01", teks("2026-11-05")),
		haidContoh(haidA2, "2026-12-03", nil),
	}
	h1 := kirimHaid(t, s, penggunaA, kiriman...)
	sebelum := fmt.Sprint(repo.haid)
	h2 := kirimHaid(t, s, penggunaA, kiriman...)
	if len(h1.Ditolak)+len(h2.Ditolak) != 0 {
		t.Fatalf("ditolak = %+v / %+v", h1.Ditolak, h2.Ditolak)
	}
	if len(repo.haid) != 2 || fmt.Sprint(repo.haid) != sebelum {
		t.Errorf("kiriman ulang mengubah isi: %d periode", len(repo.haid))
	}
	// Kiriman ulang tidak mengubah diterima_server_pada, jadi tidak muncul
	// lagi untuk sejak = waktu sinkron pertama.
	h3 := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &h1.WaktuServer, PeriodeHaid: kiriman})
	if len(h3.PeriodeHaid) != 0 {
		t.Errorf("kiriman ulang dianggap perubahan: %+v", h3.PeriodeHaid)
	}
}

func TestSinkronHaidTumpangTindih(t *testing.T) {
	siapkan := func(t *testing.T) (*repoSinkronPalsu, *Sinkron) {
		repo := baruRepoSinkronPalsu(penggunaA, penggunaB)
		s := BaruSinkron(repo)
		kirimHaid(t, s, penggunaA,
			haidContoh(haidA1, "2026-11-01", teks("2026-11-05")),
			haidContoh(haidA2, "2026-12-03", nil))
		return repo, s
	}
	tes := []struct {
		nama     string
		item     PeriodeHaidMasuk
		ditolak  bool
		kembali  string // id periode lain yang harus dikembalikan
		pengguna string
	}{
		{"periode terbuka kedua ditolak", haidContoh(haidA3, "2026-12-04", nil), true, haidA2, penggunaA},
		{"periode terbuka sebelum yang terbuka ditolak", haidContoh(haidA3, "2026-11-20", nil), true, haidA2, penggunaA},
		{"tumpang tindih sebagian ditolak", haidContoh(haidA3, "2026-10-30", teks("2026-11-02")), true, haidA1, penggunaA},
		{"bersentuhan di hari selesai ditolak", haidContoh(haidA3, "2026-11-05", teks("2026-11-07")), true, haidA1, penggunaA},
		{"tepat sesudah hari selesai diterima", haidContoh(haidA3, "2026-11-06", teks("2026-11-07")), false, "", penggunaA},
		{"tanggal sama milik pengguna lain diterima", haidContoh(haidA3, "2026-11-01", teks("2026-11-05")), false, "", penggunaB},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			repo, s := siapkan(t)
			h := kirimHaid(t, s, tt.pengguna, tt.item)
			if !tt.ditolak {
				if len(h.Ditolak) != 0 || repo.haid[haidA3].ID == "" {
					t.Fatalf("ditolak = %+v", h.Ditolak)
				}
				return
			}
			if !adaDitolak(h, haidA3, AlasanPeriodeBertumpang) {
				t.Errorf("ditolak = %+v", h.Ditolak)
			}
			if _, ada := repo.haid[haidA3]; ada {
				t.Error("periode yang tumpang tindih tersimpan")
			}
			if _, ada := adaHaid(h, tt.kembali); !ada {
				t.Error("periode yang bertabrakan tidak dikembalikan")
			}
		})
	}

	t.Run("tutup lama dan buka baru dikirim terbalik tetap diterima", func(t *testing.T) {
		repo, s := siapkan(t)
		tutup := haidContoh(haidA2, "2026-12-03", teks("2026-12-04"))
		tutup.DiperbaruiPada = "2026-12-04T01:00:00Z"
		baru := haidContoh(haidA3, "2026-12-05", nil)
		h := kirimHaid(t, s, penggunaA, baru, tutup)
		if len(h.Ditolak) != 0 {
			t.Fatalf("ditolak = %+v", h.Ditolak)
		}
		if repo.haid[haidA2].Selesai == nil || repo.haid[haidA3].ID == "" {
			t.Error("penutupan atau periode baru tidak tersimpan")
		}
	})
}

func TestSinkronHaidUbahDanHapus(t *testing.T) {
	repo := baruRepoSinkronPalsu(penggunaA, penggunaB)
	s := BaruSinkron(repo)
	h0 := kirimHaid(t, s, penggunaA, haidContoh(haidA1, "2026-12-01", nil))

	t.Run("versi lebih baru mengubah mulai dan selesai", func(t *testing.T) {
		ubah := haidContoh(haidA1, "2026-11-30", teks("2026-12-04"))
		ubah.DiperbaruiPada = "2026-12-04T01:00:00Z"
		ubah.DibuatPada = "2026-12-04T01:00:00Z" // dibuat_pada tidak ikut berubah
		h := kirimHaid(t, s, penggunaA, ubah)
		p := repo.haid[haidA1]
		if len(h.Ditolak) != 0 || p.Mulai != "2026-11-30" || p.Selesai == nil || *p.Selesai != "2026-12-04" {
			t.Fatalf("ditolak = %+v, tersimpan %+v", h.Ditolak, p)
		}
		if got := p.DibuatPada.Format("2006-01-02"); got != "2026-12-01" {
			t.Errorf("dibuat_pada berubah menjadi %s", got)
		}
	})

	t.Run("versi lebih lama tidak menimpa dan dikembalikan", func(t *testing.T) {
		lama := haidContoh(haidA1, "2026-12-01", nil)
		h := kirimHaid(t, s, penggunaA, lama)
		if repo.haid[haidA1].Selesai == nil {
			t.Error("versi lama menimpa")
		}
		if p, ada := adaHaid(h, haidA1); !ada || p.Selesai == nil {
			t.Error("versi server tidak dikembalikan")
		}
	})

	t.Run("perubahan ke masa depan ditolak dan versi server dikembalikan", func(t *testing.T) {
		ubah := haidContoh(haidA1, "2026-11-30", teks("2026-12-07"))
		ubah.DiperbaruiPada = "2026-12-05T01:00:00Z"
		h := kirimHaid(t, s, penggunaA, ubah)
		if !adaDitolak(h, haidA1, AlasanTanggalMasaDepan) || *repo.haid[haidA1].Selesai != "2026-12-04" {
			t.Errorf("ditolak = %+v, tersimpan %+v", h.Ditolak, repo.haid[haidA1])
		}
		if _, ada := adaHaid(h, haidA1); !ada {
			t.Error("versi server tidak dikembalikan")
		}
	})

	t.Run("pengguna lain tidak bisa mengubah atau menghapus", func(t *testing.T) {
		sebelum := repo.haid[haidA1]
		curi := haidContoh(haidA1, "2026-11-01", teks("2026-11-02"))
		curi.DiperbaruiPada = "2027-01-01T00:00:00Z"
		hapus := curi
		hapus.DihapusPada = teks("2027-01-01T00:00:00Z")
		for _, item := range []PeriodeHaidMasuk{curi, hapus} {
			h := kirimHaid(t, s, penggunaB, item)
			if !adaDitolak(h, haidA1, AlasanIDTidakDapatDipakai) || len(h.PeriodeHaid) != 0 {
				t.Errorf("ditolak = %+v, balasan = %+v", h.Ditolak, h.PeriodeHaid)
			}
		}
		if !reflect.DeepEqual(repo.haid[haidA1], sebelum) {
			t.Error("periode A berubah karena kiriman B")
		}
		if h := kirimHaid(t, s, penggunaB); len(h.PeriodeHaid) != 0 {
			t.Error("sinkron penuh B memuat periode A")
		}
	})

	var waktuHapus HasilSinkron
	t.Run("hapus lunak tersimpan dan disebarkan", func(t *testing.T) {
		hapus := haidContoh(haidA1, "2026-11-30", teks("2026-12-04"))
		hapus.DiperbaruiPada = "2026-12-05T02:00:00Z"
		hapus.DihapusPada = teks("2026-12-05T02:00:00Z")
		waktuHapus = kirimHaid(t, s, penggunaA, hapus)
		if repo.haid[haidA1].DihapusPada == nil {
			t.Fatal("penghapusan tidak tersimpan")
		}
		h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &h0.WaktuServer})
		if p, ada := adaHaid(h, haidA1); !ada || p.DihapusPada == nil {
			t.Error("penghapusan tidak dikirim ke HP lain")
		}
	})

	t.Run("periode yang dihapus tidak muncul di sinkron penuh", func(t *testing.T) {
		if _, ada := adaHaid(kirimHaid(t, s, penggunaA), haidA1); ada {
			t.Error("periode yang dihapus muncul lagi")
		}
	})

	t.Run("menghidupkan lagi periode yang dihapus ditolak", func(t *testing.T) {
		hidup := haidContoh(haidA1, "2026-11-30", teks("2026-12-04"))
		hidup.DiperbaruiPada = "2026-12-06T00:00:00Z"
		h := kirimHaid(t, s, penggunaA, hidup)
		if !adaDitolak(h, haidA1, AlasanPerubahanTidakDiizinkan) || repo.haid[haidA1].DihapusPada == nil {
			t.Errorf("ditolak = %+v", h.Ditolak)
		}
		if p, ada := adaHaid(h, haidA1); !ada || p.DihapusPada == nil {
			t.Error("versi server (terhapus) tidak dikembalikan")
		}
	})

	t.Run("kiriman ulang penghapusan tidak mengubah apa pun", func(t *testing.T) {
		sebelum := repo.haid[haidA1]
		hapus := haidContoh(haidA1, "2026-11-30", teks("2026-12-04"))
		hapus.DiperbaruiPada = "2026-12-05T02:00:00Z"
		hapus.DihapusPada = teks("2026-12-05T02:00:00Z")
		h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &waktuHapus.WaktuServer, PeriodeHaid: []PeriodeHaidMasuk{hapus}})
		if len(h.Ditolak) != 0 || len(h.PeriodeHaid) != 0 || !reflect.DeepEqual(repo.haid[haidA1], sebelum) {
			t.Errorf("ditolak = %+v, balasan = %+v", h.Ditolak, h.PeriodeHaid)
		}
	})

	t.Run("tanggal periode yang dihapus boleh dipakai periode baru", func(t *testing.T) {
		h := kirimHaid(t, s, penggunaA, haidContoh(haidA2, "2026-12-01", nil))
		if len(h.Ditolak) != 0 || repo.haid[haidA2].ID == "" {
			t.Errorf("ditolak = %+v", h.Ditolak)
		}
	})

	t.Run("periode baru yang sudah dihapus tidak disimpan", func(t *testing.T) {
		batal := haidContoh(haidA3, "2026-10-01", teks("2026-10-03"))
		batal.DihapusPada = teks("2026-12-05T00:00:00Z")
		h := kirimHaid(t, s, penggunaA, batal)
		if _, ada := repo.haid[haidA3]; ada || len(h.Ditolak) != 0 {
			t.Errorf("tersimpan = %v, ditolak = %+v", ada, h.Ditolak)
		}
	})
}

func TestSinkronHaidBatasItem(t *testing.T) {
	s := BaruSinkron(baruRepoSinkronPalsu(penggunaA))
	banyak := make([]PeriodeHaidMasuk, BatasItemSinkron+1)
	_, err := s.Sinkron(context.Background(), penggunaA, PermintaanSinkron{PeriodeHaid: banyak})
	if !errors.Is(err, ErrTerlaluBanyakItem) {
		t.Errorf("galat = %v, mau ErrTerlaluBanyakItem", err)
	}
}

func TestSinkronPernahHaid(t *testing.T) {
	benar, salah := true, false
	repo := baruRepoSinkronPalsu(penggunaA, penggunaB)
	s := BaruSinkron(repo)

	t.Run("belum dijawab dibalas kosong", func(t *testing.T) {
		h := sinkronkan(t, s, penggunaA, PermintaanSinkron{})
		if h.Profil.Nilai != nil || h.Profil.DiperbaruiPada != nil {
			t.Errorf("profil = %+v", h.Profil)
		}
	})

	tes := []struct {
		nama       string
		profil     ProfilMasuk
		mau        *bool
		ditolak    bool
		penggunaID string
	}{
		{"jawaban pertama disimpan", ProfilMasuk{&benar, "2026-12-02T00:00:00Z"}, &benar, false, penggunaA},
		{"jawaban yang lebih lama diabaikan", ProfilMasuk{&salah, "2026-12-01T00:00:00Z"}, &benar, false, penggunaA},
		{"kiriman ulang tidak mengubah", ProfilMasuk{&benar, "2026-12-02T00:00:00Z"}, &benar, false, penggunaA},
		{"jawaban lebih baru menimpa", ProfilMasuk{&salah, "2026-12-03T00:00:00Z"}, &salah, false, penggunaA},
		{"jawaban boleh dikosongkan lagi", ProfilMasuk{nil, "2026-12-04T00:00:00Z"}, nil, false, penggunaA},
		{"waktu tidak sah ditolak", ProfilMasuk{&benar, "besok"}, nil, true, penggunaA},
		{"pengguna lain hanya mengubah miliknya", ProfilMasuk{&benar, "2027-01-01T00:00:00Z"}, &benar, false, penggunaB},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			profil := tt.profil
			h := sinkronkan(t, s, tt.penggunaID, PermintaanSinkron{Profil: &profil})
			if tt.ditolak != adaDitolak(h, "", AlasanDataTidakValid) {
				t.Errorf("ditolak = %+v", h.Ditolak)
			}
			if !reflect.DeepEqual(h.Profil.Nilai, tt.mau) {
				t.Errorf("pernah_haid di balasan = %v, mau %v", h.Profil.Nilai, tt.mau)
			}
		})
	}
	if repo.pernahHaid[penggunaA].Nilai != nil {
		t.Error("jawaban A berubah karena kiriman B")
	}
}
