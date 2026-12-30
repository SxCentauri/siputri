package service

// Tes laporan admin dengan aturan mingguan dan harian memakai repository palsu
// di memori: haid satu pengguna tidak memengaruhi pengguna lain, dan pengguna
// tanpa haid hasilnya sama dengan aturan mingguan biasa. Akun admin tidak
// pernah dikembalikan repository (diuji di tes database handler), jadi di sini
// cukup dipastikan hanya pengguna dari repository yang dihitung.

import (
	"context"
	"testing"
	"time"

	"siputri/internal/repository"
)

type laporanPalsu struct {
	pengguna []repository.PenggunaRingkas
	jadwal   []repository.Jadwal
	log      []repository.LogMinum
	haid     []repository.PeriodeHaid
}

func (l *laporanPalsu) DaftarPengguna(_ context.Context, _ repository.SaringanPengguna) ([]repository.PenggunaRingkas, int, error) {
	return l.pengguna, len(l.pengguna), nil
}

func (l *laporanPalsu) SemuaPengguna(context.Context) ([]repository.PenggunaRingkas, error) {
	return l.pengguna, nil
}

func (l *laporanPalsu) CariPengguna(_ context.Context, id string) (repository.PenggunaRingkas, error) {
	for _, p := range l.pengguna {
		if p.ID == id {
			return p, nil
		}
	}
	return repository.PenggunaRingkas{}, repository.ErrTidakDitemukan
}

func (l *laporanPalsu) JadwalPengguna(_ context.Context, id []string) ([]repository.Jadwal, error) {
	var hasil []repository.Jadwal
	for _, j := range l.jadwal {
		if berisi(id, j.PenggunaID) {
			hasil = append(hasil, j)
		}
	}
	return hasil, nil
}

func (l *laporanPalsu) LogPengguna(_ context.Context, id []string, dari, sampai string) ([]repository.LogMinum, error) {
	var hasil []repository.LogMinum
	for _, g := range l.log {
		if berisi(id, g.PenggunaID) && g.TanggalTerjadwal >= dari && g.TanggalTerjadwal <= sampai {
			hasil = append(hasil, g)
		}
	}
	return hasil, nil
}

func (l *laporanPalsu) PeriodeHaidPengguna(_ context.Context, id []string) ([]repository.PeriodeHaid, error) {
	var hasil []repository.PeriodeHaid
	for _, p := range l.haid {
		if berisi(id, p.PenggunaID) && p.DihapusPada == nil {
			hasil = append(hasil, p)
		}
	}
	return hasil, nil
}

func berisi(daftar []string, x string) bool {
	for _, d := range daftar {
		if d == x {
			return true
		}
	}
	return false
}

// dataDuaPengguna: A dan B sama-sama punya jadwal Rabu 07:00 sejak 1 Des
// dan minum setiap Rabu. Hanya A yang haid 14 Des sampai sekarang (dicatat
// 14 Des) dan minum 14 Des.
func dataDuaPengguna() *laporanPalsu {
	rabu := 3
	jadwal := func(id, pengguna string) repository.Jadwal {
		return repository.Jadwal{ID: id, PenggunaID: pengguna, Jam: "07:00", ZonaWaktu: "Asia/Jakarta",
			TanggalMulai: "2026-12-01", HariMinggu: &rabu}
	}
	log := func(pengguna, jadwalID, tanggal string) repository.LogMinum {
		return repository.LogMinum{PenggunaID: pengguna, JadwalID: jadwalID, TanggalTerjadwal: tanggal, Status: StatusDiminum}
	}
	return &laporanPalsu{
		pengguna: []repository.PenggunaRingkas{{ID: "a", Nama: "A"}, {ID: "b", Nama: "B"}},
		jadwal:   []repository.Jadwal{jadwal("ja", "a"), jadwal("jb", "b")},
		log: []repository.LogMinum{
			log("a", "ja", "2026-12-02"), log("a", "ja", "2026-12-09"), log("a", "ja", "2026-12-14"),
			log("b", "jb", "2026-12-02"), log("b", "jb", "2026-12-09"),
		},
		haid: []repository.PeriodeHaid{{
			PenggunaID: "a", Mulai: "2026-12-14",
			DibuatPada: time.Date(2026, 12, 14, 1, 0, 0, 0, time.UTC),
		}},
	}
}

