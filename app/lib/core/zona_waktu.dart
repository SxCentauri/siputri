import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as data_zona;
import 'package:timezone/timezone.dart' as tz;

import 'format_waktu.dart';

// Perhitungan waktu menurut zona waktu jadwal.
// Jam di HP bisa berbeda zona dengan jadwal, jadi "hari ini" dan jam tampil
// selalu dihitung lewat fungsi di berkas ini.

/// Dipakai bila zona HP atau zona jadwal tidak dikenali.
const zonaCadangan = 'Asia/Jakarta';

var _dataSiap = false;

/// Memuat data zona waktu (IANA). Aman dipanggil berkali-kali.
void siapkanDataZonaWaktu() {
  if (_dataSiap) return;
  data_zona.initializeTimeZones();
  _dataSiap = true;
}

/// Lokasi zona dari namanya, mis. `Asia/Makassar`.
/// Nama yang tidak dikenal memakai [zonaCadangan].
tz.Location lokasiZona(String nama) {
  siapkanDataZonaWaktu();
  try {
    return tz.getLocation(nama);
  } on tz.LocationNotFoundException {
    return tz.getLocation(zonaCadangan);
  }
}

/// Saat [saat] dilihat dengan jam dinding zona [zona].
tz.TZDateTime waktuDiZona(DateTime saat, String zona) {
  return tz.TZDateTime.from(saat, lokasiZona(zona));
}

/// Tanggal `YYYY-MM-DD` pada zona [zona] saat [saat].
String hariIniDiZona(DateTime saat, String zona) {
  return tanggalKeTeks(waktuDiZona(saat, zona));
}

/// Saat tepat sebuah kejadian: [tanggal] `YYYY-MM-DD` dan [jam] `HH:MM`
/// pada zona [zona].
tz.TZDateTime waktuKejadian(String tanggal, String jam, String zona) {
  final hari = teksKeTanggal(tanggal);
  final lamaJam = teksKeJam(jam);
  return tz.TZDateTime(
    lokasiZona(zona),
    hari.year,
    hari.month,
    hari.day,
    lamaJam.inHours,
    lamaJam.inMinutes % 60,
  );
}

/// Nama zona waktu HP, mis. `Asia/Jakarta`. Memakai [zonaCadangan]
/// bila tidak terbaca atau tidak dikenal.
Future<String> ambilZonaPerangkat() async {
  try {
    final info = await FlutterTimezone.getLocalTimezone();
    siapkanDataZonaWaktu();
    tz.getLocation(info.identifier);
    return info.identifier;
  } catch (_) {
    return zonaCadangan;
  }
}
