import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:siputri/data/remote/klien_api.dart';
import 'package:siputri/data/remote/model_auth.dart';
import 'package:siputri/data/remote/penyimpanan_token.dart';

/// Penyimpanan token di memori untuk tes.
class PenyimpananTokenMemori implements PenyimpananToken {
  String? refreshToken;
  PenggunaMasuk? pengguna;

  @override
  Future<String?> bacaRefreshToken() async => refreshToken;

  @override
  Future<PenggunaMasuk?> bacaPengguna() async => pengguna;

  @override
  Future<void> simpan(String refreshToken, PenggunaMasuk pengguna) async {
    this.refreshToken = refreshToken;
    this.pengguna = pengguna;
  }

  @override
  Future<void> simpanPengguna(PenggunaMasuk pengguna) async {
    this.pengguna = pengguna;
  }

  @override
  Future<void> hapus() async {
    refreshToken = null;
    pengguna = null;
  }
}

const penggunaTes = PenggunaMasuk(
  id: '11111111-1111-4111-8111-111111111111',
  nama: 'Contoh',
  nomorHp: '+6281234567890',
  peran: 'pengguna',
);

/// Pengganti /sinkron di server palsu.
typedef PenanganSinkron = FutureOr<Map<String, dynamic>> Function(
  Map<String, dynamic> isi,
);

/// Server palsu yang meniru aturan token di backend:
/// - access token dan refresh token diganti setiap penyegaran;
/// - refresh token lama yang dipakai lagi mencabut semua sesi.
class ServerPalsu implements HttpClientAdapter {
  ServerPalsu({this.jedaSegarkan = const Duration(milliseconds: 20)});

  final Duration jedaSegarkan;

  int _nomor = 0;
  String? accessSah;
  String? refreshSah;
  final Set<String> refreshDicabut = {};

  int jumlahSegarkan = 0;
  int jumlahSinkron = 0;
  int jumlahKeluar = 0;
  bool semuaSesiDicabut = false;

  /// Bila diisi, `/auth/segarkan` gagal jaringan.
  bool segarkanPutus = false;

  /// Bila diisi, `/auth/keluar` gagal jaringan.
  bool keluarPutus = false;

  /// Dipanggil saat `/auth/segarkan` diterima, berisi jumlah yang sedang
  /// diproses bersamaan.
  void Function(int berjalan)? saatSegarkanMulai;
  int _segarkanBerjalan = 0;

  /// Dipanggil setiap kali penyegaran berhasil.
  void Function()? setelahSegarkan;

  /// Bila diisi, `/sinkron` gagal jaringan.
  bool sinkronPutus = false;

  /// Balasan `/sinkron`. Bawaan: tanpa perubahan.
  PenanganSinkron? penanganSinkron;

  /// Daftar isi permintaan `/sinkron` yang diterima.
  final List<Map<String, dynamic>> isiSinkron = [];

  PenggunaMasuk pengguna = penggunaTes;

  /// Kata sandi yang diterima `/auth/masuk`.
  static const kataSandiBenar = 'kata-sandi-benar';

  /// Nomor HP (bentuk +628...) yang dibalas 409 oleh `/auth/daftar`.
  static const nomorTerdaftar = '+6281299990000';

  /// Isi permintaan `/auth/daftar` yang diterima.
  final List<Map<String, dynamic>> isiDaftar = [];

  /// Isi permintaan `/auth/masuk` yang diterima.
  final List<Map<String, dynamic>> isiMasuk = [];

  /// Jumlah permintaan `GET /saya` yang diterima.
  int jumlahSaya = 0;

  /// Bila diisi, `/saya` gagal jaringan.
  bool sayaPutus = false;

  /// Membuat sesi baru seperti saat masuk, lalu mengembalikannya.
  SesiBaru buatSesi() {
    _nomor++;
    accessSah = 'akses-$_nomor';
    final lama = refreshSah;
    if (lama != null) refreshDicabut.add(lama);
    refreshSah = 'segar-$_nomor';
    return SesiBaru(
      pengguna: pengguna,
      accessToken: accessSah!,
      refreshToken: refreshSah!,
    );
  }

  /// Access token kedaluwarsa: permintaan bertoken berikutnya dibalas 401.
  void kedaluwarsakanAkses() => accessSah = 'akses-lain';

