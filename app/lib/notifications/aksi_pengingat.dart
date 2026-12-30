import 'package:flutter/foundation.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/local/jadwal_repository.dart';
import '../data/local/log_minum_repository.dart';
import 'layanan_notifikasi.dart';
import 'payload_pengingat.dart';
import 'rencana_pengingat.dart';

/// Lama tunda (15 menit).
const lamaTunda = Duration(minutes: 15);

/// Logika tombol Sudah minum dan Tunda. Dipakai dari
/// notifikasi (isolate latar belakang) dan dari Beranda, sehingga
/// aturannya sama di kedua tempat. Tidak menyentuh plugin secara langsung,
/// jadi bisa diuji dengan layanan palsu.
class AksiPengingat {
  AksiPengingat({
    required this._logMinum,
    required this._jadwal,
    required this._layanan,
    required this._waktuSekarang,
    this.jedaUlang = const Duration(seconds: 2),
  });

  final LogMinumRepository _logMinum;
  final JadwalRepository _jadwal;
  final LayananNotifikasi _layanan;
  final DateTime Function() _waktuSekarang;

  /// Jeda sebelum mencoba lagi bila penyimpanan gagal.
  final Duration jedaUlang;

  /// Mencatat "Sudah minum" lalu menutup sisa notifikasi kejadian itu
  /// (tunda yang menunggu atau pengingat yang masih tampil).
  /// Mengembalikan `false` bila kejadian ini sudah punya log; log lama
  /// tidak diubah.
  Future<bool> sudahMinum(PayloadPengingat kejadian) async {
    // Urutan aman: log disimpan dulu. Bila penutupan notifikasi gagal,
    // catatan tetap ada dan sisa notifikasi dibersihkan saat aplikasi
    // dibuka (PenjadwalPengingat).
    final tercatat = await _logMinum.catatDiminum(
      jadwalId: kejadian.jadwalId,
      tanggalTerjadwal: kejadian.tanggal,
    );
    await _tutupNotifikasiKejadian(kejadian);
    return tercatat;
  }

  /// Menutup notifikasi tunda dan pengingat asli satu kejadian. Galat
  /// hanya dicatat, karena log sudah tersimpan dan tidak boleh dianggap
  /// gagal hanya karena notifikasi tidak bisa ditutup.
  Future<void> _tutupNotifikasiKejadian(PayloadPengingat kejadian) async {
    try {
      final nomor = await _jadwal.nomorJadwal(kejadian.jadwalId);
      if (nomor == null) return;
      await _layanan.batalkanNotifikasi(
        idNotifikasiKejadian(nomor, kejadian.tanggal),
      );
    } catch (galat) {
      debugPrint('Menutup notifikasi gagal: $galat');
    }
  }

  /// Menunda notifikasi [idNotifikasi] (pengingat asli atau tunda
  /// sebelumnya) selama [lamaTunda].
  Future<HasilTunda> tunda(PayloadPengingat kejadian, int idNotifikasi) async {
    final hasil = await _logMinum.tundaDariNotifikasi(
      jadwalId: kejadian.jadwalId,
      tanggalTerjadwal: kejadian.tanggal,
      ke: kejadian.ke,
      jadwalkan: (jumlahBaru) => _layanan.jadwalkanTunda(
        id: idTunda(idNotifikasi),
        waktu: tz.TZDateTime.from(_waktuSekarang(), tz.UTC).add(lamaTunda),
        payload: PayloadPengingat(
          jadwalId: kejadian.jadwalId,
          tanggal: kejadian.tanggal,
          ke: jumlahBaru,
        ),
        bolehTundaLagi: jumlahBaru < _logMinum.batasTunda,
      ),
    );
    // Kejadian sudah dicatat di tempat lain: pastikan tidak ada tunda tersisa.
    if (hasil == HasilTunda.sudahDicatat) {
      await _tutupNotifikasiKejadian(kejadian);
    }
    return hasil;
  }

  /// Menangani tombol notifikasi dengan ID aksi [idAksi]. Bila gagal,
  /// dicoba sekali lagi. Bila tetap gagal, pengguna diberi tahu lewat
  /// notifikasi dan tidak ada data setengah tersimpan (transaksi).
  /// Mengembalikan `true` bila berhasil.
  Future<bool> tanganiTombol({
    required String idAksi,
    required PayloadPengingat kejadian,
    required int idNotifikasi,
  }) async {
    Future<void> jalankan() async {
      switch (idAksi) {
        case idAksiSudahMinum:
          await sudahMinum(kejadian);
        case idAksiTunda:
          await tunda(kejadian, idNotifikasi);
      }
    }

    for (var percobaan = 1; percobaan <= 2; percobaan++) {
      try {
        await jalankan();
        return true;
      } catch (galat) {
        // Pesan galat tidak memuat data pengguna.
        debugPrint('Aksi $idAksi gagal (percobaan $percobaan): $galat');
        if (percobaan == 1) await Future<void>.delayed(jedaUlang);
      }
    }
    await _layanan.tampilkanGagalSimpan(idNotifikasi.abs());
    return false;
  }
}
