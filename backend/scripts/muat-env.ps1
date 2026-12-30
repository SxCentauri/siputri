# Memuat backend/.env ke variabel lingkungan sesi PowerShell ini.
#
# Tujuannya agar perintah seperti migrate bisa memakai $env:DATABASE_URL
# tanpa kata sandi tertulis di riwayat perintah. Skrip ini TIDAK menampilkan
# dan TIDAK menulis nilai apa pun; yang dicetak hanya nama variabel.
#
# Pemakaian (dari folder mana saja):
#   .\backend\scripts\muat-env.ps1     (dari akar proyek)
#   .\scripts\muat-env.ps1             (dari folder backend)
#
# Variabel hanya berlaku di jendela PowerShell ini dan hilang saat ditutup.
# Format .env: satu NAMA=nilai per baris; baris kosong dan baris yang
# diawali # dilewati.

$ErrorActionPreference = 'Stop'

# Berkas .env berada satu folder di atas folder skrip (backend/.env).
$berkas = Join-Path (Split-Path -Parent $PSScriptRoot) '.env'
if (-not (Test-Path -LiteralPath $berkas)) {
    Write-Error "Berkas $berkas tidak ditemukan. Salin .env.example menjadi .env lalu isi."
    exit 1
}

$dimuat = @()
$nomor = 0
foreach ($baris in Get-Content -LiteralPath $berkas -Encoding UTF8) {
    $nomor++
    $baris = $baris.Trim()
    if ($baris -eq '' -or $baris.StartsWith('#')) { continue }

    $posisi = $baris.IndexOf('=')
    if ($posisi -lt 1) {
        # Isi baris sengaja tidak dicetak karena bisa memuat rahasia.
        Write-Warning "Baris $nomor dilewati: format bukan NAMA=nilai."
        continue
    }

    $nama = $baris.Substring(0, $posisi).Trim()
    $nilai = $baris.Substring($posisi + 1).Trim()
    # Buang tanda kutip pembungkus bila ada: NAMA="nilai" atau NAMA='nilai'.
    if ($nilai.Length -ge 2 -and
        (($nilai.StartsWith('"') -and $nilai.EndsWith('"')) -or
         ($nilai.StartsWith("'") -and $nilai.EndsWith("'")))) {
        $nilai = $nilai.Substring(1, $nilai.Length - 2)
    }

    # Hanya untuk proses (jendela) ini, tidak disimpan permanen di Windows.
    [Environment]::SetEnvironmentVariable($nama, $nilai, 'Process')
    $dimuat += $nama
}

if ($dimuat.Count -eq 0) {
    Write-Warning "Tidak ada variabel yang dimuat dari .env."
} else {
    Write-Host ("Dimuat ke sesi ini: " + ($dimuat -join ', '))
}
