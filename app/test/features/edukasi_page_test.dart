import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:siputri/core/ikon_siputri.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/data/local/database.dart';
import 'package:siputri/data/local/kemajuan_edukasi_repository.dart';
import 'package:siputri/features/edukasi/data/kuis_edukasi.dart';
import 'package:siputri/features/edukasi/data/materi_edukasi.dart';
import 'package:siputri/features/edukasi/data/model_edukasi.dart';
import 'package:siputri/features/edukasi/edukasi_page.dart';
import 'package:siputri/features/edukasi/komponen_edukasi.dart';
import 'package:siputri/features/edukasi/materi_page.dart';

import '../bantuan_tes.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = buatDatabaseTes());

  void layarTinggi(WidgetTester tester) {
    tester.view.physicalSize = const Size(400 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  /// Menggulir sampai [f] terlihat. ListView hanya membangun yang dekat
  /// layar, jadi widget di bawah belum ada sebelum digulir.
  Future<void> tampilkan(WidgetTester tester, Finder f) async {
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        f,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(f);
  }

  /// Menggulir daftar kembali ke paling atas.
  Future<void> keAtas(WidgetTester tester) async {
    await tester.fling(
      find.byType(Scrollable).first,
      const Offset(0, 3000),
      4000,
    );
    await tester.pumpAndSettle();
  }

  Future<void> ketuk(WidgetTester tester, Finder f) async {
    await tampilkan(tester, f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  String judulKartu(int i) =>
      Teks.judulKartuMateri(daftarMateri[i].nomor, daftarMateri[i].judul);

  Future<Set<int>> materiDibaca() async => {
    for (final b in await db.select(db.kemajuanEdukasi).get())
      if (b.dibacaPada != null) b.nomorMateri,
  };

  Future<Map<int, int?>> nilaiTersimpan() async => {
    for (final b in await db.select(db.kemajuanEdukasi).get())
      b.nomorMateri: b.nilaiTerbaik,
  };

  /// Menjawab soal yang tampil dengan pilihan [indeks] lalu menekan tombol
  /// lanjut.
  Future<void> jawab(
    WidgetTester tester,
    int materi,
    int soal,
    int indeks,
  ) async {
    await ketuk(tester, find.text(daftarKuis[materi][soal].pilihan[indeks]));
    final lanjut = find.text(soal < 2 ? Teks.soalBerikutnya : Teks.lihatHasil);
    await ketuk(tester, lanjut);
  }

  testWidgets('daftar materi: enam kartu, kemajuan, dan label pembaca layar', (
    tester,
  ) async {
    layarTinggi(tester);
    final semantik = tester.ensureSemantics();
    await pasangHalaman(tester, db, const EdukasiPage());

    expect(find.text(Teks.judulEdukasi), findsOneWidget);
    expect(find.text(Teks.edukasiSubjudul), findsOneWidget);
    expect(find.text(Teks.jumlahMateriDibaca(0)), findsOneWidget);
    expect(find.text(Teks.penyemangatAwal), findsOneWidget);
    expect(find.text(Teks.kuisBanner), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await tampilkan(tester, find.text(judulKartu(i)));
      expect(
        find.bySemanticsLabel(
          Teks.labelKartuMateri(i + 1, daftarMateri[i].judul, false),
        ),
        findsOneWidget,
      );
    }
    expect(find.widgetWithText(TagPil, Teks.tagMateri), findsNWidgets(6));
    semantik.dispose();
    await bongkar(tester, db);
  });

  testWidgets('baca materi: berikutnya menandai dibaca, segmen tidak', (
    tester,
  ) async {
    layarTinggi(tester);
    await pasangHalaman(tester, db, const EdukasiPage());

    await ketuk(tester, find.text(judulKartu(0)));
    expect(find.text(Teks.materiKe(1)), findsOneWidget);
    // Navigasi bawah tidak ada di layar isi materi.
    expect(find.text(Teks.judulEdukasi), findsNothing);

    await ketuk(tester, find.text(Teks.materiBerikutnya));
    expect(find.text(Teks.materiKe(2)), findsOneWidget);
    expect(await materiDibaca(), {1});

    // Segmen ke materi 5: pindah tanpa menandai materi 2.
    await ketuk(
      tester,
      find.bySemanticsLabel(
        Teks.labelSegmenMateri(5, daftarMateri[4].judul, false),
      ),
    );
    expect(find.text(Teks.materiKe(5)), findsOneWidget);
    expect(await materiDibaca(), {1});

    // Tombol sebelumnya.
    await ketuk(tester, find.bySemanticsLabel(Teks.materiSebelumnya));
    expect(find.text(Teks.materiKe(4)), findsOneWidget);

    // Materi 6: tombol berubah menjadi Selesai membaca dan kembali ke daftar.
    await ketuk(
      tester,
      find.bySemanticsLabel(
        Teks.labelSegmenMateri(6, daftarMateri[5].judul, false),
      ),
    );
    expect(find.text(Teks.materiBerikutnya), findsNothing);
    await ketuk(tester, find.text(Teks.selesaiMembaca));
    expect(await materiDibaca(), {1, 6});
    expect(find.byType(MateriPage), findsNothing);
    await keAtas(tester);
    expect(find.text(Teks.judulEdukasi), findsOneWidget);
    expect(find.text(Teks.jumlahMateriDibaca(2)), findsOneWidget);
    // Tag tiap kartu: materi 1 dan 6 dibaca, materi 2 belum.
    Finder tagKartu(int i, String tag) => find.descendant(
      of: find.ancestor(
        of: find.text(judulKartu(i)),
        matching: find.byType(InkWell),
      ),
      matching: find.widgetWithText(TagPil, tag),
    );
    expect(tagKartu(0, Teks.tagMateriDibaca), findsOneWidget);
    expect(tagKartu(1, Teks.tagMateri), findsOneWidget);
    await tampilkan(tester, find.text(judulKartu(5)));
    expect(tagKartu(5, Teks.tagMateriDibaca), findsOneWidget);
    await bongkar(tester, db);
  });

  testWidgets('kemajuan akun lain di HP yang sama tidak tampil', (
    tester,
  ) async {
    layarTinggi(tester);
    final repo = KemajuanEdukasiRepository(db, waktuSekarang: () => waktuTes);
    await repo.tandaiDibaca('akun-lain', 1);
    await repo.simpanNilai('akun-lain', 1, 3);

    await pasangHalaman(tester, db, const EdukasiPage());
    expect(find.text(Teks.jumlahMateriDibaca(0)), findsOneWidget);
    expect(find.widgetWithText(TagPil, Teks.tagMateriDibaca), findsNothing);
    await ketuk(tester, find.text(Teks.kuisBanner));
    expect(find.text(Teks.ringkasanKuis(0)), findsOneWidget);
    expect(find.text(Teks.kuisBelumDikerjakan), findsNWidgets(6));
    await bongkar(tester, db);
  });

  testWidgets('tombol sebelumnya nonaktif di materi 1', (tester) async {
    layarTinggi(tester);
    final semantik = tester.ensureSemantics();
    await pasangHalaman(tester, db, const EdukasiPage());
    await ketuk(tester, find.text(judulKartu(0)));
    expect(
      tester.getSemantics(find.bySemanticsLabel(Teks.materiSebelumnya)),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    semantik.dispose();
    await bongkar(tester, db);
  });

  testWidgets('kuis dari awal sampai hasil, nilai terbaik tidak turun', (
    tester,
  ) async {
    layarTinggi(tester);
    await pasangHalaman(tester, db, const EdukasiPage());
    await ketuk(tester, find.text(Teks.kuisBanner));
    expect(find.text(Teks.kuisSubjudul), findsOneWidget);
    expect(find.text(Teks.ringkasanKuis(0)), findsOneWidget);
    expect(find.text(Teks.kuisBelumDikerjakan), findsNWidgets(6));

    await ketuk(tester, find.text(daftarMateri[0].judul));
    expect(find.text(Teks.tagSoal(1, 1)), findsOneWidget);

    // Tombol lanjut nonaktif sebelum menjawab.
    final tombol = find.widgetWithText(FilledButton, Teks.soalBerikutnya);
    expect(tester.widget<FilledButton>(tombol).onPressed, isNull);

    // Soal 1 benar (B).
    await ketuk(tester, find.text(daftarKuis[0][0].pilihan[1]));
    expect(find.text(Teks.benar), findsOneWidget);
    expect(find.text(daftarKuis[0][0].penjelasan), findsOneWidget);
    expect(tester.widget<FilledButton>(tombol).onPressed, isNotNull);
    // Jawaban tidak bisa diubah.
    await ketuk(tester, find.text(daftarKuis[0][0].pilihan[0]));
    expect(find.text(Teks.benar), findsOneWidget);
    await ketuk(tester, tombol);

    // Soal 2 salah (A, yang benar C).
    await ketuk(tester, find.text(daftarKuis[0][1].pilihan[0]));
    expect(find.text(Teks.kurangTepat('C')), findsOneWidget);
    await ketuk(tester, find.text(Teks.soalBerikutnya));

    // Soal 3 benar (B).
    await jawab(tester, 0, 2, 1);
    expect(find.text(Teks.skorKuis(2)), findsOneWidget);
    expect(find.text(Teks.hasilBagus), findsOneWidget);
    expect(await nilaiTersimpan(), {1: 2});

    // Ulangi dengan semua salah: nilai terbaik tetap 2.
    await ketuk(tester, find.text(Teks.ulangiKuis));
    await jawab(tester, 0, 0, 0);
    await jawab(tester, 0, 1, 0);
    await jawab(tester, 0, 2, 0);
    expect(find.text(Teks.skorKuis(0)), findsOneWidget);
    expect(find.text(Teks.hasilCobaLagi), findsOneWidget);
    expect(await nilaiTersimpan(), {1: 2});

    // Kuis materi berikutnya.
    await ketuk(tester, find.text(Teks.kuisMateriBerikutnya));
    expect(find.text(Teks.tagSoal(2, 1)), findsOneWidget);

    // Tutup kembali ke daftar kuis yang menampilkan nilai terbaik.
    await ketuk(tester, find.bySemanticsLabel(Teks.tutupKuis));
    expect(find.text(Teks.nilaiKuis(2)), findsOneWidget);
    expect(find.text(Teks.ringkasanKuis(2)), findsOneWidget);
    await bongkar(tester, db);
  });

  testWidgets('sesudah menjawab, huruf pilihan tetap ada bersama ikon status', (
    tester,
  ) async {
    layarTinggi(tester);
    final semantik = tester.ensureSemantics();
    await pasangHalaman(tester, db, const EdukasiPage());
    await ketuk(tester, find.text(Teks.kuisBanner));
    await ketuk(tester, find.text(daftarMateri[0].judul));
    final soal = daftarKuis[0][0];
    expect(soal.indeksBenar, 1);

    Finder opsi(int i) => find.ancestor(
      of: find.text(soal.pilihan[i]),
      matching: find.byType(InkWell),
    );
    Finder diOpsi(int i, Finder isi) =>
        find.descendant(of: opsi(i), matching: isi);
    Finder ikon(Object bentuk) =>
        find.byWidgetPredicate((w) => w is IkonGaris && w.ikon == bentuk);

    // Sebelum menjawab: huruf tanpa ikon.
    for (var i = 0; i < 3; i++) {
      expect(diOpsi(i, find.text(hurufPilihan[i])), findsOneWidget);
      expect(diOpsi(i, find.byType(IkonGaris)), findsNothing);
    }

    // Memilih A (salah); yang benar B.
    await ketuk(tester, find.text(soal.pilihan[0]));
    expect(find.text(Teks.kurangTepat('B')), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      expect(
        diOpsi(i, find.text(hurufPilihan[i])),
        findsOneWidget,
        reason: 'huruf ${hurufPilihan[i]} tetap tampil',
      );
    }
    expect(diOpsi(0, ikon(IkonSiputri.silang)), findsOneWidget);
    expect(diOpsi(1, ikon(IkonSiputri.centang)), findsOneWidget);
    expect(diOpsi(2, find.byType(IkonGaris)), findsNothing);

    // Pembaca layar menyebut huruf dan statusnya.
    for (final label in [
      'Pilihan A: ${soal.pilihan[0]}, pilihanmu, kurang tepat',
      'Pilihan B: ${soal.pilihan[1]}, jawaban yang benar',
      'Pilihan C: ${soal.pilihan[2]}',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    semantik.dispose();
    await bongkar(tester, db);
  });

  testWidgets('kuis 6: semua benar, tombol Lihat semua kuis', (tester) async {
    layarTinggi(tester);
    await pasangHalaman(tester, db, const EdukasiPage());
    await ketuk(tester, find.text(Teks.kuisBanner));
    await ketuk(tester, find.text(daftarMateri[5].judul));
    for (var s = 0; s < 3; s++) {
      await jawab(tester, 5, s, daftarKuis[5][s].indeksBenar);
    }
    expect(find.text(Teks.skorKuis(3)), findsOneWidget);
    expect(find.text(Teks.hasilSempurna), findsOneWidget);
    expect(find.text(Teks.kuisMateriBerikutnya), findsNothing);
    await ketuk(tester, find.text(Teks.lihatSemuaKuis));
    expect(find.text(Teks.nilaiKuis(3)), findsOneWidget);
    await bongkar(tester, db);
  });

  testWidgets('kuis dari isi materi; tombol kembali sistem ke daftar kuis', (
    tester,
  ) async {
    layarTinggi(tester);
    await pasangHalaman(tester, db, const EdukasiPage());
    await ketuk(tester, find.text(judulKartu(2)));
    await ketuk(tester, find.text(Teks.ujiPemahaman));
    expect(find.text(Teks.tagSoal(3, 1)), findsOneWidget);

    // Tombol kembali Android: soal -> daftar kuis -> isi materi -> daftar.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(Teks.kuisSubjudul), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(Teks.materiKe(3)), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MateriPage), findsNothing);
    expect(find.byType(EdukasiPage), findsOneWidget);
    await bongkar(tester, db);
  });

  testWidgets('hasil: Baca ulang materi membuka materi itu', (tester) async {
    layarTinggi(tester);
    await pasangHalaman(tester, db, const EdukasiPage());
    await ketuk(tester, find.text(Teks.kuisBanner));
    await ketuk(tester, find.text(daftarMateri[3].judul));
    for (var s = 0; s < 3; s++) {
      await jawab(tester, 3, s, 0);
    }
    await ketuk(tester, find.text(Teks.bacaUlangMateri));
    expect(find.text(Teks.materiKe(4)), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(Teks.kuisSubjudul), findsOneWidget);
    await bongkar(tester, db);
  });

  testWidgets('kurangi gerak: kartu langsung tampil tanpa animasi', (
    tester,
  ) async {
    layarTinggi(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    // Diperiksa pada bingkai pertama, tanpa menunggu animasi.
    await pasangHalaman(tester, db, const EdukasiPage(), tungguSelesai: false);
    final kartu = find.ancestor(
      of: find.text(judulKartu(0)),
      matching: find.byType(FadeTransition),
    );
    expect(tester.widget<FadeTransition>(kartu.first).opacity.value, 1);
    await tester.pumpAndSettle();
    await bongkar(tester, db);
  });

  testWidgets('tanpa kurangi gerak: kartu mulai transparan lalu muncul', (
    tester,
  ) async {
    layarTinggi(tester);
    await pasangHalaman(tester, db, const EdukasiPage(), tungguSelesai: false);
    final kartu = find.ancestor(
      of: find.text(judulKartu(0)),
      matching: find.byType(FadeTransition),
    );
    expect(
      tester.widget<FadeTransition>(kartu.first).opacity.value,
      lessThan(1),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<FadeTransition>(kartu.first).opacity.value, 1);
    await bongkar(tester, db);
  });
}
