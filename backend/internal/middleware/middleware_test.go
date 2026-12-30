package middleware

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestPemulihMembalas500TanpaRincian(t *testing.T) {
	panik := http.HandlerFunc(func(http.ResponseWriter, *http.Request) {
		panic("rincian internal yang tidak boleh bocor")
	})
	rec := httptest.NewRecorder()

	Pencatat(Pemulih(panik)).ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/", nil))

	if rec.Code != http.StatusInternalServerError {
		t.Fatalf("status = %d, mau 500", rec.Code)
	}
	body := rec.Body.String()
	if !strings.Contains(body, "KESALAHAN_SERVER") {
		t.Errorf("kode kesalahan tidak ada: %s", body)
	}
	if strings.Contains(body, "rincian internal") {
		t.Errorf("balasan membocorkan isi panic: %s", body)
	}
}
