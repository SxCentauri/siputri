import 'dart:async';

import 'package:drift/drift.dart';

import '../../core/zona_waktu.dart';
import '../local/database.dart';
import '../remote/kesalahan_api.dart';
import '../remote/klien_api.dart';
import 'antrean_kirim.dart';
import 'aturan_antrean.dart';

/// Hasil satu kali sinkron (bisa terdiri dari beberapa permintaan).
class HasilSinkron {
  HasilSinkron({
    this.terkirim = 0,
    this.ditolak = 0,
    this.jadwalDiterapkan = 0,
    this.logDiterapkan = 0,
    this.periodeDiterapkan = 0,
    this.selisihJam,
  });

  /// Data yang diterima server.
  int terkirim;

  /// Data yang masuk daftar `ditolak` (termasuk yang akan dicoba lagi).
  int ditolak;

  /// Jadwal dan log dari server yang disimpan ke HP.
  int jadwalDiterapkan;
  int logDiterapkan;

  /// Periode haid dari server yang disimpan ke HP. Mengubah hari pengingat
  /// harian, jadi ikut [adaPerubahanLokal].
  int periodeDiterapkan;

  /// Jam server dikurangi jam HP saat balasan diterima. Positif berarti
  /// jam HP lebih lambat.
  Duration? selisihJam;

  bool get adaPerubahanLokal =>
      jadwalDiterapkan > 0 || logDiterapkan > 0 || periodeDiterapkan > 0;
}

/// Sinkronisasi offline-first lewat `POST /sinkron`. Aman diulang: data yang
/// sama boleh terkirim dua kali karena server memakai `id` dari HP.
///
/// Urutan satu putaran:
/// 1. Ambil isi antrean yang boleh dikirim, paling banyak 500 jadwal dan
///    500 log. Log baru ikut bila semua jadwal sudah masuk putaran ini,
///    agar jadwalnya sampai lebih dulu. Periode haid (paling banyak 500)
///    dan jawaban `pernah_haid` ikut setiap putaran.
/// 2. Kirim bersama `sejak`.
/// 3. Dalam satu transaksi: hapus antrean yang terkirim, tandai yang
///    ditolak, terapkan data dari server, simpan `waktu_server` apa adanya.
/// 4. Ulangi bila antrean masih tersisa.
class LayananSinkron {
  LayananSinkron(
    this._db,
    this._klien, {
    required this._waktuSekarang,
    this.zonaPerangkat = zonaCadangan,
  });

  final AppDatabase _db;
  final KlienApi _klien;
  final DateTime Function() _waktuSekarang;

  /// Zona HP, dikirim sebagai `zona_waktu` periode haid. Server memakainya
  /// untuk menolak tanggal yang belum tiba, lalu tidak menyimpannya.
  final String zonaPerangkat;

  /// Pengaman bila antrean terus bertambah selagi dikirim.
  static const putaranMaksimal = 20;

  Future<HasilSinkron>? _berjalan;

  /// Menjalankan sinkron, atau ikut menunggu sinkron yang sedang berjalan.
  /// Melempar [KesalahanApi] bila gagal; antrean tetap utuh.
  Future<HasilSinkron> sinkron() {
    final berjalan = _berjalan;
    if (berjalan != null) return berjalan;
    final baru = _jalankan().whenComplete(() => _berjalan = null);
    _berjalan = baru;
    return baru;
  }

  Future<HasilSinkron> _jalankan() async {
    final hasil = HasilSinkron();
    for (var putaran = 0; putaran < putaranMaksimal; putaran++) {
      final kiriman = await _siapkanKiriman(_waktuSekarang());
      final sejak = (await _db.select(_db.pengaturanSinkron).getSingle()).sejak;
      final balasan = BalasanSinkron.dariJson(
        await _klien.sinkron(kiriman.keJson(sejak)),
      );
      hasil.selisihJam = balasan.waktuServerUtc.difference(
        _waktuSekarang().toUtc(),
      );
      await _terapkan(kiriman, balasan, hasil);
      if (!kiriman.masihAdaSisa) break;
    }
    return hasil;
  }

