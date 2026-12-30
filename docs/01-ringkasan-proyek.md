# 01. Ringkasan Proyek

## Tujuan

SIPUTRI membantu pengguna minum tablet tambah darah secara teratur dan membantu admin melihat kepatuhan itu.

Tiga hal yang harus bisa dilakukan sistem:
1. Mengingatkan pengguna pada jam yang ia tentukan, walau tidak ada internet.
2. Mencatat apakah tablet dilaporkan sudah diminum.
3. Menampilkan catatan itu kepada admin di website.

## Pengguna

| Peran | Perangkat | Yang dilakukan |
|---|---|---|
| Pengguna | HP Android | Mengatur jadwal, menerima pengingat, menekan Sudah minum atau Tunda, melihat riwayat |
| Admin | iPhone, lewat Safari | Memantau kepatuhan semua pengguna di website |

Admin memakai website karena iPhone tidak bisa memasang aplikasi tanpa akun Apple Developer berbayar.

## Ukuran

- Dirancang untuk puluhan responden.
- Satu database, satu backend, satu website admin.

## Batasan yang harus diketahui

- Aplikasi hanya mencatat bahwa tombol ditekan. Ia tidak bisa membuktikan tablet benar-benar diminum. Di layar dan laporan, gunakan istilah "dilaporkan sudah minum".
- Pengingat bisa terganggu oleh mode hemat baterai atau izin notifikasi yang dimatikan.
- Data di website baru terbarui setelah HP pengguna tersambung internet. Website harus menampilkan waktu terakhir sinkron.
- Pengujian utama dilakukan di Android.

## Di luar lingkup

Hal-hal ini sengaja tidak dikerjakan.

- Pengingat lewat WhatsApp atau email.
- Aplikasi native untuk iPhone.
- Pembayaran, chat, atau forum.
- Pengiriman notifikasi dari server ke HP.
- Pendaftaran akun admin lewat halaman umum.
- Mencatat jenis tablet, dosis, atau data kesehatan selain tanggal haid.

## Glosarium

Gunakan istilah ini secara konsisten di kode, database, API, dan layar.

| Istilah | Arti | Dipakai sebagai |
|---|---|---|
| pengguna | Orang yang minum tablet dan memakai aplikasi | tabel `pengguna`, peran `pengguna` |
| admin | Pemantau yang memakai website | peran `admin` |
| jadwal | Hari minum mingguan dan jam minum | tabel `jadwal` |
| log minum | Catatan satu kejadian minum pada satu tanggal | tabel `log_minum` |
| diminum | Pengguna menekan Sudah minum | status log |
| dilewati | Pengguna sengaja melewatkan | status log |
| tunda | Pengguna menunda pengingat | hitungan `jumlah_tunda` |
| belum | Waktunya belum lewat toleransi dan belum ada log | status turunan |
| terlewat | Waktu toleransi lewat dan tidak ada log | status turunan |
| sinkron | Mengirim dan menerima data antara HP dan server | endpoint `/sinkron` |
| terakhir sinkron | Waktu server terakhir menerima data dari HP pengguna | kolom `terakhir_sinkron` |
| kepatuhan | Persentase kejadian yang berstatus diminum | tampilan admin |
| kode responden | Kode samaran pengganti nama di laporan | kolom `kode_responden` |
