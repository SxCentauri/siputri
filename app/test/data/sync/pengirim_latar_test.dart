import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/data/sync/pengirim_latar.dart';
import 'package:siputri/notifications/aksi_pengingat.dart';
import 'package:siputri/notifications/layanan_notifikasi.dart';
import 'package:siputri/notifications/payload_pengingat.dart';
import 'package:siputri/notifications/penangan_aksi.dart';

import '../../bantuan_tes.dart';
import '../../notifications/layanan_palsu.dart';
import '../remote/server_palsu.dart';
import 'server_sinkron_palsu.dart';

/// Tombol notifikasi saat aplikasi tertutup: simpan, lalu kirim
/// satu kali.
void main() {
  late AppDatabase db;
  late ServerPalsu server;
  late ServerSinkronPalsu sinkronServer;
  late PenyimpananTokenMemori penyimpanan;
  late PayloadPengingat kejadian;

  Future<bool> kirim() => kirimSekaliDariLatar(
    db: db,
    klien: server.buatKlien(penyimpanan, bolehAkhiriSesi: false),
    waktuSekarang: () => waktuTes,
    zonaPerangkat: 'Asia/Jakarta',
  );

  setUp(() async {
    db = buatDatabaseTes();
    sinkronServer = ServerSinkronPalsu();
    server = ServerPalsu(jedaSegarkan: Duration.zero)
      ..penanganSinkron = sinkronServer.tangani;
    penyimpanan = PenyimpananTokenMemori();
    final sesi = server.buatSesi();
    penyimpanan
      ..refreshToken = sesi.refreshToken
      ..pengguna = sesi.pengguna;
    final id = await JadwalRepository(
      db,
      waktuSekarang: () => waktuTes,
    ).buatJadwal(jam: '07:00', hariMinggu: 4);
    kejadian = PayloadPengingat(jadwalId: id, tanggal: '2026-12-10');
    // Jadwalnya sudah sampai di server sebelum tombol ditekan.
    await kirim();
    sinkronServer.permintaan.clear();
    server.jumlahSegarkan = 0;
  });

  tearDown(() => db.close());

  /// Menekan tombol seperti `tanganiAksiLatar`, tanpa plugin.
  Future<bool> tekan(String idAksi) async {
    final berhasil = await AksiPengingat(
      logMinum: LogMinumRepository(db, waktuSekarang: () => waktuTes),
      jadwal: JadwalRepository(db, waktuSekarang: () => waktuTes),
      layanan: LayananNotifikasiPalsu(),
      waktuSekarang: () => waktuTes,
      jedaUlang: Duration.zero,
    ).tanganiTombol(idAksi: idAksi, kejadian: kejadian, idNotifikasi: 7);
    if (berhasil) {
      await teruskanPerubahan(kabari: kabariAplikasi, kirim: kirim);
    }
    return berhasil;
  }

  Future<int> jumlahAntrean() async =>
      (await db.select(db.antreanKirim).get()).length;

  test('Sudah minum: tersimpan lalu terkirim dengan satu kiriman', () async {
    expect(await tekan(idAksiSudahMinum), isTrue);
    expect(sinkronServer.permintaan, hasLength(1));
    expect(sinkronServer.log.values.single['jadwal_id'], kejadian.jadwalId);
    expect(await jumlahAntrean(), 0);
    final sinkron = await db.select(db.pengaturanSinkron).getSingle();
    expect(sinkron.terakhirSinkron?.toUtc(), waktuTes);
  });

  test('Tunda: satu kiriman, hitungan tunda ikut saat dicatat', () async {
    expect(await tekan(idAksiTunda), isTrue);
    expect(sinkronServer.permintaan, hasLength(1));
    expect(sinkronServer.log, isEmpty);

    expect(await tekan(idAksiSudahMinum), isTrue);
    expect(sinkronServer.permintaan, hasLength(2));
    expect(sinkronServer.log.values.single['jumlah_tunda'], 1);
  });

  test('tanpa internet: dicoba sekali, tetap di antrean, sesi utuh', () async {
    server.sinkronPutus = true;
    expect(await tekan(idAksiSudahMinum), isTrue);
    expect(await jumlahAntrean(), 1);
    expect(penyimpanan.refreshToken, isNotNull);

    // Aplikasi dibuka kemudian: terkirim tanpa data ganda.
    server.sinkronPutus = false;
    expect(await kirim(), isTrue);
    expect(sinkronServer.log, hasLength(1));
    expect(await jumlahAntrean(), 0);
  });

  test('refresh ditolak server: antrean dan sesi tetap', () async {
    server
      ..kedaluwarsakanAkses()
      ..refreshSah = 'dicabut-server';
    final token = penyimpanan.refreshToken;
    expect(await tekan(idAksiSudahMinum), isTrue);
    expect(sinkronServer.permintaan, isEmpty);
    expect(await jumlahAntrean(), 1);
    expect(penyimpanan.refreshToken, token);
  });

  test('sudah keluar: tidak menghubungi server', () async {
    await penyimpanan.hapus();
    expect(await kirim(), isFalse);
    expect(server.jumlahSegarkan, 0);
    expect(sinkronServer.permintaan, isEmpty);
  });

  group('aplikasi masih hidup atau tidak', () {
    test('menjawab: aplikasi yang mengirim, bukan isolate latar', () async {
      var dibacaUlang = 0;
      final port = dengarkanDataBerubah(() => dibacaUlang++);
      await tekan(idAksiSudahMinum);
      expect(dibacaUlang, 1);
      expect(sinkronServer.permintaan, isEmpty);
      expect(await jumlahAntrean(), 1);
      berhentiMendengarkan(port);
    });

    test(
      'port sisa layar yang sudah ditutup: tetap dikirim dari latar',
      () async {
        final port = dengarkanDataBerubah(() {});
        port.close();
        await tekan(idAksiSudahMinum);
        expect(sinkronServer.permintaan, hasLength(1));
        berhentiMendengarkan(port);
      },
    );
  });
}
