package handler

// Tes periode haid dan pernah_haid dari router sampai database siputri_test
// (TEST_DATABASE_URL): handler, service, dan repository yang asli. Jam sinkron
// adalah jam database, jadi tanggal contoh dihitung mundur dari hari ini (WIB).

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"sort"
	"strings"
	"testing"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"

	"siputri/internal/repository"
	"siputri/internal/service"
	"siputri/internal/token"
	"siputri/internal/ujidb"
)

const (
	idHaidPengguna  = "e0000000-0000-4000-8000-000000000001"
	idHaidPengguna2 = "e0000000-0000-4000-8000-000000000002"
	idHaidP1        = "e1000000-0000-4000-8000-000000000001"
	idHaidP2        = "e1000000-0000-4000-8000-000000000002"
	idHaidP3        = "e1000000-0000-4000-8000-000000000003"
)

// balasanSinkronUji membaca balasan /sinkron dengan periode sebagai peta,
// agar kolom yang tidak terduga ikut terlihat.
type balasanSinkronUji struct {
	WaktuServer string           `json:"waktu_server"`
	PeriodeHaid []map[string]any `json:"periode_haid"`
	Profil      map[string]any   `json:"profil"`
	Ditolak     []ditolakJSON    `json:"ditolak"`
}

func hariLalu(n int) string {
	wib, _ := time.LoadLocation("Asia/Jakarta")
	return time.Now().In(wib).AddDate(0, 0, -n).Format("2006-01-02")
}

func siapkanHaidDB(t *testing.T) (http.Handler, *pgxpool.Pool, string, string) {
	t.Helper()
	pool := ujidb.Pool(t)
	if _, err := pool.Exec(context.Background(), `INSERT INTO pengguna (id, nama, nomor_hp, kata_sandi_hash)
		VALUES ($1, 'Ani', '+6281200000001', 'hash'), ($2, 'Budi', '+6281200000002', 'hash')`,
		idHaidPengguna, idHaidPengguna2); err != nil {
		t.Fatal(ujidb.GalatAman(err))
	}
	pembuat := token.BaruPembuat(kunciTes, 15*time.Minute, nil)
	auth, err := service.BaruAuth(repository.BaruAuthPostgres(pool), pembuat, time.Hour)
	if err != nil {
		t.Fatal(err)
	}
	sinkron := service.BaruSinkron(repository.BaruSinkronPostgres(pool))
	r := Router(Dependensi{DB: &dbPalsu{}, Auth: auth, Sinkron: sinkron, Admin: &adminPalsu{}, Token: pembuat})
	return r, pool,
		tokenUntuk(t, pembuat, idHaidPengguna, token.PeranPengguna),
		tokenUntuk(t, pembuat, idHaidPengguna2, token.PeranPengguna)
}

func periodeJSON(id, mulai string, selesai *string, diperbarui string, dihapus *string) string {
	nilai := func(s *string) string {
		if s == nil {
			return "null"
		}
		return `"` + *s + `"`
	}
	return fmt.Sprintf(`{"id":%q,"mulai":%q,"selesai":%s,"zona_waktu":"Asia/Jakarta","dihapus_pada":%s,`+
		`"dibuat_pada":"2026-12-01T01:00:00Z","diperbarui_pada":%q}`,
		id, mulai, nilai(selesai), nilai(dihapus), diperbarui)
}

func sinkronHaid(t *testing.T, r http.Handler, tok, isi string) balasanSinkronUji {
	t.Helper()
	rec := kirim(r, http.MethodPost, alamatSinkron, isi, tok)
	if rec.Code != http.StatusOK {
		t.Fatalf("status %d: %s", rec.Code, rec.Body.String())
	}
	var b balasanSinkronUji
	if err := json.Unmarshal(rec.Body.Bytes(), &b); err != nil {
		t.Fatal(err)
	}
	return b
}

func cariPeriode(b balasanSinkronUji, id string) map[string]any {
	for _, p := range b.PeriodeHaid {
		if p["id"] == id {
			return p
		}
	}
	return nil
}

