import 'dart:async';
import 'dart:io';

/// Tiruan sederhana aturan `/sinkron` di backend:
/// upsert berdasarkan id, log tidak bisa diubah, konflik log dibalas versi
/// server, `sejak` dibandingkan dengan waktu server menerima data.
class ServerSinkronPalsu {
  int _detak = 0;

  /// Jadwal dan log tersimpan, beserta detak saat diterima.
  final Map<String, Map<String, dynamic>> jadwal = {};
  final Map<String, Map<String, dynamic>> log = {};
  final Map<String, int> _diterima = {};

  /// Periode haid tersimpan (tanpa `zona_waktu`).
  final Map<String, Map<String, dynamic>> periode = {};

  /// Jawaban `pernah_haid` tersimpan dan waktunya.
  Map<String, dynamic> profil = {'pernah_haid': null, 'diperbarui_pada': null};

  /// "Hari ini" menurut server untuk menolak `tanggal_masa_depan`.
  String hariIniServer = '2026-12-10';

  /// Paksa penolakan: id -> alasan.
  final Map<String, String> tolak = {};

  /// Bila true, permintaan diproses lalu balasannya "hilang" di jaringan.
  bool putusSetelahSimpan = false;

  /// Dipanggil saat permintaan diproses, mis. untuk mengubah data di HP
  /// selagi permintaan berjalan.
  FutureOr<void> Function()? selagiBerjalan;

  /// Jam server yang dibalas. Bawaan sama dengan waktu tes.
  String Function(int detak) waktuServer = (d) =>
      '2026-12-10T02:00:00.${d.toString().padLeft(6, '0')}Z';

  final List<Map<String, dynamic>> permintaan = [];

  String _kunci(String jenis, String id) => '$jenis|$id';

  /// Menyimpan data seolah dikirim HP lain.
  void simpanJadwal(Map<String, dynamic> j) {
    _detak++;
    jadwal[j['id'] as String] = j;
    _diterima[_kunci('jadwal', j['id'] as String)] = _detak;
  }

  /// Menyimpan periode seolah dikirim HP lain.
  void simpanPeriode(Map<String, dynamic> p) {
    _detak++;
    periode[p['id'] as String] = {...p}..remove('zona_waktu');
    _diterima[_kunci('periode_haid', p['id'] as String)] = _detak;
  }

  void simpanLog(Map<String, dynamic> l) {
    _detak++;
    log[l['id'] as String] = l;
    _diterima[_kunci('log_minum', l['id'] as String)] = _detak;
  }

  Future<Map<String, dynamic>> tangani(Map<String, dynamic> isi) async {
    permintaan.add(isi);
    final daftarJadwal = (isi['jadwal'] as List).cast<Map<String, dynamic>>();
    final daftarLog = (isi['log_minum'] as List).cast<Map<String, dynamic>>();
    if (daftarJadwal.length > 500 || daftarLog.length > 500) {
      throw StateError('lebih dari 500 item dalam satu permintaan');
    }
    await selagiBerjalan?.call();

    final sejak = _detakDari(isi['sejak'] as String?);
    _detak++;
    final ditolak = <Map<String, dynamic>>[];
    final dibalasPaksa = <String>{};

    for (final j in daftarJadwal) {
      final id = j['id'] as String;
      final alasan = tolak[id];
      if (alasan != null) {
        ditolak.add({'jenis': 'jadwal', 'id': id, 'alasan': alasan});
        if (alasan == 'perubahan_tidak_diizinkan') {
          dibalasPaksa.add(_kunci('jadwal', id));
        }
        continue;
      }
      final lama = jadwal[id];
      if (lama == null ||
          DateTime.parse(j['diperbarui_pada'] as String)
              .isAfter(DateTime.parse(lama['diperbarui_pada'] as String))) {
        jadwal[id] = j;
        _diterima[_kunci('jadwal', id)] = _detak;
      }
    }

    for (final l in daftarLog) {
      final id = l['id'] as String;
      final alasan = tolak[id];
      if (alasan != null) {
        ditolak.add({'jenis': 'log_minum', 'id': id, 'alasan': alasan});
        continue;
      }
      if (!jadwal.containsKey(l['jadwal_id'])) {
        ditolak.add({
          'jenis': 'log_minum',
          'id': id,
          'alasan': 'jadwal_tidak_ditemukan',
        });
        continue;
      }
      if (log.containsKey(id)) continue; // Kiriman ulang: tidak diubah.
      final bentrok = log.values.where(
        (x) =>
            x['jadwal_id'] == l['jadwal_id'] &&
            x['tanggal_terjadwal'] == l['tanggal_terjadwal'],
      );
      if (bentrok.isNotEmpty) {
        dibalasPaksa.add(_kunci('log_minum', bentrok.first['id'] as String));
        continue;
      }
      log[id] = l;
      _diterima[_kunci('log_minum', id)] = _detak;
    }

    final daftarPeriode =
        ((isi['periode_haid'] as List?) ?? const [])
            .cast<Map<String, dynamic>>()
            .toList()
          // Penghapusan dulu, lalu menurut mulai (docs/05).
          ..sort((a, b) {
            final ha = a['dihapus_pada'] == null ? 1 : 0;
            final hb = b['dihapus_pada'] == null ? 1 : 0;
            if (ha != hb) return ha.compareTo(hb);
            return (a['mulai'] as String).compareTo(b['mulai'] as String);
          });
    for (final p in daftarPeriode) {
      _terimaPeriode(p, ditolak, dibalasPaksa);
    }
    final profilBaru = isi['profil'] as Map<String, dynamic>?;
    if (profilBaru != null) {
      final lama = profil['diperbarui_pada'] as String?;
      final kiriman = profilBaru['diperbarui_pada'] as String;
      if (lama == null ||
          DateTime.parse(kiriman).isAfter(DateTime.parse(lama))) {
        profil = {...profilBaru};
      }
    }

    if (putusSetelahSimpan) {
      putusSetelahSimpan = false;
      throw const SocketException('balasan hilang');
    }

    bool baru(String jenis, String id) =>
        dibalasPaksa.contains(_kunci(jenis, id)) ||
        (_diterima[_kunci(jenis, id)] ?? 0) > sejak;

    return {
      'waktu_server': waktuServer(_detak),
      'jadwal': [
        for (final j in jadwal.values)
          if (baru('jadwal', j['id'] as String)) j,
      ],
      'log_minum': [
        for (final l in log.values)
          if (baru('log_minum', l['id'] as String)) l,
      ],
      'periode_haid': [
        for (final p in periode.values)
          if (baru('periode_haid', p['id'] as String) &&
              (sejak > 0 ||
                  p['dihapus_pada'] == null ||
                  dibalasPaksa.contains(
                    _kunci('periode_haid', p['id'] as String),
                  )))
            p,
      ],
      'profil': profil,
      'ditolak': ditolak,
    };
  }

