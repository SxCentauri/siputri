package service

import (
	"strings"
	"testing"
)

func TestValidasiDaftar(t *testing.T) {
	sah := func() (string, string, string, bool, string) {
		return "Contoh", "0812 3456 7890", "rahasia-tes-123", true, "1.0"
	}
	tes := []struct {
		nama  string
		ubah  func(n, e, s *string, setuju *bool, v *string)
		field string // kosong berarti sah
	}{
		{"sah", func(*string, *string, *string, *bool, *string) {}, ""},
		{"nama kosong", func(n, _, _ *string, _ *bool, _ *string) { *n = "   " }, "nama"},
		{"nama 101 karakter", func(n, _, _ *string, _ *bool, _ *string) { *n = strings.Repeat("a", 101) }, "nama"},
		{"nama inisial", func(n, _, _ *string, _ *bool, _ *string) { *n = "A" }, ""},
		{"nomor HP kosong", func(_, e, _ *string, _ *bool, _ *string) { *e = " " }, "nomor_hp"},
		{"nomor HP telepon rumah", func(_, e, _ *string, _ *bool, _ *string) { *e = "021 1234 5678" }, "nomor_hp"},
		{"nomor HP terlalu pendek", func(_, e, _ *string, _ *bool, _ *string) { *e = "081234567" }, "nomor_hp"},
		{"email bukan nomor HP", func(_, e, _ *string, _ *bool, _ *string) { *e = "contoh@contoh.test" }, "nomor_hp"},
		{"nomor HP +62", func(_, e, _ *string, _ *bool, _ *string) { *e = "+6281234567890" }, ""},
		{"sandi 7 karakter", func(_, _, s *string, _ *bool, _ *string) { *s = "1234567" }, "kata_sandi"},
		{"sandi 8 karakter", func(_, _, s *string, _ *bool, _ *string) { *s = "12345678" }, ""},
		{"sandi 72 byte", func(_, _, s *string, _ *bool, _ *string) { *s = strings.Repeat("a", 72) }, ""},
		{"sandi 73 byte", func(_, _, s *string, _ *bool, _ *string) { *s = strings.Repeat("a", 73) }, "kata_sandi"},
		{"tidak setuju", func(_, _, _ *string, b *bool, _ *string) { *b = false }, "setuju"},
		{"versi kosong", func(_, _, _ *string, _ *bool, v *string) { *v = "" }, "versi_persetujuan"},
		{"versi 21 karakter", func(_, _, _ *string, _ *bool, v *string) { *v = strings.Repeat("1", 21) }, "versi_persetujuan"},
	}
	for _, tt := range tes {
		t.Run(tt.nama, func(t *testing.T) {
			n, e, s, setuju, v := sah()
			tt.ubah(&n, &e, &s, &setuju, &v)
			_, rincian := ValidasiDaftar(n, e, s, setuju, v)
			if tt.field == "" {
				if len(rincian) > 0 {
					t.Errorf("isian sah ditolak: %v", rincian)
				}
				return
			}
			if rincian[tt.field] == "" || len(rincian) != 1 {
				t.Errorf("rincian = %v, mau hanya %q", rincian, tt.field)
			}
		})
	}
}

func TestValidasiDaftarMenormalkanNomorHP(t *testing.T) {
	d, rincian := ValidasiDaftar(" Contoh ", " 0812-3456-7890 ", "rahasia-tes-123", true, "1.0")
	if len(rincian) > 0 || d.NomorHP != "+6281234567890" || d.Nama != "Contoh" {
		t.Errorf("data = %+v, rincian = %v", d, rincian)
	}
}

func TestValidasiMasuk(t *testing.T) {
	if n, r := ValidasiMasuk("62812 3456 7890"); len(r) > 0 || n != "+6281234567890" {
		t.Errorf("sah: %q, %v", n, r)
	}
	if _, r := ValidasiMasuk(""); r["nomor_hp"] != pesanNomorHPKosong {
		t.Errorf("kosong: %v", r)
	}
	if _, r := ValidasiMasuk("contoh@contoh.test"); r["nomor_hp"] != pesanNomorHPTidakSah {
		t.Errorf("email: %v", r)
	}
}