func isiPeriodeHaid(t *testing.T, pool *pgxpool.Pool) string {
	t.Helper()
	var isi string
	err := pool.QueryRow(context.Background(),
		`SELECT coalesce(string_agg(p::text, '|' ORDER BY p.id), '') FROM periode_haid p`).Scan(&isi)
	if err != nil {
		t.Fatal(ujidb.GalatAman(err))
	}
	return isi
}

func adaTolakan(b balasanSinkronUji, id, alasan string) bool {
	for _, d := range b.Ditolak {
		if d.Jenis == service.JenisPeriodeHaid && d.ID == id && d.Alasan == alasan {
			return true
		}
	}
	return false
}

func TestSinkronHaidDatabase(t *testing.T) {
	r, pool, tokA, tokB := siapkanHaidDB(t)
	s := func(v string) *string { return &v }
	p1 := periodeJSON(idHaidP1, hariLalu(40), s(hariLalu(36)), "2026-12-01T01:00:00Z", nil)
	p2 := periodeJSON(idHaidP2, hariLalu(2), nil, "2026-12-01T01:00:00Z", nil)
	kiriman := `{"periode_haid":[` + p2 + `,` + p1 + `],
		"profil":{"pernah_haid":true,"diperbarui_pada":"2026-12-01T01:00:00Z"}}`

	var pertama balasanSinkronUji
	t.Run("simpan periode dan pernah_haid", func(t *testing.T) {
		pertama = sinkronHaid(t, r, tokA, kiriman)
		if len(pertama.Ditolak) != 0 || len(pertama.PeriodeHaid) != 2 {
			t.Fatalf("balasan = %+v", pertama)
		}
		if pertama.Profil["pernah_haid"] != true {
			t.Errorf("profil = %v", pertama.Profil)
		}
	})

	t.Run("balasan periode hanya memuat tanggal dan waktu pencatatan", func(t *testing.T) {
		for _, p := range pertama.PeriodeHaid {
			var kunci []string
			for k := range p {
				kunci = append(kunci, k)
			}
			sort.Strings(kunci)
			mau := "dibuat_pada,dihapus_pada,diperbarui_pada,id,mulai,selesai"
			if strings.Join(kunci, ",") != mau {
				t.Errorf("kolom periode = %v, mau %s", kunci, mau)
			}
		}
	})

	t.Run("kirim ulang tidak menggandakan dan hasilnya sama", func(t *testing.T) {
		sebelum := isiPeriodeHaid(t, pool)
		b := sinkronHaid(t, r, tokA, kiriman)
		if len(b.Ditolak) != 0 || isiPeriodeHaid(t, pool) != sebelum {
			t.Errorf("ditolak = %+v atau isi tabel berubah", b.Ditolak)
		}
	})

	t.Run("pernah_haid tampil di /saya milik sendiri saja", func(t *testing.T) {
		for _, kasus := range []struct {
			tok string
			mau any
		}{{tokA, true}, {tokB, nil}} {
			rec := kirim(r, http.MethodGet, "/api/v1/saya", "", kasus.tok)
			var b map[string]any
			if err := json.Unmarshal(rec.Body.Bytes(), &b); err != nil || rec.Code != http.StatusOK {
				t.Fatalf("/saya: %d %s", rec.Code, rec.Body.String())
			}
			if v, ada := b["pernah_haid"]; !ada || v != kasus.mau {
				t.Errorf("pernah_haid = %v (ada %v), mau %v", v, ada, kasus.mau)
			}
		}
	})

	t.Run("periode terbuka kedua ditolak", func(t *testing.T) {
		b := sinkronHaid(t, r, tokA, `{"periode_haid":[`+periodeJSON(idHaidP3, hariLalu(1), nil, "2026-12-01T01:00:00Z", nil)+`]}`)
		if !adaTolakan(b, idHaidP3, service.AlasanPeriodeBertumpang) || cariPeriode(b, idHaidP2) == nil {
			t.Errorf("balasan = %+v", b)
		}
		var n int
		_ = pool.QueryRow(context.Background(), `SELECT count(*) FROM periode_haid`).Scan(&n)
		if n != 2 {
			t.Errorf("jumlah periode = %d, mau 2", n)
		}
	})

	t.Run("tanggal masa depan ditolak", func(t *testing.T) {
		b := sinkronHaid(t, r, tokA, `{"periode_haid":[`+periodeJSON(idHaidP3, hariLalu(-2), nil, "2026-12-01T01:00:00Z", nil)+`]}`)
		if !adaTolakan(b, idHaidP3, service.AlasanTanggalMasaDepan) {
			t.Errorf("ditolak = %+v", b.Ditolak)
		}
	})

	t.Run("pengguna B tidak bisa membaca atau mengubah periode A", func(t *testing.T) {
		sebelum := isiPeriodeHaid(t, pool)
		curi := periodeJSON(idHaidP2, hariLalu(3), s(hariLalu(2)), "2030-01-01T00:00:00Z", nil)
		hapus := periodeJSON(idHaidP1, hariLalu(40), s(hariLalu(36)), "2030-01-01T00:00:00Z", s("2030-01-01T00:00:00Z"))
		b := sinkronHaid(t, r, tokB, `{"periode_haid":[`+curi+`,`+hapus+`]}`)
		if !adaTolakan(b, idHaidP2, service.AlasanIDTidakDapatDipakai) ||
			!adaTolakan(b, idHaidP1, service.AlasanIDTidakDapatDipakai) || len(b.PeriodeHaid) != 0 {
			t.Errorf("balasan B = %+v", b)
		}
		if isiPeriodeHaid(t, pool) != sebelum {
			t.Error("periode A berubah karena kiriman B")
		}
		if semua := sinkronHaid(t, r, tokB, `{}`); len(semua.PeriodeHaid) != 0 {
			t.Error("sinkron penuh B memuat periode A")
		}
	})

	t.Run("tutup periode lalu hapus lunak", func(t *testing.T) {
		tutup := periodeJSON(idHaidP2, hariLalu(2), s(hariLalu(0)), "2026-12-02T01:00:00Z", nil)
		b := sinkronHaid(t, r, tokA, `{"periode_haid":[`+tutup+`]}`)
		if p := cariPeriode(b, idHaidP2); len(b.Ditolak) != 0 || p == nil || p["selesai"] != hariLalu(0) {
			t.Fatalf("balasan = %+v", b)
		}
		hapus := periodeJSON(idHaidP2, hariLalu(2), s(hariLalu(0)), "2026-12-03T01:00:00Z", s("2026-12-03T01:00:00Z"))
		sinkronHaid(t, r, tokA, `{"periode_haid":[`+hapus+`]}`)

		sejak := sinkronHaid(t, r, tokA, `{"sejak":"`+pertama.WaktuServer+`"}`)
		if p := cariPeriode(sejak, idHaidP2); p == nil || p["dihapus_pada"] == nil {
			t.Error("penghapusan tidak dibawa ke HP lain")
		}
		penuh := sinkronHaid(t, r, tokA, `{}`)
		if cariPeriode(penuh, idHaidP2) != nil || cariPeriode(penuh, idHaidP1) == nil {
			t.Errorf("sinkron penuh = %+v", penuh.PeriodeHaid)
		}
		// Periode baru boleh memakai tanggal periode yang dihapus.
		baru := sinkronHaid(t, r, tokA, `{"periode_haid":[`+periodeJSON(idHaidP3, hariLalu(1), nil, "2026-12-04T01:00:00Z", nil)+`]}`)
		if len(baru.Ditolak) != 0 {
			t.Errorf("ditolak = %+v", baru.Ditolak)
		}
	})

	t.Run("bentuk JSON salah menggagalkan seluruh permintaan", func(t *testing.T) {
		rec := kirim(r, http.MethodPost, alamatSinkron, `{"periode_haid":[{"id":"x","mulai":20261201}]}`, tokA)
		if rec.Code != http.StatusBadRequest {
			t.Errorf("status = %d", rec.Code)
		}
	})

	t.Run("lebih dari 500 periode ditolak seluruhnya", func(t *testing.T) {
		banyak := strings.TrimSuffix(strings.Repeat(`{},`, service.BatasItemSinkron+1), ",")
		rec := kirim(r, http.MethodPost, alamatSinkron, `{"periode_haid":[`+banyak+`]}`, tokA)
		if rec.Code != http.StatusBadRequest || bacaKesalahan(t, rec).Kesalahan.Rincian["periode_haid"] == "" {
			t.Errorf("status = %d: %s", rec.Code, rec.Body.String())
		}
	})
}
