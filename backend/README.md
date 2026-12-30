# Backend SIPUTRI

API Go untuk aplikasi Android dan website admin, dengan database PostgreSQL. Daftar endpoint ada di [docs/05-api.md](../docs/05-api.md) dan skema tabel di [docs/04-database.md](../docs/04-database.md).

## Struktur

| Folder | Isi |
|---|---|
| `cmd/api` | Server HTTP |
| `cmd/buat-admin` | Membuat akun admin |
| `cmd/atur-sandi` | Mengganti kata sandi akun yang lupa dan mencabut semua sesinya |
| `internal/handler`, `internal/middleware` | Permintaan HTTP, autentikasi, peran, pembatasan, CORS |
| `internal/service` | Aturan status, kepatuhan, dan sinkronisasi |
| `internal/repository` | Kueri PostgreSQL |
| `migrations/` | Migrasi golang-migrate |
| `scripts/muat-env.ps1` | Memuat `.env` ke jendela PowerShell tanpa menampilkan nilainya |

## Menjalankan

Salin `.env.example` menjadi `.env` lalu isi `DATABASE_URL` dan `JWT_SECRET`. Dari akar proyek:

```powershell
.\backend\scripts\muat-env.ps1
migrate -path backend/migrations -database $env:DATABASE_URL up
cd backend
go run ./cmd/buat-admin
go run ./cmd/api
```

Server membaca `.env` di folder `backend` dan berhenti dengan Ctrl+C.

## Tes

```powershell
cd backend
go vet ./...
go test ./...
```

Tes database dilewati bila `TEST_DATABASE_URL` kosong. Untuk menjalankannya, buat database terpisah bernama `siputri_test`, isi `TEST_DATABASE_URL` di `.env`, lalu muat ulang dengan `scripts/muat-env.ps1`. Tes ini menghapus isi database tersebut dan menolak nama database lain.

```powershell
go test -count=1 -v -run 'TestMigrasi|TestAuthPostgres|TestBuatAdminDatabase|TestSinkronDatabase|TestSinkronHaidDatabase|TestAdminDatabase' ./internal/repository/ ./internal/service/ ./internal/handler/
```
