import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/teks.dart';
import '../core/tema.dart' show WarnaSiputri;
import 'payload_pengingat.dart';
import 'rencana_pengingat.dart';

/// ID tombol aksi di notifikasi. Dikirim balik ke penangan saat ditekan.
const idAksiSudahMinum = 'sudah_minum';
const idAksiTunda = 'tunda';

/// Keadaan izin yang menentukan apakah pengingat bisa berbunyi.
class IzinPengingat {
  const IzinPengingat({required this.notifikasi, required this.alarmTepat});

  /// Notifikasi boleh tampil (Android 13 ke atas perlu izin pengguna).
  final bool notifikasi;

  /// Alarm tepat waktu diizinkan. Bila tidak, pengingat tetap dijadwalkan
  /// tetapi Android boleh menundanya beberapa menit.
  final bool alarmTepat;
}

/// Pintu ke notifikasi sistem. Dibuat sebagai antarmuka agar tes bisa
/// memakai versi palsu tanpa plugin Android.
abstract class LayananNotifikasi {
  Future<void> siapkan();
  Future<IzinPengingat> periksaIzin();

  /// Menampilkan permintaan izin notifikasi dari Android.
  /// Mengembalikan keadaan izin sesudahnya.
  Future<IzinPengingat> mintaIzinNotifikasi();

  /// Membuka halaman setelan notifikasi aplikasi ini.
  Future<void> bukaSetelanNotifikasi();

  /// Membuka halaman setelan "Alarm & pengingat" (Android 12 ke atas).
  Future<void> mintaIzinAlarmTepat();

  /// Mengganti semua pengingat terjadwal dengan [rencana].
  /// Notifikasi tunda yang menunggu (ID negatif) dipertahankan bila
  /// [tundaMasihBerlaku] bernilai benar untuk payload-nya.
  Future<void> gantiSemuaPengingat(
    List<RencanaPengingat> rencana, {
    required bool Function(PayloadPengingat tunda) tundaMasihBerlaku,
  });

  /// Menjadwalkan notifikasi tunda. Bila [bolehTundaLagi] salah,
  /// notifikasi itu hanya punya tombol Sudah minum.
  Future<void> jadwalkanTunda({
    required int id,
    required tz.TZDateTime waktu,
    required PayloadPengingat payload,
    required bool bolehTundaLagi,
  });

  /// Untuk setiap ID di [ids]: menutup notifikasi yang sedang tampil dan
  /// membatalkan yang masih terjadwal. ID yang tidak punya notifikasi
  /// diabaikan. ID satu kejadian dari `idNotifikasiKejadian`.
  Future<void> batalkanNotifikasi(List<int> ids);

  /// ID semua notifikasi aplikasi ini yang sedang tampil di HP.
  Future<List<int>> idNotifikasiTampil();

  /// Pemberitahuan bahwa catatan dari tombol notifikasi gagal disimpan.
  Future<void> tampilkanGagalSimpan(int id);

  /// Notifikasi uji setelah [jeda]. Hanya dipakai di mode debug.
  Future<void> jadwalkanUji(Duration jeda);
}

