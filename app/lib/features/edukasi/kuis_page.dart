import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/komponen.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../data/local/kemajuan_edukasi_repository.dart';
import 'animasi_edukasi.dart';
import 'data/materi_edukasi.dart';
import 'data/model_edukasi.dart';
import 'kemajuan_provider.dart';
import 'komponen_edukasi.dart';
import 'soal_kuis_page.dart';

/// Daftar enam kuis (satu per materi) dengan nilai terbaik masing-masing.
class KuisPage extends ConsumerWidget {
  const KuisPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kemajuan =
        ref.watch(kemajuanEdukasiProvider).value ?? const RingkasanKemajuan();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: TombolBulat(
                ikon: IkonSiputri.kembali,
                label: Teks.kembali,
                ukuran: areaSentuhEdukasi,
                saatDitekan: () => Navigator.of(context).maybePop(),
              ),
            ),
            const SizedBox(height: 12),
            const JudulHalaman(
              judul: Teks.kuisAnemia,
              keterangan: Teks.kuisSubjudul,
            ),
            const SizedBox(height: 16),
            _KartuRingkas(totalBenar: kemajuan.totalBenar),
            const SizedBox(height: 16),
            for (final (i, materi) in daftarMateri.indexed) ...[
              if (i > 0) const SizedBox(height: 10),
              MasukBertahap(
                tunda: Gerak.jedaBerurutan * i,
                child: _BarisKuis(
                  materi: materi,
                  nilai: kemajuan.nilaiTerbaik[materi.nomor],
                  saatDiketuk: () => Navigator.of(context).push(
                    ruteEdukasi<void>(context, SoalKuisPage(indeksMateri: i)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KartuRingkas extends StatelessWidget {
  const _KartuRingkas({required this.totalBenar});

  final int totalBenar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WarnaSiputri.blush,
        borderRadius: BorderRadius.circular(UkuranSiputri.sudutKartu),
      ),
      child: Row(
        children: [
          IkonGaris(IkonSiputri.bintang, ukuran: 28, warna: WarnaSiputri.berry),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              Teks.ringkasanKuis(totalBenar),
              style: gayaIsiEdukasi(tebal: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _BarisKuis extends StatelessWidget {
  const _BarisKuis({
    required this.materi,
    required this.nilai,
    required this.saatDiketuk,
  });

  final Materi materi;
  final int? nilai;
  final VoidCallback saatDiketuk;

  @override
  Widget build(BuildContext context) {
    final bulat = BorderRadius.circular(20);
    final nilai = this.nilai;
    return Semantics(
      button: true,
      label: Teks.labelBarisKuis(materi.nomor, materi.judul, nilai),
      excludeSemantics: true,
      child: EfekTekan(
        child: Material(
          color: WarnaSiputri.putih,
          shape: RoundedRectangleBorder(
            borderRadius: bulat,
            side: const BorderSide(
              color: WarnaSiputri.garis,
              width: UkuranSiputri.garisKartu,
            ),
          ),
          child: InkWell(
            onTap: saatDiketuk,
            borderRadius: bulat,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    LencanaNomor(
                      nomor: materi.nomor,
                      ukuran: 38,
                      latar: WarnaSiputri.blush,
                      warna: WarnaSiputri.berry,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(materi.judul, style: gayaJudulEdukasi(17)),
                          const SizedBox(height: 4),
                          if (nilai == null)
                            Text(
                              Teks.kuisBelumDikerjakan,
                              style: gayaIsiEdukasi(
                                ukuran: 15,
                                warna: WarnaSiputri.tinta2,
                              ),
                            )
                          else
                            Row(
                              children: [
                                IkonGaris(
                                  IkonSiputri.lingkaranCentang,
                                  ukuran: 18,
                                  warna: WarnaSiputri.diminum,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    Teks.nilaiKuis(nilai),
                                    style: gayaIsiEdukasi(
                                      ukuran: 15,
                                      tebal: FontWeight.w700,
                                      warna: WarnaSiputri.diminum,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IkonGaris(
                      IkonSiputri.chevronKanan,
                      warna: WarnaSiputri.tinta2,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