func TestLaporanHaidHanyaPemiliknya(t *testing.T) {
	// Rabu 16 Des pukul 12.00 WIB: kejadian hari ini sudah terlewat.
	sekarang := pukulWIB("2026-12-16", "12:00")
	l := BaruLaporan(dataDuaPengguna(), func() time.Time { return sekarang }, ToleransiBawaan)

	halaman, err := l.DaftarPengguna(context.Background(), "", 1, 20, Rentang{}, nil)
	if err != nil {
		t.Fatal(err)
	}
	per := map[string]PenggunaLaporan{}
	for _, p := range halaman.Data {
		per[p.ID] = p
	}
	// A: Rabu 2 dan 9 (mingguan) + 14, 15, 16 (harian) = 5 kejadian;
	// diminum 2, 9, 14; terlewat 15 dan 16.
	if got := per["a"].Kepatuhan; got != (Jumlah{Diminum: 3, Terlewat: 2}) {
		t.Errorf("kepatuhan A = %+v", got)
	}
	// B tidak haid: Rabu 2, 9, 16 saja.
	if got := per["b"].Kepatuhan; got != (Jumlah{Diminum: 2, Terlewat: 1}) {
		t.Errorf("kepatuhan B = %+v (tidak boleh terpengaruh haid A)", got)
	}
	if got := per["a"].JumlahHariIni; got != (Jumlah{Terlewat: 1}) {
		t.Errorf("hari ini A = %+v, mau satu kejadian (harian menggantikan mingguan)", got)
	}

	ringkasan, err := l.Ringkasan(context.Background(), "2026-12-15")
	if err != nil {
		t.Fatal(err)
	}
	// Selasa 15 Des: hanya A punya kejadian (harian); B tidak.
	if ringkasan.Jumlah != (Jumlah{Terlewat: 1}) || ringkasan.JumlahPengguna != 2 {
		t.Errorf("ringkasan 15 Des = %+v", ringkasan)
	}

	kepatuhan, err := l.Kepatuhan(context.Background(), Rentang{})
	if err != nil {
		t.Fatal(err)
	}
	if kepatuhan.Jumlah != (Jumlah{Diminum: 5, Terlewat: 3}) || kepatuhan.JumlahPengguna != 2 {
		t.Errorf("kepatuhan keseluruhan = %+v", kepatuhan)
	}

	riwayat, err := l.Riwayat(context.Background(), "a", Rentang{Dari: teks("2026-12-14"), Sampai: teks("2026-12-16")})
	if err != nil {
		t.Fatal(err)
	}
	if len(riwayat.Kejadian) != 3 || !riwayat.Kejadian[0].Harian || riwayat.Kejadian[2].Status != StatusTerlewat {
		t.Errorf("riwayat A = %+v", riwayat.Kejadian)
	}
}

// Pencatatan mundur tidak menurunkan kepatuhan seketika.
func TestLaporanHaidDicatatMundur(t *testing.T) {
	sekarang := pukulWIB("2026-12-16", "09:00")
	data := dataDuaPengguna()
	data.haid[0].Mulai = "2026-12-10"
	data.haid[0].DibuatPada = time.Date(2026, 12, 16, 1, 0, 0, 0, time.UTC) // 08.00 WIB hari ini
	l := BaruLaporan(data, func() time.Time { return sekarang }, ToleransiBawaan)

	p, err := l.RincianPengguna(context.Background(), "a")
	if err != nil {
		t.Fatal(err)
	}
	// Rabu 2 dan 9 diminum; 10 sampai 15 bukan kejadian; 16 harian belum.
	if p.Kepatuhan != (Jumlah{Diminum: 2, Belum: 1}) {
		t.Errorf("kepatuhan = %+v", p.Kepatuhan)
	}
}
