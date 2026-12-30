package service

// Aturan sinkron periode haid dan jawaban pernah_haid.
// Dipanggil dari Sinkron.Sinkron di dalam transaksi yang sama dengan jadwal
// dan log, setelah baris pengguna dikunci.
//
// Data haid adalah data kesehatan yang sensitif: alasan penolakan umum dan
// tidak memuat tanggal, dan tidak ada yang dicatat ke log.

import (
	"context"
	"errors"
	"sort"
	"strings"
	"time"

	"siputri/internal/repository"
)

// Alasan penolakan khusus periode haid.
const (
	// AlasanTanggalMasaDepan: mulai atau selesai sesudah hari ini pada zona
	// yang dikirim HP, menurut jam server (pola yang sama dengan log minum).
	AlasanTanggalMasaDepan = "tanggal_masa_depan"
	// AlasanPeriodeBertumpang: tumpang tindih dengan periode lain milik
	// pengguna yang sama, termasuk periode terbuka kedua.
	AlasanPeriodeBertumpang = "periode_bertumpang_tindih"
)

// Jenis item pada daftar ditolak.
const (
	JenisPeriodeHaid = "periode_haid"
	JenisProfil      = "profil"
)

// LamaHaidMaksHari: satu periode paling lama 31 hari, mulai dan selesai
// ikut dihitung. Sama dengan CHECK di migrasi 000007.
const LamaHaidMaksHari = 31

// PeriodeHaidMasuk adalah satu periode kiriman HP, masih berupa teks.
// ZonaWaktu hanya dipakai untuk memeriksa "tidak di masa depan" dan tidak
// disimpan.
type PeriodeHaidMasuk struct {
	ID             string
	Mulai          string
	Selesai        *string
	ZonaWaktu      string
	DihapusPada    *string
	DibuatPada     string
	DiperbaruiPada string
}

// ProfilMasuk adalah jawaban "Sudah pernah haid?" kiriman HP. PernahHaid
// nil berarti belum dijawab.
type ProfilMasuk struct {
	PernahHaid     *bool
	DiperbaruiPada string
}

// prosesSemuaPeriodeHaid memproses periode dengan urutan yang mengurangi
// tolakan palsu: penghapusan dulu, lalu menurut tanggal mulai. Dengan
// begitu "tutup periode lama" diproses sebelum "buka periode baru" walau
// HP mengirimnya terbalik.
func prosesSemuaPeriodeHaid(ctx context.Context, repo repository.Sinkron, penggunaID string,
	daftar []PeriodeHaidMasuk, waktu time.Time, k *pengumpul) error {
	urut := append([]PeriodeHaidMasuk(nil), daftar...)
	sort.SliceStable(urut, func(i, j int) bool {
		hapusI, hapusJ := urut[i].DihapusPada != nil, urut[j].DihapusPada != nil
		if hapusI != hapusJ {
			return hapusI
		}
		return urut[i].Mulai < urut[j].Mulai
	})
	for _, m := range urut {
		if err := prosesPeriodeHaid(ctx, repo, penggunaID, m, waktu, k); err != nil {
			return err
		}
	}
	return nil
}

// prosesPeriodeHaid menerapkan satu periode. Galat yang dikembalikan hanya
// galat database; masalah isi item masuk daftar ditolak.
func prosesPeriodeHaid(ctx context.Context, repo repository.Sinkron, penggunaID string,
	m PeriodeHaidMasuk, waktu time.Time, k *pengumpul) error {
	baru, zona, ok := bacaPeriodeHaid(m, penggunaID)
	if !ok {
		k.tolak(JenisPeriodeHaid, m.ID, AlasanDataTidakValid)
		return nil
	}

	lama, err := repo.KunciPeriodeHaid(ctx, baru.ID)
	switch {
	case errors.Is(err, repository.ErrTidakDitemukan):
		if baru.DihapusPada != nil {
			// Dibuat lalu dibatalkan sebelum sempat terkirim: tidak perlu
			// disimpan sama sekali (data seminimal mungkin).
			return nil
		}
		boleh, err := periodeBolehDisimpan(ctx, repo, baru, zona, waktu, k, nil)
		if err != nil || !boleh {
			return err
		}
		return repo.SimpanPeriodeHaidBaru(ctx, baru, waktu)
	case err != nil:
		return err
	}

	switch {
	case lama.PenggunaID != penggunaID:
		// Sama dengan jadwal: data pemilik lain tidak dikembalikan.
		k.tolak(JenisPeriodeHaid, baru.ID, AlasanIDTidakDapatDipakai)
		return nil
	case lama.DihapusPada != nil:
		// Penghapusan bersifat final. Kiriman yang menghidupkan lagi
		// ditolak dan versi server dikembalikan agar HP ikut menghapus.
		if baru.DihapusPada == nil {
			k.tolak(JenisPeriodeHaid, baru.ID, AlasanPerubahanTidakDiizinkan)
			k.kembaliHaid[lama.ID] = lama
		}
		return nil
	case !baru.DiperbaruiPada.After(lama.DiperbaruiPada):
		if baru.DiperbaruiPada.Before(lama.DiperbaruiPada) {
			// Versi server lebih baru: tidak ditimpa, dikirim balik ke HP.
			k.kembaliHaid[lama.ID] = lama
		}
		// Waktu sama: kiriman ulang, tidak ada yang berubah.
		return nil
	}

	if baru.DihapusPada != nil {
		// Menghapus tidak memeriksa tanggal; tanggal tersimpan dibiarkan.
		lama.DihapusPada, lama.DiperbaruiPada = baru.DihapusPada, baru.DiperbaruiPada
		return repo.PerbaruiPeriodeHaid(ctx, lama, waktu)
	}
	boleh, err := periodeBolehDisimpan(ctx, repo, baru, zona, waktu, k, &lama)
	if err != nil || !boleh {
		return err
	}
	baru.DibuatPada = lama.DibuatPada
	return repo.PerbaruiPeriodeHaid(ctx, baru, waktu)
}

