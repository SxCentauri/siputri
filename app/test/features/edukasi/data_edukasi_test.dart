import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/features/edukasi/data/kuis_edukasi.dart';
import 'package:siputri/features/edukasi/data/materi_edukasi.dart';
import 'package:siputri/features/edukasi/data/model_edukasi.dart';

void main() {
  group('bentuk data', () {
    test('tepat 6 materi bernomor 1 sampai 6 dengan gambar 1 sampai 6', () {
      expect(daftarMateri, hasLength(6));
      for (var i = 0; i < 6; i++) {
        expect(daftarMateri[i].nomor, i + 1);
      }
      expect(daftarMateri.map((m) => m.gambar).toSet(), {1, 2, 3, 4, 5, 6});
    });

    test('18 soal: 6 kuis x 3 soal, tiap soal 3 pilihan, jawaban 0-2', () {
      expect(daftarKuis, hasLength(6));
      expect(daftarKuis.expand((k) => k), hasLength(18));
      for (final kuis in daftarKuis) {
        expect(kuis, hasLength(3));
        for (final soal in kuis) {
          expect(soal.pilihan, hasLength(3));
          expect(soal.indeksBenar, inInclusiveRange(0, 2));
        }
      }
    });

    test('tidak ada teks kosong', () {
      void isi(String t) => expect(t.trim(), isNotEmpty);
      for (final m in daftarMateri) {
        isi(m.judul);
        isi(m.pengantar);
        isi(m.sumber);
        expect(m.bagian, isNotEmpty);
        expect(m.poinPenting, isNotEmpty);
        m.poinPenting.forEach(isi);
        for (final b in m.bagian) {
          isi(b.judul);
          // Setiap bagian punya teks, butir, atau keduanya.
          expect(b.teks != null || b.butir.isNotEmpty, isTrue);
          if (b.teks != null) isi(b.teks!);
          b.butir.forEach(isi);
        }
      }
      for (final soal in daftarKuis.expand((k) => k)) {
        isi(soal.pertanyaan);
        isi(soal.penjelasan);
        soal.pilihan.forEach(isi);
      }
    });
  });

  // docs/11 adalah sumber tunggal. Tes ini membaca berkas itu dan
  // memastikan teks di aplikasi sama persis, tanpa parafrase.
  group('sama persis dengan docs/11-konten-edukasi.md', () {
    final dok = _uraiDokumen(
      File('../docs/11-konten-edukasi.md').readAsStringSync(),
    );

    test('materi', () {
      expect(dok.materi, hasLength(daftarMateri.length));
      for (var i = 0; i < daftarMateri.length; i++) {
        final a = daftarMateri[i];
        final d = dok.materi[i];
        expect(a.judul, d.judul);
        expect(a.gambar, d.gambar);
        expect(a.sumber, d.sumber);
        expect(a.pengantar, d.pengantar);
        expect(a.poinPenting, d.poinPenting);
        expect(a.bagian, hasLength(d.bagian.length), reason: a.judul);
        for (var j = 0; j < a.bagian.length; j++) {
          expect(a.bagian[j].judul, d.bagian[j].judul);
          expect(a.bagian[j].teks, d.bagian[j].teks);
          expect(a.bagian[j].butir, d.bagian[j].butir);
        }
      }
    });

    test('kuis', () {
      expect(dok.kuis, hasLength(daftarKuis.length));
      for (var i = 0; i < daftarKuis.length; i++) {
        expect(daftarKuis[i], hasLength(dok.kuis[i].length));
        for (var j = 0; j < daftarKuis[i].length; j++) {
          final a = daftarKuis[i][j];
          final d = dok.kuis[i][j];
          expect(a.pertanyaan, d.pertanyaan);
          expect(a.pilihan, d.pilihan);
          expect(a.indeksBenar, d.indeksBenar, reason: a.pertanyaan);
          expect(a.penjelasan, d.penjelasan);
        }
      }
    });
  });
}

class _BagianDok {
  _BagianDok(this.judul);
  final String judul;
  String? teks;
  final butir = <String>[];
}

class _MateriDok {
  _MateriDok(this.judul);
  final String judul;
  int gambar = 0;
  String sumber = '';
  String pengantar = '';
  final bagian = <_BagianDok>[];
  final poinPenting = <String>[];
}

class _Dokumen {
  final materi = <_MateriDok>[];
  final kuis = <List<SoalKuis>>[];
}

/// Pengurai sederhana untuk format docs/11.
_Dokumen _uraiDokumen(String isi) {
  final dok = _Dokumen();
  final baris = isi.replaceAll('\r\n', '\n').split('\n');
  var diKuis = false;
  _MateriDok? materi;
  _BagianDok? bagian;
  var diPoin = false;

  // Soal yang sedang diurai.
  String? tanya;
  var pilihan = <String>[];
  var benar = -1;

  void tutupSoal(String penjelasan) {
    dok.kuis.last.add(
      SoalKuis(
        pertanyaan: tanya!,
        pilihan: pilihan,
        indeksBenar: benar,
        penjelasan: penjelasan,
      ),
    );
    tanya = null;
    pilihan = [];
    benar = -1;
  }

  for (final b in baris) {
    final t = b.trim();
    if (t.startsWith('# Kuis')) {
      diKuis = true;
      continue;
    }
    if (!diKuis) {
      final judulMateri = RegExp(r'^## Materi \d+: (.+)$').firstMatch(t);
      if (judulMateri != null) {
        materi = _MateriDok(judulMateri.group(1)!);
        dok.materi.add(materi);
        bagian = null;
        diPoin = false;
        continue;
      }
      if (materi == null || t.isEmpty) continue;
      if (t.startsWith('- gambar: ')) {
        materi.gambar = int.parse(t.substring(10));
      } else if (t.startsWith('- sumber: ')) {
        materi.sumber = t.substring(10);
      } else if (t.startsWith('**Pengantar:** ')) {
        materi.pengantar = t.substring(15);
      } else if (t.startsWith('### Bagian ')) {
        bagian = _BagianDok(t.substring(t.indexOf(': ') + 2));
        materi.bagian.add(bagian);
      } else if (t == '**Poin penting:**') {
        diPoin = true;
      } else if (t.startsWith('- ')) {
        (diPoin ? materi.poinPenting : bagian!.butir).add(t.substring(2));
      } else {
        bagian!.teks = t;
      }
      continue;
    }
    if (t.startsWith('## Kuis materi')) {
      dok.kuis.add([]);
      continue;
    }
    final nomorSoal = RegExp(r'^\d+\. (.+)$').firstMatch(t);
    if (nomorSoal != null) {
      tanya = nomorSoal.group(1);
      continue;
    }
    final opsi = RegExp(r'^- ([ABC])\. (.+)$').firstMatch(t);
    if (opsi != null) {
      pilihan.add(opsi.group(2)!);
      continue;
    }
    if (t.startsWith('- Jawaban benar: ')) {
      benar = hurufPilihan.indexOf(t.substring(17));
      continue;
    }
    if (t.startsWith('- Penjelasan: ')) {
      tutupSoal(t.substring(14));
    }
  }
  return dok;
}
