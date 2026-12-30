package handler

// Tes endpoint admin dari router sampai database siputri_test
// (TEST_DATABASE_URL): handler, service, dan repository yang asli dengan jam
// tetap. Dilewati bila variabel kosong; gagal bila menunjuk database lain.
//
// Data contoh (jam tes: Sabtu 5 Des 2026 pukul 12.00 WIB). Semua jadwal
// mingguan hari Sabtu (hari_minggu 6); Sabtu: 14, 21, 28 Nov, 5 Des.
//
//	Ani  (R-001, sinkron 1 jam lalu)
//	  j1 07:00 WIB mulai 14 Nov: 14 diminum, 21 dilewati, 28 tanpa log,
//	     5 Des diminum; log lama 2 Des (bukan hari minum, tidak dihitung)
//	  j2 20:00 WIB mulai 27 Nov: 28 diminum, 5 Des belum jam
//	  j3 09:00 WIB mulai 14 Nov, DIHAPUS, punya log 21 Nov (tidak dihitung)
//	Budi (R-002, sinkron 30 jam lalu)
//	  k1 08:00 WITA mulai 28 Nov: 28 diminum, 5 Des tanpa log (13.00 WITA: terlewat)
//	Cici (tanpa kode, belum pernah sinkron, tanpa jadwal; akun lama dengan
//	      email dan tanpa nomor HP, seperti sebelum migrasi 000006)
//	Admin (peran admin, tidak boleh muncul di laporan)
//
// Nomor HP: Ani +6281200000001, Budi +6285700000002, Admin +6281100000004.

import (
	"context"
	"encoding/json"
	"net/http"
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
	idAni   = "a0000000-0000-4000-8000-000000000001"
	idBudi  = "b0000000-0000-4000-8000-000000000002"
	idCici  = "c0000000-0000-4000-8000-000000000003"
	idAdmin = "d0000000-0000-4000-8000-000000000004"
	idJ1    = "a1000000-0000-4000-8000-000000000001"
	idJ2    = "a2000000-0000-4000-8000-000000000002"
	idJ3    = "a3000000-0000-4000-8000-000000000003"
	idK1    = "b1000000-0000-4000-8000-000000000001"
)

var jamTesAdmin = time.Date(2026, 12, 5, 5, 0, 0, 0, time.UTC) // 12.00 WIB

func siapkanAdminDB(t *testing.T) (http.Handler, string) {
	t.Helper()
	r, tok, _ := siapkanAdminDBPool(t)
	return r, tok
}