  // ---------- Menyiapkan kiriman ----------

  Future<KirimanSinkron> _siapkanKiriman(DateTime sekarang) async {
    final semua = await _db.select(_db.antreanKirim).get();
    final siap = kelompokkanAntrean(semua)
        .where((i) => i.bolehDikirimPada(sekarang))
        .toList();

    final jadwalSiap = siap.where((i) => i.jenis == JenisData.jadwal.nilai);
    final logSiap = siap.where((i) => i.jenis == JenisData.logMinum.nilai);
    final itemJadwal = jadwalSiap.take(batasItemPerKirim).toList();
    final jadwalTersisa = jadwalSiap.length > batasItemPerKirim;
    final itemLog = jadwalTersisa
        ? <ItemAntrean>[]
        : logSiap.take(batasItemPerKirim).toList();
    // Periode haid dan profil tidak bergantung pada jadwal, jadi selalu ikut.
    final periodeSiap = siap.where(
      (i) => i.jenis == JenisData.periodeHaid.nilai,
    );
    final itemPeriode = periodeSiap.take(batasItemPerKirim).toList();
    // Profil hanya satu per akun; yang terbaru dibaca dari tabel.
    final itemProfil = siap
        .where((i) => i.jenis == JenisData.profil.nilai)
        .toList();
    final masihAdaSisa =
        jadwalTersisa ||
        logSiap.length > itemLog.length ||
        periodeSiap.length > itemPeriode.length;

    final dataJadwal = await (_db.select(
      _db.jadwal,
    )..where((t) => t.id.isIn(itemJadwal.map((i) => i.dataId)))).get();
    final dataLog = await (_db.select(
      _db.logMinum,
    )..where((t) => t.id.isIn(itemLog.map((i) => i.dataId)))).get();

    final dataPeriode = await (_db.select(
      _db.periodeHaid,
    )..where((t) => t.id.isIn(itemPeriode.map((i) => i.dataId)))).get();
    final dataProfil = await (_db.select(
      _db.profilPengguna,
    )..where((t) => t.penggunaId.isIn(itemProfil.map((i) => i.dataId)))).get();

    return KirimanSinkron(
      itemJadwal: itemJadwal,
      itemLog: itemLog,
      itemPeriode: itemPeriode,
      itemProfil: itemProfil,
      jadwal: dataJadwal,
      log: dataLog,
      periode: dataPeriode,
      profil: dataProfil.isEmpty ? null : dataProfil.first,
      zonaWaktu: zonaPerangkat,
      masihAdaSisa: masihAdaSisa,
    );
  }

  // ---------- Menerapkan balasan ----------

  Future<void> _terapkan(
    KirimanSinkron kiriman,
    BalasanSinkron balasan,
    HasilSinkron hasil,
  ) {
    final sekarang = _waktuSekarang().toUtc();
    return _db.transaction(() async {
      for (final item in kiriman.semuaItem) {
        final alasan = balasan.ditolak[_kunciDitolak(item)];
        if (alasan == null || alasan == alasanPerubahanTidakDiizinkan) {
          // Diterima, atau ditolak tetapi versi server ikut dibalas dan
          // diterapkan di bawah. Keduanya selesai.
          await _hapusEntri(item);
          if (alasan == null) hasil.terkirim++;
        } else {
          await _tandaiDitolak(item, alasan, sekarang);
          if (alasan == alasanPeriodeBertumpangTindih) {
            await _singkirkanPeriodeBentrok(item.dataId, balasan, sekarang);
          }
        }
        if (alasan != null) hasil.ditolak++;
      }

      for (final j in balasan.jadwal) {
        if (await _terapkanJadwal(j)) hasil.jadwalDiterapkan++;
      }
      for (final l in balasan.log) {
        if (await _terapkanLog(l)) hasil.logDiterapkan++;
      }

      // Data haid hanya disimpan atas nama pemilik data HP ini.
      final pemilik =
          (await _db.select(_db.pengaturanSinkron).getSingle()).pemilikId;
      if (pemilik != null) {
        for (final p in balasan.periode) {
          if (await _terapkanPeriode(p, pemilik)) hasil.periodeDiterapkan++;
        }
        final profil = balasan.profil;
        if (profil != null) await _terapkanProfil(profil, pemilik);
      }

      await _db
          .update(_db.pengaturanSinkron)
          .write(
            PengaturanSinkronCompanion(
              // Disimpan apa adanya, tanpa diubah ke DateTime, agar
              // mikrodetiknya tidak hilang.
              sejak: Value(balasan.waktuServer),
              terakhirSinkron: Value(sekarang),
            ),
          );
    });
  }

