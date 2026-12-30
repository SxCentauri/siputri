import 'package:flutter/foundation.dart';

import '../local/database.dart';
import '../remote/kesalahan_api.dart';
import '../remote/klien_api.dart';
import 'layanan_sinkron.dart';

/// Mengirim antrean SATU kali dari isolate tombol notifikasi, saat aplikasi
/// tertutup. Tidak ada pewaktu dan tidak ada pengulangan: bila gagal,
/// data tetap di antrean dan dikirim aplikasi saat dibuka.
///
/// [klien] harus dibuat dengan `bolehAkhiriSesi: false`, agar kegagalan di
/// sini tidak pernah mengeluarkan pengguna.
Future<bool> kirimSekaliDariLatar({
  required AppDatabase db,
  required KlienApi klien,
  required DateTime Function() waktuSekarang,
  required String zonaPerangkat,
}) async {
  try {
    // Sudah keluar dari akun: tidak ada yang boleh dikirim.
    if (await klien.sesiTersimpan() == null) return false;
    await LayananSinkron(
      db,
      klien,
      waktuSekarang: waktuSekarang,
      zonaPerangkat: zonaPerangkat,
    ).sinkron();
    return true;
  } on KesalahanApi {
    return false;
  } catch (galat) {
    // Hanya jenisnya: pesan galat bisa memuat isi data.
    debugPrint('Kirim dari notifikasi gagal: ${galat.runtimeType}');
    return false;
  }
}