// periodeBolehDisimpan memeriksa aturan tanggal (tidak di masa depan) dan
// tumpang tindih. Bila ditolak, versi server periode itu (lama, bila ada)
// dan periode yang bertabrakan dikembalikan agar HP bisa menyamakan data.
func periodeBolehDisimpan(ctx context.Context, repo repository.Sinkron, p repository.PeriodeHaid,
	zona string, waktu time.Time, k *pengumpul, lama *repository.PeriodeHaid) (bool, error) {
	kembalikanLama := func() {
		if lama != nil {
			k.kembaliHaid[lama.ID] = *lama
		}
	}
	// Server tidak membatasi tanggal mundur: catatan lama yang tiba
	// terlambat karena offline tetap diterima. Hanya masa depan ditolak.
	hari := hariIni(zona, waktu)
	if p.Mulai > hari || (p.Selesai != nil && *p.Selesai > hari) {
		k.tolak(JenisPeriodeHaid, p.ID, AlasanTanggalMasaDepan)
		kembalikanLama()
		return false, nil
	}

	tabrakan, err := repo.PeriodeHaidBertumpang(ctx, p.PenggunaID, p.ID, p.Mulai, p.Selesai)
	if err != nil {
		return false, err
	}
	if len(tabrakan) > 0 {
		k.tolak(JenisPeriodeHaid, p.ID, AlasanPeriodeBertumpang)
		kembalikanLama()
		for _, t := range tabrakan {
			k.kembaliHaid[t.ID] = t
		}
		return false, nil
	}
	return true, nil
}

// prosesProfil menerapkan jawaban pernah_haid dengan aturan terbaru menang
// menurut diperbarui_pada, sama dengan jadwal.
func prosesProfil(ctx context.Context, repo repository.Sinkron, penggunaID string,
	m *ProfilMasuk, k *pengumpul) error {
	if m == nil {
		return nil
	}
	diperbarui, ok := bacaWaktu(m.DiperbaruiPada)
	if !ok {
		k.tolak(JenisProfil, "", AlasanDataTidakValid)
		return nil
	}
	lama, err := repo.BacaPernahHaid(ctx, penggunaID)
	if err != nil {
		return err
	}
	if lama.DiperbaruiPada != nil && !diperbarui.After(*lama.DiperbaruiPada) {
		// Sama (kiriman ulang) atau lebih lama: versi server tetap, dan
		// selalu ikut dibalas.
		return nil
	}
	return repo.SimpanPernahHaid(ctx, penggunaID, repository.PernahHaid{
		Nilai: m.PernahHaid, DiperbaruiPada: &diperbarui,
	})
}

// bacaPeriodeHaid memeriksa dan mengubah satu periode kiriman menjadi baris
// tabel, beserta zona untuk pemeriksaan tanggal.
func bacaPeriodeHaid(m PeriodeHaidMasuk, penggunaID string) (repository.PeriodeHaid, string, bool) {
	p := repository.PeriodeHaid{
		ID:         strings.ToLower(m.ID),
		PenggunaID: penggunaID,
		Mulai:      m.Mulai,
	}
	if !polaUUID.MatchString(p.ID) || !tanggalSah(m.Mulai) || !zonaSah(m.ZonaWaktu) {
		return p, "", false
	}
	if m.Selesai != nil {
		if !tanggalSah(*m.Selesai) || !lamaHaidSah(m.Mulai, *m.Selesai) {
			return p, "", false
		}
		selesai := *m.Selesai
		p.Selesai = &selesai
	}
	if m.DihapusPada != nil {
		t, ok := bacaWaktu(*m.DihapusPada)
		if !ok {
			return p, "", false
		}
		p.DihapusPada = &t
	}
	var okBuat, okUbah bool
	p.DibuatPada, okBuat = bacaWaktu(m.DibuatPada)
	p.DiperbaruiPada, okUbah = bacaWaktu(m.DiperbaruiPada)
	return p, m.ZonaWaktu, okBuat && okUbah
}

// lamaHaidSah: selesai tidak sebelum mulai, dan paling lama 31 hari
// (mulai dan selesai ikut dihitung). Kedua tanggal sudah sah formatnya.
func lamaHaidSah(mulai, selesai string) bool {
	if selesai < mulai {
		return false
	}
	return geserTanggal(mulai, LamaHaidMaksHari-1) >= selesai
}
