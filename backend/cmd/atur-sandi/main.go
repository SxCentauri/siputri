// Program atur-sandi mengganti kata sandi satu akun (pengguna atau admin)
// yang lupa sandinya. Tidak ada pemulihan sandi lewat aplikasi karena
// nomor HP tidak diverifikasi dengan SMS; pastikan dulu secara
// langsung bahwa yang meminta memang pemilik akun.
//
// Pemakaian (dari folder backend, setelah .\scripts\muat-env.ps1):
//
//	go run ./cmd/atur-sandi
//
// DATABASE_URL dibaca dari variabel lingkungan. Nomor HP dan sandi baru
// ditanyakan saat berjalan. Sandi diketik tanpa tampil di layar dan tidak
// pernah lewat argumen, variabel lingkungan, berkas, atau log. Setelah sandi
// diganti, semua refresh token akun itu dicabut sehingga semua HP atau tab
// yang masih masuk harus masuk lagi.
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
	pengatur := service.BaruPengaturSandi(repository.BaruAuthPostgres(db.Pool))
	return aturSandi(ctx, os.Stdout, bufio.NewReader(os.Stdin), bacaSandi, pengatur)
}

// layanan adalah bagian service.PengaturSandi yang dipakai perintah ini,
// supaya alurnya bisa diuji tanpa database.
type layanan interface {
	Cari(ctx context.Context, nomorHP string) (service.Profil, error)
	Atur(ctx context.Context, d service.DataAturSandi) (service.Profil, error)
}

// aturSandi menjalankan tanya-jawab: nomor HP, lalu (bila akunnya ada)
// sandi baru dua kali. Mengembalikan kode keluar.
func aturSandi(ctx context.Context, keluar io.Writer, masuk *bufio.Reader,
	bacaSandi func() ([]byte, error), l layanan) int {
	var d service.DataAturSandi
	var err error

	if d.NomorHP, err = konsol.TanyaBaris(keluar, masuk, "Nomor HP akun (contoh 0812 3456 7890): "); err != nil {
		fmt.Fprintln(keluar, "Gagal membaca isian:", err)
		return 1
	}
	// Akun dicari dulu agar sandi tidak diketik sia-sia dan panjang
	// minimalnya sesuai peran.
	profil, err := l.Cari(ctx, d.NomorHP)
	if err != nil {
		return laporkan(keluar, profil, err)
	}
	minimal := service.KataSandiMinimal(profil.Peran)
	fmt.Fprintf(keluar, "Akun ditemukan: %s, peran %s.\n", profil.NomorHP, profil.Peran)

	pesan := fmt.Sprintf("Kata sandi baru (minimal %d karakter, tidak tampil saat diketik): ", minimal)
	if d.KataSandi, err = konsol.TanyaSandi(keluar, pesan, bacaSandi); err != nil {
		fmt.Fprintln(keluar, "Gagal membaca isian:", err)
		return 1
	}
	if d.UlangiKataSandi, err = konsol.TanyaSandi(keluar, "Ulangi kata sandi baru: ", bacaSandi); err != nil {
		fmt.Fprintln(keluar, "Gagal membaca isian:", err)
		return 1
	}

	profil, err = l.Atur(ctx, d)
	return laporkan(keluar, profil, err)
}

// laporkan mencetak hasil dan mengembalikan kode keluar. Tidak pernah
// mencetak kata sandi atau hash.
func laporkan(keluar io.Writer, profil service.Profil, err error) int {
	var gv *service.GalatValidasi
	switch {
	case err == nil:
		fmt.Fprintf(keluar, "Berhasil: kata sandi akun %s diganti. Semua sesi akun ini dicabut; pemilik akun perlu masuk lagi dengan sandi baru.\n", profil.NomorHP)
		return 0
	case errors.Is(err, service.ErrPenggunaTidakAda):
		fmt.Fprintln(keluar, "Gagal: tidak ada akun dengan nomor HP itu. Tidak ada yang diubah.")
	case errors.As(err, &gv):
		fmt.Fprintln(keluar, "Gagal: isian belum sesuai. Tidak ada yang diubah.")
		konsol.CetakRincian(keluar, gv.Rincian)
	default:
		// Galat repository sudah diringkas tanpa isi data (galatKueri).
		fmt.Fprintln(keluar, "Gagal mengganti kata sandi:", err)
	}
	return 1
}