  /// Kunci item di daftar `ditolak`. Profil ditolak dengan `id` kosong
  /// (docs/05), sedangkan di antrean `data_id`-nya id pengguna.
  static String _kunciDitolak(ItemAntrean item) {
    if (item.jenis == JenisData.profil.nilai) return '${item.jenis}|';
    return '${item.jenis}|${item.dataId}';
  }

  /// Periode yang ditolak karena bertabrakan dengan periode lain di server
  /// (misalnya dicatat dari HP lain). Data server yang dipakai: periode yang
  /// bertabrakan ikut dibalas dan diterapkan. Periode di HP ini disembunyikan
  /// (hapus lunak lokal, tidak dikirim) agar tampilan tidak menunjukkan dua
  /// haid sekaligus. Entri antreannya tetap bertanda ditolak, sehingga
  /// terhitung "tidak diterima server" di Profil, tidak dibuang diam-diam.
  Future<void> _singkirkanPeriodeBentrok(
    String id,
    BalasanSinkron balasan,
    DateTime sekarang,
  ) async {
    // Bila server membalas versi periode ini sendiri, versi itu yang dipakai.
    if (balasan.periode.any((p) => p.id == id)) return;
    await (_db.update(_db.periodeHaid)
          ..where((t) => t.id.equals(id) & t.dihapusPada.isNull()))
        .write(PeriodeHaidCompanion(dihapusPada: Value(sekarang)));
  }

  /// Menghapus entri yang sudah terkirim. Entri yang masuk selagi permintaan
  /// berjalan (id lebih besar) tetap tinggal.
  Future<void> _hapusEntri(ItemAntrean item) {
    return (_db.delete(_db.antreanKirim)..where(
          (t) =>
              t.jenis.equals(item.jenis) &
              t.dataId.equals(item.dataId) &
              t.id.isSmallerOrEqualValue(item.idTerakhir),
        ))
        .go();
  }

  /// Menyisakan satu entri terbaru dengan tanda ditolak, agar tidak dikirim
  /// tanpa henti tetapi juga tidak dibuang diam-diam.
  Future<void> _tandaiDitolak(
    ItemAntrean item,
    String alasan,
    DateTime sekarang,
  ) async {
    final terakhir = item.entri.last;
    await (_db.delete(_db.antreanKirim)..where(
          (t) =>
              t.jenis.equals(item.jenis) &
              t.dataId.equals(item.dataId) &
              t.id.isSmallerThanValue(item.idTerakhir),
        ))
        .go();
    await (_db.update(
      _db.antreanKirim,
    )..where((t) => t.id.equals(item.idTerakhir))).write(
      AntreanKirimCompanion(
        alasanDitolak: Value(alasan),
        jumlahDitolak: Value(terakhir.jumlahDitolak + 1),
        ditolakPada: Value(sekarang),
      ),
    );
  }

  /// True bila data ini masih punya perubahan di HP yang belum terkirim,
  /// termasuk yang ditolak sementara dan menunggu dicoba lagi. Perubahan di
  /// HP lebih baru daripada balasan, jadi tidak ditimpa. Hanya entri yang
  /// sudah berhenti dikirim yang boleh ditimpa versi server.
  Future<bool> _masihMenunggu(JenisData jenis, String id) async {
    final sisa = await (_db.select(
      _db.antreanKirim,
    )..where((t) => t.jenis.equals(jenis.nilai) & t.dataId.equals(id))).get();
    return sisa.any((e) => !sudahBerhenti(e));
  }

