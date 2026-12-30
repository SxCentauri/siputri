import 'package:material_ui/material_ui.dart';

import '../../core/format_waktu.dart';
import '../../core/komponen.dart';
import '../../core/tampilan_status.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import 'ringkasan_bulan.dart';

/// Tujuh bulatan hari Senin sampai Minggu dari [ringkasan] satu minggu
/// (kartu Minggu ini di Beranda dan Rekap). Setiap hari memakai status
/// terburuknya dan dibacakan pembaca layar sebagai "Senin, Sudah
/// minum", bukan warna saja.
class BarisHari extends StatelessWidget {
  const BarisHari({
    super.key,
    required this.ringkasan,
    required this.hariIni,
    this.tampilkanTanggal = false,
  });

  final RingkasanRentang ringkasan;

  /// `YYYY-MM-DD` menurut zona HP.
  final String hariIni;

  /// Rekap menampilkan nama hari di atas dan tanggal di bawah bulatan
  /// (bulatan 34); Beranda hanya nama hari di bawah (bulatan 32).
  final bool tampilkanTanggal;

  @override
  Widget build(BuildContext context) {
    // Tujuh kolom sama lebar; tulisan mengecil bila huruf sistem besar.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(child: _hari(geserTanggal(ringkasan.dari, i), i)),
      ],
    );
  }

  Widget _hari(String tanggal, int indeks) {
    final adalahHariIni = tanggal == hariIni;
    final status = ringkasan.statusPada(tanggal);
    final keadaan = keadaanHari(status: status, adalahHariIni: adalahHariIni);
    final gayaLabel = TextStyle(
      fontFamily: HurufSiputri.isi,
      fontSize: tampilkanTanggal ? 13 : 12,
      fontWeight: adalahHariIni ? FontWeight.w700 : FontWeight.w600,
      color: adalahHariIni ? WarnaSiputri.berry : WarnaSiputri.tinta2,
    );
    final namaHari = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(Teks.namaHariSingkat[indeks], style: gayaLabel),
    );
    final bulatan = LingkaranHari(
      keadaan: keadaan,
      ukuran: tampilkanTanggal ? 34 : 32,
    );
    final keterangan = status == null
        ? Teks.tidakAdaJadwal
        : tampilanStatus(status).tulisan;

    return Semantics(
      label: Teks.labelHari(
        tampilkanTanggal
            ? Teks.tanggalDenganHari(tanggal)
            : Teks.namaHariPanjang[indeks],
        adalahHariIni ? '${Teks.hariIni}, $keterangan' : keterangan,
      ),
      container: true,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: tampilkanTanggal
            ? [
                namaHari,
                const SizedBox(height: 5),
                bulatan,
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${teksKeTanggal(tanggal).day}',
                    style: gayaLabel,
                  ),
                ),
              ]
            : [bulatan, const SizedBox(height: 6), namaHari],
      ),
    );
  }
}
