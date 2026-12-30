package service

// Daftar kejadian jadwal: mingguan di hari biasa, harian selama hari haid
// yang dihitung. Fungsi di berkas ini murni: tanpa database dan
// tanpa jam sistem. Aturannya sama persis dengan
// app/lib/core/kejadian_jadwal.dart dan diuji dengan kasus bersama di
// docs/kasus-uji/kejadian-jadwal.json.

import (
	"time"

	"siputri/internal/repository"
)

// zonaHaid adalah zona untuk "hari ini" dan tanggal pencatatan haid. Aturan
// produk memakai WIB, apa pun zona jadwalnya.
const zonaHaid = "Asia/Jakarta"

// HariHaid adalah kumpulan hari haid yang dihitung (HHD) milik satu
// pengguna. Nilai kosong berarti tidak ada hari haid.
type HariHaid struct {
	tanggal map[string]bool
}

// BaruHariHaid menghitung HHD dari periode haid satu pengguna:
// tanggal di dalam periode (mulai sampai selesai, termasuk hari selesai;
// periode terbuka sampai hari ini WIB) DAN tidak sebelum tanggal
// pencatatan. Tanggal pencatatan adalah tanggal WIB dari dibuat_pada, yaitu
// jam HP saat "Saya sedang haid" ditekan. Periode yang dihapus diabaikan.
func BaruHariHaid(periode []repository.PeriodeHaid, sekarang time.Time) HariHaid {
	wib := zonaJadwal(zonaHaid)
	hariIniWIB := sekarang.In(wib).Format(formatTanggal)
	h := HariHaid{tanggal: map[string]bool{}}
	for _, p := range periode {
		if p.DihapusPada != nil {
			continue
		}
		akhir := hariIniWIB
		if p.Selesai != nil {
			akhir = *p.Selesai
		}
		awal := maksTanggal(p.Mulai, p.DibuatPada.In(wib).Format(formatTanggal))
		for t := awal; t <= akhir; t = geserTanggal(t, 1) {
			h.tanggal[t] = true
		}
	}
	return h
}

// Dihitung: tanggal (YYYY-MM-DD) adalah hari haid yang dihitung.
func (h HariHaid) Dihitung(tanggal string) bool {
	return h.tanggal[tanggal]
}

// jenisKejadian menentukan apakah jadwal j punya kejadian pada tanggal
// tertentu. Jadwal yang dihapus dan tanggal di luar masa berlaku
// jadwal tidak punya kejadian.
//  1. Hari haid yang dihitung: satu kejadian harian, menggantikan mingguan.
//  2. Selain itu, hari dalam minggu sama dengan hari_minggu: mingguan.
//  3. Selain itu (termasuk hari_minggu kosong): tidak ada kejadian.
func jenisKejadian(j repository.Jadwal, tanggal string, haid HariHaid) (ada, harian bool) {
	if j.DihapusPada != nil || tanggal < j.TanggalMulai {
		return false, false
	}
	if j.TanggalSelesai != nil && tanggal > *j.TanggalSelesai {
		return false, false
	}
	if haid.Dihitung(tanggal) {
		return true, true
	}
	if j.HariMinggu != nil && hariMinggu(tanggal) == *j.HariMinggu {
		return true, false
	}
	return false, false
}

// hariMinggu mengubah tanggal menjadi nomor hari ISO: Senin 1 sampai
// Minggu 7.
func hariMinggu(tanggal string) int {
	t, _ := time.Parse(formatTanggal, tanggal)
	n := int(t.Weekday())
	if n == 0 {
		return 7
	}
	return n
}

// HariMingguSah: 1 sampai 7.
func HariMingguSah(n int) bool { return n >= 1 && n <= 7 }

// HitungKejadian menghitung status setiap kejadian dari tanggal dari
// sampai tanggal sampai (keduanya ikut) dengan aturan jenisKejadian. Syarat
// status: ada log mengikuti log; tanpa log terlewat bila sekarang
// sudah melewati jam jadwal + toleransi, selain itu belum. Tanggal setelah
// hari ini pada zona jadwal tidak dihitung. Log pada tanggal yang bukan
// kejadian tetap tersimpan tetapi tidak dihitung.
func HitungKejadian(daftarJadwal []repository.Jadwal, daftarLog []repository.LogMinum, haid HariHaid,
	dari, sampai string, sekarang time.Time, toleransi time.Duration) []Kejadian {
	logPerKejadian := petakanLog(daftarLog)
	var hasil []Kejadian
	for _, j := range daftarJadwal {
		if j.DihapusPada != nil {
			continue
		}
		loc := zonaJadwal(j.ZonaWaktu)
		awal, akhir := rentangJadwal(j, dari, sampai, sekarang.In(loc).Format(formatTanggal))
		for tanggal := awal; tanggal <= akhir; tanggal = geserTanggal(tanggal, 1) {
			ada, harian := jenisKejadian(j, tanggal, haid)
			if !ada {
				continue
			}
			status, adaLog := logPerKejadian[kunciKejadian(j.ID, tanggal)]
			if !adaLog {
				status = statusTanpaLog(tanggal, j.Jam, loc, sekarang, toleransi)
			}
			hasil = append(hasil, Kejadian{
				JadwalID: j.ID, Tanggal: tanggal, Jam: j.Jam, ZonaWaktu: j.ZonaWaktu,
				Status: status, Harian: harian,
			})
		}
	}
	urutkanKejadian(hasil)
	return hasil
}
