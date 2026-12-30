import '../core/status_kejadian.dart';

final _polaTanggal = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Isi tersembunyi sebuah notifikasi pengingat. Hanya ID jadwal,
/// tanggal kejadian, dan sudah berapa kali ditunda. Tanpa data pribadi.
class PayloadPengingat {
  const PayloadPengingat({
    required this.jadwalId,
    required this.tanggal,
    this.ke = 0,
  });

  final String jadwalId;

  /// `YYYY-MM-DD`
  final String tanggal;

  /// Jumlah tunda yang sudah terjadi saat notifikasi ini tampil.
  /// 0 untuk pengingat asli.
  final int ke;

  String get kunci => kunciKejadian(jadwalId, tanggal);

  /// Bentuk teks: `jadwal_id|tanggal|ke`.
  String keTeks() => '$jadwalId|$tanggal|$ke';

  /// Membaca payload. Mengembalikan null bila bentuknya tidak dikenal,
  /// mis. notifikasi uji yang tidak punya payload.
  static PayloadPengingat? dariTeks(String? teks) {
    final bagian = teks?.split('|');
    if (bagian == null || bagian.length != 3) return null;
    final ke = int.tryParse(bagian[2]);
    if (bagian[0].isEmpty || ke == null || ke < 0) return null;
    if (!_polaTanggal.hasMatch(bagian[1])) return null;
    return PayloadPengingat(jadwalId: bagian[0], tanggal: bagian[1], ke: ke);
  }
}

/// ID notifikasi tunda: negatif dari ID pengingat aslinya, agar
/// satu kejadian paling banyak punya satu tunda yang menunggu.
int idTunda(int idNotifikasi) => -idNotifikasi.abs();
