import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siputri/data/remote/kesalahan_api.dart';

DioException _balasan(int status, {String? kode}) {
  final permintaan = RequestOptions(path: 'x');
  return DioException.badResponse(
    statusCode: status,
    requestOptions: permintaan,
    response: Response(
      requestOptions: permintaan,
      statusCode: status,
      data: kode == null
          ? null
          : {
              'kesalahan': {'kode': kode, 'pesan': 'pesan server'},
            },
    ),
  );
}

void main() {
  test(
    '401 dari /auth/masuk = gagal masuk; 401 di tempat lain = sesi berakhir',
    () {
      expect(
        petakanKesalahan(_balasan(401), endpoint: endpointMasuk).jenis,
        JenisKesalahan.gagalMasuk,
      );
      for (final endpoint in ['sinkron', 'auth/segarkan', 'auth/daftar']) {
        expect(
          petakanKesalahan(_balasan(401), endpoint: endpoint).jenis,
          JenisKesalahan.sesiBerakhir,
          reason: endpoint,
        );
      }
    },
  );

  test('status HTTP lain dipetakan ke jenisnya', () {
    final kasus = {
      400: JenisKesalahan.validasi,
      403: JenisKesalahan.dilarang,
      404: JenisKesalahan.lainnya,
      409: JenisKesalahan.sudahAda,
      429: JenisKesalahan.terlaluBanyak,
      500: JenisKesalahan.server,
      503: JenisKesalahan.server,
    };
    kasus.forEach((status, jenis) {
      expect(
        petakanKesalahan(_balasan(status), endpoint: 'auth/daftar').jenis,
        jenis,
        reason: '$status',
      );
    });
  });

  test('kode galat server ikut dibaca tanpa memakai pesannya', () {
    final k = petakanKesalahan(
      _balasan(409, kode: 'SUDAH_ADA'),
      endpoint: 'auth/daftar',
    );
    expect(k.kode, 'SUDAH_ADA');
    expect(k.status, 409);
    expect(k.toString(), isNot(contains('pesan server')));
  });

  test('putus jaringan dan waktu habis = tanpa internet', () {
    final permintaan = RequestOptions(path: 'x');
    for (final e in [
      DioException.connectionTimeout(
        timeout: const Duration(seconds: 1),
        requestOptions: permintaan,
      ),
      DioException.receiveTimeout(
        timeout: const Duration(seconds: 1),
        requestOptions: permintaan,
      ),
      DioException.connectionError(requestOptions: permintaan, reason: 'x'),
      DioException(
        requestOptions: permintaan,
        error: const SocketException('putus'),
      ),
    ]) {
      expect(
        petakanKesalahan(e, endpoint: 'sinkron').jenis,
        JenisKesalahan.tanpaInternet,
        reason: e.type.name,
      );
    }
  });
}