  Future<bool> _terapkanJadwal(JadwalData j) async {
    if (await _masihMenunggu(JenisData.jadwal, j.id)) return false;
    await _db.into(_db.jadwal).insertOnConflictUpdate(j);
    return true;
  }

  Future<bool> _terapkanPeriode(PeriodeDariServer p, String pemilik) async {
    if (await _masihMenunggu(JenisData.periodeHaid, p.id)) return false;
    await _db
        .into(_db.periodeHaid)
        .insertOnConflictUpdate(
          PeriodeHaidCompanion.insert(
            id: p.id,
            penggunaId: pemilik,
            mulai: p.mulai,
            selesai: Value(p.selesai),
            dihapusPada: Value(p.dihapusPada),
            dibuatPada: p.dibuatPada,
            diperbaruiPada: p.diperbaruiPada,
          ),
        );
    return true;
  }

  /// Jawaban `pernah_haid` dari server. Jawaban di HP yang belum terkirim
  /// lebih baru, jadi tidak ditimpa. Penanda kartu ditutup tidak berubah.
  Future<void> _terapkanProfil(ProfilDariServer profil, String pemilik) async {
    if (await _masihMenunggu(JenisData.profil, pemilik)) return;
    await _db
        .into(_db.profilPengguna)
        .insert(
          ProfilPenggunaCompanion.insert(
            penggunaId: pemilik,
            pernahHaid: Value(profil.pernahHaid),
            diperbaruiPada: Value(profil.diperbaruiPada),
          ),
          onConflict: DoUpdate(
            (_) => ProfilPenggunaCompanion(
              pernahHaid: Value(profil.pernahHaid),
              diperbaruiPada: Value(profil.diperbaruiPada),
            ),
          ),
        );
  }

  Future<bool> _terapkanLog(LogMinumData l) async {
    if (await _masihMenunggu(JenisData.logMinum, l.id)) return false;
    final adaJadwal = await (_db.select(
      _db.jadwal,
    )..where((t) => t.id.equals(l.jadwalId))).getSingleOrNull();
    // Jadwal selalu ikut dibalas lebih dulu; bila tetap tidak ada, lewati
    // daripada melanggar kunci asing.
    if (adaJadwal == null) return false;

    // Server menyimpan log lain untuk kejadian yang sama: log server
    // menang, log di HP beserta antreannya dibuang.
    final bentrok =
        await (_db.select(_db.logMinum)..where(
              (t) =>
                  t.jadwalId.equals(l.jadwalId) &
                  t.tanggalTerjadwal.equals(l.tanggalTerjadwal) &
                  t.id.equals(l.id).not(),
            ))
            .get();
    for (final lama in bentrok) {
      await (_db.delete(_db.antreanKirim)..where(
            (t) =>
                t.jenis.equals(JenisData.logMinum.nilai) &
                t.dataId.equals(lama.id),
          ))
          .go();
      await (_db.delete(_db.logMinum)..where((t) => t.id.equals(lama.id))).go();
    }

    await _db.into(_db.logMinum).insertOnConflictUpdate(l);
    // Kejadian sudah tercatat, jadi hitungan tunda lokal tidak diperlukan.
    await (_db.delete(_db.tunda)..where(
          (t) =>
              t.jadwalId.equals(l.jadwalId) &
              t.tanggalTerjadwal.equals(l.tanggalTerjadwal),
        ))
        .go();
    return true;
  }
}

/// Isi satu permintaan `/sinkron`.
class KirimanSinkron {
  KirimanSinkron({
    required this.itemJadwal,
    required this.itemLog,
    required this.jadwal,
    required this.log,
    required this.masihAdaSisa,
    this.itemPeriode = const [],
    this.itemProfil = const [],
    this.periode = const [],
    this.profil,
    this.zonaWaktu = zonaCadangan,
  });