// siapkanAdminDBPool sama dengan siapkanAdminDB, ditambah pool agar tes
// lain bisa menambah data contoh.
func siapkanAdminDBPool(t *testing.T) (http.Handler, string, *pgxpool.Pool) {
	t.Helper()
	pool := ujidb.Pool(t)
	ctx := context.Background()
	exec := func(sql string, args ...any) {
		t.Helper()
		if _, err := pool.Exec(ctx, sql, args...); err != nil {
			t.Fatalf("menyiapkan data: %v", ujidb.GalatAman(err))
		}
	}
	exec(`INSERT INTO pengguna (id, nama, nomor_hp, email, kata_sandi_hash, peran, kode_responden, terakhir_sinkron) VALUES
		($1, 'Ani',   '+6281200000001', NULL,               'hash-rahasia', 'pengguna', 'R-001', $5::timestamptz - interval '1 hour'),
		($2, 'Budi',  '+6285700000002', NULL,               'hash-rahasia', 'pengguna', 'R-002', $5::timestamptz - interval '30 hours'),
		($3, 'Cici',  NULL,             'cici@contoh.test', 'hash-rahasia', 'pengguna', NULL,    NULL),
		($4, 'Admin', '+6281100000004', NULL,               'hash-rahasia', 'admin',    NULL,    NULL)`,
		idAni, idBudi, idCici, idAdmin, jamTesAdmin)
	exec(`INSERT INTO jadwal (id, pengguna_id, jam, zona_waktu, tanggal_mulai, dihapus_pada, hari_minggu) VALUES
		($1, $5, '07:00', 'Asia/Jakarta',  '2026-11-14', NULL, 6),
		($2, $5, '20:00', 'Asia/Jakarta',  '2026-11-27', NULL, 6),
		($3, $5, '09:00', 'Asia/Jakarta',  '2026-11-14', '2026-12-03T00:00:00Z', 6),
		($4, $6, '08:00', 'Asia/Makassar', '2026-11-28', NULL, 6)`,
		idJ1, idJ2, idJ3, idK1, idAni, idBudi)
	exec(`INSERT INTO log_minum (id, pengguna_id, jadwal_id, tanggal_terjadwal, status, jumlah_tunda, dikonfirmasi_pada)
		SELECT gen_random_uuid(), p, j, t::date, s, 0, now() FROM (VALUES
			($1::uuid, $2::uuid, '2026-11-14', 'diminum'),
			($1, $2, '2026-11-21', 'dilewati'),
			($1, $2, '2026-12-05', 'diminum'),
			($1, $2, '2026-12-02', 'diminum'),
			($1, $3::uuid, '2026-11-28', 'diminum'),
			($1, $4::uuid, '2026-11-21', 'diminum'),
			($5::uuid, $6::uuid, '2026-11-28', 'diminum')
		) AS v(p, j, t, s)`,
		idAni, idJ1, idJ2, idJ3, idBudi, idK1)

	pembuat := token.BaruPembuat(kunciTes, 15*time.Minute, func() time.Time { return jamTesAdmin })
	laporan := service.BaruLaporan(repository.BaruLaporanPostgres(pool), func() time.Time { return jamTesAdmin }, service.ToleransiBawaan)
	r := Router(Dependensi{DB: &dbPalsu{}, Auth: &layananPalsu{}, Sinkron: &sinkronPalsu{}, Admin: laporan, Token: pembuat})
	return r, tokenUntuk(t, pembuat, idAdmin, token.PeranAdmin), pool
}

// ambilJSON mengirim GET dengan token admin dan membaca balasan 200.
func ambilJSON(t *testing.T, r http.Handler, tok, alamat string, tujuan any) {
	t.Helper()
	rec := kirim(r, http.MethodGet, alamat, "", tok)
	if rec.Code != http.StatusOK {
		t.Fatalf("%s: status %d: %s", alamat, rec.Code, rec.Body.String())
	}
	// Email tidak dipakai lagi: tidak boleh ada di balasan admin,
	// juga untuk akun lama yang masih punya email.
	for _, bocor := range []string{"hash-rahasia", "kata_sandi", "token", `"email"`, "cici@contoh"} {
		if strings.Contains(rec.Body.String(), bocor) {
			t.Errorf("%s: balasan memuat %q", alamat, bocor)
		}
	}
	if err := json.Unmarshal(rec.Body.Bytes(), tujuan); err != nil {
		t.Fatalf("%s: %v", alamat, err)
	}
}

func cekPersen(t *testing.T, nama string, got *float64, mau any) {
	t.Helper()
	if mau == nil {
		if got != nil {
			t.Errorf("%s: kepatuhan = %v, mau null", nama, *got)
		}
		return
	}
	if got == nil || *got != mau.(float64) {
		t.Errorf("%s: kepatuhan = %v, mau %v", nama, got, mau)
	}
}

