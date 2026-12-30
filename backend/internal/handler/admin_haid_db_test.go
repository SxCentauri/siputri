package handler

// Tes data haid di endpoint admin dari router sampai siputri_test.
// Memakai data contoh siapkanAdminDB (jam tes 5 Des 2026 pukul 12.00 WIB),
// ditambah periode haid:
//
//	Ani   terbuka sejak 3 Des (hari ke-3, dicatat 4 Des WIB), selesai
//	      1-5 Nov (5 hari), dihapus 1-3 Okt (tidak boleh terlihat)
//	Budi  selesai 28 Nov - 2 Des (dicatat mundur pada 30 Nov WIB)
//	Cici  tanpa periode
//	Admin terbuka sejak 1 Des (akun admin tidak pernah dilaporkan)

import (
	"context"
	"encoding/json"
	"net/http"
	"sort"
	"strconv"
	"strings"
	"testing"
	"time"

	"siputri/internal/token"
	"siputri/internal/ujidb"
)

func siapkanAdminHaidDB(t *testing.T) (http.Handler, string) {
	t.Helper()
	r, tok, pool := siapkanAdminDBPool(t)
	_, err := pool.Exec(context.Background(), `
		INSERT INTO periode_haid (id, pengguna_id, mulai, selesai, dihapus_pada, dibuat_pada) VALUES
			(gen_random_uuid(), $1, '2026-12-03', NULL,         NULL, '2026-12-04T01:00:00Z'),
			(gen_random_uuid(), $1, '2026-11-01', '2026-11-05', NULL, '2026-11-01T01:00:00Z'),
			(gen_random_uuid(), $1, '2026-10-01', '2026-10-03', '2026-10-04T00:00:00Z', '2026-10-01T01:00:00Z'),
			(gen_random_uuid(), $2, '2026-11-28', '2026-12-02', NULL, '2026-11-30T01:00:00Z'),
			(gen_random_uuid(), $3, '2026-12-01', NULL,         NULL, '2026-12-01T01:00:00Z')`,
		idAni, idBudi, idAdmin)
	if err != nil {
		t.Fatal(ujidb.GalatAman(err))
	}
	return r, tok
}

