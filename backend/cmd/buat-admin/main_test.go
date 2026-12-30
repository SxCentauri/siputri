package main

import (
	"bufio"
	"bytes"
	"errors"
	"strings"
	"testing"

	"siputri/internal/service"
)

const sandiTes = "sandi-admin-tes-123"

func TestTanyaIsian(t *testing.T) {
	var keluar bytes.Buffer
	masuk := bufio.NewReader(strings.NewReader("Admin Uji\r\n0811 1111 1111\r\n"))
	sandi := []string{sandiTes, sandiTes + "x"}
	dipanggil := 0
	baca := func() ([]byte, error) {
		s := sandi[dipanggil]
		dipanggil++
		return []byte(s), nil
	}

	d, err := tanyaIsian(&keluar, masuk, baca)
	if err != nil {
		t.Fatal(err)
	}
	if d.Nama != "Admin Uji" || d.NomorHP != "0811 1111 1111" {
		t.Errorf("isian = %+v", d)
	}
	if d.KataSandi != sandiTes || d.UlangiKataSandi != sandiTes+"x" || dipanggil != 2 {
		t.Error("kata sandi tidak dibaca dua kali lewat pembaca tersembunyi")
	}
	if strings.Contains(keluar.String(), sandiTes) {
		t.Error("kata sandi tercetak ke layar")
	}
}

func TestTanyaIsianTerputus(t *testing.T) {
	var keluar bytes.Buffer
	_, err := tanyaIsian(&keluar, bufio.NewReader(strings.NewReader("")), nil)
	if err == nil {
		t.Fatal("isian kosong seharusnya galat")
	}
}

func TestLaporkan(t *testing.T) {
	tes := []struct {
		nama    string
		err     error
		mauKode int
		mauTeks string
	}{
		{"berhasil", nil, 0, "Berhasil: akun admin dibuat untuk +6281111111111."},
		{"nomor HP kembar", service.ErrNomorHPSudahAda, 1, "nomor HP sudah terdaftar"},
		{"nomor HP tidak sah", &service.GalatValidasi{Rincian: map[string]string{"nomor_hp": "bukan nomor HP Indonesia yang valid"}}, 1, "- Nomor HP: bukan nomor"},
		{"validasi", &service.GalatValidasi{Rincian: map[string]string{"kata_sandi": "minimal 12 karakter"}}, 1, "- Kata sandi: minimal 12 karakter"},
		{"galat lain", errors.New("PostgreSQL menolak (SQLSTATE 08006)"), 1, "Gagal menyimpan akun"},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			var keluar bytes.Buffer
			if kode := laporkan(&keluar, "+6281111111111", tt.err); kode != tt.mauKode {
				t.Errorf("kode keluar = %d, mau %d", kode, tt.mauKode)
			}
			if !strings.Contains(keluar.String(), tt.mauTeks) {
				t.Errorf("keluaran = %q, mau memuat %q", keluar.String(), tt.mauTeks)
			}
			if strings.Contains(keluar.String(), "$2a$") {
				t.Error("hash tercetak")
			}
		})
	}
}
