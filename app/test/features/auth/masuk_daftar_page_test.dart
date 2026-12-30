import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/jadwal_repository.dart';
import 'package:siputri/data/local/pemilik_data_repository.dart';
import 'package:siputri/features/auth/kolom_berlabel.dart';
import 'package:siputri/main.dart';

import '../../bantuan_tes.dart';
import '../../data/remote/server_palsu.dart';
import '../../notifications/layanan_palsu.dart';

void main() {
  late AppDatabase db;
  late ServerPalsu server;

  setUp(() {
    db = buatDatabaseTes();
    server = ServerPalsu(jedaSegarkan: Duration.zero);
  });

  Future<void> ketuk(WidgetTester tester, Finder f) async {
    // Daftar di layar dibangun malas: geser dulu bila belum terbangun.
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        f,
        200,
        // Daftar tegak paling atas; kolom isian punya Scrollable mendatar.
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .last,
      );
    }
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  final tautanMasuk = find.text(Teks.keMasuk, findRichText: true);

  /// Memasang aplikasi tanpa sesi. Layar pertama adalah Mulai; bila
  /// [bukaMasuk], tautan "Sudah punya akun? Masuk" langsung diketuk.
  Future<void> pasang(WidgetTester tester, {bool bukaMasuk = true}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrideTes(
          db,
          LayananNotifikasiPalsu(),
          server: server,
          masuk: false,
        ),
        child: const SiputriApp(),
      ),
    );
    await tester.pumpAndSettle();
    if (bukaMasuk) await ketuk(tester, tautanMasuk);
  }

  Finder kolom(String label) => find.descendant(
    of: find.widgetWithText(KolomBerlabel, label),
    matching: find.byType(TextFormField),
  );

  group('layar masuk', () {
    testWidgets('belum masuk: layar Mulai tampil, lalu Masuk, bukan Beranda', (
      tester,
    ) async {
      await pasang(tester, bukaMasuk: false);
      expect(find.text(Teks.mulaiJudul), findsOneWidget);
      expect(find.text(Teks.navBeranda), findsNothing);
      await ketuk(tester, tautanMasuk);
      expect(find.text(Teks.masukJudul), findsOneWidget);
      expect(find.text(Teks.navBeranda), findsNothing);
      await bongkar(tester, db);
    });

    testWidgets('pilihan Daftar dan Masuk berpindah layar', (tester) async {
      await pasang(tester);
      await ketuk(tester, find.text(Teks.tombolDaftar));
      expect(find.text(Teks.daftarJudul), findsOneWidget);
      await ketuk(tester, find.text(Teks.tombolMasuk));
      expect(find.text(Teks.masukJudul), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('isian kosong ditolak tanpa menghubungi server', (
      tester,
    ) async {
      await pasang(tester);
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolMasuk));
      expect(find.text(Teks.nomorHpKosong), findsOneWidget);
      expect(find.text(Teks.kataSandiKosong), findsOneWidget);
      expect(server.refreshSah, isNull);
      await bongkar(tester, db);
    });

    testWidgets('kata sandi salah: pesan gagal masuk dari docs/06', (
      tester,
    ) async {
      await pasang(tester);
      await tester.enterText(kolom(Teks.labelNomorHp), '0812 3456 7890');
      await tester.enterText(kolom(Teks.labelKataSandi), 'salah');
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolMasuk));
      expect(find.text(Teks.galatGagalMasuk), findsOneWidget);
      expect(find.text(Teks.navBeranda), findsNothing);
      await bongkar(tester, db);
    });

    testWidgets('berhasil masuk: Beranda tampil', (tester) async {
      await pasang(tester);
      await tester.enterText(kolom(Teks.labelNomorHp), '0812 3456 7890');
      await tester.enterText(
        kolom(Teks.labelKataSandi),
        ServerPalsu.kataSandiBenar,
      );
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolMasuk));
      expect(find.text(Teks.navBeranda), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('nomor tidak terdaftar: pesan sama dengan sandi salah', (
      tester,
    ) async {
      await pasang(tester);
      await tester.enterText(kolom(Teks.labelNomorHp), '0857 1111 2222');
      await tester.enterText(
        kolom(Teks.labelKataSandi),
        ServerPalsu.kataSandiBenar,
      );
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolMasuk));
      expect(find.text(Teks.galatGagalMasuk), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets('nomor salah format ditolak tanpa menghubungi server', (
      tester,
    ) async {
      await pasang(tester);
      await tester.enterText(kolom(Teks.labelNomorHp), '0801234567');
      await tester.enterText(kolom(Teks.labelKataSandi), 'apa saja');
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolMasuk));
      expect(find.text(Teks.nomorHpTidakSah), findsOneWidget);
      expect(server.isiMasuk, isEmpty);
      await bongkar(tester, db);
    });

    testWidgets('nomor dikirim dalam bentuk +628..., tanpa email', (
      tester,
    ) async {
      await pasang(tester);
      await tester.enterText(kolom(Teks.labelNomorHp), '+62 812-3456-7890');
      await tester.enterText(
        kolom(Teks.labelKataSandi),
        ServerPalsu.kataSandiBenar,
      );
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolMasuk));
      final isian = server.isiMasuk.single;
      expect(isian['nomor_hp'], '+6281234567890');
      expect(isian.containsKey('email'), isFalse);
      expect(find.text(Teks.navBeranda), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets(
      'pesan nomor salah muncul setelah kolom ditinggalkan, bukan saat mengetik',
      (tester) async {
        await pasang(tester);
        await tester.enterText(kolom(Teks.labelNomorHp), '0812');
        await tester.pumpAndSettle();
        expect(find.text(Teks.nomorHpTidakSah), findsNothing);
        // Pindah ke kolom kata sandi.
        await tester.tap(kolom(Teks.labelKataSandi));
        await tester.pumpAndSettle();
        expect(find.text(Teks.nomorHpTidakSah), findsOneWidget);
        await bongkar(tester, db);
      },
    );

    testWidgets(
      'kolom nomor: papan ketik telepon, isi otomatis, hanya angka + spasi -',
      (tester) async {
        await pasang(tester);
        final medan = tester.widget<TextField>(
          find.descendant(
            of: kolom(Teks.labelNomorHp),
            matching: find.byType(TextField),
          ),
        );
        expect(medan.keyboardType, TextInputType.phone);
        expect(medan.autofillHints, [AutofillHints.telephoneNumber]);
        expect(find.text(Teks.contohNomorHp), findsOneWidget);

        await tester.enterText(kolom(Teks.labelNomorHp), 'a0812.(3456)-78@9');
        expect(medan.controller!.text, '08123456-789');
        await bongkar(tester, db);
      },
    );

    testWidgets('kolom nomor dibacakan dengan nama "Nomor HP"', (tester) async {
      final pegangan = tester.ensureSemantics();
      await pasang(tester);
      // Pembaca layar menggabungkan nama kolom dengan contoh isiannya.
      expect(
        find.bySemanticsLabel(RegExp('^${Teks.labelNomorHp}')),
        findsWidgets,
      );
      pegangan.dispose();
      await bongkar(tester, db);
    });

    testWidgets('petunjuk lupa kata sandi tampil di layar Masuk', (
      tester,
    ) async {
      await pasang(tester);
      await tester.scrollUntilVisible(
        find.text(Teks.lupaKataSandi),
        200,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .last,
      );
      expect(find.text(Teks.lupaKataSandi), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets(
      'akun lain: tawarkan hapus data, dengan jumlah belum terkirim',
      (tester) async {
        await PemilikDataRepository(db).setelPemilik('akun-lama');
        await JadwalRepository(
          db,
          waktuSekarang: () => waktuTes,
        ).buatJadwal(jam: '07:00');
        await pasang(tester);
        await tester.enterText(kolom(Teks.labelNomorHp), '0812 3456 7890');
        await tester.enterText(
          kolom(Teks.labelKataSandi),
          ServerPalsu.kataSandiBenar,
        );
        await ketuk(
          tester,
          find.widgetWithText(FilledButton, Teks.tombolMasuk),
        );

        expect(find.text(Teks.galatAkunLain), findsOneWidget);
        await ketuk(tester, find.text(Teks.hapusDataHp));
        expect(find.text(Teks.hapusDataJudul), findsOneWidget);
        expect(
          find.textContaining(Teks.hapusDataBelumTerkirim(1)),
          findsOneWidget,
        );
        await ketuk(
          tester,
          find.widgetWithText(FilledButton, Teks.hapusDataYa),
        );

        expect(find.text(Teks.dataHpDihapus), findsOneWidget);
        expect(await db.select(db.jadwal).get(), isEmpty);
        await bongkar(tester, db);
      },
    );
  });

  group('layar daftar', () {
    Future<void> bukaDaftar(WidgetTester tester) async {
      await pasang(tester, bukaMasuk: false);
      await ketuk(tester, find.text(Teks.mulaiTombol));
      expect(find.text(Teks.daftarJudul), findsOneWidget);
    }

    Future<void> isi(
      WidgetTester tester, {
      String sandi = 'kata-sandi-12-karakter',
      String nomor = '0812-3456-7890',
    }) async {
      await tester.enterText(kolom(Teks.labelNama), 'Contoh');
      await tester.enterText(kolom(Teks.labelNomorHp), nomor);
      await tester.enterText(kolom(Teks.labelKataSandi), sandi);
    }

    testWidgets('kata sandi kurang dari 12 karakter ditolak', (tester) async {
      await bukaDaftar(tester);
      await isi(tester, sandi: '12345678901');
      await ketuk(tester, find.byType(Checkbox));
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolDaftar));
      expect(find.text(Teks.kataSandiPendek), findsOneWidget);
      expect(server.isiDaftar, isEmpty);
      await bongkar(tester, db);
    });

    testWidgets('tanpa centang persetujuan tidak dikirim', (tester) async {
      await bukaDaftar(tester);
      await isi(tester);
      await tester.scrollUntilVisible(
        find.byType(Checkbox),
        200,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolDaftar));
      expect(find.text(Teks.setujuWajib), findsOneWidget);
      expect(server.isiDaftar, isEmpty);
      await bongkar(tester, db);
    });

    testWidgets('berhasil: persetujuan dan versinya terkirim, lalu Beranda', (
      tester,
    ) async {
      await bukaDaftar(tester);
      await isi(tester);
      await ketuk(tester, find.byType(Checkbox));
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolDaftar));

      expect(server.isiDaftar, hasLength(1));
      final isian = server.isiDaftar.single;
      expect(isian['setuju'], isTrue);
      expect(isian['versi_persetujuan'], 'draf-1');
      expect(isian['nama'], 'Contoh');
      // Dikirim dalam bentuk seragam, bukan seperti yang diketik.
      expect(isian['nomor_hp'], '+6281234567890');
      expect(isian.containsKey('email'), isFalse);
      expect(find.text(Teks.navBeranda), findsOneWidget);
      await bongkar(tester, db);
    });

    testWidgets(
      'nomor sudah terdaftar, ditulis dengan bentuk lain: pesan jelas',
      (tester) async {
        await bukaDaftar(tester);
        // Server menyimpan +6281299990000; di sini ditulis 0812 9999 0000.
        await isi(tester, nomor: '0812 9999 0000');
        await ketuk(tester, find.byType(Checkbox));
        await ketuk(
          tester,
          find.widgetWithText(FilledButton, Teks.tombolDaftar),
        );
        expect(server.isiDaftar.single['nomor_hp'], ServerPalsu.nomorTerdaftar);
        expect(find.text(Teks.galatNomorHpTerdaftar), findsOneWidget);
        expect(find.text(Teks.navBeranda), findsNothing);
        await bongkar(tester, db);
      },
    );

    testWidgets('nomor telepon rumah ditolak tanpa menghubungi server', (
      tester,
    ) async {
      await bukaDaftar(tester);
      await isi(tester, nomor: '021 1234 5678');
      await ketuk(tester, find.byType(Checkbox));
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolDaftar));
      expect(find.text(Teks.nomorHpTidakSah), findsOneWidget);
      expect(server.isiDaftar, isEmpty);
      await bongkar(tester, db);
    });

    testWidgets('jawaban "Sudah pernah haid?" tersimpan dan masuk antrean', (
      tester,
    ) async {
      await bukaDaftar(tester);
      await isi(tester);
      await ketuk(tester, find.widgetWithText(OutlinedButton, Teks.sudah));
      await ketuk(tester, find.byType(Checkbox));
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolDaftar));

      expect(find.text(Teks.navBeranda), findsOneWidget);
      final profil = await db.select(db.profilPengguna).getSingle();
      expect(profil.penggunaId, penggunaTes.id);
      expect(profil.pernahHaid, isTrue);
      // Masuk memicu sinkron: jawaban terkirim lewat objek `profil`.
      expect(
        server.isiSinkron.map((i) => i['profil']?['pernah_haid']),
        contains(true),
      );
      // Sudah dijawab: kartu "Sudah pernah haid?" tidak muncul di Beranda.
      expect(find.text(Teks.keteranganPernahHaidBeranda), findsNothing);
      await bongkar(tester, db);
    });

    testWidgets('tanpa jawaban haid tetap bisa daftar', (tester) async {
      await bukaDaftar(tester);
      await isi(tester);
      await ketuk(tester, find.byType(Checkbox));
      await ketuk(tester, find.widgetWithText(FilledButton, Teks.tombolDaftar));

      expect(find.text(Teks.navBeranda), findsOneWidget);
      expect(await db.select(db.profilPengguna).get(), isEmpty);
      await bongkar(tester, db);
    });

    testWidgets('lembar persetujuan bisa dibaca', (tester) async {
      await bukaDaftar(tester);
      await ketuk(tester, find.text(Teks.bacaPersetujuan));
      expect(find.text(Teks.judulPersetujuan), findsOneWidget);
      expect(find.text(Teks.persetujuanDraf), findsOneWidget);
      await bongkar(tester, db);
    });
  });

  // Yang dilarang adalah frasa "ibu hamil" (sasaran aplikasi remaja putri).
  // Materi Edukasi 4 memuat "masa kehamilan" sebagai risiko di
  // masa depan, sehingga pemeriksaan memakai frasa lengkap.
  test('tidak ada teks "ibu hamil" di kode aplikasi', () {
    final berkas = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final f in berkas) {
      expect(
        f.readAsStringSync().toLowerCase(),
        isNot(contains('ibu hamil')),
        reason: f.path,
      );
    }
  });
}
