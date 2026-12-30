/// Pengubah tanggal dan jam ke teks dan sebaliknya.
/// Formatnya sama dengan API (docs/05-api.md): tanggal `YYYY-MM-DD`, jam `HH:MM`.
/// Teks tanggal dengan format ini bisa dibandingkan langsung sebagai teks
/// (misalnya '2026-12-03' < '2026-12-10'), karena urutannya sama dengan urutan waktu.
library;

String _duaDigit(int angka) => angka.toString().padLeft(2, '0');

/// Mengambil bagian tanggal dari [waktu], mis. 2026-12-03.
String tanggalKeTeks(DateTime waktu) {
  final tahun = waktu.year.toString().padLeft(4, '0');
  return '$tahun-${_duaDigit(waktu.month)}-${_duaDigit(waktu.day)}';
}

/// Mengubah teks `YYYY-MM-DD` menjadi DateTime UTC tengah malam.
/// Dipakai UTC agar menambah satu hari selalu tepat 24 jam.
DateTime teksKeTanggal(String teks) {
  final bagian = teks.split('-');
  return DateTime.utc(
    int.parse(bagian[0]),
    int.parse(bagian[1]),
    int.parse(bagian[2]),
  );
}

/// Menggeser tanggal teks sejumlah [hari] (boleh negatif).
String geserTanggal(String tanggal, int hari) {
  return tanggalKeTeks(teksKeTanggal(tanggal).add(Duration(days: hari)));
}

/// Menyusun teks `HH:MM` dari angka jam dan menit.
String jamKeTeks(int jam, int menit) => '${_duaDigit(jam)}:${_duaDigit(menit)}';

final _polaJam = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

/// Benar bila [teks] berbentuk `HH:MM` dengan jam 00-23 dan menit 00-59.
bool jamValid(String teks) => _polaJam.hasMatch(teks);

/// Mengubah teks `HH:MM` menjadi lama waktu sejak tengah malam.
Duration teksKeJam(String teks) {
  final bagian = teks.split(':');
  return Duration(hours: int.parse(bagian[0]), minutes: int.parse(bagian[1]));
}
