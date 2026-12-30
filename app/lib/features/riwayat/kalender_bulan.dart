import 'package:material_ui/material_ui.dart';

import '../../core/format_waktu.dart';
import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/status_kejadian.dart';
import '../../core/tampilan_status.dart';
import '../../core/teks.dart';
import 'ringkasan_bulan.dart';

/// Kalender satu bulan, Senin sampai Minggu, dibuat tanpa paket tambahan.
/// Setiap tanggal menampilkan ikon status hari itu (status terburuk). Arti ikon
/// dijelaskan di keterangan di bawah kalender, dan pembaca layar membacakan
/// tulisan statusnya.
class KalenderBulan extends StatelessWidget {
  const KalenderBulan({
    super.key,
    required this.ringkasan,
    required this.hariIni,
    required this.tanggalTerpilih,
    required this.saatDipilih,
  });

  final RingkasanBulan ringkasan;

  /// `YYYY-MM-DD` menurut zona HP.
  final String hariIni;
  final String? tanggalTerpilih;
  final ValueChanged<String> saatDipilih;

  @override
  Widget build(BuildContext context) {
    final (dari, sampai) = rentangBulan(ringkasan.tahun, ringkasan.bulan);
    // Kolom pertama Senin. DateTime.weekday: Senin = 1, Minggu = 7.
    final kosongDiAwal = teksKeTanggal(dari).weekday - 1;
    final jumlahHari = teksKeTanggal(sampai).day;

    final sel = <Widget>[
      for (var i = 0; i < kosongDiAwal; i++) const SizedBox.shrink(),
      for (var hari = 1; hari <= jumlahHari; hari++)
        _SelTanggal(
          tanggal: geserTanggal(dari, hari - 1),
          status: ringkasan.statusPada(geserTanggal(dari, hari - 1)),
          hariIni: hariIni,
          terpilih: tanggalTerpilih == geserTanggal(dari, hari - 1),
          saatDipilih: saatDipilih,
        ),
    ];
    while (sel.length % 7 != 0) {
      sel.add(const SizedBox.shrink());
    }

    // Sel muncul halus sekali per bulan yang dibuka.
    return MasukBertahap(
      key: ValueKey('kalender-${ringkasan.tahun}-${ringkasan.bulan}'),
      jarak: 6,
      durasi: Gerak.sedang,
      child: Column(
        children: [
          Row(
            children: [
              for (final nama in Teks.namaHariSingkat)
                Expanded(
                  child: ExcludeSemantics(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        nama,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var baris = 0; baris < sel.length; baris += 7)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final s in sel.sublist(baris, baris + 7))
                  Expanded(child: s),
              ],
            ),
        ],
      ),
    );
  }
}

class _SelTanggal extends StatelessWidget {
  const _SelTanggal({
    required this.tanggal,
    required this.status,
    required this.hariIni,
    required this.terpilih,
    required this.saatDipilih,
  });

  final String tanggal;
  final StatusKejadian? status;
  final String hariIni;
  final bool terpilih;
  final ValueChanged<String> saatDipilih;

  /// Tinggi sel. Lebarnya mengikuti layar (sepertujuh lebar kalender).
  static const _tinggi = 60.0;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final tampilan = status == null ? null : tampilanStatus(status!);
    final adalahHariIni = tanggal == hariIni;

    return Semantics(
      button: true,
      selected: terpilih,
      label: Teks.labelHariKalender(tanggal, tampilan?.tulisan),
      excludeSemantics: true,
      child: InkWell(
        onTap: () => saatDipilih(tanggal),
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        // Bingkai tanggal terpilih berpindah dengan halus.
        child: AnimatedContainer(
          duration: durasiGerak(context, Gerak.cepat),
          curve: Gerak.kurvaPindah,
          constraints: const BoxConstraints(minHeight: _tinggi),
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: terpilih
                ? tema.colorScheme.primary.withValues(alpha: .06)
                : tema.colorScheme.primary.withValues(alpha: 0),
            border: Border.all(
              color: terpilih
                  ? tema.colorScheme.primary
                  : tema.colorScheme.primary.withValues(alpha: 0),
              width: 2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${teksKeTanggal(tanggal).day}',
                  style: tema.textTheme.bodyLarge?.copyWith(
                    fontWeight: adalahHariIni
                        ? FontWeight.w700
                        : FontWeight.normal,
                    decoration: adalahHariIni ? TextDecoration.underline : null,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              // Tempat ikon tetap ada walau kosong agar baris sama tinggi.
              SizedBox(
                height: 22,
                child: tampilan == null
                    ? null
                    : IkonGaris(
                        tampilan.ikon,
                        warna: tampilan.warna,
                        tebal: 2.4,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
