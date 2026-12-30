import 'package:siputri/core/kejadian_jadwal.dart';

/// Hari haid yang dihitung dari [dari] sampai [sampai], untuk tes.
HariHaid hariHaidUji(String dari, String sampai) => HariHaid.dari([
  PeriodeUntukKejadian(
    mulai: dari,
    selesai: sampai,
    dibuatPada: DateTime.utc(2000),
  ),
], hariIniWib: sampai);

/// Setiap tanggal menjadi hari haid, sehingga setiap hari punya satu
/// kejadian per jadwal. Dipakai tes yang menguji
/// syarat status dan masa berlaku jadwal, bukan daftar kejadian;
/// daftar kejadian diuji dengan kasus bersama.
final setiapHari = hariHaidUji('2000-01-01', '2099-12-31');
