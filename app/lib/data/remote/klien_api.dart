import 'dart:async';

import 'package:dio/dio.dart';

import 'kesalahan_api.dart';
import 'kunci_penyegaran.dart';
import 'model_auth.dart';
import 'penyimpanan_token.dart';

/// Klien API SIPUTRI. Satu objek untuk seluruh aplikasi (lewat provider),
/// karena antrean penyegaran token hanya berlaku di dalam satu objek.
///
/// Aturan token:
/// - Access token hanya di memori. Refresh token di [PenyimpananToken].
/// - Bila permintaan bertoken dibalas 401, token disegarkan SEKALI lalu
///   permintaan diulang sekali.
/// - Penyegaran tidak pernah berjalan bersamaan. Semua permintaan yang kena
///   401 pada saat yang sama menunggu satu penyegaran yang sama, karena
///   server mencabut semua sesi bila refresh token lama dipakai lagi.
/// - Aplikasi dan isolate tombol notifikasi punya klien masing-masing.
///   [KunciPenyegaran] membuat keduanya bergantian, dan refresh token selalu
///   dibaca dari penyimpanan setelah kunci didapat.
/// - Hanya penyegaran yang ditolak server (401) di aplikasi utama yang
///   menghapus token dan memanggil [saatSesiBerakhir]. Data lokal tidak
///   disentuh.
class KlienApi {
  KlienApi({
    required this._dio,
    required this._penyimpanan,
    this.alamatSah = true,
    this.saatSesiBerakhir,
    this.bolehAkhiriSesi = true,
    this.kunci = const KunciPenyegaran(),
  });

  final Dio _dio;
  final PenyimpananToken _penyimpanan;

  /// False bila `API_BASE_URL` kosong atau bukan HTTPS di APK rilis.
  final bool alamatSah;

  /// False di isolate tombol notifikasi: penyegaran yang ditolak cukup
  /// menggagalkan kiriman. Aplikasi utama yang memutuskan sesi berakhir.
  final bool bolehAkhiriSesi;

  final KunciPenyegaran kunci;

  /// Dipanggil sekali setiap kali sesi berakhir karena penyegaran ditolak.
  void Function()? saatSesiBerakhir;

  String? _accessToken;

  /// Penyegaran yang sedang berjalan. Permintaan lain menunggu Future ini,
  /// bukan memulai penyegaran sendiri.
  Future<String>? _penyegaranBerjalan;

  // ---------- Endpoint tanpa token ----------

  /// `POST /auth/masuk` dengan nomor HP bentuk +628.... Belum
  /// menyimpan apa pun; pemanggil memeriksa akun dulu, lalu memanggil
  /// [simpanSesi].
  Future<SesiBaru> masuk(String nomorHp, String kataSandi) async {
    final data = await _kirimTanpaToken(endpointMasuk, {
      'nomor_hp': nomorHp,
      'kata_sandi': kataSandi,
    });
    return SesiBaru.dariJson(data);
  }

  /// `POST /auth/daftar`. Sama seperti [masuk], belum menyimpan apa pun.
  Future<SesiBaru> daftar(IsianDaftar isian) async {
    final data = await _kirimTanpaToken('auth/daftar', isian.keJson());
    return SesiBaru.dariJson(data);
  }

  /// Mulai memakai sesi: refresh token ke penyimpanan aman, access token
  /// ke memori.
  Future<void> simpanSesi(SesiBaru sesi) async {
    await _penyimpanan.simpan(sesi.refreshToken, sesi.pengguna);
    _accessToken = sesi.accessToken;
  }

  /// Mencabut satu refresh token di server tanpa menyimpannya, mis. untuk
  /// sesi akun yang ditolak aplikasi. Gagal jaringan diabaikan.
  Future<void> cabut(String refreshToken) async {
    if (!alamatSah) return;
    try {
      await _dio.post<void>(
        'auth/keluar',
        data: {'refresh_token': refreshToken},
      );
    } on DioException {
      // Token yang tidak dicabut tetap kedaluwarsa sendiri (30 hari).
    }
  }

  /// Keluar: cabut refresh token di server (bila terjangkau), lalu hapus
  /// token di HP. Selalu berhasil di HP walau tanpa internet.
  Future<void> keluar() async {
    final refresh = await _penyimpanan.bacaRefreshToken();
    _accessToken = null;
    await _penyimpanan.hapus();
    if (refresh != null) await cabut(refresh);
  }

  /// Apakah ada sesi tersimpan dari pembukaan aplikasi sebelumnya.
  Future<PenggunaMasuk?> sesiTersimpan() async {
    final refresh = await _penyimpanan.bacaRefreshToken();
    if (refresh == null) return null;
    return _penyimpanan.bacaPengguna();
  }

  // ---------- Endpoint bertoken ----------

  /// `POST /sinkron`.
  Future<Map<String, dynamic>> sinkron(Map<String, dynamic> isi) =>
      _kirimBertoken('sinkron', isi);

