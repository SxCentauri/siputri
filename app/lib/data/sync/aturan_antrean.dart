import '../local/database.dart';

// Aturan antrean kirim untuk item yang ditolak server. Ditulis
// sebagai fungsi murni agar mudah diuji dan dijelaskan.

/// Alasan penolakan dari server.
const alasanDataTidakValid = 'data_tidak_valid';
const alasanIdTidakDapatDipakai = 'id_tidak_dapat_dipakai';
const alasanPerubahanTidakDiizinkan = 'perubahan_tidak_diizinkan';
const alasanJadwalTidakDitemukan = 'jadwal_tidak_ditemukan';
const alasanTanggalDiLuarJadwal = 'tanggal_di_luar_jadwal';

/// Alasan periode haid.
const alasanTanggalMasaDepan = 'tanggal_masa_depan';
const alasanPeriodeBertumpangTindih = 'periode_bertumpang_tindih';

/// Alasan yang mungkin hanya sementara, jadi boleh dicoba lagi.
/// `tanggal_masa_depan` sama dengan `tanggal_di_luar_jadwal`: jam HP bisa
/// salah, jadi dicoba lagi terbatas (docs/05).
const alasanSementara = {
  alasanJadwalTidakDitemukan,
  alasanTanggalDiLuarJadwal,
  alasanTanggalMasaDepan,
};

/// Jeda sebelum item dengan alasan sementara dikirim lagi.
const jedaCobaLagi = Duration(hours: 1);

/// Setelah ditolak sebanyak ini, item berhenti dikirim.
const batasDitolak = 5;

/// Paling banyak item per jenis dalam satu permintaan `/sinkron`.
const batasItemPerKirim = 500;

/// True bila entri antrean tidak akan dikirim lagi secara otomatis:
/// alasannya pasti, atau alasan sementara sudah terlalu sering ditolak.
bool sudahBerhenti(AntreanKirimData entri) {
  final alasan = entri.alasanDitolak;
  if (alasan == null) return false;
  if (!alasanSementara.contains(alasan)) return true;
  return entri.jumlahDitolak >= batasDitolak;
}

/// True bila entri antrean boleh ikut dikirim pada [sekarang].
bool bolehDikirim(AntreanKirimData entri, DateTime sekarang) {
  if (entri.alasanDitolak == null) return true;
  if (sudahBerhenti(entri)) return false;
  final ditolakPada = entri.ditolakPada;
  if (ditolakPada == null) return true;
  return !sekarang.toUtc().isBefore(ditolakPada.toUtc().add(jedaCobaLagi));
}

/// Satu data (jadwal atau log) di antrean, bisa terdiri dari beberapa entri
/// karena data yang sama bisa berubah beberapa kali sebelum terkirim.
class ItemAntrean {
  ItemAntrean(this.jenis, this.dataId);

  final String jenis;
  final String dataId;
  final List<AntreanKirimData> entri = [];

  /// Entri terbaru. Batas entri yang boleh dihapus setelah terkirim: entri
  /// yang masuk selagi permintaan berjalan punya id lebih besar dan tetap
  /// tinggal untuk dikirim berikutnya.
  int get idTerakhir => entri.last.id;

  int get idPertama => entri.first.id;

  /// Item dikirim bila ada satu saja entri yang boleh dikirim, mis. data
  /// yang pernah ditolak lalu diubah lagi oleh pengguna.
  bool bolehDikirimPada(DateTime sekarang) =>
      entri.any((e) => bolehDikirim(e, sekarang));

  /// Semua entri sudah berhenti: dihitung sebagai "tidak diterima server".
  bool get berhenti => entri.every(sudahBerhenti);
}

/// Jeda sebelum mengulang kiriman yang gagal seluruhnya, misalnya tanpa
/// internet. Berbeda dari [jedaCobaLagi], yang berlaku untuk satu
/// item yang ditolak server.
const jedaUlangKirim = [
  Duration(seconds: 15),
  Duration(minutes: 1),
  Duration(minutes: 5),
  Duration(minutes: 15),
];

/// Jeda setelah kegagalan ke-[gagalKe] berturut-turut (mulai dari 1).
/// Setelah daftar habis, jedanya tetap yang terakhir.
Duration jedaSetelahGagal(int gagalKe) {
  final indeks = gagalKe.clamp(1, jedaUlangKirim.length) - 1;
  return jedaUlangKirim[indeks];
}

/// True bila ada data yang boleh dikirim pada [sekarang]. Item yang ditolak
/// dan masih menunggu gilirannya tidak dihitung.
bool adaYangSiapDikirim(List<AntreanKirimData> semua, DateTime sekarang) =>
    kelompokkanAntrean(semua).any((i) => i.bolehDikirimPada(sekarang));

/// Mengelompokkan entri antrean (urut id) per data.
List<ItemAntrean> kelompokkanAntrean(List<AntreanKirimData> semua) {
  final peta = <String, ItemAntrean>{};
  final urut = [...semua]..sort((a, b) => a.id.compareTo(b.id));
  for (final e in urut) {
    peta
        .putIfAbsent(
          '${e.jenis}|${e.dataId}',
          () => ItemAntrean(e.jenis, e.dataId),
        )
        .entri
        .add(e);
  }
  final hasil = peta.values.toList()
    ..sort((a, b) => a.idPertama.compareTo(b.idPertama));
  return hasil;
}

/// Ringkasan antrean untuk ditampilkan di Profil.
class RingkasanAntrean {
  const RingkasanAntrean({required this.belumTerkirim, required this.ditolak});

  /// Data yang masih menunggu dikirim (termasuk yang menunggu dicoba lagi).
  final int belumTerkirim;

  /// Data yang berhenti dikirim karena ditolak server.
  final int ditolak;
}

RingkasanAntrean ringkasAntrean(List<AntreanKirimData> semua) {
  var belum = 0;
  var ditolak = 0;
  for (final item in kelompokkanAntrean(semua)) {
    if (item.berhenti) {
      ditolak++;
    } else {
      belum++;
    }
  }
  return RingkasanAntrean(belumTerkirim: belum, ditolak: ditolak);
}
