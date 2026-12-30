// Program buat-admin membuat satu akun berperan admin (docs/07).
//
// Pemakaian (dari folder backend, setelah .\scripts\muat-env.ps1):
//
//	go run ./cmd/buat-admin
//
// DATABASE_URL dibaca dari variabel lingkungan. Nama, nomor HP, dan kata sandi
// ditanyakan saat berjalan. Kata sandi diketik tanpa tampil di layar dan
// tidak pernah lewat argumen, variabel lingkungan, berkas, atau log, sehingga
// tidak tersimpan di riwayat shell. Yang dicetak hanya berhasil atau gagal
// dan nomor HP akun.
package main

import (
	"bufio"
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"os/signal"
	"strings"

	"golang.org/x/term"

	"siputri/internal/konsol"
	"siputri/internal/repository"
	"siputri/internal/service"
)

func main() {
	os.Exit(jalankan())
}

func jalankan() int {
	fd := int(os.Stdin.Fd())
	if !term.IsTerminal(fd) {
		// Menolak masukan dari pipa atau berkas, supaya kata sandi tidak
		// pernah ditulis ke berkas atau riwayat perintah.
		fmt.Fprintln(os.Stderr, "Gagal: jalankan perintah ini langsung di jendela PowerShell; masukan dari pipa atau berkas tidak diterima.")
		return 1
	}

	url := strings.TrimSpace(os.Getenv("DATABASE_URL"))
	if url == "" {
		fmt.Fprintln(os.Stderr, "Gagal: DATABASE_URL kosong. Jalankan dulu .\\scripts\\muat-env.ps1 di jendela ini.")
		return 1
	}

	ctx, berhenti := signal.NotifyContext(context.Background(), os.Interrupt)
	defer berhenti()

	// Sambung dulu sebelum bertanya, agar tidak mengetik sandi sia-sia.
	db, err := repository.Buka(ctx, url) // galatnya sudah tanpa isi alamat
	if err != nil {
		fmt.Fprintln(os.Stderr, "Gagal tersambung ke database:", err)
		return 1
	}
	defer db.Tutup()

	bacaSandi := func() ([]byte, error) {
		sandi, err := term.ReadPassword(fd)
		fmt.Println() // ReadPassword tidak mencetak baris baru
		return sandi, err
	}
	data, err := tanyaIsian(os.Stdout, bufio.NewReader(os.Stdin), bacaSandi)
	if err != nil {
		fmt.Fprintln(os.Stderr, "Gagal membaca isian:", err)
		return 1
	}

	profil, err := service.BaruPembuatAdmin(repository.BaruAuthPostgres(db.Pool)).Buat(ctx, data)
	return laporkan(os.Stdout, profil.NomorHP, err)
}

// tanyaIsian menanyakan nama, nomor HP, dan kata sandi (dua kali).
// bacaSandi membaca tanpa menampilkan ketikan; di tes diganti fungsi palsu.
func tanyaIsian(keluar io.Writer, masuk *bufio.Reader, bacaSandi func() ([]byte, error)) (service.DataAdmin, error) {
	var d service.DataAdmin
	var err error

	if d.Nama, err = konsol.TanyaBaris(keluar, masuk, "Nama admin: "); err != nil {
		return d, err
	}
	if d.NomorHP, err = konsol.TanyaBaris(keluar, masuk, "Nomor HP admin (contoh 0812 3456 7890): "); err != nil {
		return d, err
	}
	pesanSandi := fmt.Sprintf("Kata sandi (minimal %d karakter, tidak tampil saat diketik): ", service.KataSandiMinAdmin)
	if d.KataSandi, err = konsol.TanyaSandi(keluar, pesanSandi, bacaSandi); err != nil {
		return d, err
	}
	if d.UlangiKataSandi, err = konsol.TanyaSandi(keluar, "Ulangi kata sandi: ", bacaSandi); err != nil {
		return d, err
	}
	return d, nil
}

// laporkan mencetak hasil dan mengembalikan kode keluar. Tidak pernah
// mencetak kata sandi atau hash.
func laporkan(keluar io.Writer, nomorHP string, err error) int {
	var gv *service.GalatValidasi
	switch {
	case err == nil:
		fmt.Fprintf(keluar, "Berhasil: akun admin dibuat untuk %s.\n", nomorHP)
		return 0
	case errors.Is(err, service.ErrNomorHPSudahAda):
		fmt.Fprintln(keluar, "Gagal: nomor HP sudah terdaftar. Akun yang ada tidak diubah.")
	case errors.As(err, &gv):
		fmt.Fprintln(keluar, "Gagal: isian belum sesuai.")
		konsol.CetakRincian(keluar, gv.Rincian)
	default:
		// Galat repository sudah diringkas tanpa isi data (galatKueri).
		fmt.Fprintln(keluar, "Gagal menyimpan akun:", err)
	}
	return 1
}