  /// `GET /saya`: membaca data akun terbaru dari server lalu menyimpannya
  /// di penyimpanan aman. Refresh token tidak ikut ditulis, agar token yang
  /// baru saja diganti isolate lain tidak tertimpa token lama.
  /// Dipakai untuk melengkapi sesi lama yang tersimpan tanpa nomor HP.
  /// Melempar [KesalahanApi] bila gagal (misalnya tanpa internet).
  Future<PenggunaMasuk> perbaruiPengguna() async {
    final data = await _kirimBertoken('saya', null);
    final pengguna = PenggunaMasuk.dariJson(data);
    if (await _penyimpanan.bacaRefreshToken() != null) {
      await _penyimpanan.simpanPengguna(pengguna);
    }
    return pengguna;
  }

  // ---------- Bagian dalam ----------

  Future<Map<String, dynamic>> _kirimTanpaToken(
    String endpoint,
    Map<String, dynamic> isi,
  ) async {
    _pastikanAlamatSah();
    try {
      final balasan = await _dio.post<Map<String, dynamic>>(
        endpoint,
        data: isi,
      );
      return balasan.data ?? const {};
    } on DioException catch (e) {
      throw petakanKesalahan(e, endpoint: endpoint);
    }
  }

  /// Permintaan bertoken. [isi] null berarti GET, selain itu POST.
  Future<Map<String, dynamic>> _kirimBertoken(
    String endpoint,
    Map<String, dynamic>? isi,
  ) async {
    _pastikanAlamatSah();
    // Access token belum ada (aplikasi baru dibuka): segarkan dulu.
    final tokenAwal = _accessToken ?? await _segarkan();
    try {
      return await _minta(endpoint, isi, tokenAwal);
    } on DioException catch (e) {
      if (e.response?.statusCode != 401) {
        throw petakanKesalahan(e, endpoint: endpoint);
      }
    }

    // 401: mungkin permintaan lain sudah menyegarkan token selagi permintaan
    // ini berjalan. Bila begitu, cukup pakai token baru itu.
    final tokenSekarang = _accessToken;
    final tokenBaru = (tokenSekarang != null && tokenSekarang != tokenAwal)
        ? tokenSekarang
        : await _segarkan();
    try {
      return await _minta(endpoint, isi, tokenBaru);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        // Token baru pun ditolak: jangan mengulang tanpa henti. Refresh
        // token masih diterima server, jadi sesi tidak dihapus.
        throw const KesalahanApi(JenisKesalahan.lainnya, status: 401);
      }
      throw petakanKesalahan(e, endpoint: endpoint);
    }
  }

  Future<Map<String, dynamic>> _minta(
    String endpoint,
    Map<String, dynamic>? isi,
    String token,
  ) async {
    final opsi = Options(headers: {'Authorization': 'Bearer $token'});
    final balasan = isi == null
        ? await _dio.get<Map<String, dynamic>>(endpoint, options: opsi)
        : await _dio.post<Map<String, dynamic>>(
            endpoint,
            data: isi,
            options: opsi,
          );
    return balasan.data ?? const {};
  }

  /// Menyegarkan token, atau ikut menunggu penyegaran yang sedang berjalan.
  Future<String> _segarkan() {
    final berjalan = _penyegaranBerjalan;
    if (berjalan != null) return berjalan;
    final baru = kunci.jalankan(_jalankanPenyegaran).whenComplete(() {
      _penyegaranBerjalan = null;
    });
    _penyegaranBerjalan = baru;
    return baru;
  }

  /// Selalu dijalankan sambil memegang [kunci].
  Future<String> _jalankanPenyegaran() async {
    // Dibaca setelah kunci didapat: isolate lain mungkin baru menggantinya.
    final refresh = await _penyimpanan.bacaRefreshToken();
    if (refresh == null) {
      await _akhiriSesi();
      throw const KesalahanApi(JenisKesalahan.sesiBerakhir);
    }
    final Map<String, dynamic> data;
    try {
      final balasan = await _dio.post<Map<String, dynamic>>(
        'auth/segarkan',
        data: {'refresh_token': refresh},
      );
      data = balasan.data ?? const {};
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        // Selagi menunggu balasan, pengguna bisa sudah masuk lagi dengan
        // token lain. Sesi baru itu tidak boleh ikut dihapus.
        if (await _tokenBerganti(refresh)) throw _galatTokenBerganti;
        await _akhiriSesi();
        throw const KesalahanApi(JenisKesalahan.sesiBerakhir, status: 401);
      }
      // Gagal jaringan: token tetap disimpan dan dicoba lagi nanti.
      throw petakanKesalahan(e, endpoint: 'auth/segarkan');
    }
    final sesi = SesiBaru.dariJson(data);
    if (await _tokenBerganti(refresh)) {
      // Pengguna keluar selagi menunggu: sesi jangan hidup lagi.
      await cabut(sesi.refreshToken);
      throw _galatTokenBerganti;
    }
    await simpanSesi(sesi);
    return sesi.accessToken;
  }

  static const _galatTokenBerganti = KesalahanApi(JenisKesalahan.lainnya);

  Future<bool> _tokenBerganti(String dipakai) async =>
      await _penyimpanan.bacaRefreshToken() != dipakai;

  Future<void> _akhiriSesi() async {
    if (!bolehAkhiriSesi) return;
    _accessToken = null;
    await _penyimpanan.hapus();
    saatSesiBerakhir?.call();
  }

  void _pastikanAlamatSah() {
    if (!alamatSah) throw const KesalahanApi(JenisKesalahan.alamatTidakSah);
  }
}
