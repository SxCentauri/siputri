import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/konfigurasi.dart';
import '../core/zona_waktu.dart';
import '../data/local/database.dart';
import '../data/local/jadwal_repository.dart';
import '../data/local/log_minum_repository.dart';
import '../data/remote/api_provider.dart';
import '../data/remote/klien_api.dart';
import '../data/remote/kunci_penyegaran.dart';
import '../data/remote/penyimpanan_token.dart';
import '../data/sync/pengirim_latar.dart';
import 'aksi_pengingat.dart';
import 'layanan_notifikasi.dart';
import 'payload_pengingat.dart';

// Penanganan tombol notifikasi di isolate latar belakang.
// Plugin menjalankan fungsi di berkas ini di Flutter engine terpisah, baik
// saat aplikasi tertutup maupun terbuka. Engine itu tidak berbagi memori
// dengan aplikasi, jadi semua yang dibutuhkan disiapkan sendiri di sini.

/// Nama port untuk mengabari isolate utama bahwa data berubah.
/// Pesannya hanya port balasan, karena antar-engine hanya bisa mengirim data
/// sederhana. Jawabannya membuktikan aplikasi benar-benar masih hidup.
const namaPortDataBerubah = 'siputri_data_berubah';

/// Koneksi database milik isolate latar belakang. Dibuka sekali lalu dipakai
/// ulang, karena engine latar belakang tetap hidup setelah aksi pertama.
AppDatabase? _db;
LayananNotifikasiAndroid? _layanan;

/// Aksi diproses satu per satu agar dua tekanan cepat tidak berjalan bersamaan.
Future<void> _antrean = Future.value();

/// Pengiriman juga satu per satu, tetapi terpisah dari [_antrean]: menunggu
/// jaringan tidak boleh menahan penyimpanan tekanan tombol berikutnya.
Future<void> _pengiriman = Future.value();

/// Titik masuk dari plugin. Wajib fungsi tingkat atas dengan anotasi ini
/// agar tidak dibuang saat build rilis.
@pragma('vm:entry-point')
void tanganiAksiLatar(NotificationResponse respons) {
  _antrean = _antrean.then((_) => _tangani(respons)).catchError((Object _) {});
}

Future<void> _tangani(NotificationResponse respons) async {
  final kejadian = PayloadPengingat.dariTeks(respons.payload);
  final idAksi = respons.actionId;
  final idNotifikasi = respons.id;
  if (kejadian == null || idAksi == null || idNotifikasi == null) return;

  // Plugin Dart (mis. path_provider untuk lokasi database) dan data zona
  // waktu belum terdaftar di engine baru ini.
  DartPluginRegistrant.ensureInitialized();
  siapkanDataZonaWaktu();

  final layanan = _layanan ??= await _siapkanLayanan();
  final db = _db ??= AppDatabase.bawaan();

  final berhasil =
      await AksiPengingat(
        logMinum: LogMinumRepository(db),
        jadwal: JadwalRepository(db),
        layanan: layanan,
        waktuSekarang: DateTime.now,
      ).tanganiTombol(
        idAksi: idAksi,
        kejadian: kejadian,
        idNotifikasi: idNotifikasi,
      );
  if (berhasil) {
    _pengiriman = _pengiriman
        .then(
          (_) => teruskanPerubahan(
            kabari: kabariAplikasi,
            kirim: () => _kirimSekali(db),
          ),
        )
        .catchError((Object _) {});
  }
}

/// Setelah aksi tersimpan: bila aplikasi masih hidup, aplikasi yang
/// mengirim lewat jeda 2 detiknya, agar tidak ada dua pengirim. Bila
/// tertutup, dikirim sekali dari sini.
Future<void> teruskanPerubahan({
  required Future<bool> Function() kabari,
  required Future<void> Function() kirim,
}) async {
  if (await kabari()) return;
  await kirim();
  // Aplikasi bisa dibuka selagi mengirim: minta tampilannya membaca ulang.
  await kabari();
}

Future<void> _kirimSekali(AppDatabase db) async {
  final dio = buatDio();
  try {
    await kirimSekaliDariLatar(
      db: db,
      // Klien baru setiap kali: akun yang masuk bisa sudah berganti sejak
      // tombol terakhir ditekan.
      klien: KlienApi(
        dio: dio,
        penyimpanan: PenyimpananTokenAman.latar(),
        alamatSah: alamatApi != null,
        bolehAkhiriSesi: false,
      ),
      waktuSekarang: DateTime.now,
      zonaPerangkat: await ambilZonaPerangkat(),
    );
  } finally {
    dio.close();
  }
}

Future<LayananNotifikasiAndroid> _siapkanLayanan() async {
  // Penangan yang sama didaftarkan lagi agar pendaftaran tidak hilang.
  final layanan = LayananNotifikasiAndroid(penanganLatar: tanganiAksiLatar);
  await layanan.siapkan();
  return layanan;
}

/// Bila aplikasi masih hidup, minta tampilannya membaca ulang data dan
/// mengirimnya. `false` bila aplikasi tertutup: port tidak ada, atau tersisa
/// dari layar yang sudah ditutup sehingga tidak menjawab.
Future<bool> kabariAplikasi({
  Duration batas = const Duration(seconds: 1),
}) async {
  final port = IsolateNameServer.lookupPortByName(namaPortDataBerubah);
  return port != null && await portMenjawab(port, batas);
}

/// Dipakai isolate utama: mendengarkan kabar dari isolate latar belakang.
/// Mengembalikan port yang harus ditutup saat aplikasi berhenti.
ReceivePort dengarkanDataBerubah(void Function() saatBerubah) {
  final port = ReceivePort();
  // Hapus pendaftaran lama (mis. sisa sebelum hot restart).
  IsolateNameServer.removePortNameMapping(namaPortDataBerubah);
  IsolateNameServer.registerPortWithName(port.sendPort, namaPortDataBerubah);
  port.listen((pengirim) {
    if (pengirim is SendPort) pengirim.send(true);
    saatBerubah();
  });
  return port;
}

/// Pasangan [dengarkanDataBerubah].
void berhentiMendengarkan(ReceivePort port) {
  IsolateNameServer.removePortNameMapping(namaPortDataBerubah);
  port.close();
}
