package main

import (
	"bufio"
	"bytes"
	"context"
	"errors"
	"strings"
	"testing"

	"siputri/internal/service"
)

const sandiBaru = "sandi-baru-tes-123"

// layananPalsu mencatat isian yang diterima.
type layananPalsu struct {
	profil      service.Profil
	galatCari   error
	galatAtur   error
	diterima    service.DataAturSandi
	aturDipakai bool
}

func (l *layananPalsu) Cari(context.Context, string) (service.Profil, error) {
	return l.profil, l.galatCari
}

func (l *layananPalsu) Atur(_ context.Context, d service.DataAturSandi) (service.Profil, error) {
	l.aturDipakai = true
	l.diterima = d
	return l.profil, l.galatAtur
}

func pembacaSandi(sandi ...string) (func() ([]byte, error), *int) {
	dipanggil := 0
	return func() ([]byte, error) {
		s := sandi[dipanggil]
		dipanggil++
		return []byte(s), nil
	}, &dipanggil
}

func TestAturSandiBerhasil(t *testing.T) {
	l := &layananPalsu{profil: service.Profil{ID: "id-a", NomorHP: "+6281234567890", Peran: "pengguna"}}
	baca, dipanggil := pembacaSandi(sandiBaru, sandiBaru)
	var keluar bytes.Buffer

	kode := aturSandi(context.Background(), &keluar, bufio.NewReader(strings.NewReader("0812 3456 7890\r\n")), baca, l)
	if kode != 0 {
		t.Fatalf("kode = %d: %s", kode, keluar.String())
	}
	if l.diterima.NomorHP != "0812 3456 7890" || l.diterima.KataSandi != sandiBaru ||
		l.diterima.UlangiKataSandi != sandiBaru || *dipanggil != 2 {
		t.Errorf("isian = %+v, sandi dibaca %d kali", l.diterima, *dipanggil)
	}
	teks := keluar.String()
	for _, mau := range []string{"minimal 8 karakter", "Berhasil", "Semua sesi akun ini dicabut"} {
		if !strings.Contains(teks, mau) {
			t.Errorf("keluaran tanpa %q: %s", mau, teks)
		}
	}
	if strings.Contains(teks, sandiBaru) || strings.Contains(teks, "$2a$") {
		t.Error("kata sandi atau hash tercetak")
	}
}

func TestAturSandiAdminMinimal12(t *testing.T) {
	l := &layananPalsu{profil: service.Profil{NomorHP: "+6281111111111", Peran: "admin"}}
	baca, _ := pembacaSandi(sandiBaru, sandiBaru)
	var keluar bytes.Buffer
	aturSandi(context.Background(), &keluar, bufio.NewReader(strings.NewReader("081111111111\n")), baca, l)
	if !strings.Contains(keluar.String(), "minimal 12 karakter") {
		t.Errorf("keluaran = %s", keluar.String())
	}
}

func TestAturSandiAkunTidakAda(t *testing.T) {
	l := &layananPalsu{galatCari: service.ErrPenggunaTidakAda}
	baca, dipanggil := pembacaSandi()
	var keluar bytes.Buffer
	kode := aturSandi(context.Background(), &keluar, bufio.NewReader(strings.NewReader("0812 9999 9999\n")), baca, l)
	if kode != 1 || *dipanggil != 0 || l.aturDipakai {
		t.Errorf("kode %d, sandi dibaca %d kali, Atur dipakai %v", kode, *dipanggil, l.aturDipakai)
	}
	if !strings.Contains(keluar.String(), "tidak ada akun") {
		t.Errorf("keluaran = %s", keluar.String())
	}
}

func TestAturSandiIsianTerputus(t *testing.T) {
	l := &layananPalsu{}
	var keluar bytes.Buffer
	if kode := aturSandi(context.Background(), &keluar, bufio.NewReader(strings.NewReader("")), nil, l); kode != 1 {
		t.Errorf("kode = %d", kode)
	}
}

func TestLaporkan(t *testing.T) {
	profil := service.Profil{NomorHP: "+6281234567890"}
	tes := []struct {
		nama    string
		err     error
		mauKode int
		mauTeks string
	}{
		{"berhasil", nil, 0, "Berhasil: kata sandi akun +6281234567890 diganti."},
		{"tidak ada", service.ErrPenggunaTidakAda, 1, "tidak ada akun"},
		{"nomor tidak sah", &service.GalatValidasi{Rincian: map[string]string{"nomor_hp": "bukan nomor HP Indonesia yang valid"}}, 1, "- Nomor HP: bukan nomor"},
		{"sandi tidak sama", &service.GalatValidasi{Rincian: map[string]string{"kata_sandi": "kedua kata sandi tidak sama"}}, 1, "- Kata sandi: kedua"},
		{"galat lain", errors.New("PostgreSQL menolak (SQLSTATE 08006)"), 1, "Gagal mengganti kata sandi"},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			var keluar bytes.Buffer
			if kode := laporkan(&keluar, profil, tt.err); kode != tt.mauKode {
				t.Errorf("kode = %d, mau %d", kode, tt.mauKode)
			}
			if !strings.Contains(keluar.String(), tt.mauTeks) {
				t.Errorf("keluaran = %q, mau memuat %q", keluar.String(), tt.mauTeks)
			}
		})
	}
}
