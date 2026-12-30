// Satu-satunya tempat alamat API.
//
// Produksi: biarkan KOSONG. Website dan API satu domain lewat Caddy, jadi
// permintaan ke "/api/v1/..." otomatis menuju domain yang sama.
//
// Uji lokal dari HP atau komputer lain di satu Wi-Fi: isi dengan alamat
// backend, misalnya 'http://192.0.2.5:8080' (tanpa garis miring di akhir,
// tanpa /api/v1). Backend harus dijalankan dengan
// CORS_ALLOWED_ORIGIN=http://<IP komputer>:5500. Lihat README.md.
// Kembalikan ke kosong sebelum commit.
export const ALAMAT_API = '';

// Batas waktu satu permintaan. Lebih dari ini dianggap jaringan putus.
export const BATAS_WAKTU_MS = 15000;
