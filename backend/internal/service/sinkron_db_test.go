package service

// Tes sinkron terhadap siputri_test (TEST_DATABASE_URL), memakai SQL dan
// batasan tabel yang asli. Dilewati bila variabel kosong; gagal bila
// menunjuk database lain (paket ujidb).

import (
	"context"
	"sync"
	"testing"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"siputri/internal/repository"
	"siputri/internal/ujidb"
)

// siapkanSinkronDB membuat database bersih dengan dua pengguna contoh.
func siapkanSinkronDB(t *testing.T) (*pgxpool.Pool, *Sinkron) {
	t.Helper()
	pool := ujidb.Pool(t)
	_, err := pool.Exec(context.Background(), `
		INSERT INTO pengguna (id, nama, nomor_hp, kata_sandi_hash)
		VALUES ($1, 'A', '+6281200000001', 'hash'), ($2, 'B', '+6281200000002', 'hash')`,
		penggunaA, penggunaB)
	if err != nil {
		t.Fatal(ujidb.GalatAman(err))
	}
	return pool, BaruSinkron(repository.BaruSinkronPostgres(pool))
}

// tanggalLalu mengembalikan tanggal n hari sebelum hari ini di WIB, agar
// tes tidak bergantung pada tanggal saat dijalankan.
func tanggalLalu(n int) string {
	wib, _ := time.LoadLocation("Asia/Jakarta")
	return time.Now().In(wib).AddDate(0, 0, -n).Format(formatTanggal)
}

func jadwalDB(id string) JadwalMasuk {
	j := jadwalContoh(id)
	j.TanggalMulai = tanggalLalu(5)
	rabu := 3 // hari_minggu ikut tersimpan dan dibaca ulang
	j.HariMinggu = &rabu
	return j
}

func hitung(t *testing.T, pool *pgxpool.Pool, sql string, args ...any) int {
	t.Helper()
	var n int
	if err := pool.QueryRow(context.Background(), sql, args...).Scan(&n); err != nil {
		t.Fatal(ujidb.GalatAman(err))
	}
	return n
}

// isiTabel meringkas seluruh isi jadwal dan log menjadi teks agar dua
// keadaan database bisa dibandingkan persis.
func isiTabel(t *testing.T, pool *pgxpool.Pool) string {
	t.Helper()
	var isi string
	err := pool.QueryRow(context.Background(), `
		SELECT coalesce((SELECT string_agg(j::text, '|' ORDER BY j.id) FROM jadwal j), '') || '#' ||
		       coalesce((SELECT string_agg(l::text, '|' ORDER BY l.id) FROM log_minum l), '')`).Scan(&isi)
	if err != nil {
		t.Fatal(ujidb.GalatAman(err))
	}
	return isi
}

