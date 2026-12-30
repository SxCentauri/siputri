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
import 'ilustrasi_materi.dart';
import 'kemajuan_provider.dart';
import 'komponen_edukasi.dart';
import 'kuis_page.dart';
import 'materi_page.dart';

/// Tab Edukasi: daftar enam materi, kemajuan membaca, dan pintu ke kuis. Isi
/// materi dan kuis dibuka sebagai layar penuh di atas navigasi bawah.
class EdukasiPage extends ConsumerWidget {
  const EdukasiPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kemajuan =
        ref.watch(kemajuanEdukasiProvider).value ?? const RingkasanKemajuan();
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
          children: [
            const JudulHalaman(
              judul: Teks.judulEdukasi,
              keterangan: Teks.edukasiSubjudul,
              kanan: MaskotMengapung(lebar: 48),
            ),
            const SizedBox(height: 18),
            _KartuKemajuan(jumlah: kemajuan.materiDibaca.length),
            const SizedBox(height: 14),
            _BannerKuis(
              saatDiketuk: () =>
                  Navigator.of(context)
                      .push(ruteEdukasi<void>(context, const KuisPage())),
            ),
            const SizedBox(height: 18),
            for (var baris = 0; baris < daftarMateri.length; baris += 2) ...[
              if (baris > 0) const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = baris; i < baris + 2; i++) ...[
                      if (i > baris) const SizedBox(width: 12),
                      Expanded(
                        child: _KartuMateri(
                          materi: daftarMateri[i],
                          urutan: i,
                          dibaca: kemajuan.sudahDibaca(daftarMateri[i].nomor),
                          saatDiketuk: () => Navigator.of(context).push(
                            ruteEdukasi<void>(
                              context,
                              MateriPage(indeksAwal: i),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _KartuKemajuan extends StatelessWidget {
  const _KartuKemajuan({required this.jumlah});

  final int jumlah;

  String get _penyemangat => switch (jumlah) {
    0 => Teks.penyemangatAwal,
    6 => Teks.penyemangatSelesai,
    _ => Teks.penyemangatTengah,
  };

  @override
  Widget build(BuildContext context) {
    // Paling lama 400 ms per gerak.
    final lama = durasiGerak(context, Gerak.lambat);
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: WarnaSiputri.putih,
          borderRadius: BorderRadius.circular(UkuranSiputri.sudutKartu),
          border: Border.all(
            color: WarnaSiputri.garis,
            width: UkuranSiputri.garisKartu,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              label: Teks.labelKemajuanMateri(jumlah),
              excludeSemantics: true,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      Teks.materiDibaca,
                      style: gayaIsiEdukasi(tebal: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    Teks.jumlahMateriDibaca(jumlah),
                    style: gayaJudulEdukasi(18, warna: WarnaSiputri.berry),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 10,
                width: double.infinity,
                child: ColoredBox(
                  color: WarnaSiputri.blush,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: jumlah / 6),
                    duration: lama,
                    curve: Curves.easeOutCubic,
                    builder: (context, nilai, _) => FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: nilai,
                      child: const ColoredBox(color: WarnaSiputri.berry),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _penyemangat,
              style: gayaIsiEdukasi(warna: WarnaSiputri.tinta2),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerKuis extends StatelessWidget {
  const _BannerKuis({required this.saatDiketuk});

  final VoidCallback saatDiketuk;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${Teks.kuisAnemia}, ${Teks.kuisBanner}',
      excludeSemantics: true,
      child: EfekTekan(
        child: Material(
          color: WarnaSiputri.berry,
          borderRadius: BorderRadius.circular(UkuranSiputri.sudutKartu),
          child: InkWell(
            onTap: saatDiketuk,
            borderRadius: BorderRadius.circular(UkuranSiputri.sudutKartu),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: WarnaSiputri.putih.withValues(alpha: .16),
                      shape: BoxShape.circle,
                    ),
                    child: IkonGaris(
                      IkonSiputri.tanya,
                      ukuran: 26,
                      warna: WarnaSiputri.putih,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Teks.kuisAnemia,
                          style: gayaJudulEdukasi(
                            19,
                            warna: WarnaSiputri.putih,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          Teks.kuisBanner,
                          style: gayaIsiEdukasi(
                            ukuran: 15,
                            warna: WarnaSiputri.merahMudaTablet,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IkonGaris(
                    IkonSiputri.chevronKanan,
                    warna: WarnaSiputri.putih,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu "bubble" satu materi di grid dua kolom.
class _KartuMateri extends StatelessWidget {
  const _KartuMateri({
    required this.materi,
    required this.urutan,
    required this.dibaca,
    required this.saatDiketuk,
  });

  final Materi materi;
  final int urutan;
  final bool dibaca;
  final VoidCallback saatDiketuk;

  @override
  Widget build(BuildContext context) {
    final bulat = BorderRadius.circular(26);
    return MasukBertahap(
      tunda:
          Gerak.jedaBerurutan *
          (urutan < Gerak.batasBerurutan ? urutan : Gerak.batasBerurutan),
      child: Semantics(
        button: true,
        label: Teks.labelKartuMateri(materi.nomor, materi.judul, dibaca),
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
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IlustrasiMateri(nomor: materi.gambar, tinggi: 104),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        Teks.judulKartuMateri(materi.nomor, materi.judul),
                        style: gayaJudulEdukasi(16),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Spacer(),
                    dibaca
                        ? TagPil(
                            teks: Teks.tagMateriDibaca,
                            ikon: IkonSiputri.centang,
                            latar: WarnaSiputri.diminumMuda,
                            warna: WarnaSiputri.diminum,
                          )
                        : TagPil(
                            teks: Teks.tagMateri,
                            ikon: IkonSiputri.edukasi,
                            latar: WarnaSiputri.blush,
                            warna: WarnaSiputri.berry,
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
