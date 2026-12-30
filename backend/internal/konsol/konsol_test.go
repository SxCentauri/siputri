package konsol

import (
	"bufio"
	"bytes"
	"errors"
	"strings"
	"testing"
)

func TestTanyaBaris(t *testing.T) {
	var keluar bytes.Buffer
	masuk := bufio.NewReader(strings.NewReader("baris satu\r\nakhir tanpa enter"))
	if b, err := TanyaBaris(&keluar, masuk, "Tanya: "); err != nil || b != "baris satu" {
		t.Errorf("baris 1 = %q, %v", b, err)
	}
	if b, err := TanyaBaris(&keluar, masuk, "Tanya: "); err != nil || b != "akhir tanpa enter" {
		t.Errorf("baris 2 = %q, %v", b, err)
	}
	if _, err := TanyaBaris(&keluar, masuk, "Tanya: "); err == nil {
		t.Error("isian habis seharusnya galat")
	}
}

func TestTanyaSandiMenghapusSalinan(t *testing.T) {
	var keluar bytes.Buffer
	buf := []byte("rahasia-tes")
	s, err := TanyaSandi(&keluar, "Sandi: ", func() ([]byte, error) { return buf, nil })
	if err != nil || s != "rahasia-tes" {
		t.Fatalf("%q, %v", s, err)
	}
	if !bytes.Equal(buf, make([]byte, len(buf))) {
		t.Error("salinan byte tidak dikosongkan")
	}
	if strings.Contains(keluar.String(), "rahasia") {
		t.Error("sandi tercetak")
	}
	if _, err := TanyaSandi(&keluar, "Sandi: ", func() ([]byte, error) { return nil, errors.New("x") }); err == nil {
		t.Error("galat pembaca seharusnya diteruskan")
	}
}

func TestCetakRincian(t *testing.T) {
	var keluar bytes.Buffer
	CetakRincian(&keluar, map[string]string{"nomor_hp": "b", "kata_sandi": "a", "lain": "c"})
	mau := "- Kata sandi: a\n- lain: c\n- Nomor HP: b\n"
	if keluar.String() != mau {
		t.Errorf("keluaran = %q, mau %q", keluar.String(), mau)
	}
}
