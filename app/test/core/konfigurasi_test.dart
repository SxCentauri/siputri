import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/core/konfigurasi.dart';

void main() {
  test('HTTPS diterima di rilis dan debug, dengan awalan /api/v1/', () {
    for (final rilis in [true, false]) {
      expect(
        periksaAlamatApi('https://api.contoh.id', rilis: rilis).toString(),
        'https://api.contoh.id/api/v1/',
      );
    }
    expect(
      periksaAlamatApi('https://contoh.id/siputri/', rilis: true).toString(),
      'https://contoh.id/siputri/api/v1/',
    );
  });

  test('HTTP hanya untuk debug', () {
    expect(
      periksaAlamatApi('http://192.0.2.10:8080', rilis: false).toString(),
      'http://192.0.2.10:8080/api/v1/',
    );
    expect(periksaAlamatApi('http://192.0.2.10:8080', rilis: true), isNull);
  });

  test('alamat kosong atau aneh ditolak', () {
    for (final alamat in [
      '',
      'api.contoh.id',
      'ftp://api.contoh.id',
      'https://',
      'https://a.id?x=1',
      'https://pengguna:sandi@a.id',
    ]) {
      expect(periksaAlamatApi(alamat, rilis: false), isNull, reason: alamat);
    }
  });
}