/// Pelaksanaan [LayananNotifikasi] dengan flutter_local_notifications.
class LayananNotifikasiAndroid implements LayananNotifikasi {
  LayananNotifikasiAndroid({
    FlutterLocalNotificationsPlugin? plugin,
    this.penanganLatar,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  /// Fungsi tingkat atas yang menangani tombol aksi di isolate latar
  /// belakang. Lihat `penangan_aksi.dart`.
  final DidReceiveBackgroundNotificationResponseCallback? penanganLatar;

  static const _idSaluran = 'pengingat_minum';
  // Siluet putih ikon SIPUTRI (res/drawable-*/ic_stat_siputri.png).
  // Android hanya memakai bentuknya; warnanya diberi lewat [_warnaAksen].
  static const _ikon = 'ic_stat_siputri';
  static const _warnaAksen = WarnaSiputri.berry;

  /// Saluran notifikasi: nama dan keterangannya tampil di setelan Android.
  static const _saluran = AndroidNotificationChannel(
    _idSaluran,
    Teks.saluranNama,
    description: Teks.saluranKeterangan,
    importance: Importance.high,
  );

  // Tombol tidak membuka aplikasi (showsUserInterface: false), jadi
  // ditangani di latar belakang. Notifikasi ditutup saat tombol ditekan.
  static const _tombolSudahMinum = AndroidNotificationAction(
    idAksiSudahMinum,
    Teks.sudahMinum,
  );
  static const _tombolTunda = AndroidNotificationAction(
    idAksiTunda,
    Teks.tunda15Menit,
  );

  static NotificationDetails _rincian({
    List<AndroidNotificationAction> tombol = const [],
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _idSaluran,
        Teks.saluranNama,
        channelDescription: Teks.saluranKeterangan,
        icon: _ikon,
        color: _warnaAksen,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        actions: tombol,
      ),
    );
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<void> siapkan() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        // Siluet putih di res/drawable-*/ic_stat_siputri.png.
        android: AndroidInitializationSettings(_ikon),
      ),
      onDidReceiveBackgroundNotificationResponse: penanganLatar,
    );
    await _android?.createNotificationChannel(_saluran);
  }

  @override
  Future<IzinPengingat> periksaIzin() async {
    final android = _android;
    return IzinPengingat(
      notifikasi: await android?.areNotificationsEnabled() ?? false,
      alarmTepat: await android?.canScheduleExactNotifications() ?? false,
    );
  }

  @override
  Future<IzinPengingat> mintaIzinNotifikasi() async {
    await _android?.requestNotificationsPermission();
    return periksaIzin();
  }

  @override
  Future<void> bukaSetelanNotifikasi() async {
    await _android?.openAppNotificationSettings();
  }

  @override
  Future<void> mintaIzinAlarmTepat() async {
    await _android?.requestExactAlarmsPermission();
  }

  @override
  Future<void> gantiSemuaPengingat(
    List<RencanaPengingat> rencana, {
    required bool Function(PayloadPengingat tunda) tundaMasihBerlaku,
  }) async {
    // Batalkan pengingat terjadwal, kecuali notifikasi uji dan tunda yang
    // masih berlaku. Yang sedang tampil diurus PenjadwalPengingat.
    final tertunda = await _plugin.pendingNotificationRequests();
    for (final p in tertunda) {
      if (p.id == idNotifikasiUji) continue;
      if (p.id < 0) {
        final tunda = PayloadPengingat.dariTeks(p.payload);
        if (tunda != null && tundaMasihBerlaku(tunda)) continue;
      }
      await _plugin.cancel(id: p.id);
    }

    final mode = await _modeJadwal();
    for (final r in rencana) {
      await _jadwalkan(
        id: r.id,
        waktu: r.waktu,
        mode: mode,
        payload: r.payload,
        tombol: const [_tombolSudahMinum, _tombolTunda],
      );
    }
  }

  @override
  Future<void> jadwalkanTunda({
    required int id,
    required tz.TZDateTime waktu,
    required PayloadPengingat payload,
    required bool bolehTundaLagi,
  }) async {
    await _jadwalkan(
      id: id,
      waktu: waktu,
      mode: await _modeJadwal(),
      payload: payload,
      tombol: bolehTundaLagi
          ? const [_tombolSudahMinum, _tombolTunda]
          : const [_tombolSudahMinum],
    );
  }

  @override
  Future<void> batalkanNotifikasi(List<int> ids) async {
    // cancel() menutup notifikasi yang tampil sekaligus membatalkan
    // alarmnya. ID dihitung, tidak dicari lewat payload, karena di Android
    // getActiveNotifications() tidak mengembalikan payload.
    for (final id in ids) {
      await _plugin.cancel(id: id);
    }
  }

  @override
  Future<List<int>> idNotifikasiTampil() async {
    final tampil = await _plugin.getActiveNotifications();
    return [for (final n in tampil) ?n.id];
  }

  @override
  Future<void> tampilkanGagalSimpan(int id) async {
    // Tanpa tombol: mengetuknya membuka aplikasi untuk mencatat di Beranda.
    await _plugin.show(
      id: id,
      title: Teks.gagalSimpanJudul,
      body: Teks.gagalSimpanIsi,
      notificationDetails: _rincian(),
    );
  }

  @override
  Future<void> jadwalkanUji(Duration jeda) async {
    await _jadwalkan(
      id: idNotifikasiUji,
      waktu: tz.TZDateTime.now(tz.UTC).add(jeda),
      mode: await _modeJadwal(),
    );
  }

  /// Alarm tepat bila diizinkan, selain itu alarm tidak tepat agar
  /// pengingat tetap berbunyi walau mungkin terlambat beberapa menit.
  Future<AndroidScheduleMode> _modeJadwal() async {
    final tepat = await _android?.canScheduleExactNotifications() ?? false;
    return tepat
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  Future<void> _jadwalkan({
    required int id,
    required tz.TZDateTime waktu,
    required AndroidScheduleMode mode,
    PayloadPengingat? payload,
    List<AndroidNotificationAction> tombol = const [],
  }) {
    // Isi notifikasi sengaja umum, tanpa data pribadi atau kesehatan.
    return _plugin.zonedSchedule(
      id: id,
      title: Teks.notifikasiJudul,
      body: Teks.notifikasiIsi,
      scheduledDate: waktu,
      notificationDetails: _rincian(tombol: tombol),
      androidScheduleMode: mode,
      payload: payload?.keTeks(),
    );
  }
}
