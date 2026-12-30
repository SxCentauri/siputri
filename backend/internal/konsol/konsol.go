// Package konsol berisi pembantu tanya-jawab di terminal untuk perintah
// pengembang (cmd/buat-admin, cmd/atur-sandi). Kata sandi dibaca lewat
// fungsi pembaca tersembunyi yang diberikan pemanggil, sehingga tidak tampil
// di layar dan tidak pernah lewat argumen, variabel lingkungan, atau berkas.
package konsol

import (
	"bufio"
	"errors"
	"fmt"
	"io"
	"sort"
	"strings"
)

// TanyaBaris mencetak pesan lalu membaca satu baris (tanpa akhiran baris).
func TanyaBaris(keluar io.Writer, masuk *bufio.Reader, pesan string) (string, error) {
	fmt.Fprint(keluar, pesan)
	baris, err := masuk.ReadString('\n')
	if err != nil && !(errors.Is(err, io.EOF) && baris != "") {
		return "", errors.New("isian terputus")
	}
	return strings.TrimRight(baris, "\r\n"), nil
}

// TanyaSandi mencetak pesan lalu membaca kata sandi lewat bacaSandi (di
// terminal: term.ReadPassword; di tes: fungsi palsu).
func TanyaSandi(keluar io.Writer, pesan string, bacaSandi func() ([]byte, error)) (string, error) {
	fmt.Fprint(keluar, pesan)
	b, err := bacaSandi()
	if err != nil {
		return "", errors.New("kata sandi tidak terbaca")
	}
	sandi := string(b)
	// Hapus salinan byte dari memori; string Go tidak bisa dihapus, tetapi
	// setidaknya tidak ada dua salinan.
	for i := range b {
		b[i] = 0
	}
	return sandi, nil
}

// LabelField mengubah nama field rincian validasi menjadi kata yang
// dipahami pengembang.
var LabelField = map[string]string{"nama": "Nama", "nomor_hp": "Nomor HP", "kata_sandi": "Kata sandi"}

// CetakRincian mencetak rincian validasi per field dengan urutan tetap.
// Rincian tidak memuat nilai isian, jadi aman dicetak.
func CetakRincian(keluar io.Writer, rincian map[string]string) {
	field := make([]string, 0, len(rincian))
	for f := range rincian {
		field = append(field, f)
	}
	sort.Strings(field)
	for _, f := range field {
		label := LabelField[f]
		if label == "" {
			label = f
		}
		fmt.Fprintf(keluar, "- %s: %s\n", label, rincian[f])
	}
}
