import 'dart:async';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/bahasa.dart';
import 'core/koneksi_hp.dart';
import 'core/tema.dart';
import 'core/teks.dart';
import 'core/zona_waktu.dart';
import 'data/local/data_provider.dart';
import 'data/sync/sinkron_provider.dart';
import 'features/auth/gerbang_sesi.dart';
import 'features/auth/sesi_provider.dart';
import 'features/haid/haid_provider.dart';
import 'features/jadwal/jadwal_provider.dart';
import 'notifications/layanan_notifikasi.dart' show LayananNotifikasiAndroid;
import 'notifications/penangan_aksi.dart';
import 'notifications/pengingat_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Data zona waktu dan zona HP dibutuhkan sebelum jadwal apa pun dihitung.
  siapkanDataZonaWaktu();
  final zona = await ambilZonaPerangkat();

  // Tombol di notifikasi ditangani tanganiAksiLatar di latar belakang.
  final layanan = LayananNotifikasiAndroid(penanganLatar: tanganiAksiLatar);
  await layanan.siapkan();

  // ProviderScope menyimpan semua provider Riverpod untuk seluruh aplikasi.
  runApp(
    ProviderScope(
      overrides: [
        zonaPerangkatProvider.overrideWithValue(zona),
        layananNotifikasiProvider.overrideWithValue(layanan),
        aliranKoneksiProvider.overrideWithValue(pantauKoneksiAndroid()),
      ],
      child: const SiputriApp(),
    ),
  );
}

class SiputriApp extends ConsumerStatefulWidget {
  const SiputriApp({super.key});

  @override
  ConsumerState<SiputriApp> createState() => _SiputriAppState();
}

class _SiputriAppState extends ConsumerState<SiputriApp> {
  late final AppLifecycleListener _pendengarSiklus;
  late final ReceivePort _portDataBerubah;
  final _kunciNavigator = GlobalKey<NavigatorState>();
  Timer? _sinkronBerkala;
  StreamSubscription<bool>? _langgananKoneksi;

  @override
  void initState() {
    super.initState();

    // Jadwal berubah (termasuk saat pertama dibaca ketika aplikasi dibuka):
    // susun ulang pengingat 14 hari ke depan.
    ref.listenManual(jadwalAktifProvider, (_, berikutnya) {
      if (berikutnya.hasValue) _jadwalkanUlang();
    }, fireImmediately: true);

    // Haid mulai, selesai, atau dihapus: pengingat harian saat haid dan
    // mingguan di luar haid disusun ulang.
    ref.listenManual(riwayatHaidProvider, (sebelum, berikutnya) {
      if (sebelum?.hasValue == true && berikutnya.hasValue) _jadwalkanUlang();
    });

    // Masuk atau keluar (termasuk sesi berakhir): tutup halaman yang sedang
    // terbuka agar layar pertama (Beranda atau Masuk) langsung terlihat.
    ref.listenManual(sesiProvider, (sebelum, berikutnya) {
      final tadinyaMasuk = sebelum?.value != null;
      final sekarangMasuk = berikutnya.value != null;
      if (tadinyaMasuk != sekarangMasuk) {
        _kunciNavigator.currentState?.popUntil((rute) => rute.isFirst);
      }
      // Baru masuk, atau aplikasi dibuka dengan sesi tersimpan: sinkron.
      if (!tadinyaMasuk && sekarangMasuk) _pengendaliSinkron.sinkronOtomatis();
    });

    // Ada perubahan baru di antrean kirim (Sudah minum, jadwal, haid, atau
    // profil), termasuk perubahan pertama setelah antrean kosong: minta
    // sinkron dengan jeda agar tidak membanjiri server.
    ref.listenManual(idAntreanTerakhirProvider, (sebelum, berikutnya) {
      if (perluSinkronKarenaAntrean(sebelum, berikutnya)) {
        _pengendaliSinkron.mintaSinkron();
      }
    });

    // Berkala selama aplikasi terbuka di depan, hanya bila ada antrean.
    _sinkronBerkala = Timer.periodic(selangSinkronBerkala, (_) {
      final siklus = WidgetsBinding.instance.lifecycleState;
      if (siklus == AppLifecycleState.resumed) {
        unawaited(_pengendaliSinkron.kirimBerkala());
      }
    });

    // Koneksi internet kembali: kirim yang tertunda.
    _langgananKoneksi = ref
        .read(aliranKoneksiProvider)
        .listen((ada) => _pengendaliSinkron.saatKoneksiBerubah(ada));

    // Tombol notifikasi menulis lewat koneksi database lain, jadi
    // tampilan di sini tidak tahu ada perubahan sampai dikabari.
    _portDataBerubah = dengarkanDataBerubah(_bacaUlangData);

    // Kembali ke aplikasi: hari bisa sudah berganti, izin bisa sudah diubah
    // dari setelan HP, dan tombol notifikasi mungkin sudah ditekan.
    _pendengarSiklus = AppLifecycleListener(
      onResume: () {
        ref.read(izinPengingatProvider.notifier).segarkan();
        _bacaUlangData(kembaliKeDepan: true);
      },
      onHide: () => _pengendaliSinkron.kirimSebelumDitinggalkan(),
    );
  }

  @override
  void dispose() {
    _sinkronBerkala?.cancel();
    unawaited(_langgananKoneksi?.cancel());
    berhentiMendengarkan(_portDataBerubah);
    _pendengarSiklus.dispose();
    super.dispose();
  }

  PengendaliSinkron get _pengendaliSinkron =>
      ref.read(pengendaliSinkronProvider.notifier);

  /// Membaca ulang tabel yang bisa diubah oleh tombol notifikasi, lalu
  /// menyusun ulang pengingat dan meminta sinkron. Dipanggil saat aplikasi
  /// kembali ke depan dan setelah tombol Sudah minum atau Tunda di
  /// notifikasi ditekan.
  void _bacaUlangData({bool kembaliKeDepan = false}) {
    final db = ref.read(databaseProvider);
    db.markTablesUpdated([
      db.logMinum,
      db.tunda,
      db.antreanKirim,
      // Isolate notifikasi juga bisa sudah mengirim dan menerapkan balasan
      // server, termasuk waktu "Terakhir terkirim" di Profil.
      db.pengaturanSinkron,
      db.jadwal,
      db.periodeHaid,
      db.profilPengguna,
    ]);
    _jadwalkanUlang();
    _pengendaliSinkron.mintaSinkron(mulaiUlangJeda: kembaliKeDepan);
  }

  void _jadwalkanUlang() {
    unawaited(
      ref.read(penjadwalPengingatProvider).jadwalkanUlang().catchError((
        Object galat,
      ) {
        // Gagal menjadwalkan tidak boleh membuat aplikasi berhenti.
        // Pesan galat tidak memuat data pengguna.
        debugPrint('Gagal menjadwalkan pengingat: $galat');
        return 0;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _kunciNavigator,
      title: Teks.namaAplikasi,
      theme: buatTemaSiputri(),
      locale: bahasaAplikasi,
      supportedLocales: bahasaDidukung,
      localizationsDelegates: delegasiBahasa,
      debugShowCheckedModeBanner: false,
      home: const GerbangSesi(),
    );
  }
}