  KlienApi buatKlien(
    PenyimpananToken penyimpanan, {
    void Function()? saatBerakhir,
    bool bolehAkhiriSesi = true,
  }) {
    final dio = Dio(BaseOptions(baseUrl: 'http://server.test/api/v1/'))
      ..httpClientAdapter = this;
    return KlienApi(
      dio: dio,
      penyimpanan: penyimpanan,
      saatSesiBerakhir: saatBerakhir,
      bolehAkhiriSesi: bolehAkhiriSesi,
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final isi = await _bacaIsi(options, requestStream);
    final jalur = options.uri.path.replaceFirst('/api/v1/', '');
    switch (jalur) {
      case 'auth/masuk':
        isiMasuk.add(isi);
        // Seperti server: nomor tidak terdaftar dan sandi salah dibalas sama.
        if (isi['nomor_hp'] != pengguna.nomorHp ||
            isi['kata_sandi'] != kataSandiBenar) {
          return _galat(401, 'TIDAK_TERAUTENTIKASI');
        }
        return _sesiJson(200, buatSesi());
      case 'auth/daftar':
        isiDaftar.add(isi);
        if (isi['nomor_hp'] == nomorTerdaftar) return _galat(409, 'SUDAH_ADA');
        return _sesiJson(201, buatSesi());
      case 'auth/segarkan':
        return _segarkan(isi);
      case 'auth/keluar':
        if (keluarPutus) throw const SocketException('jaringan putus');
        jumlahKeluar++;
        if (isi['refresh_token'] == refreshSah) {
          refreshDicabut.add(refreshSah!);
          refreshSah = null;
        }
        return ResponseBody.fromString('', 204);
      case 'sinkron':
        return _sinkron(options, isi);
      case 'saya':
        return _saya(options);
    }
    return _galat(404, 'TIDAK_DITEMUKAN');
  }

  Future<ResponseBody> _segarkan(Map<String, dynamic> isi) async {
    jumlahSegarkan++;
    saatSegarkanMulai?.call(++_segarkanBerjalan);
    await Future<void>.delayed(jedaSegarkan);
    _segarkanBerjalan--;
    if (segarkanPutus) {
      throw const SocketException('jaringan putus');
    }
    final token = isi['refresh_token'];
    if (refreshDicabut.contains(token)) {
      // Pemakaian ulang: semua sesi dicabut.
      semuaSesiDicabut = true;
      refreshSah = null;
      accessSah = null;
      return _galat(401, 'TIDAK_TERAUTENTIKASI');
    }
    if (token == null || token != refreshSah) {
      return _galat(401, 'TIDAK_TERAUTENTIKASI');
    }
    final sesi = buatSesi();
    setelahSegarkan?.call();
    return _sesiJson(200, sesi);
  }

  /// `GET /saya`: seperti server, tanpa token sah dibalas 401.
  ResponseBody _saya(RequestOptions options) {
    final auth = options.headers['Authorization'];
    if (accessSah == null || auth != 'Bearer $accessSah') {
      return _galat(401, 'TIDAK_TERAUTENTIKASI');
    }
    if (sayaPutus) throw const SocketException('jaringan putus');
    jumlahSaya++;
    return _json(200, {...pengguna.keJson(), 'terakhir_sinkron': null});
  }

  ResponseBody _sesiJson(int status, SesiBaru sesi) => _json(status, {
    'pengguna': sesi.pengguna.keJson(),
    'access_token': sesi.accessToken,
    'refresh_token': sesi.refreshToken,
  });

  Future<ResponseBody> _sinkron(
    RequestOptions options,
    Map<String, dynamic> isi,
  ) async {
    final auth = options.headers['Authorization'];
    if (accessSah == null || auth != 'Bearer $accessSah') {
      return _galat(401, 'TIDAK_TERAUTENTIKASI');
    }
    if (sinkronPutus) throw const SocketException('jaringan putus');
    jumlahSinkron++;
    isiSinkron.add(isi);
    final penangan = penanganSinkron;
    final balasan = penangan == null
        ? <String, dynamic>{
            'waktu_server': '2026-12-10T02:00:00.123456Z',
            'jadwal': <Object>[],
            'log_minum': <Object>[],
            'ditolak': <Object>[],
          }
        : await penangan(isi);
    return _json(200, balasan);
  }

  Future<Map<String, dynamic>> _bacaIsi(
    RequestOptions options,
    Stream<Uint8List>? aliran,
  ) async {
    if (aliran == null) return const {};
    final bita = <int>[];
    await for (final potong in aliran) {
      bita.addAll(potong);
    }
    if (bita.isEmpty) return const {};
    // Lewat JSON agar sama persis dengan yang dikirim ke server sungguhan.
    return jsonDecode(utf8.decode(bita)) as Map<String, dynamic>;
  }

  ResponseBody _json(int status, Map<String, dynamic> isi) =>
      ResponseBody.fromString(
        jsonEncode(isi),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  ResponseBody _galat(int status, String kode) => _json(status, {
    'kesalahan': {'kode': kode, 'pesan': 'galat'},
  });

  @override
  void close({bool force = false}) {}
}
