import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/bahasa.dart';
import 'package:siputri/core/tema.dart';
import 'package:siputri/data/local/data_provider.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/remote/api_provider.dart';
import 'package:siputri/features/panduan/gerbang_panduan.dart';
import 'package:siputri/notifications/layanan_notifikasi.dart';
import 'package:siputri/notifications/pengingat_provider.dart';

import 'data/remote/server_palsu.dart';
import 'notifications/layanan_palsu.dart';

/// Database di memori untuk tes. Stream ditutup langsung saat database
/// ditutup, agar tes widget tidak meninggalkan timer yang masih berjalan.
AppDatabase buatDatabaseTes() {
  return AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ),
  );
}

/// Waktu tetap untuk tes: 10 Desember 2026 pukul 09:00 WIB.
final waktuTes = DateTime.utc(2026, 12, 10, 2, 0);

/// Override standar untuk tes widget: database [db], waktu tetap
/// ([waktu], bawaannya [waktuTes]) atau jam yang bisa dimajukan tes ([jam]),
/// layanan notifikasi palsu, dan klien API
/// yang tersambung ke [server] palsu. Bila [masuk], sesi sudah tersimpan
/// seperti setelah responden masuk sebelumnya. Panduan pengguna baru dilewati
/// agar tes langsung ke Beranda, kecuali [panduan] true.
List<Override> overrideTes(
  AppDatabase db,
  LayananNotifikasi layanan, {
  DateTime? waktu,
  DateTime Function()? jam,
  ServerPalsu? server,
  bool masuk = true,
  bool panduan = false,
  PenyimpananTokenMemori? penyimpananTersimpan,
}) {
  final srv = server ?? ServerPalsu(jedaSegarkan: Duration.zero);
  final penyimpanan = penyimpananTersimpan ?? PenyimpananTokenMemori();
  if (masuk) {
    final sesi = srv.buatSesi();
    penyimpanan.refreshToken = sesi.refreshToken;
    penyimpanan.pengguna = sesi.pengguna;
  }
  return [
    databaseProvider.overrideWithValue(db),
    if (!panduan) giliranPanduanProvider.overrideWithValue((_) async => false),
    waktuSekarangProvider.overrideWithValue(jam ?? () => waktu ?? waktuTes),
    layananNotifikasiProvider.overrideWithValue(layanan),
    penyimpananTokenProvider.overrideWithValue(penyimpanan),
    klienApiProvider.overrideWith((ref) => srv.buatKlien(penyimpanan)),
  ];
}

/// Memasang [halaman] dengan tema SIPUTRI, database [db], dan waktu tetap.
Future<void> pasangHalaman(
  WidgetTester tester,
  AppDatabase db,
  Widget halaman, {
  LayananNotifikasi? layanan,
  DateTime? waktu,
  DateTime Function()? jam,
  bool tungguSelesai = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrideTes(
        db,
        layanan ?? LayananNotifikasiPalsu(),
        waktu: waktu,
        jam: jam,
      ),
      child: MaterialApp(
        theme: buatTemaSiputri(),
        locale: bahasaAplikasi,
        supportedLocales: bahasaDidukung,
        localizationsDelegates: delegasiBahasa,
        home: halaman,
      ),
    ),
  );
  // Tanpa menunggu, tes bisa memeriksa bingkai pertama (mis. animasi).
  if (tungguSelesai) await tester.pumpAndSettle();
}

/// Membongkar tampilan lalu menutup database, berurutan,
/// agar stream yang masih didengarkan tidak menulis ke database yang tertutup.
Future<void> bongkar(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox());
  await db.close();
}

/// Menyisipkan periode haid akun tes langsung ke tabel, seperti data dari
/// server. [dicatat] adalah saat "Saya sedang haid" ditekan; tanggal WIB-nya
/// menjadi tanggal pencatatan.
Future<void> sisipkanHaidTes(
  AppDatabase db, {
  required String mulai,
  String? selesai,
  required DateTime dicatat,
}) {
  return db
      .into(db.periodeHaid)
      .insert(
        PeriodeHaidCompanion.insert(
          id: 'haid-$mulai',
          penggunaId: penggunaTes.id,
          mulai: mulai,
          selesai: Value(selesai),
          dibuatPada: dicatat,
          diperbaruiPada: dicatat,
        ),
      );
}
