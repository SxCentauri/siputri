package service

import (
	"strings"
	"testing"
)

func TestNormalkanNomorHPDiterima(t *testing.T) {
	kasus := []struct {
		nama, isian, mau string
	}{
		{"awalan 08", "081234567890", "+6281234567890"},
		{"awalan 628", "6281234567890", "+6281234567890"},
		{"awalan +628", "+6281234567890", "+6281234567890"},
		{"dengan spasi", "0812 3456 7890", "+6281234567890"},
		{"dengan tanda hubung", "0812-3456-7890", "+6281234567890"},
		{"spasi dan tanda hubung campur", "+62 812-3456 7890", "+6281234567890"},
		{"spasi di tepi", "  0812 3456 7890\t", "+6281234567890"},
		{"tanda hubung ganda", "0812--3456--7890", "+6281234567890"},
		// Batas panjang: 9 sampai 12 angka sesudah +62.
		{"terpendek 08 (10 angka)", "0812345678", "+62812345678"},
		{"terpendek +62", "+62812345678", "+62812345678"},
		{"terpanjang 08 (13 angka)", "0812345678901", "+62812345678901"},
		{"terpanjang +62", "+62812345678901", "+62812345678901"},
		{"kode operator 89", "0895 1234 5678", "+6289512345678"},
		{"kode operator 81 sampai 89 (81)", "0811-111-111", "+62811111111"},
	}
	for _, k := range kasus {
		t.Run(k.nama, func(t *testing.T) {
			got, ok := NormalkanNomorHP(k.isian)
			if !ok || got != k.mau {
				t.Fatalf("NormalkanNomorHP(%q) = %q, %v; mau %q, true", k.isian, got, ok, k.mau)
			}
			if !NomorHPSah(got) {
				t.Errorf("hasil %q tidak lolos NomorHPSah", got)
			}
		})
	}
}

func TestNormalkanNomorHPDitolak(t *testing.T) {
	kasus := []struct{ nama, isian string }{
		{"kosong", ""},
		{"hanya spasi", "   "},
		{"terlalu pendek (9 angka dengan 0)", "081234567"},
		{"terlalu pendek +62", "+6281234567"},
		{"terlalu panjang (14 angka dengan 0)", "08123456789012"},
		{"terlalu panjang +62", "+628123456789012"},
		{"telepon rumah Jakarta", "021 1234 5678"},
		{"telepon rumah +62", "+62 21 1234 5678"},
		{"awalan 080", "0801234567"},
		{"+62 lalu 0", "+62 0812 3456 7890"},
		{"62 lalu 0", "6208123456789"},
		{"tanpa awalan 0 atau 62", "81234567890"},
		{"nomor negara lain", "+60123456789"},
		{"ada huruf", "0812345678a"},
		{"huruf O bukan nol", "O81234567890"},
		{"tanda kurung", "(0812) 3456 7890"},
		{"titik", "0812.3456.7890"},
		{"plus ganda", "++6281234567890"},
		{"plus di tengah", "0812+34567890"},
		{"angka bukan ASCII", "０８１２３４５６７８９０"},
		{"teks sangat panjang", "0812" + strings.Repeat(" ", 30) + "34567890"},
		{"email", "contoh@contoh.test"},
	}
	for _, k := range kasus {
		t.Run(k.nama, func(t *testing.T) {
			if got, ok := NormalkanNomorHP(k.isian); ok || got != "" {
				t.Fatalf("NormalkanNomorHP(%q) = %q, %v; mau ditolak", k.isian, got, ok)
			}
		})
	}
}

// Bentuk berbeda untuk nomor yang sama harus menghasilkan nilai tersimpan
// yang sama, karena itulah yang membuat indeks unik menolak nomor ganda.
func TestNormalkanNomorHPBentukBerbedaSama(t *testing.T) {
	bentuk := []string{"081234567890", "+6281234567890", "6281234567890", "0812-3456-7890", "+62 812 3456 7890"}
	pertama, _ := NormalkanNomorHP(bentuk[0])
	for _, b := range bentuk[1:] {
		if got, _ := NormalkanNomorHP(b); got != pertama {
			t.Errorf("NormalkanNomorHP(%q) = %q, mau %q", b, got, pertama)
		}
	}
}

func TestPeriksaNomorHPRincian(t *testing.T) {
	rincian := map[string]string{}
	periksaNomorHP("", rincian)
	if rincian["nomor_hp"] != pesanNomorHPKosong {
		t.Errorf("kosong: rincian = %q", rincian["nomor_hp"])
	}
	rincian = map[string]string{}
	periksaNomorHP("021 1234 5678", rincian)
	if rincian["nomor_hp"] != pesanNomorHPTidakSah {
		t.Errorf("tidak sah: rincian = %q", rincian["nomor_hp"])
	}
	if strings.Contains(rincian["nomor_hp"], "021") {
		t.Error("rincian memuat isian")
	}
}

func TestPolaCariNomorHP(t *testing.T) {
	kasus := []struct{ cari, mau string }{
		{"0812", "+62812"},
		{"0812 3456", "+628123456"},
		{"0812-3456", "+628123456"},
		{"+62812", "+62812"},
		{"62812", "62812"},
		{"3456", "3456"},
		{"  7890 ", "7890"},
		{"", ""},
		{"+", ""},
		{"uji", ""},
		{"R-001", ""},
		{"08a", ""},
		{"0", "0"},
		{"08", "+628"},
		{"0002", "0002"},
		{"000", "000"},
	}
	for _, k := range kasus {
		if got := PolaCariNomorHP(k.cari); got != k.mau {
			t.Errorf("PolaCariNomorHP(%q) = %q, mau %q", k.cari, got, k.mau)
		}
	}
}
