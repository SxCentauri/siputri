import 'format_waktu.dart';
import 'zona_waktu.dart';

// Aturan kejadian jadwal: mingguan di hari biasa, harian selama hari
// haid yang dihitung. Fungsi murni, aturannya sama persis dengan server
// (backend/internal/service/kejadian.go) dan diuji dengan kasus bersama
// docs/kasus-uji/kejadian-jadwal.json.

/// Zona untuk "hari ini" dan tanggal pencatatan haid. Aturan produk
/// memakai WIB apa pun zona HP.
const zonaHaid = 'Asia/Jakarta';

/// Jenis satu kejadian jadwal.
enum JenisKejadian {
  /// Pada hari minum mingguan jadwal.
  mingguan,

  /// Pada hari haid yang dihitung, menggantikan kejadian mingguan.
  harian,
}

/// Data periode haid yang dibutuhkan untuk menghitung kejadian.
class PeriodeUntukKejadian {
  const PeriodeUntukKejadian({
    required this.mulai,
    required this.dibuatPada,
    this.selesai,
    this.dihapus = false,
  });

  /// `YYYY-MM-DD`
  final String mulai;

  /// `YYYY-MM-DD`, kosong bila haid masih berjalan.
  final String? selesai;

  /// Saat "Saya sedang haid" ditekan (jam HP). Tanggal WIB-nya adalah
  /// tanggal pencatatan.
  final DateTime dibuatPada;
  final bool dihapus;
}

/// Tanggal pencatatan haid: tanggal WIB dari [dibuatPada].
String tanggalPencatatanHaid(DateTime dibuatPada) =>
    hariIniDiZona(dibuatPada, zonaHaid);

/// Hari haid yang dihitung (HHD) satu pengguna: tanggal di dalam periode
/// (mulai sampai selesai, termasuk hari selesai; periode terbuka sampai
/// [hariIniWib]) dan tidak sebelum tanggal pencatatan. Periode yang dihapus
/// diabaikan.
///
/// Untuk menghitung status, [hariIniWib] adalah hari ini WIB. Untuk
/// merencanakan pengingat hari mendatang, pemanggil memberi tanggal akhir
/// jendela, karena haid yang belum ditutup dianggap berlanjut.
class HariHaid {
  const HariHaid._(this._rentang);

  /// Tidak ada hari haid.
  static const kosong = HariHaid._([]);

  factory HariHaid.dari(
    Iterable<PeriodeUntukKejadian> periode, {
    required String hariIniWib,
  }) {
    final rentang = <(String, String)>[];
    for (final p in periode) {
      if (p.dihapus) continue;
      final pencatatan = tanggalPencatatanHaid(p.dibuatPada);
      final awal = p.mulai.compareTo(pencatatan) >= 0 ? p.mulai : pencatatan;
      final akhir = p.selesai ?? hariIniWib;
      if (awal.compareTo(akhir) <= 0) rentang.add((awal, akhir));
    }
    return HariHaid._(rentang);
  }

  final List<(String, String)> _rentang;

  /// Benar bila [tanggal] (`YYYY-MM-DD`) adalah hari haid yang dihitung.
  bool dihitung(String tanggal) => _rentang.any(
    (r) => tanggal.compareTo(r.$1) >= 0 && tanggal.compareTo(r.$2) <= 0,
  );
}

/// Nomor hari ISO dari tanggal: Senin 1 sampai Minggu 7.
int hariMingguDari(String tanggal) => teksKeTanggal(tanggal).weekday;
