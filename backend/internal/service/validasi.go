package service

// Validasi isian akun, dipakai bersama oleh pendaftaran (handler
// /auth/daftar) dan perintah cmd/buat-admin, supaya aturannya hanya ada di
// satu tempat. Rincian kesalahan tidak pernah memuat nilai isian.

import (
	"fmt"
	"strings"
	"unicode/utf8"

	"siputri/internal/token"
)

// Batas isian akun.
const (
	PanjangNamaMaks      = 100
	KataSandiMinPengguna = 8  // docs/05, docs/07
	KataSandiMinAdmin    = 12 // docs/07
	KataSandiMaksByte    = 72 // bcrypt hanya memakai 72 byte pertama
	PanjangVersiMaks     = 20
)

// DataAdmin adalah isian perintah buat-admin.
type DataAdmin struct {
	Nama            string
	NomorHP         string
	KataSandi       string
	UlangiKataSandi string
}

// ValidasiDaftar memeriksa isian pendaftaran dan mengembalikan data yang
// sudah dirapikan, atau rincian kesalahan per field.
func ValidasiDaftar(nama, nomorHP, kataSandi string, setuju bool, versi string) (DataDaftar, map[string]string) {
	rincian := map[string]string{}
	nama = periksaNama(nama, rincian)
	nomorHP = periksaNomorHP(nomorHP, rincian)
	periksaKataSandi(kataSandi, KataSandiMinPengguna, rincian)

	if !setuju {
		rincian["setuju"] = "persetujuan wajib dicentang"
	}

	versi = strings.TrimSpace(versi)
	switch {
	case versi == "":
		rincian["versi_persetujuan"] = "wajib diisi"
	case utf8.RuneCountInString(versi) > PanjangVersiMaks:
		rincian["versi_persetujuan"] = fmt.Sprintf("paling banyak %d karakter", PanjangVersiMaks)
	}

	return DataDaftar{Nama: nama, NomorHP: nomorHP, KataSandi: kataSandi, VersiPersetujuan: versi}, rincian
}

// ValidasiAdmin memeriksa isian akun admin: aturan nama dan nomor HP sama
// dengan pendaftaran, kata sandi minimal 12 karakter dan harus diketik
// sama dua kali.
func ValidasiAdmin(d DataAdmin) (DataAdmin, map[string]string) {
	rincian := map[string]string{}
	d.Nama = periksaNama(d.Nama, rincian)
	d.NomorHP = periksaNomorHP(d.NomorHP, rincian)
	periksaKataSandi(d.KataSandi, KataSandiMinAdmin, rincian)
	if _, ada := rincian["kata_sandi"]; !ada && d.KataSandi != d.UlangiKataSandi {
		rincian["kata_sandi"] = "kedua kata sandi tidak sama"
	}
	return d, rincian
}

// KataSandiMinimal mengembalikan panjang sandi minimal menurut peran.
func KataSandiMinimal(peran string) int {
	if peran == token.PeranAdmin {
		return KataSandiMinAdmin
	}
	return KataSandiMinPengguna
}

// ValidasiMasuk menormalkan nomor HP isian masuk. Rincian berisi
// nomor_hp bila kosong atau tidak sah. Kata sandi diperiksa handler.
func ValidasiMasuk(nomorHP string) (string, map[string]string) {
	rincian := map[string]string{}
	return periksaNomorHP(nomorHP, rincian), rincian
}

// periksaNama: 1 sampai 100 karakter setelah spasi tepi dibuang.
func periksaNama(nama string, rincian map[string]string) string {
	nama = strings.TrimSpace(nama)
	switch {
	case nama == "":
		rincian["nama"] = "wajib diisi"
	case utf8.RuneCountInString(nama) > PanjangNamaMaks:
		rincian["nama"] = fmt.Sprintf("paling banyak %d karakter", PanjangNamaMaks)
	}
	return nama
}

// periksaKataSandi: minimal sekian karakter, maksimal 72 byte (batas bcrypt).
func periksaKataSandi(kataSandi string, minimal int, rincian map[string]string) {
	switch {
	case utf8.RuneCountInString(kataSandi) < minimal:
		rincian["kata_sandi"] = fmt.Sprintf("minimal %d karakter", minimal)
	case len(kataSandi) > KataSandiMaksByte:
		rincian["kata_sandi"] = "terlalu panjang (paling banyak 72 huruf biasa)"
	}
}
