package service

// Tes periode haid terhadap siputri_test (TEST_DATABASE_URL).

import (
	"context"
	"fmt"
	"sync"
	"testing"
)

// Beberapa HP milik pengguna yang sama membuka periode terbuka pada saat
// bersamaan. Kunci baris pengguna membuat sinkron berjalan bergantian, jadi
// tepat satu periode tersimpan dan sisanya ditolak per item, bukan 500.
func TestSinkronHaidDatabaseBersamaan(t *testing.T) {
	pool, s := siapkanSinkronDB(t)
	const jumlah = 4
	var wg sync.WaitGroup
	galat := make(chan error, jumlah)
	ditolak := make(chan int, jumlah)
	for i := range jumlah {
		wg.Add(1)
		go func() {
			defer wg.Done()
			id := fmt.Sprintf("66666666-6666-4666-8666-66666666666%d", i)
			h, err := s.Sinkron(context.Background(), penggunaA, PermintaanSinkron{
				PeriodeHaid: []PeriodeHaidMasuk{haidContoh(id, tanggalLalu(i), nil)},
			})
			galat <- err
			ditolak <- len(h.Ditolak)
		}()
	}
	wg.Wait()
	close(galat)
	close(ditolak)
	for err := range galat {
		if err != nil {
			t.Errorf("sinkron bersamaan gagal: %v", err)
		}
	}
	total := 0
	for n := range ditolak {
		total += n
	}
	if n := hitung(t, pool, `SELECT count(*) FROM periode_haid`); n != 1 || total != jumlah-1 {
		t.Errorf("tersimpan %d, ditolak %d; mau 1 dan %d", n, total, jumlah-1)
	}
}
