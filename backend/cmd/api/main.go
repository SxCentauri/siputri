// Program api menjalankan server HTTP SIPUTRI.
//
// Pengaturan dibaca dari variabel lingkungan. Untuk pengembangan lokal,
// berkas backend/.env dibaca bila ada; variabel yang sudah diatur di
// lingkungan tidak ditimpa (perilaku godotenv.Load).
package main

import (
	"context"
	"errors"
	"io/fs"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/joho/godotenv"

	"siputri/internal/config"
	"siputri/internal/handler"
	"siputri/internal/repository"
	"siputri/internal/service"
	"siputri/internal/token"
)

// Batas waktu server, agar klien lambat atau nakal tidak menahan koneksi.
const (
	batasBacaHeader = 5 * time.Second
	batasBaca       = 10 * time.Second
	batasTulis      = 15 * time.Second
	batasDiam       = 60 * time.Second
	batasBerhenti   = 10 * time.Second
)

func main() {
	slog.SetDefault(slog.New(slog.NewJSONHandler(os.Stdout, nil)))

	if err := jalankan(); err != nil {
		slog.Error("server berhenti karena galat", "galat", err)
		os.Exit(1)
	}
}

func jalankan() error {
	if err := muatBerkasEnv(); err != nil {
		return err
	}
	cfg, err := config.Muat(os.Getenv)
	if err != nil {
		return err
	}

	// ctx dibatalkan saat Ctrl+C atau sinyal berhenti dari sistem.
	ctx, berhenti := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer berhenti()

	db, err := repository.Buka(ctx, cfg.DatabaseURL)
	if err != nil {
		return err
	}
	defer db.Tutup()
	slog.Info("terhubung ke database")

	pembuatToken := token.BaruPembuat(cfg.JWTSecret, cfg.UmurAccessToken, nil)
	layananAuth, err := service.BaruAuth(repository.BaruAuthPostgres(db.Pool), pembuatToken, cfg.UmurRefreshToken)
	if err != nil {
		return err
	}
	layananSinkron := service.BaruSinkron(repository.BaruSinkronPostgres(db.Pool))
	layananAdmin := service.BaruLaporan(repository.BaruLaporanPostgres(db.Pool), time.Now, cfg.ToleransiTerlewat)
	router := handler.Router(handler.Dependensi{
		DB: db, Auth: layananAuth, Sinkron: layananSinkron, Admin: layananAdmin, Token: pembuatToken,
		CORSAsal: cfg.CORSAsal,
	})
	if cfg.CORSAsal != "" {
		// Origin bukan rahasia; dicatat agar mudah memeriksa uji lokal.
		slog.Info("CORS aktif untuk satu origin", "origin", cfg.CORSAsal)
	}

	server := &http.Server{
		Addr:              cfg.Alamat,
		Handler:           router,
		ReadHeaderTimeout: batasBacaHeader,
		ReadTimeout:       batasBaca,
		WriteTimeout:      batasTulis,
		IdleTimeout:       batasDiam,
	}

	galatServer := make(chan error, 1)
	go func() {
		slog.Info("server berjalan", "alamat", cfg.Alamat)
		galatServer <- server.ListenAndServe()
	}()

	select {
	case err := <-galatServer:
		// Misalnya port sudah dipakai program lain.
		return err
	case <-ctx.Done():
		slog.Info("menerima sinyal berhenti, menyelesaikan permintaan yang berjalan")
	}

	// Penghentian halus: tidak menerima permintaan baru, menunggu yang
	// sedang berjalan selesai paling lama batasBerhenti.
	ctxBerhenti, batal := context.WithTimeout(context.Background(), batasBerhenti)
	defer batal()
	if err := server.Shutdown(ctxBerhenti); err != nil {
		return err
	}
	slog.Info("server berhenti dengan rapi")
	return nil
}

// muatBerkasEnv membaca .env di folder kerja bila ada. Tidak adanya berkas
// bukan galat (di server, variabel diatur langsung di lingkungan).
func muatBerkasEnv() error {
	err := godotenv.Load()
	if err == nil || errors.Is(err, fs.ErrNotExist) {
		return nil
	}
	// Galat asli tidak diteruskan karena bisa memuat isi baris berkas.
	return errors.New("berkas .env tidak bisa dibaca; periksa formatnya (NAMA=nilai per baris)")
}