  final List<ItemAntrean> itemJadwal;
  final List<ItemAntrean> itemLog;
  final List<ItemAntrean> itemPeriode;
  final List<ItemAntrean> itemProfil;
  final List<JadwalData> jadwal;
  final List<LogMinumData> log;
  final List<PeriodeHaidData> periode;

  /// Profil yang dikirim, atau `null` bila jawaban tidak berubah.
  final ProfilPenggunaData? profil;

  /// Zona HP untuk `zona_waktu` periode haid.
  final String zonaWaktu;

  /// Antrean masih punya item yang belum masuk permintaan ini.
  final bool masihAdaSisa;

  List<ItemAntrean> get semuaItem => [
    ...itemJadwal,
    ...itemLog,
    ...itemPeriode,
    ...itemProfil,
  ];

  /// `periode_haid` dan `profil` hanya dikirim bila ada isinya, sehingga
  /// permintaan tanpa data haid sama persis dengan sebelumnya.
  Map<String, dynamic> keJson(String? sejak) => {
    'sejak': sejak,
    'jadwal': [for (final j in jadwal) jadwalKeJson(j)],
    'log_minum': [for (final l in log) logKeJson(l)],
    if (periode.isNotEmpty)
      'periode_haid': [for (final p in periode) periodeKeJson(p, zonaWaktu)],
    if (profil != null) 'profil': profilKeJson(profil!),
  };
}

String _waktu(DateTime w) => w.toUtc().toIso8601String();

Map<String, dynamic> jadwalKeJson(JadwalData j) => {
  'id': j.id,
  'jam': j.jam,
  'zona_waktu': j.zonaWaktu,
  'hari_minggu': j.hariMinggu,
  'tanggal_mulai': j.tanggalMulai,
  'tanggal_selesai': j.tanggalSelesai,
  'dihapus_pada': j.dihapusPada == null ? null : _waktu(j.dihapusPada!),
  'dibuat_pada': _waktu(j.dibuatPada),
  'diperbarui_pada': _waktu(j.diperbaruiPada),
};

Map<String, dynamic> logKeJson(LogMinumData l) => {
  'id': l.id,
  'jadwal_id': l.jadwalId,
  'tanggal_terjadwal': l.tanggalTerjadwal,
  'status': l.status,
  'jumlah_tunda': l.jumlahTunda,
  'dikonfirmasi_pada': _waktu(l.dikonfirmasiPada),
};

/// Satu periode haid seperti dikirim ke server (docs/05).
Map<String, dynamic> periodeKeJson(PeriodeHaidData p, String zonaWaktu) => {
  'id': p.id,
  'mulai': p.mulai,
  'selesai': p.selesai,
  'zona_waktu': zonaWaktu,
  'dihapus_pada': p.dihapusPada == null ? null : _waktu(p.dihapusPada!),
  'dibuat_pada': _waktu(p.dibuatPada),
  'diperbarui_pada': _waktu(p.diperbaruiPada),
};

Map<String, dynamic> profilKeJson(ProfilPenggunaData p) => {
  'pernah_haid': p.pernahHaid,
  'diperbarui_pada': p.diperbaruiPada == null
      ? null
      : _waktu(p.diperbaruiPada!),
};

/// Periode haid di balasan server. Tanpa `pengguna_id` dan `zona_waktu`.
class PeriodeDariServer {
  const PeriodeDariServer({
    required this.id,
    required this.mulai,
    required this.selesai,
    required this.dihapusPada,
    required this.dibuatPada,
    required this.diperbaruiPada,
  });

  final String id;
  final String mulai;
  final String? selesai;
  final DateTime? dihapusPada;
  final DateTime dibuatPada;
  final DateTime diperbaruiPada;
}

/// Objek `profil` di balasan server.
class ProfilDariServer {
  const ProfilDariServer({this.pernahHaid, this.diperbaruiPada});

  final bool? pernahHaid;
  final DateTime? diperbaruiPada;
}

