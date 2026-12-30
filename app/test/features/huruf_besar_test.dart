import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/ilustrasi.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/log_minum_repository.dart';
import 'package:siputri/data/local/periode_haid_repository.dart';
import 'package:siputri/data/local/profil_pengguna_repository.dart';
import 'package:siputri/core/zona_waktu.dart';
import 'package:siputri/features/edukasi/data/kuis_edukasi.dart';
import 'package:siputri/features/edukasi/data/materi_edukasi.dart';
import 'package:siputri/main.dart';

import '../bantuan_tes.dart';
import '../data/remote/server_palsu.dart';
import '../notifications/layanan_palsu.dart';

/// Ukuran huruf sistem 130% di HP kecil (360 x 690 dp): setiap layar harus
/// tergambar tanpa luapan (overflow). Luapan dilaporkan Flutter sebagai
/// galat, sehingga takeException menangkapnya.
void main() {
  late AppDatabase db;

  setUp(() => db = buatDatabaseTes());

  void hpKecilHurufBesar(WidgetTester tester) {
    tester.view.physicalSize = const Size(360 * 3, 690 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  Future<void> pasang(WidgetTester tester, {bool masuk = true}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrideTes(db, LayananNotifikasiPalsu(), masuk: masuk),
        child: const SiputriApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Gagal dengan rincian lengkap (widget mana yang meluap) bila ada galat.
  void tanpaLuapan(WidgetTester tester, [String layar = '']) {
    final galat = tester.takeException();
    if (galat != null) {
      fail('$layar ${galat is FlutterError ? galat.toStringDeep() : galat}');
    }
  }

  Future<void> ketuk(WidgetTester tester, Finder f, [String layar = '']) async {
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
    tanpaLuapan(tester, layar);
  }

  void ujiSemuaLayar() {
    testWidgets('Mulai, Masuk, dan Daftar dengan huruf 130%', (tester) async {
      hpKecilHurufBesar(tester);
      await pasang(tester, masuk: false);
      tanpaLuapan(tester);
      expect(find.text(Teks.mulaiJudul), findsOneWidget);

      await tester.ensureVisible(find.text(Teks.keMasuk, findRichText: true));
      await ketuk(tester, find.text(Teks.keMasuk, findRichText: true));
      expect(find.text(Teks.masukJudul), findsOneWidget);
      // Ikon SIPUTRI menggantikan tetes vektor di Masuk.
      expect(find.image(const AssetImage(asetIkonSiputri)), findsOneWidget);

      await ketuk(tester, find.text(Teks.tombolDaftar));
      expect(find.text(Teks.daftarJudul), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('lima tab dengan huruf 130%', (tester) async {
      hpKecilHurufBesar(tester);
      final jadwal = JadwalRepository(db, waktuSekarang: () => waktuTes);
      // Jadwal lama (Selasa) yang sudah diminum dan jadwal hari ini (Kamis).
      final pagi = await jadwal.buatJadwal(
        jam: '07:00',
        hariMinggu: 2,
        tanggalMulai: '2026-12-07',
      );
      await jadwal.buatJadwal(
        jam: '19:00',
        hariMinggu: 4,
        tanggalMulai: '2026-12-07',
      );
      await LogMinumRepository(
        db,
        waktuSekarang: () => waktuTes,
      ).catatDiminum(jadwalId: pagi, tanggalTerjadwal: '2026-12-08');

      await pasang(tester);
      tanpaLuapan(tester);
      // Kartu Minggu ini ada di bawah; geser sampai terlihat.
      await tester.scrollUntilVisible(find.text(Teks.mingguIni), 200);
      tanpaLuapan(tester);

      for (final tab in [
        Teks.navJadwal,
        Teks.navRekap,
        Teks.navEdukasi,
        Teks.navProfil,
        Teks.navBeranda,
      ]) {
        await ketuk(tester, find.text(tab).last, tab);
      }

      // Kredit pembuat di bawah menu Profil: geser sampai terlihat.
      await ketuk(tester, find.text(Teks.navProfil).last, Teks.navProfil);
      await tester.scrollUntilVisible(
        find.text('${Teks.dibuatOleh}${Teks.namaPembuat}', findRichText: true),
        200,
      );
      tanpaLuapan(tester, 'kredit Profil');

      // Rekap tampilan Bulan ini (kalender).
      await ketuk(tester, find.text(Teks.navRekap));
      await ketuk(tester, find.text(Teks.bulanIni));
      await bongkar(tester, db);
    });

    testWidgets('Edukasi, isi materi, dan kuis dengan huruf 130%', (
      tester,
    ) async {
      hpKecilHurufBesar(tester);
      await pasang(tester);
      await ketuk(tester, find.text(Teks.navEdukasi).last, 'Edukasi');

      // Semua kartu materi di grid.
      for (final m in daftarMateri) {
        final kartu = find.text(Teks.judulKartuMateri(m.nomor, m.judul));
        await tester.scrollUntilVisible(
          kartu,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        tanpaLuapan(tester, 'kartu ${m.nomor}');
      }

      // Isi keenam materi, digulir sampai sumber di bawah.
      await tester.ensureVisible(
        find.text(Teks.judulKartuMateri(6, daftarMateri[5].judul)),
      );
      await tester.pumpAndSettle();
      await ketuk(
        tester,
        find.text(Teks.judulKartuMateri(6, daftarMateri[5].judul)),
      );
      for (var i = 6; i >= 1; i--) {
        final m = daftarMateri[i - 1];
        await tester.scrollUntilVisible(
          find.text(Teks.sumberMateri(m.sumber)),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        tanpaLuapan(tester, 'materi $i');
        if (i > 1) {
          await ketuk(tester, find.bySemanticsLabel(Teks.materiSebelumnya));
        }
      }

      // Kuis dari isi materi: soal, umpan balik, sampai hasil.
      await ketuk(tester, find.text(Teks.ujiPemahaman), 'daftar kuis');
      for (var s = 0; s < 3; s++) {
        final soal = daftarKuis[0][s];
        final salah = (soal.indeksBenar + 1) % 3;
        final opsi = find.text(soal.pilihan[salah]);
        await tester.ensureVisible(opsi);
        await ketuk(tester, opsi, 'soal ${s + 1}');
        await tester.ensureVisible(find.text(soal.penjelasan));
        tanpaLuapan(tester, 'umpan balik ${s + 1}');
        await ketuk(
          tester,
          find.text(s < 2 ? Teks.soalBerikutnya : Teks.lihatHasil),
        );
      }
      expect(find.text(Teks.skorKuis(0)), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text(Teks.semuaKuis),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      tanpaLuapan(tester, 'hasil');
      await ketuk(tester, find.text(Teks.semuaKuis), 'daftar kuis');
      await tester.scrollUntilVisible(
        find.text(daftarMateri[5].judul),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      tanpaLuapan(tester, 'daftar kuis bawah');
      await bongkar(tester, db);
    });

    testWidgets('kartu haid dan lembarnya dengan huruf 130%', (tester) async {
      hpKecilHurufBesar(tester);
      await JadwalRepository(
        db,
        waktuSekarang: () => waktuTes,
      ).buatJadwal(jam: '08:00');
      await pasang(tester);
      // Kartu "Sudah pernah haid?".
      await tester.scrollUntilVisible(find.text(Teks.sudah), 200);
      tanpaLuapan(tester, 'kartu 4f');
      await ketuk(tester, find.text(Teks.sudah), 'kalender haid');

      await tester.scrollUntilVisible(find.text(Teks.sayaSedangHaid), 200);
      tanpaLuapan(tester, 'kalender haid');
      await ketuk(tester, find.text(Teks.sayaSedangHaid), 'lembar mulai');
      await ketuk(
        tester,
        find.widgetWithText(FilledButton, Teks.simpan),
        'sedang haid',
      );
      await tester.scrollUntilVisible(
        find.text(Teks.haidSayaSudahSelesai),
        200,
      );
      tanpaLuapan(tester, 'sedang haid');
      await ketuk(tester, find.text(Teks.haidSayaSudahSelesai), 'dialog');
      await ketuk(tester, find.text(Teks.belum).last);
      await ketuk(tester, find.text(Teks.navJadwal).last, 'Jadwal saat haid');
      await bongkar(tester, db);
    });

    testWidgets('lembar haid lebih dari 10 hari dengan huruf 130%', (
      tester,
    ) async {
      hpKecilHurufBesar(tester);
      final id = penggunaTes.id;
      await ProfilPenggunaRepository(
        db,
        waktuSekarang: () => waktuTes,
      ).simpanPernahHaid(id, true);
      await PeriodeHaidRepository(
        db,
        zonaPerangkat: zonaCadangan,
        waktuSekarang: () => waktuTes.subtract(const Duration(days: 12)),
      ).mulaiHaid(id, '2026-11-28');
      await pasang(tester);
      expect(find.text(Teks.haidMasihBerlangsung), findsOneWidget);
      tanpaLuapan(tester, 'lembar 4e');
      await ketuk(tester, find.text(Teks.masihBerlangsung));
      await bongkar(tester, db);
    });

    testWidgets('kartu pilih hari dan formulir jadwal dengan huruf 130%', (
      tester,
    ) async {
      hpKecilHurufBesar(tester);
      // Pengguna lama: dua jadwal aktif tanpa hari.
      final jadwal = JadwalRepository(db, waktuSekarang: () => waktuTes);
      await jadwal.buatJadwal(jam: '07:00', tanggalMulai: '2026-12-01');
      await jadwal.buatJadwal(jam: '19:00', tanggalMulai: '2026-12-01');
      await pasang(tester);
      expect(find.text(Teks.judulPilihHariMinum), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('chip-hari-7')),
        200,
      );
      tanpaLuapan(tester, 'kartu pilih hari');
      await ketuk(tester, find.byKey(const ValueKey('chip-hari-6')));
      await ketuk(
        tester,
        find.widgetWithText(FilledButton, Teks.simpan),
        'setelah memilih hari',
      );
      expect(find.text(Teks.judulPilihHariMinum), findsNothing);

      // Halaman Jadwal dengan tujuh pilihan hari, lalu formulir ubah.
      await ketuk(tester, find.text(Teks.navJadwal).last, 'Jadwal');
      await tester.scrollUntilVisible(find.text(Teks.tigaHariKeDepan), 200);
      tanpaLuapan(tester, 'Jadwal bawah');
      await ketuk(tester, find.text(Teks.jamMinum).first, 'formulir ubah');
      await tester.scrollUntilVisible(
        find.widgetWithText(FilledButton, Teks.simpan),
        200,
      );
      tanpaLuapan(tester, 'formulir bawah');
      await bongkar(tester, db);
    });

    testWidgets('layar Tercatat dengan huruf 130%', (tester) async {
      hpKecilHurufBesar(tester);
      await JadwalRepository(
        db,
        waktuSekarang: () => waktuTes,
      ).buatJadwal(jam: '08:00', hariMinggu: 4);
      await pasang(tester);

      final tombol = find.widgetWithText(FilledButton, Teks.sudahMinum);
      await tester.ensureVisible(tombol);
      await tester.pumpAndSettle();
      await ketuk(tester, tombol);
      expect(find.text(Teks.catatSelesaiJudul), findsOneWidget);
      await bongkar(tester, db);
    });
  }

  // Huruf uji bawaan flutter_test (setiap huruf selebar satu em, lebih
  // lebar dari huruf asli), dijalankan lebih dulu.
  group('huruf uji', ujiSemuaLayar);

  // Huruf asli dari assets/fonts/. Setelah dimuat, keluarga
  // Bricolage Grotesque dan Figtree memakai berkas asli sampai akhir berkas
  // tes ini, jadi grup ini harus yang terakhir.
  group('huruf asli', () {
    setUpAll(muatHurufAsli);
    ujiSemuaLayar();
  });
}

/// Memuat berkas huruf yang sama dengan yang didaftarkan di pubspec.yaml.
Future<void> muatHurufAsli() async {
  const keluarga = {
    'Bricolage Grotesque': [
      'BricolageGrotesque_24pt-Medium.ttf',
      'BricolageGrotesque_24pt-SemiBold.ttf',
      'BricolageGrotesque_24pt-Bold.ttf',
    ],
    'Figtree': [
      'Figtree-Regular.ttf',
      'Figtree-Medium.ttf',
      'Figtree-SemiBold.ttf',
      'Figtree-Bold.ttf',
    ],
  };
  for (final MapEntry(key: nama, value: berkas) in keluarga.entries) {
    final pemuat = FontLoader(nama);
    for (final b in berkas) {
      final isi = File('assets/fonts/$b').readAsBytesSync();
      pemuat.addFont(Future.value(ByteData.view(isi.buffer)));
    }
    await pemuat.load();
  }
}
