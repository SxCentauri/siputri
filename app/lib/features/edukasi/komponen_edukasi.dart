import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/tema.dart';
import '../../core/vektor.dart';

// Potongan tampilan yang dipakai beberapa layar Edukasi dan kuis.

/// Area sentuh Edukasi, kini sama dengan [UkuranSiputri.areaSentuh].
const areaSentuhEdukasi = 48.0;

/// Gaya judul Bricolage 700 dengan ukuran [ukuran].
TextStyle gayaJudulEdukasi(double ukuran, {Color warna = WarnaSiputri.tinta}) =>
    TextStyle(
      fontFamily: HurufSiputri.judul,
      fontWeight: FontWeight.w700,
      fontSize: ukuran,
      height: 1.2,
      color: warna,
    );

/// Gaya isi Figtree.
TextStyle gayaIsiEdukasi({
  double ukuran = 16,
  FontWeight tebal = FontWeight.w400,
  Color warna = WarnaSiputri.tinta,
  double tinggi = 1.45,
}) => TextStyle(
  fontFamily: HurufSiputri.isi,
  fontSize: ukuran,
  fontWeight: tebal,
  height: tinggi,
  color: warna,
);

/// Pil kecil berikon dan bertulisan, mis. tag "Materi dibaca".
class TagPil extends StatelessWidget {
  const TagPil({
    super.key,
    required this.teks,
    required this.latar,
    required this.warna,
    this.ikon,
  });

  final String teks;
  final Color latar;
  final Color warna;
  final List<Bentuk>? ikon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikon != null) ...[
            IkonGaris(ikon!, ukuran: 16, warna: warna, tebal: 2.2),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              teks,
              style: gayaIsiEdukasi(
                ukuran: 13,
                tebal: FontWeight.w700,
                warna: warna,
                tinggi: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lingkaran bernomor, mis. nomor bagian materi atau nomor kuis.
class LencanaNomor extends StatelessWidget {
  const LencanaNomor({
    super.key,
    required this.nomor,
    this.ukuran = 32,
    this.latar = WarnaSiputri.berry,
    this.warna = WarnaSiputri.putih,
  });

  final int nomor;
  final double ukuran;
  final Color latar;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        constraints: BoxConstraints(minWidth: ukuran, minHeight: ukuran),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: latar, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Text(
          '$nomor',
          style: gayaJudulEdukasi(ukuran * .5, warna: warna),
        ),
      ),
    );
  }
}

/// Satu butir daftar dengan centang di lingkaran.
class ButirCentang extends StatelessWidget {
  const ButirCentang({
    super.key,
    required this.teks,
    this.latarCentang = WarnaSiputri.blush,
  });

  final String teks;
  final Color latarCentang;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 2),
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: latarCentang,
            shape: BoxShape.circle,
          ),
          child: IkonGaris(
            IkonSiputri.centang,
            ukuran: 16,
            warna: WarnaSiputri.berry,
            tebal: 2.6,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(teks, style: gayaIsiEdukasi(tinggi: 1.6))),
      ],
    );
  }
}

/// Deretan segmen kemajuan. Segmen sampai [aktif] berwarna berry, sisanya
/// garis; yang aktif lebih tebal. Bila [saatDipilih] diisi, setiap segmen
/// bisa diketuk dengan area setinggi 48.
class SegmenKemajuan extends StatelessWidget {
  const SegmenKemajuan({
    super.key,
    required this.jumlah,
    required this.aktif,
    required this.label,
    this.saatDipilih,
  });

  final int jumlah;
  final int aktif;

  /// Label pembaca layar untuk segmen ke-i (dimulai 0).
  final String Function(int i) label;
  final ValueChanged<int>? saatDipilih;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < jumlah; i++)
          Expanded(
            child: Semantics(
              button: saatDipilih != null,
              selected: i == aktif,
              label: label(i),
              excludeSemantics: true,
              child: InkWell(
                onTap: saatDipilih == null ? null : () => saatDipilih!(i),
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: areaSentuhEdukasi,
                  child: Center(
                    child: AnimatedContainer(
                      duration: durasiGerak(context, Gerak.sedang),
                      curve: Gerak.kurvaPindah,
                      height: i == aktif ? 8 : 5,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i <= aktif
                            ? WarnaSiputri.berry
                            : WarnaSiputri.garis,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Bar bawah tetap: putih, bergaris atas, setinggi minimal 92 termasuk
/// area aman bawah layar.
class BarBawahTetap extends StatelessWidget {
  const BarBawahTetap({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bawah = MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      constraints: const BoxConstraints(minHeight: 92),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bawah),
      decoration: const BoxDecoration(
        color: WarnaSiputri.putih,
        border: Border(top: BorderSide(color: WarnaSiputri.garis, width: 1.5)),
      ),
      child: child,
    );
  }
}