/// Balasan `/sinkron` yang sudah dibaca. Balasan yang bentuknya tidak
/// sesuai ditolak seluruhnya, tanpa mengubah apa pun di HP.
class BalasanSinkron {
  BalasanSinkron({
    required this.waktuServer,
    required this.waktuServerUtc,
    required this.jadwal,
    required this.log,
    required this.ditolak,
    this.periode = const [],
    this.profil,
  });

  /// Teks `waktu_server` persis seperti dikirim server.
  final String waktuServer;
  final DateTime waktuServerUtc;
  final List<JadwalData> jadwal;
  final List<LogMinumData> log;
  final List<PeriodeDariServer> periode;

  /// `null` bila server lama tidak mengirim `profil`.
  final ProfilDariServer? profil;

  /// Kunci `jenis|id`, nilai alasan.
  final Map<String, String> ditolak;

  factory BalasanSinkron.dariJson(Map<String, dynamic> json) {
    try {
      final waktuServer = json['waktu_server'] as String;
      return BalasanSinkron(
        waktuServer: waktuServer,
        waktuServerUtc: DateTime.parse(waktuServer).toUtc(),
        jadwal: [
          for (final j in (json['jadwal'] as List? ?? const []))
            _jadwalDariJson(j as Map<String, dynamic>),
        ],
        log: [
          for (final l in (json['log_minum'] as List? ?? const []))
            _logDariJson(l as Map<String, dynamic>),
        ],
        periode: [
          for (final p in (json['periode_haid'] as List? ?? const []))
            _periodeDariJson(p as Map<String, dynamic>),
        ],
        profil: json['profil'] == null
            ? null
            : _profilDariJson(json['profil'] as Map<String, dynamic>),
        ditolak: {
          for (final d in (json['ditolak'] as List? ?? const []))
            '${(d as Map)['jenis']}|${d['id']}': d['alasan'] as String,
        },
      );
    } on TypeError {
      throw const KesalahanApi(JenisKesalahan.lainnya);
    } on FormatException {
      throw const KesalahanApi(JenisKesalahan.lainnya);
    }
  }

  static DateTime _waktu(Object? teks) =>
      DateTime.parse(teks as String).toUtc();

  static JadwalData _jadwalDariJson(Map<String, dynamic> j) => JadwalData(
    id: j['id'] as String,
    jam: j['jam'] as String,
    zonaWaktu: j['zona_waktu'] as String,
    // Server lama (sebelum migrasi 000008) tidak mengirim hari_minggu.
    hariMinggu: j['hari_minggu'] as int?,
    tanggalMulai: j['tanggal_mulai'] as String,
    tanggalSelesai: j['tanggal_selesai'] as String?,
    dihapusPada: j['dihapus_pada'] == null ? null : _waktu(j['dihapus_pada']),
    dibuatPada: _waktu(j['dibuat_pada']),
    diperbaruiPada: _waktu(j['diperbarui_pada']),
  );

  static PeriodeDariServer _periodeDariJson(Map<String, dynamic> p) =>
      PeriodeDariServer(
        id: p['id'] as String,
        mulai: p['mulai'] as String,
        selesai: p['selesai'] as String?,
        dihapusPada: p['dihapus_pada'] == null
            ? null
            : _waktu(p['dihapus_pada']),
        dibuatPada: _waktu(p['dibuat_pada']),
        diperbaruiPada: _waktu(p['diperbarui_pada']),
      );

  static ProfilDariServer _profilDariJson(Map<String, dynamic> p) =>
      ProfilDariServer(
        pernahHaid: p['pernah_haid'] as bool?,
        diperbaruiPada: p['diperbarui_pada'] == null
            ? null
            : _waktu(p['diperbarui_pada']),
      );

  static LogMinumData _logDariJson(Map<String, dynamic> l) => LogMinumData(
    id: l['id'] as String,
    jadwalId: l['jadwal_id'] as String,
    tanggalTerjadwal: l['tanggal_terjadwal'] as String,
    status: l['status'] as String,
    jumlahTunda: l['jumlah_tunda'] as int,
    dikonfirmasiPada: _waktu(l['dikonfirmasi_pada']),
  );
}
