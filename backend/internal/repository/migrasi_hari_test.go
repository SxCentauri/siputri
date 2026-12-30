package repository

// Tes migrasi 000008 (kolom jadwal.hari_minggu) di siputri_test.
// Nama diawali TestMigrasi agar ikut perintah tes database di
// backend/README.md.

import (
	"context"
	"testing"
)

func TestMigrasiHariMinggu(t *testing.T) {
	conn := sambungDatabaseTes(t)
	up, down := daftarMigrasi(t)
	ke := urutanMigrasi(t, up, "000008_")
	turun8 := down[:len(down)-ke]
	naik8 := up[ke:]

	jalankanSemua(t, conn, down)
	// Down 000008 di database kosong tidak boleh gagal.
	jalankanSemua(t, conn, turun8)
	// Jadwal lama dibuat sebelum 000008 ada.
	jalankanSemua(t, conn, up[:ke])
	t.Cleanup(func() { jalankanSemua(t, conn, down) })
	eksekusi(t, conn, `INSERT INTO pengguna (id, nama, nomor_hp, kata_sandi_hash)
		VALUES ($1, 'A', '+6281200000001', 'hash')`, idPenggunaA)
	eksekusi(t, conn, `INSERT INTO jadwal (id, pengguna_id, jam, tanggal_mulai)
		VALUES ($1, $2, '07:00', '2026-12-01')`, idJadwalA, idPenggunaA)

	jalankanSemua(t, conn, naik8)

	ctx := context.Background()
	var hari *int
	if err := conn.QueryRow(ctx, `SELECT hari_minggu FROM jadwal WHERE id = $1`, idJadwalA).Scan(&hari); err != nil {
		t.Fatalf("membaca jadwal lama: %v", err)
	}
	if hari != nil {
		t.Errorf("jadwal lama hari_minggu = %d, mau NULL (tidak dimigrasi paksa)", *hari)
	}

	t.Run("hari 1 sampai 7 diterima", func(t *testing.T) {
		for _, n := range []int{1, 7} {
			eksekusi(t, conn, `UPDATE jadwal SET hari_minggu = $2 WHERE id = $1`, idJadwalA, n)
		}
	})
	t.Run("hari di luar 1 sampai 7 ditolak", func(t *testing.T) {
		for _, n := range []int{0, 8} {
			if _, err := conn.Exec(ctx, `UPDATE jadwal SET hari_minggu = $2 WHERE id = $1`, idJadwalA, n); err == nil {
				t.Errorf("hari_minggu %d diterima", n)
			}
		}
	})

	jalankanSemua(t, conn, turun8)
	var adaKolom bool
	if err := conn.QueryRow(ctx, `SELECT EXISTS (SELECT 1 FROM information_schema.columns
		WHERE table_name = 'jadwal' AND column_name = 'hari_minggu')`).Scan(&adaKolom); err != nil {
		t.Fatal(err)
	}
	if adaKolom {
		t.Error("kolom hari_minggu masih ada setelah down")
	}
	var jam string
	if err := conn.QueryRow(ctx, `SELECT to_char(jam, 'HH24:MI') FROM jadwal WHERE id = $1`, idJadwalA).Scan(&jam); err != nil {
		t.Errorf("jadwal hilang setelah down 000008: %v", err)
	}
}
