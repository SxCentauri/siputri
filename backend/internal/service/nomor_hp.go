package service

// Nomor HP sebagai pengenal akun. Server menerima beberapa
// cara menulis nomor seluler Indonesia dan selalu menyimpannya dalam satu
// bentuk (E.164, +628...), supaya 0812..., +62812..., dan 62812... dianggap
// nomor yang sama oleh indeks unik dan saat masuk.

import (
	"regexp"
	"strings"
)

// Batas nomor HP.
const (
	// PanjangNomorHPMentahMaks membatasi isian sebelum dirapikan, agar teks
	// sangat panjang langsung ditolak. 25 cukup untuk nomor terpanjang
	// (+62 dan 12 angka) yang ditulis dengan spasi atau tanda hubung.
	PanjangNomorHPMentahMaks = 25
)

// polaNomorHP adalah bentuk tersimpan: +62, angka 8 (awalan seluler),
// satu angka 1 sampai 9 (kode operator tidak ada yang 80), lalu 7 sampai 10
// angka. Jadi sesudah +62 ada 9 sampai 12 angka, atau 10 sampai 13 angka
// bila ditulis dengan awalan 0 (0812 3456 78 sampai 0812 3456 7890 123).
// Pola yang sama dipasang sebagai CHECK di database (migrasi 000006).
var polaNomorHP = regexp.MustCompile(`^\+628[1-9][0-9]{7,10}$`)

// Pesan rincian untuk field nomor_hp. Tidak memuat nilai isian.
const (
	pesanNomorHPKosong   = "wajib diisi"
	pesanNomorHPTidakSah = "bukan nomor HP Indonesia yang valid (contoh: 0812 3456 7890)"
)

// NormalkanNomorHP mengubah isian menjadi bentuk E.164 (+628...).
// Diterima: awalan 08, 628, atau +628, boleh dengan spasi dan tanda hubung
// di antara angka. Hasil kedua false bila isian bukan nomor seluler
// Indonesia yang sah.
func NormalkanNomorHP(isian string) (string, bool) {
	isian = strings.TrimSpace(isian)
	if isian == "" || len(isian) > PanjangNomorHPMentahMaks {
		return "", false
	}
	rapi := strings.NewReplacer(" ", "", "-", "").Replace(isian)

	var nasional string // angka sesudah kode negara, mulai dengan 8
	switch {
	case strings.HasPrefix(rapi, "+62"):
		nasional = rapi[3:]
	case strings.HasPrefix(rapi, "62"):
		nasional = rapi[2:]
	case strings.HasPrefix(rapi, "0"):
		nasional = rapi[1:]
	default:
		return "", false
	}

	nomor := "+62" + nasional
	if !polaNomorHP.MatchString(nomor) {
		return "", false
	}
	return nomor, true
}

// NomorHPSah memeriksa apakah nomor sudah dalam bentuk tersimpan.
func NomorHPSah(nomor string) bool {
	return polaNomorHP.MatchString(nomor)
}

// periksaNomorHP menormalkan nomor dan mengisi rincian bila tidak sah.
func periksaNomorHP(isian string, rincian map[string]string) string {
	if strings.TrimSpace(isian) == "" {
		rincian["nomor_hp"] = pesanNomorHPKosong
		return ""
	}
	nomor, ok := NormalkanNomorHP(isian)
	if !ok {
		rincian["nomor_hp"] = pesanNomorHPTidakSah
		return ""
	}
	return nomor
}

// PolaCariNomorHP mengubah teks pencarian admin menjadi potongan angka yang
// bisa dicocokkan dengan nomor tersimpan. "0812 34" menjadi "+6281234",
// "+62812" tetap, dan "3456" atau "0002" dicari di bagian mana pun.
// Bila teks memuat selain angka, spasi, tanda hubung, atau + di depan,
// hasilnya kosong (bukan pencarian nomor).
func PolaCariNomorHP(cari string) string {
	rapi := strings.NewReplacer(" ", "", "-", "").Replace(strings.TrimSpace(cari))
	plus := strings.HasPrefix(rapi, "+")
	angka := strings.TrimPrefix(rapi, "+")
	if angka == "" {
		return ""
	}
	for _, c := range angka {
		if c < '0' || c > '9' {
			return ""
		}
	}
	switch {
	case plus:
		return "+" + angka
	case strings.HasPrefix(angka, "08"):
		// 08 dianggap awal nomor: 0812 dicari sebagai +62812. Angka 0 lain
		// (misalnya 0002) bisa berada di tengah nomor, jadi dicari apa adanya.
		return "+62" + angka[1:]
	default:
		return angka
	}
}
