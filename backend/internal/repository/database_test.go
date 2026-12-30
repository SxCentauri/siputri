package repository

import (
	"context"
	"errors"
	"strings"
	"testing"
)

// Tes ini tidak butuh database: alamat yang rusak sudah ditolak saat dibaca,
// sebelum mencoba tersambung.
func TestBukaAlamatRusakTidakMembocorkanIsi(t *testing.T) {
	_, err := Buka(context.Background(), "postgres://u:RAHASIA@host:bukan-port/db")

	if !errors.Is(err, ErrDatabaseURLTidakValid) {
		t.Fatalf("galat = %v, mau ErrDatabaseURLTidakValid", err)
	}
	if strings.Contains(err.Error(), "RAHASIA") {
		t.Errorf("pesan galat membocorkan isi alamat: %q", err.Error())
	}
}

func TestGalatAman(t *testing.T) {
	err := galatAman(errors.New("failed to connect to user=siputri_app database=siputri"))
	if strings.Contains(err.Error(), "siputri_app") {
		t.Errorf("galat tidak diringkas: %q", err.Error())
	}
	if got := galatAman(context.DeadlineExceeded).Error(); got != "melewati batas waktu" {
		t.Errorf("galat batas waktu = %q", got)
	}
}