func TestSinkronDatabase(t *testing.T) {
	pool, s := siapkanSinkronDB(t)
	ctx := context.Background()
	kiriman := PermintaanSinkron{
		Jadwal: []JadwalMasuk{jadwalDB(jadwalA)},
		LogMinum: []LogMasuk{
			logContoh(logA1, jadwalA, tanggalLalu(2)),
			logContoh(logA2, jadwalA, tanggalLalu(1)),
		},
	}

	var h1 HasilSinkron
	t.Run("kirim dua kali menghasilkan keadaan yang sama", func(t *testing.T) {
		h1 = sinkronkan(t, s, penggunaA, kiriman)
		if len(h1.Ditolak) != 0 || len(h1.Jadwal) != 1 || len(h1.LogMinum) != 2 {
			t.Fatalf("balasan pertama = %+v", h1)
		}
		if h := h1.Jadwal[0].HariMinggu; h == nil || *h != 3 {
			t.Errorf("hari_minggu dari database = %v, mau 3", h)
		}
		sebelum := isiTabel(t, pool)
		h2 := sinkronkan(t, s, penggunaA, kiriman)
		if len(h2.Ditolak) != 0 {
			t.Errorf("kiriman ulang ditolak: %+v", h2.Ditolak)
		}
		if sesudah := isiTabel(t, pool); sesudah != sebelum {
			t.Errorf("isi tabel berubah setelah kiriman ulang")
		}
		if n := hitung(t, pool, `SELECT count(*) FROM log_minum`); n != 2 {
			t.Errorf("jumlah log = %d, mau 2", n)
		}
		if !h2.WaktuServer.After(h1.WaktuServer) {
			t.Error("waktu_server tidak bertambah")
		}
	})

	t.Run("terakhir_sinkron terisi waktu server", func(t *testing.T) {
		var terakhir time.Time
		err := pool.QueryRow(ctx, `SELECT terakhir_sinkron FROM pengguna WHERE id = $1`, penggunaA).Scan(&terakhir)
		if err != nil {
			t.Fatal(ujidb.GalatAman(err))
		}
		if terakhir.Before(h1.WaktuServer) {
			t.Errorf("terakhir_sinkron %v lebih awal dari waktu_server pertama %v", terakhir, h1.WaktuServer)
		}
	})

	t.Run("sejak dari balasan terakhir tidak membawa data lama", func(t *testing.T) {
		h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &h1.WaktuServer})
		if len(h.Jadwal)+len(h.LogMinum) != 0 {
			t.Errorf("balasan = %+v", h)
		}
	})

	t.Run("log ganda dengan id berbeda mempertahankan yang lama", func(t *testing.T) {
		lain := logContoh(logA3, jadwalA, tanggalLalu(2))
		lain.Status = "dilewati"
		sejak := time.Now()
		h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &sejak, LogMinum: []LogMasuk{lain}})
		if !adaLog(h, logA1) {
			t.Error("log lama tidak dikembalikan")
		}
		if n := hitung(t, pool, `SELECT count(*) FROM log_minum WHERE id = $1`, logA3); n != 0 {
			t.Error("log kedua tersimpan")
		}
	})

	t.Run("jadwal lebih lama tidak menimpa yang lebih baru", func(t *testing.T) {
		baru := jadwalDB(jadwalA)
		baru.DiperbaruiPada, baru.TanggalSelesai = "2026-12-04T00:00:00Z", teks(tanggalLalu(1))
		sinkronkan(t, s, penggunaA, PermintaanSinkron{Jadwal: []JadwalMasuk{baru}})

		lama := jadwalDB(jadwalA)
		lama.DiperbaruiPada = "2026-12-02T00:00:00Z"
		h := sinkronkan(t, s, penggunaA, PermintaanSinkron{Sejak: &h1.WaktuServer, Jadwal: []JadwalMasuk{lama}})
		if n := hitung(t, pool, `SELECT count(*) FROM jadwal WHERE id = $1 AND tanggal_selesai IS NOT NULL`, jadwalA); n != 1 {
			t.Error("versi lama menimpa tanggal_selesai")
		}
		if j, ada := adaJadwal(h, jadwalA); !ada || j.TanggalSelesai == nil {
			t.Error("versi server tidak dikembalikan")
		}
	})

	t.Run("pengguna lain ditolak dan tidak melihat data", func(t *testing.T) {
		sebelum := isiTabel(t, pool)
		curi := jadwalDB(jadwalA)
		curi.DiperbaruiPada = "2027-01-01T00:00:00Z"
		h := sinkronkan(t, s, penggunaB, PermintaanSinkron{
			Jadwal: []JadwalMasuk{curi},
			LogMinum: []LogMasuk{
				logContoh(logA1, jadwalA, tanggalLalu(2)),
				logContoh(logA3, jadwalA, tanggalLalu(3)),
			},
		})
		if !adaDitolak(h, jadwalA, AlasanIDTidakDapatDipakai) ||
			!adaDitolak(h, logA1, AlasanIDTidakDapatDipakai) ||
			!adaDitolak(h, logA3, AlasanJadwalTidakDitemukan) {
			t.Errorf("ditolak = %+v", h.Ditolak)
		}
		if len(h.Jadwal)+len(h.LogMinum) != 0 {
			t.Error("B menerima data A")
		}
		if isiTabel(t, pool) != sebelum {
			t.Error("data A berubah karena kiriman B")
		}
		if semua := sinkronkan(t, s, penggunaB, PermintaanSinkron{}); len(semua.Jadwal)+len(semua.LogMinum) != 0 {
			t.Error("sinkron penuh B memuat data A")
		}
	})

	t.Run("sebagian gagal tetap memproses yang sah", func(t *testing.T) {
		rusak := jadwalDB(jadwalA2)
		rusak.ZonaWaktu = "Bulan/Purnama"
		tunda4 := logContoh(logA3, jadwalA, tanggalLalu(3))
		tunda4.JumlahTunda = 4
		statusSalah := logContoh("33333333-3333-4333-8333-333333333333", jadwalA, tanggalLalu(4))
		statusSalah.Status = "terlewat"
		sah := logContoh("44444444-4444-4444-8444-444444444444", jadwalA, tanggalLalu(4))

		h := sinkronkan(t, s, penggunaA, PermintaanSinkron{
			Jadwal:   []JadwalMasuk{rusak},
			LogMinum: []LogMasuk{tunda4, statusSalah, sah},
		})
		if len(h.Ditolak) != 3 {
			t.Errorf("ditolak = %+v, mau 3", h.Ditolak)
		}
		if n := hitung(t, pool, `SELECT count(*) FROM log_minum WHERE id = $1`, sah.ID); n != 1 {
			t.Error("log sah tidak tersimpan")
		}
		if n := hitung(t, pool, `SELECT count(*) FROM jadwal WHERE id = $1`, jadwalA2); n != 0 {
			t.Error("jadwal dengan zona tidak sah tersimpan")
		}
	})
}

// Dua sinkron bersamaan dengan isi sama (misalnya HP mengulang karena
// balasan lambat) tidak boleh gagal atau membuat data ganda.
func TestSinkronDatabaseBersamaan(t *testing.T) {
	pool, s := siapkanSinkronDB(t)
	kiriman := PermintaanSinkron{
		Jadwal:   []JadwalMasuk{jadwalDB(jadwalA)},
		LogMinum: []LogMasuk{logContoh(logA1, jadwalA, tanggalLalu(1))},
	}
	var wg sync.WaitGroup
	galat := make(chan error, 4)
	for range 4 {
		wg.Add(1)
		go func() {
			defer wg.Done()
			_, err := s.Sinkron(context.Background(), penggunaA, kiriman)
			galat <- err
		}()
	}
	wg.Wait()
	close(galat)
	for err := range galat {
		if err != nil {
			t.Errorf("sinkron bersamaan gagal: %v", err)
		}
	}
	if n := hitung(t, pool, `SELECT count(*) FROM jadwal`) + hitung(t, pool, `SELECT count(*) FROM log_minum`); n != 2 {
		t.Errorf("jumlah baris = %d, mau 2", n)
	}
}