func TestAdminHaidDatabase(t *testing.T) {
	r, tok := siapkanAdminHaidDB(t)

	t.Run("daftar menandai yang sedang haid dan hari ke berapa", func(t *testing.T) {
		var b halamanPenggunaJSON
		ambilJSON(t, r, tok, "/api/v1/admin/pengguna", &b)
		mau := map[string]string{idAni: "true/3", idBudi: "false/-", idCici: "false/-"}
		if len(b.Data) != len(mau) {
			t.Fatalf("jumlah baris = %d", len(b.Data))
		}
		for _, p := range b.Data {
			got := "false/-"
			if p.SedangHaid {
				got = "true/-"
				if p.HaidHariKe != nil {
					got = "true/" + strconv.Itoa(*p.HaidHariKe)
				}
			} else if p.HaidHariKe != nil {
				got = "false/ada"
			}
			if got != mau[p.ID] {
				t.Errorf("%s: %s, mau %s", p.Nama, got, mau[p.ID])
			}
		}
	})

	t.Run("filter sedang_haid", func(t *testing.T) {
		for _, kasus := range []struct {
			nilai string
			mau   []string
		}{
			{"true", []string{"Ani"}},
			{"false", []string{"Budi", "Cici"}},
		} {
			var b halamanPenggunaJSON
			ambilJSON(t, r, tok, "/api/v1/admin/pengguna?sedang_haid="+kasus.nilai, &b)
			var nama []string
			for _, p := range b.Data {
				nama = append(nama, p.Nama)
			}
			if strings.Join(nama, ",") != strings.Join(kasus.mau, ",") || b.Total != len(kasus.mau) {
				t.Errorf("sedang_haid=%s: %v (total %d), mau %v", kasus.nilai, nama, b.Total, kasus.mau)
			}
		}
		var b halamanPenggunaJSON
		ambilJSON(t, r, tok, "/api/v1/admin/pengguna?sedang_haid=true&cari=budi", &b)
		if b.Total != 0 {
			t.Errorf("filter digabung cari: total %d, mau 0", b.Total)
		}
	})

	t.Run("rincian berisi riwayat periode, hanya tanggal", func(t *testing.T) {
		rec := kirim(r, http.MethodGet, "/api/v1/admin/pengguna/"+idAni, "", tok)
		if rec.Code != http.StatusOK {
			t.Fatalf("status %d", rec.Code)
		}
		var mentah struct {
			PeriodeHaid []map[string]any `json:"periode_haid"`
		}
		if err := json.Unmarshal(rec.Body.Bytes(), &mentah); err != nil {
			t.Fatal(err)
		}
		if len(mentah.PeriodeHaid) != 2 {
			t.Fatalf("periode = %v, mau 2 (yang dihapus tidak tampil)", mentah.PeriodeHaid)
		}
		for _, p := range mentah.PeriodeHaid {
			var kunci []string
			for k := range p {
				kunci = append(kunci, k)
			}
			sort.Strings(kunci)
			if strings.Join(kunci, ",") != "lama_hari,mulai,selesai" {
				t.Errorf("kolom periode = %v", kunci)
			}
		}
		pertama, kedua := mentah.PeriodeHaid[0], mentah.PeriodeHaid[1]
		if pertama["mulai"] != "2026-12-03" || pertama["selesai"] != nil || pertama["lama_hari"] != nil {
			t.Errorf("periode terbuka = %v", pertama)
		}
		if kedua["mulai"] != "2026-11-01" || kedua["selesai"] != "2026-11-05" || kedua["lama_hari"] != float64(5) {
			t.Errorf("periode selesai = %v", kedua)
		}
		if strings.Contains(rec.Body.String(), "2026-10-01") {
			t.Error("periode yang dihapus bocor di rincian")
		}

		var cici rincianPenggunaJSON
		ambilJSON(t, r, tok, "/api/v1/admin/pengguna/"+idCici, &cici)
		if cici.PeriodeHaid == nil || len(cici.PeriodeHaid) != 0 {
			t.Errorf("Cici periode = %v, mau []", cici.PeriodeHaid)
		}
	})

	t.Run("ringkasan menghitung yang sedang haid dan periode tercatat", func(t *testing.T) {
		for _, kasus := range []struct {
			alamat string
			sedang int
		}{
			{"/api/v1/admin/ringkasan", 1},                    // Ani
			{"/api/v1/admin/ringkasan?tanggal=2026-12-02", 1}, // Budi hari terakhir
			{"/api/v1/admin/ringkasan?tanggal=2026-11-30", 1}, // Budi
			{"/api/v1/admin/ringkasan?tanggal=2026-11-20", 0}, // tidak ada
			{"/api/v1/admin/ringkasan?tanggal=2026-10-02", 0}, // periode dihapus
		} {
			var b ringkasanJSON
			ambilJSON(t, r, tok, kasus.alamat, &b)
			// Periode admin dan yang dihapus tidak dihitung: 2 milik Ani + 1 Budi.
			if b.SedangHaid != kasus.sedang || b.PeriodeHaidTercatat != 3 {
				t.Errorf("%s: sedang %d, tercatat %d; mau %d dan 3",
					kasus.alamat, b.SedangHaid, b.PeriodeHaidTercatat, kasus.sedang)
			}
		}
	})

	// Hari haid sejak tanggal pencatatan menjadi kejadian harian,
	// menggantikan mingguan; hari sebelum pencatatan tidak dihitung.
	t.Run("riwayat memakai kejadian harian saat haid", func(t *testing.T) {
		for _, kasus := range []struct {
			alamat string
			mau    []string
		}{
			{"/api/v1/admin/pengguna/" + idAni + "/riwayat?dari=2026-12-02&sampai=2026-12-05", []string{
				// 3 Des sebelum dicatat: bukan hari minum, tidak ada kejadian.
				"2026-12-04 07:00 terlewat harian", "2026-12-04 20:00 terlewat harian",
				"2026-12-05 07:00 diminum harian", "2026-12-05 20:00 belum harian",
			}},
			{"/api/v1/admin/pengguna/" + idBudi + "/riwayat?dari=2026-11-28&sampai=2026-12-05", []string{
				// 28 dan 29 Nov sebelum dicatat: Sabtu 28 tetap mingguan.
				"2026-11-28 08:00 diminum mingguan",
				"2026-11-30 08:00 terlewat harian", "2026-12-01 08:00 terlewat harian",
				"2026-12-02 08:00 terlewat harian", "2026-12-05 08:00 terlewat mingguan",
			}},
		} {
			var b riwayatJSON
			ambilJSON(t, r, tok, kasus.alamat, &b)
			var got []string
			for _, k := range b.Kejadian {
				got = append(got, k.Tanggal+" "+k.Jam+" "+k.Status+" "+k.Jenis)
			}
			if strings.Join(got, "|") != strings.Join(kasus.mau, "|") {
				t.Errorf("%s:\n dapat %v\n mau   %v", kasus.alamat, got, kasus.mau)
			}
		}
	})

	t.Run("responden biasa ditolak dan tidak ada metode tulis", func(t *testing.T) {
		// Pembuat dengan kunci dan jam yang sama dengan router tes.
		pembuat := token.BaruPembuat(kunciTes, 15*time.Minute, func() time.Time { return jamTesAdmin })
		tokAni := tokenUntuk(t, pembuat, idAni, token.PeranPengguna)
		for _, alamat := range []string{
			"/api/v1/admin/pengguna?sedang_haid=true",
			"/api/v1/admin/pengguna/" + idAni,
			"/api/v1/admin/ringkasan",
		} {
			if rec := kirim(r, http.MethodGet, alamat, "", tokAni); rec.Code != http.StatusForbidden {
				t.Errorf("GET %s oleh responden: %d, mau 403", alamat, rec.Code)
			}
			if rec := kirim(r, http.MethodGet, alamat, "", ""); rec.Code != http.StatusUnauthorized {
				t.Errorf("GET %s tanpa token: %d, mau 401", alamat, rec.Code)
			}
			for _, metode := range []string{http.MethodPost, http.MethodPut, http.MethodPatch, http.MethodDelete} {
				if rec := kirim(r, metode, alamat, `{"periode_haid":[]}`, tok); rec.Code != http.StatusNotFound {
					t.Errorf("%s %s oleh admin: %d, mau 404", metode, alamat, rec.Code)
				}
			}
		}
	})
}
