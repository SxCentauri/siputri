import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ikon_siputri.dart';
import '../../core/komponen.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import 'animasi_edukasi.dart';
import 'data/materi_edukasi.dart';
import 'data/model_edukasi.dart';
import 'ilustrasi_materi.dart';
import 'kemajuan_provider.dart';
import 'komponen_edukasi.dart';
import 'kuis_page.dart';
import 'soal_kuis_page.dart';

/// Isi satu materi sebagai layar penuh (navigasi bawah tertutup). Materi
/// bisa diganti lewat segmen di atas atau tombol di bar bawah.
class MateriPage extends ConsumerStatefulWidget {
  const MateriPage({super.key, required this.indeksAwal});

  /// Indeks materi yang dibuka pertama (0 untuk materi 1).
  final int indeksAwal;

  @override
  ConsumerState<MateriPage> createState() => _MateriPageState();
}

class _MateriPageState extends ConsumerState<MateriPage> {
  late var _indeks = widget.indeksAwal;
  final _gulir = ScrollController();

  Materi get _materi => daftarMateri[_indeks];
  bool get _terakhir => _indeks == daftarMateri.length - 1;

  @override
  void dispose() {
    _gulir.dispose();
    super.dispose();
  }

  void _pindah(int indeks) {
    if (indeks == _indeks) return;
    setState(() => _indeks = indeks);
    // Materi baru dibaca dari atas.
    if (_gulir.hasClients) _gulir.jumpTo(0);
  }

  /// "Materi berikutnya" dan "Selesai membaca" menandai materi ini dibaca, lalu
  /// pindah ke materi berikutnya atau kembali ke daftar.
  Future<void> _lanjut() async {
    await tandaiMateriDibaca(ref, _materi.nomor);
    if (!mounted) return;
    if (_terakhir) {
      Navigator.of(context).pop();
    } else {
      _pindah(_indeks + 1);
    }
  }

  /// Membuka kuis materi ini. Daftar kuis dipasang di bawahnya, sehingga
  /// menutup soal kembali ke daftar kuis.
  void _bukaKuis() {
    Navigator.of(context)
      ..push(ruteEdukasi<void>(context, const KuisPage()))
      ..push(ruteEdukasi<void>(context, SoalKuisPage(indeksMateri: _indeks)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
              child: Row(
                children: [
                  TombolBulat(
                    ikon: IkonSiputri.kembali,
                    label: Teks.kembaliKeDaftarMateri,
                    ukuran: areaSentuhEdukasi,
                    saatDitekan: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: SegmenKemajuan(
                      jumlah: daftarMateri.length,
                      aktif: _indeks,
                      label: (i) => Teks.labelSegmenMateri(
                        daftarMateri[i].nomor,
                        daftarMateri[i].judul,
                        i == _indeks,
                      ),
                      saatDipilih: _pindah,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _gulir,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: MasukBertahap(
                  key: ValueKey(_indeks),
                  child: _IsiMateri(materi: _materi, saatBukaKuis: _bukaKuis),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BarBawahTetap(
        child: Row(
          children: [
            TombolBulat(
              ikon: IkonSiputri.panahKiri,
              label: Teks.materiSebelumnya,
              ukuran: 56,
              saatDitekan: _indeks == 0 ? null : () => _pindah(_indeks - 1),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _lanjut,
                child: Text(
                  _terakhir ? Teks.selesaiMembaca : Teks.materiBerikutnya,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IsiMateri extends StatelessWidget {
  const _IsiMateri({required this.materi, required this.saatBukaKuis});

  final Materi materi;
  final VoidCallback saatBukaKuis;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IlustrasiMateri(
          nomor: materi.gambar,
          tinggi: 220,
          sudut: 26,
          bingkai: true,
        ),
        const SizedBox(height: 18),
        TagPil(
          teks: Teks.materiKe(materi.nomor),
          latar: WarnaSiputri.blush,
          warna: WarnaSiputri.berry,
        ),
        const SizedBox(height: 10),
        Semantics(
          header: true,
          child: Text(materi.judul, style: gayaJudulEdukasi(30)),
        ),
        const SizedBox(height: 10),
        Text(
          materi.pengantar,
          style: gayaIsiEdukasi(
            ukuran: 17,
            tebal: FontWeight.w500,
            tinggi: 1.5,
          ),
        ),
        for (final (i, bagian) in materi.bagian.indexed) ...[
          const SizedBox(height: 26),
          _Bagian(nomor: i + 1, bagian: bagian),
        ],
        const SizedBox(height: 28),
        _KartuPoinPenting(poin: materi.poinPenting),
        const SizedBox(height: 16),
        _KartuUjiPemahaman(saatDiketuk: saatBukaKuis),
        const SizedBox(height: 20),
        Text(
          Teks.sumberMateri(materi.sumber),
          style: gayaIsiEdukasi(ukuran: 14, warna: WarnaSiputri.tinta2),
        ),
      ],
    );
  }
}

class _Bagian extends StatelessWidget {
  const _Bagian({required this.nomor, required this.bagian});

  final int nomor;
  final BagianMateri bagian;

  @override
  Widget build(BuildContext context) {
    final teks = bagian.teks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            LencanaNomor(nomor: nomor),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(bagian.judul, style: gayaJudulEdukasi(20)),
              ),
            ),
          ],
        ),
        if (teks != null) ...[
          const SizedBox(height: 10),
          Text(teks, style: gayaIsiEdukasi(tinggi: 1.6)),
        ],
        for (final butir in bagian.butir) ...[
          const SizedBox(height: 10),
          ButirCentang(teks: butir),
        ],
      ],
    );
  }
}

class _KartuPoinPenting extends StatelessWidget {
  const _KartuPoinPenting({required this.poin});

  final List<String> poin;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: WarnaSiputri.blush,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IkonGaris(
                IkonSiputri.lingkaranCentang,
                ukuran: 24,
                warna: WarnaSiputri.berry,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(Teks.poinPenting, style: gayaJudulEdukasi(20)),
                ),
              ),
            ],
          ),
          for (final p in poin) ...[
            const SizedBox(height: 10),
            ButirCentang(teks: p, latarCentang: WarnaSiputri.putih),
          ],
        ],
      ),
    );
  }
}

class _KartuUjiPemahaman extends StatelessWidget {
  const _KartuUjiPemahaman({required this.saatDiketuk});

  final VoidCallback saatDiketuk;

  @override
  Widget build(BuildContext context) {
    final bulat = BorderRadius.circular(UkuranSiputri.sudutKartu);
    return Semantics(
      button: true,
      label: '${Teks.ujiPemahaman}, ${Teks.ujiPemahamanIsi}',
      excludeSemantics: true,
      child: EfekTekan(
        child: Material(
          color: WarnaSiputri.putih,
          shape: RoundedRectangleBorder(
            borderRadius: bulat,
            side: const BorderSide(color: WarnaSiputri.berry, width: 2),
          ),
          child: InkWell(
            onTap: saatDiketuk,
            borderRadius: bulat,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: WarnaSiputri.blush,
                      shape: BoxShape.circle,
                    ),
                    child: IkonGaris(
                      IkonSiputri.tanya,
                      ukuran: 26,
                      warna: WarnaSiputri.berry,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(Teks.ujiPemahaman, style: gayaJudulEdukasi(18)),
                        const SizedBox(height: 2),
                        Text(
                          Teks.ujiPemahamanIsi,
                          style: gayaIsiEdukasi(
                            ukuran: 15,
                            warna: WarnaSiputri.tinta2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  IkonGaris(
                    IkonSiputri.chevronKanan,
                    warna: WarnaSiputri.berry,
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
