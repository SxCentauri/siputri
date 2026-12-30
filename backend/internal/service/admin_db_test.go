package service

// Tes buat-admin terhadap siputri_test (TEST_DATABASE_URL). Dilewati bila
// variabel kosong; gagal bila menunjuk database lain (paket ujidb).

import (
	"context"
	"errors"
	"strings"
	"testing"

	"siputri/internal/repository"
	"siputri/internal/token"
	"siputri/internal/ujidb"
)

func TestBuatAdminDatabase(t *testing.T) {
	pool := ujidb.Pool(t)
	b := BaruPembuatAdmin(repository.BaruAuthPostgres(pool)) // cost 12 asli
	ctx := context.Background()

	profil, err := b.Buat(ctx, dataAdminSah())
	if err != nil {
		t.Fatalf("Buat: %v", err)
	}

	var peran, hash string
	var persetujuanKosong, versiKosong bool
	err = pool.QueryRow(ctx, `
		SELECT peran, kata_sandi_hash, persetujuan_pada IS NULL, versi_persetujuan IS NULL
		FROM pengguna WHERE id = $1::uuid`, profil.ID,
	).Scan(&peran, &hash, &persetujuanKosong, &versiKosong)
	if err != nil {
		t.Fatal(ujidb.GalatAman(err))
	}
	if peran != token.PeranAdmin {
		t.Errorf("peran = %q, mau admin", peran)
	}
	if !strings.HasPrefix(hash, "$2a$12$") || strings.Contains(hash, sandiAdminTes) {
		t.Error("kata sandi tidak tersimpan sebagai bcrypt cost 12")
	}
	if !persetujuanKosong || !versiKosong {
		t.Error("kolom persetujuan admin seharusnya NULL")
	}

	// Nomor sama dengan bentuk berbeda ditolak oleh indeks unik.
	d := dataAdminSah()
	d.NomorHP = "+62 811 1111 1111"
	if _, err := b.Buat(ctx, d); !errors.Is(err, ErrNomorHPSudahAda) {
		t.Errorf("galat = %v, mau ErrNomorHPSudahAda", err)
	}
}
