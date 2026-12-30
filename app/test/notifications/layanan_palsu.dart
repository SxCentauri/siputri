import 'package:siputri/notifications/layanan_notifikasi.dart';
import 'package:siputri/notifications/payload_pengingat.dart';
import 'package:siputri/notifications/rencana_pengingat.dart';
import 'package:timezone/timezone.dart' as tz;

/// Notifikasi tunda yang dijadwalkan lewat layanan palsu.
class TundaTerjadwal {
  TundaTerjadwal(this.id, this.waktu, this.payload, this.bolehTundaLagi);

  final int id;
  final tz.TZDateTime waktu;
  final PayloadPengingat payload;
  final bool bolehTundaLagi;
}

/// Pengganti layanan notifikasi untuk tes. Mencatat panggilan,
/// tanpa menyentuh plugin Android.
class LayananNotifikasiPalsu implements LayananNotifikasi {
  LayananNotifikasiPalsu({
    this.notifikasi = true,
    this.alarmTepat = true,
    this.izinkanSaatDiminta = true,
  });

  bool notifikasi;
  bool alarmTepat;

  /// Jawaban pengguna saat dialog izin Android muncul.
  bool izinkanSaatDiminta;

  /// Bila diisi, [jadwalkanTunda] melempar galat ini (meniru plugin gagal).
  Object? galatTunda;

  /// Bila diisi, [batalkanNotifikasi] melempar galat ini.
  Object? galatBatal;

  /// ID notifikasi yang sedang tampil di HP (diisi oleh tes).
  final Set<int> tampil = {};

  final List<List<RencanaPengingat>> riwayatGanti = [];
  final List<bool Function(PayloadPengingat)> riwayatSaringTunda = [];
  final List<TundaTerjadwal> tunda = [];
  final List<int> idDibatalkan = [];
  final List<int> gagalSimpan = [];
  int jumlahMintaIzin = 0;
  int jumlahBukaSetelan = 0;
  int jumlahMintaAlarmTepat = 0;
  final List<Duration> ujiDijadwalkan = [];

  List<RencanaPengingat> get terakhir => riwayatGanti.last;

  @override
  Future<void> siapkan() async {}

  @override
  Future<IzinPengingat> periksaIzin() async =>
      IzinPengingat(notifikasi: notifikasi, alarmTepat: alarmTepat);

  @override
  Future<IzinPengingat> mintaIzinNotifikasi() async {
    jumlahMintaIzin++;
    if (izinkanSaatDiminta) notifikasi = true;
    return periksaIzin();
  }

  @override
  Future<void> bukaSetelanNotifikasi() async => jumlahBukaSetelan++;

  @override
  Future<void> mintaIzinAlarmTepat() async => jumlahMintaAlarmTepat++;

  @override
  Future<void> gantiSemuaPengingat(
    List<RencanaPengingat> rencana, {
    required bool Function(PayloadPengingat tunda) tundaMasihBerlaku,
  }) async {
    riwayatGanti.add(List.of(rencana));
    riwayatSaringTunda.add(tundaMasihBerlaku);
  }

  @override
  Future<void> jadwalkanTunda({
    required int id,
    required tz.TZDateTime waktu,
    required PayloadPengingat payload,
    required bool bolehTundaLagi,
  }) async {
    final galat = galatTunda;
    if (galat != null) throw galat;
    tunda.add(TundaTerjadwal(id, waktu, payload, bolehTundaLagi));
  }

  @override
  Future<void> batalkanNotifikasi(List<int> ids) async {
    final galat = galatBatal;
    if (galat != null) throw galat;
    idDibatalkan.addAll(ids);
    // Seperti cancel() di Android: menutup yang tampil dan yang terjadwal.
    tampil.removeAll(ids);
    tunda.removeWhere((t) => ids.contains(t.id));
  }

  @override
  Future<List<int>> idNotifikasiTampil() async => tampil.toList();

  @override
  Future<void> tampilkanGagalSimpan(int id) async => gagalSimpan.add(id);

  @override
  Future<void> jadwalkanUji(Duration jeda) async => ujiDijadwalkan.add(jeda);
}
