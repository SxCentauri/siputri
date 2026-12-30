import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/nomor_hp.dart';
import 'package:siputri/core/teks.dart';
import 'package:siputri/features/auth/validasi_isian.dart';

// Kasus di sini sengaja SAMA dengan backend/internal/service/nomor_hp_test.go
// agar aturan di HP dan di server tidak berbeda.

void main() {
  group('normalkanNomorHp diterima', () {
    const kasus = {
      'awalan 08': ('081234567890', '+6281234567890'),
      'awalan 628': ('6281234567890', '+6281234567890'),
      'awalan +628': ('+6281234567890', '+6281234567890'),
      'dengan spasi': ('0812 3456 7890', '+6281234567890'),
      'dengan tanda hubung': ('0812-3456-7890', '+6281234567890'),
      'spasi dan tanda hubung campur': ('+62 812-3456 7890', '+6281234567890'),
      'spasi di tepi': ('  0812 3456 7890\t', '+6281234567890'),
      'tanda hubung ganda': ('0812--3456--7890', '+6281234567890'),
      'terpendek 08 (10 angka)': ('0812345678', '+62812345678'),
      'terpendek +62': ('+62812345678', '+62812345678'),
      'terpanjang 08 (13 angka)': ('0812345678901', '+62812345678901'),
      'terpanjang +62': ('+62812345678901', '+62812345678901'),
      'kode operator 89': ('0895 1234 5678', '+6289512345678'),
      'kode operator 81': ('0811-111-111', '+62811111111'),
    };
    kasus.forEach((nama, k) {
      test(nama, () {
        final hasil = normalkanNomorHp(k.$1);
        expect(hasil, k.$2);
        expect(polaNomorHp.hasMatch(hasil!), isTrue);
      });
    });
  });

  group('normalkanNomorHp ditolak', () {
    final kasus = {
      'kosong': '',
      'hanya spasi': '   ',
      'terlalu pendek (9 angka dengan 0)': '081234567',
      'terlalu pendek +62': '+6281234567',
      'terlalu panjang (14 angka dengan 0)': '08123456789012',
      'terlalu panjang +62': '+628123456789012',
      'telepon rumah Jakarta': '021 1234 5678',
      'telepon rumah +62': '+62 21 1234 5678',
      'awalan 080': '0801234567',
      '+62 lalu 0': '+62 0812 3456 7890',
      '62 lalu 0': '6208123456789',
      'tanpa awalan 0 atau 62': '81234567890',
      'nomor negara lain': '+60123456789',
      'ada huruf': '0812345678a',
      'huruf O bukan nol': 'O81234567890',
      'tanda kurung': '(0812) 3456 7890',
      'titik': '0812.3456.7890',
      'plus ganda': '++6281234567890',
      'plus di tengah': '0812+34567890',
      'angka bukan ASCII': '０８１２３４５６７８９０',
      'teks sangat panjang': '0812${' ' * 30}34567890',
      'email': 'contoh@contoh.test',
    };
    kasus.forEach((nama, isian) {
      test(nama, () => expect(normalkanNomorHp(isian), isNull));
    });
  });

  test('bentuk berbeda untuk nomor yang sama menghasilkan nilai sama', () {
    const bentuk = [
      '081234567890',
      '+6281234567890',
      '6281234567890',
      '0812-3456-7890',
      '+62 812 3456 7890',
    ];
    expect(bentuk.map(normalkanNomorHp).toSet(), {'+6281234567890'});
  });

  test('pola karakter yang boleh diketik', () {
    for (final c in ['0', '9', '+', '-', ' ']) {
      expect(polaKarakterNomorHp.hasMatch(c), isTrue, reason: c);
    }
    for (final c in ['a', '.', '(', ')', '@', '０']) {
      expect(polaKarakterNomorHp.hasMatch(c), isFalse, reason: c);
    }
  });

  test('tampilanNomorHp', () {
    expect(tampilanNomorHp('+6281234567890'), '0812 3456 7890');
    expect(tampilanNomorHp('+62812345678'), '0812 3456 78');
    expect(tampilanNomorHp('+62812345678901'), '0812 3456 7890 1');
    expect(tampilanNomorHp(''), '');
    expect(tampilanNomorHp('bukan nomor'), 'bukan nomor');
  });

  group('periksaNomorHp (validator kolom)', () {
    test('kosong', () {
      expect(periksaNomorHp(null), Teks.nomorHpKosong);
      expect(periksaNomorHp('  '), Teks.nomorHpKosong);
    });
    test('tidak sah', () {
      expect(periksaNomorHp('021 1234 5678'), Teks.nomorHpTidakSah);
      expect(periksaNomorHp('0801234567'), Teks.nomorHpTidakSah);
    });
    test('sah', () => expect(periksaNomorHp('0812 3456 7890'), isNull));
    test('pesan tidak menyebut kelompok sasaran tertentu', () {
      for (final t in [Teks.nomorHpKosong, Teks.nomorHpTidakSah]) {
        expect(t.toLowerCase(), isNot(contains('hamil')));
      }
    });
  });
}