func TestAdminDatabase(t *testing.T) {
	r, tok := siapkanAdminDB(t)

	t.Run("ringkasan hari ini", func(t *testing.T) {
		var b ringkasanJSON
		ambilJSON(t, r, tok, "/api/v1/admin/ringkasan", &b)
		mau := ringkasanJSON{
			Tanggal:        "2026-12-05",
			Kejadian:       jumlahJSON{Diminum: 1, Belum: 1, Terlewat: 1},
			JumlahPengguna: 3, BelumSinkron: 2,
		}
		if b != mau {
			t.Errorf("ringkasan = %+v, mau %+v", b, mau)
		}
	})

	t.Run("ringkasan tanggal lain", func(t *testing.T) {
		var b ringkasanJSON
		ambilJSON(t, r, tok, "/api/v1/admin/ringkasan?tanggal=2026-11-28", &b)
		// Ani j1 terlewat dan j2 diminum, Budi diminum.
		if b.Kejadian != (jumlahJSON{Diminum: 2, Terlewat: 1}) {
			t.Errorf("kejadian 28 Nov = %+v", b.Kejadian)
		}
		// Hari yang bukan hari minum dan bukan hari haid: tanpa kejadian.
		ambilJSON(t, r, tok, "/api/v1/admin/ringkasan?tanggal=2026-12-02", &b)
		if b.Kejadian != (jumlahJSON{}) {
			t.Errorf("kejadian 2 Des = %+v, mau kosong", b.Kejadian)
		}
	})

	t.Run("daftar pengguna tanpa admin, urut nama", func(t *testing.T) {
		var b halamanPenggunaJSON
		ambilJSON(t, r, tok, "/api/v1/admin/pengguna", &b)
		if b.Total != 3 || len(b.Data) != 3 || b.Halaman != 1 || b.PerHalaman != 20 {
			t.Fatalf("halaman = %+v", b)
		}
		ani, budi, cici := b.Data[0], b.Data[1], b.Data[2]
		if ani.Nama != "Ani" || budi.Nama != "Budi" || cici.Nama != "Cici" {
			t.Fatalf("urutan = %s, %s, %s", ani.Nama, budi.Nama, cici.Nama)
		}
		// Ani: hari ini j1 diminum, j2 belum -> terburuk belum.
		if ani.StatusHariIni == nil || *ani.StatusHariIni != "belum" || ani.HariIni != (jumlahJSON{Diminum: 1, Belum: 1}) {
			t.Errorf("Ani hari ini = %v %+v", ani.StatusHariIni, ani.HariIni)
		}
		// Sejak awal: diminum 3, dilewati 1, terlewat 1, belum 1 (j3 dihapus
		// dan log 2 Des tidak dihitung).
		if ani.Kepatuhan != (jumlahJSON{Diminum: 3, Dilewati: 1, Terlewat: 1, Belum: 1}) {
			t.Errorf("Ani kepatuhan = %+v", ani.Kepatuhan)
		}
		cekPersen(t, "Ani", ani.KepatuhanPersen, 60.0)
		if ani.BelumSinkron || ani.KodeResponden == nil || *ani.KodeResponden != "R-001" {
			t.Errorf("Ani sinkron/kode = %v %v", ani.BelumSinkron, ani.KodeResponden)
		}
		// Budi (WITA): 13.00 WITA sudah lewat 08.00 + 3 jam.
		if budi.StatusHariIni == nil || *budi.StatusHariIni != "terlewat" || !budi.BelumSinkron {
			t.Errorf("Budi = %v, belum_sinkron %v", budi.StatusHariIni, budi.BelumSinkron)
		}
		cekPersen(t, "Budi", budi.KepatuhanPersen, 50.0)
		if cici.StatusHariIni != nil || cici.TerakhirSinkron != nil || !cici.BelumSinkron {
			t.Errorf("Cici = %+v", cici)
		}
		cekPersen(t, "Cici", cici.KepatuhanPersen, nil)
		// Nomor dikirim lengkap; penyamaran urusan tampilan website.
		if ani.NomorHP == nil || *ani.NomorHP != "+6281200000001" || budi.NomorHP == nil || *budi.NomorHP != "+6285700000002" {
			t.Errorf("nomor_hp = %v, %v", ani.NomorHP, budi.NomorHP)
		}
		if cici.NomorHP != nil {
			t.Errorf("akun lama tanpa nomor: nomor_hp = %v, mau null", *cici.NomorHP)
		}
	})

	t.Run("pencarian dan paginasi", func(t *testing.T) {
		tes := []struct {
			alamat   string
			total    int
			namaAwal string
		}{
			{"/api/v1/admin/pengguna?cari=budi", 1, "Budi"},
			{"/api/v1/admin/pengguna?cari=0812", 1, "Ani"},
			{"/api/v1/admin/pengguna?cari=%2B62857", 1, "Budi"},
			{"/api/v1/admin/pengguna?cari=62857", 1, "Budi"},
			{"/api/v1/admin/pengguna?cari=0857-0000", 1, "Budi"},
			{"/api/v1/admin/pengguna?cari=0857%200000%200002", 1, "Budi"},
			{"/api/v1/admin/pengguna?cari=0002", 1, "Budi"},
			{"/api/v1/admin/pengguna?cari=000", 2, "Ani"},
			{"/api/v1/admin/pengguna?cari=0811", 0, ""},        // nomor admin tidak ikut
			{"/api/v1/admin/pengguna?cari=cici@contoh", 0, ""}, // email tidak dicari lagi
			{"/api/v1/admin/pengguna?cari=R-00", 2, "Ani"},
			{"/api/v1/admin/pengguna?cari=%25", 0, ""}, // % dicari apa adanya
			{"/api/v1/admin/pengguna?cari=admin", 0, ""},
			{"/api/v1/admin/pengguna?per_halaman=2&halaman=2", 3, "Cici"},
		}
		for _, tt := range tes {
			var b halamanPenggunaJSON
			ambilJSON(t, r, tok, tt.alamat, &b)
			if b.Total != tt.total {
				t.Errorf("%s: total = %d, mau %d", tt.alamat, b.Total, tt.total)
			}
			if tt.namaAwal != "" && (len(b.Data) == 0 || b.Data[0].Nama != tt.namaAwal) {
				t.Errorf("%s: data = %+v", tt.alamat, b.Data)
			}
			if tt.namaAwal == "" && len(b.Data) != 0 {
				t.Errorf("%s: data seharusnya kosong", tt.alamat)
			}
		}
	})

	t.Run("daftar dengan rentang kepatuhan", func(t *testing.T) {
		var b halamanPenggunaJSON
		ambilJSON(t, r, tok, "/api/v1/admin/pengguna?dari=2026-11-28&sampai=2026-11-28", &b)
		if b.Dari == nil || *b.Dari != "2026-11-28" {
			t.Errorf("dari = %v", b.Dari)
		}
		if b.Data[0].Kepatuhan != (jumlahJSON{Diminum: 1, Terlewat: 1}) {
			t.Errorf("Ani 28 Nov = %+v", b.Data[0].Kepatuhan)
		}
	})

	t.Run("rincian pengguna", func(t *testing.T) {
		var b rincianPenggunaJSON
		ambilJSON(t, r, tok, "/api/v1/admin/pengguna/"+idAni, &b)
		if b.Pengguna.ID != idAni || len(b.Jadwal) != 3 {
			t.Fatalf("rincian = %+v", b)
		}
		dihapus := 0
		for _, j := range b.Jadwal {
			if j.DihapusPada != nil {
				dihapus++
			}
		}
		if dihapus != 1 {
			t.Errorf("jadwal dihapus yang tampil = %d, mau 1", dihapus)
		}
		for _, j := range b.Jadwal {
			if j.HariMinggu == nil || *j.HariMinggu != 6 {
				t.Errorf("jadwal %s hari_minggu = %v, mau 6", j.ID, j.HariMinggu)
			}
		}
		cekPersen(t, "rincian Ani", b.Pengguna.KepatuhanPersen, 60.0)
	})

	t.Run("rincian yang tidak ada atau admin 404", func(t *testing.T) {
		for _, id := range []string{idAdmin, "bukan-uuid", "e0000000-0000-4000-8000-000000000009"} {
			for _, akhiran := range []string{"", "/riwayat"} {
				rec := kirim(r, http.MethodGet, "/api/v1/admin/pengguna/"+id+akhiran, "", tok)
				if rec.Code != http.StatusNotFound {
					t.Errorf("%s%s: status %d, mau 404", id, akhiran, rec.Code)
					continue
				}
				if strings.Contains(rec.Body.String(), "81100000004") {
					t.Error("balasan 404 memuat data admin")
				}
			}
		}
	})

	t.Run("riwayat dengan rentang", func(t *testing.T) {
		var b riwayatJSON
		ambilJSON(t, r, tok, "/api/v1/admin/pengguna/"+idAni+"/riwayat?dari=2026-11-14&sampai=2026-12-05", &b)
		mau := []string{
			"2026-11-14 07:00 diminum mingguan", "2026-11-21 07:00 dilewati mingguan",
			"2026-11-28 07:00 terlewat mingguan", "2026-11-28 20:00 diminum mingguan",
			"2026-12-05 07:00 diminum mingguan", "2026-12-05 20:00 belum mingguan",
		}
		if len(b.Kejadian) != len(mau) {
			t.Fatalf("kejadian = %+v", b.Kejadian)
		}
		for i, m := range mau {
			k := b.Kejadian[i]
			if got := k.Tanggal + " " + k.Jam + " " + k.Status + " " + k.Jenis; got != m {
				t.Errorf("kejadian %d = %q, mau %q", i, got, m)
			}
		}
		// Log mentah tetap memuat log jadwal yang dihapus dan log di hari
		// yang bukan hari minum.
		if len(b.LogMinum) != 6 {
			t.Errorf("log mentah = %d, mau 6", len(b.LogMinum))
		}
		cekPersen(t, "riwayat Ani", b.KepatuhanPersen, 60.0)
	})

	t.Run("riwayat bawaan 30 hari", func(t *testing.T) {
		var b riwayatJSON
		ambilJSON(t, r, tok, "/api/v1/admin/pengguna/"+idBudi+"/riwayat", &b)
		if b.Dari != "2026-11-06" || b.Sampai != "2026-12-05" || len(b.Kejadian) != 2 {
			t.Errorf("riwayat bawaan = %s..%s, %d kejadian", b.Dari, b.Sampai, len(b.Kejadian))
		}
	})

	t.Run("kepatuhan keseluruhan", func(t *testing.T) {
		var b kepatuhanJSON
		ambilJSON(t, r, tok, "/api/v1/admin/kepatuhan", &b)
		// Ani 3/5 dan Budi 1/2 digabung: 4 / 7 kejadian.
		if b.Kejadian != (jumlahJSON{Diminum: 4, Dilewati: 1, Terlewat: 2, Belum: 1}) || b.JumlahPengguna != 2 {
			t.Errorf("kepatuhan = %+v", b)
		}
		cekPersen(t, "keseluruhan", b.KepatuhanPersen, 57.1)

		ambilJSON(t, r, tok, "/api/v1/admin/kepatuhan?dari=2026-11-28&sampai=2026-11-28", &b)
		cekPersen(t, "28 Nov", b.KepatuhanPersen, 66.7)
	})

	t.Run("parameter tanggal tidak sah", func(t *testing.T) {
		for _, al := range []string{
			"/api/v1/admin/ringkasan?tanggal=05-12-2026",
			"/api/v1/admin/kepatuhan?dari=2026-12-05&sampai=2026-12-01",
			"/api/v1/admin/pengguna?dari=kemarin",
			"/api/v1/admin/pengguna?per_halaman=101",
			"/api/v1/admin/pengguna?cari=" + strings.Repeat("a", 101),
			"/api/v1/admin/pengguna/" + idAni + "/riwayat?dari=2025-01-01&sampai=2026-12-05",
		} {
			rec := kirim(r, http.MethodGet, al, "", tok)
			if rec.Code != http.StatusBadRequest {
				t.Errorf("%s: status %d, mau 400", al, rec.Code)
				continue
			}
			bacaKesalahan(t, rec)
		}
	})
}
