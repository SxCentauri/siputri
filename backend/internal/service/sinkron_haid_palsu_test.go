package service

// Bagian periode haid dari repoSinkronPalsu (sinkron_test.go). Meniru
// aturan tabel periode_haid di migrasi 000007, termasuk pemicu tumpang
// tindih, agar service yang keliru ketahuan oleh tes.

import (
	"context"
	"errors"
	"time"

	"siputri/internal/repository"
)

func (r *repoSinkronPalsu) KunciPeriodeHaid(_ context.Context, id string) (repository.PeriodeHaid, error) {
	p, ok := r.haid[id]
	if !ok {
		return p, repository.ErrTidakDitemukan
	}
	return p, nil
}

// bertumpang meniru daterange(..., '[]') && daterange(..., '[]').
func bertumpang(a, b repository.PeriodeHaid) bool {
	akhirA, akhirB := "9999-12-31", "9999-12-31"
	if a.Selesai != nil {
		akhirA = *a.Selesai
	}
	if b.Selesai != nil {
		akhirB = *b.Selesai
	}
	return a.Mulai <= akhirB && b.Mulai <= akhirA
}

func (r *repoSinkronPalsu) PeriodeHaidBertumpang(_ context.Context, penggunaID, kecualiID, mulai string,
	selesai *string) ([]repository.PeriodeHaid, error) {
	cari := repository.PeriodeHaid{Mulai: mulai, Selesai: selesai}
	var hasil []repository.PeriodeHaid
	for _, p := range r.haid {
		if p.PenggunaID == penggunaID && p.ID != kecualiID && p.DihapusPada == nil && bertumpang(p, cari) {
			hasil = append(hasil, p)
		}
	}
	return hasil, nil
}

// periksaTabelHaid meniru CHECK dan pemicu migrasi 000007.
func (r *repoSinkronPalsu) periksaTabelHaid(p repository.PeriodeHaid) error {
	if p.Selesai != nil && !lamaHaidSah(p.Mulai, *p.Selesai) {
		return errors.New("CHECK periode_haid dilanggar")
	}
	if p.DihapusPada != nil {
		return nil
	}
	lain, _ := r.PeriodeHaidBertumpang(context.Background(), p.PenggunaID, p.ID, p.Mulai, p.Selesai)
	if len(lain) > 0 {
		return errors.New("pemicu tumpang tindih dilanggar")
	}
	return nil
}

func (r *repoSinkronPalsu) SimpanPeriodeHaidBaru(_ context.Context, p repository.PeriodeHaid, diterima time.Time) error {
	if _, ada := r.haid[p.ID]; ada {
		return errors.New("kunci utama ganda")
	}
	if err := r.periksaTabelHaid(p); err != nil {
		return err
	}
	r.haid[p.ID], r.diterima[p.ID] = p, diterima
	return nil
}

func (r *repoSinkronPalsu) PerbaruiPeriodeHaid(_ context.Context, p repository.PeriodeHaid, diterima time.Time) error {
	lama := r.haid[p.ID]
	if lama.PenggunaID != p.PenggunaID {
		return nil // sama dengan WHERE pengguna_id: tidak ada baris berubah
	}
	lama.Mulai, lama.Selesai, lama.DihapusPada, lama.DiperbaruiPada = p.Mulai, p.Selesai, p.DihapusPada, p.DiperbaruiPada
	if err := r.periksaTabelHaid(lama); err != nil {
		return err
	}
	r.haid[p.ID], r.diterima[p.ID] = lama, diterima
	return nil
}

func (r *repoSinkronPalsu) PeriodeHaidSejak(_ context.Context, id string, sejak *time.Time) ([]repository.PeriodeHaid, error) {
	var hasil []repository.PeriodeHaid
	for _, p := range r.haid {
		if p.PenggunaID != id {
			continue
		}
		if (sejak == nil && p.DihapusPada == nil) || (sejak != nil && r.diterima[p.ID].After(*sejak)) {
			hasil = append(hasil, p)
		}
	}
	return hasil, nil
}

func (r *repoSinkronPalsu) BacaPernahHaid(_ context.Context, id string) (repository.PernahHaid, error) {
	return r.pernahHaid[id], nil
}

func (r *repoSinkronPalsu) SimpanPernahHaid(_ context.Context, id string, p repository.PernahHaid) error {
	r.pernahHaid[id] = p
	return nil
}