  void _terimaPeriode(
    Map<String, dynamic> p,
    List<Map<String, dynamic>> ditolak,
    Set<String> dibalasPaksa,
  ) {
    final id = p['id'] as String;
    void tolakDengan(String alasan) =>
        ditolak.add({'jenis': 'periode_haid', 'id': id, 'alasan': alasan});

    final paksa = tolak[id];
    if (paksa != null) {
      tolakDengan(paksa);
      return;
    }
    final lama = periode[id];
    final dihapus = p['dihapus_pada'] != null;
    if (lama == null && dihapus) return; // Dibuat lalu dibatalkan.
    if (lama != null && lama['dihapus_pada'] != null && !dihapus) {
      tolakDengan('perubahan_tidak_diizinkan');
      dibalasPaksa.add(_kunci('periode_haid', id));
      return;
    }
    if (lama != null &&
        !DateTime.parse(p['diperbarui_pada'] as String)
            .isAfter(DateTime.parse(lama['diperbarui_pada'] as String))) {
      return; // Kiriman ulang atau lebih lama.
    }
    if (!dihapus) {
      final mulai = p['mulai'] as String;
      final selesai = p['selesai'] as String?;
      if (mulai.compareTo(hariIniServer) > 0 ||
          (selesai != null && selesai.compareTo(hariIniServer) > 0)) {
        tolakDengan('tanggal_masa_depan');
        return;
      }
      final bentrok = periode.values.where((x) {
        if (x['id'] == id || x['dihapus_pada'] != null) return false;
        final xm = x['mulai'] as String;
        final xs = x['selesai'] as String?;
        final mulaiSebelumAkhirX = xs == null || mulai.compareTo(xs) <= 0;
        final xSebelumAkhir = selesai == null || xm.compareTo(selesai) <= 0;
        return mulaiSebelumAkhirX && xSebelumAkhir;
      }).toList();
      if (bentrok.isNotEmpty) {
        tolakDengan('periode_bertumpang_tindih');
        for (final x in bentrok) {
          dibalasPaksa.add(_kunci('periode_haid', x['id'] as String));
        }
        if (lama != null) dibalasPaksa.add(_kunci('periode_haid', id));
        return;
      }
    }
    final simpan = {...p}..remove('zona_waktu');
    if (lama != null) simpan['dibuat_pada'] = lama['dibuat_pada'];
    periode[id] = simpan;
    _diterima[_kunci('periode_haid', id)] = _detak;
  }

  int _detakDari(String? sejak) {
    if (sejak == null) return 0;
    final cocok = RegExp(r'\.(\d{6})Z$').firstMatch(sejak);
    return cocok == null ? 0 : int.parse(cocok.group(1)!);
  }
}
