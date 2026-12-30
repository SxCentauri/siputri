import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/ilustrasi.dart';
import '../../core/komponen.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import 'animasi_edukasi.dart';
import 'data/kuis_edukasi.dart';
import 'data/materi_edukasi.dart';
import 'data/model_edukasi.dart';
import 'kemajuan_provider.dart';
import 'komponen_edukasi.dart';
import 'materi_page.dart';

/// Mengerjakan kuis satu materi: tiga soal berurutan, lalu hasil.
/// Selalu dibuka di atas daftar kuis, sehingga tombol tutup dan tombol
/// kembali Android kembali ke daftar kuis.
class SoalKuisPage extends ConsumerStatefulWidget {
  const SoalKuisPage({super.key, required this.indeksMateri});

  /// Indeks materi (0 untuk materi 1).
  final int indeksMateri;

  @override
  ConsumerState<SoalKuisPage> createState() => _SoalKuisPageState();
}

class _SoalKuisPageState extends ConsumerState<SoalKuisPage> {
  late var _materi = widget.indeksMateri;
  var _soal = 0;

  /// Pilihan untuk soal yang sedang tampil, `null` bila belum menjawab.
  int? _pilihan;
  var _skor = 0;
  var _selesai = false;
  final _gulir = ScrollController();

  List<SoalKuis> get _kuis => daftarKuis[_materi];
  SoalKuis get _soalIni => _kuis[_soal];
  bool get _kuisTerakhir => _materi == daftarKuis.length - 1;

  @override
  void dispose() {
    _gulir.dispose();
    super.dispose();
  }

  void _keAtas() {
    if (_gulir.hasClients) _gulir.jumpTo(0);
  }

  /// Jawaban tidak bisa diubah setelah dipilih.
  void _jawab(int indeks) {
    if (_pilihan != null) return;
    setState(() {
      _pilihan = indeks;
      if (indeks == _soalIni.indeksBenar) _skor++;
    });
  }

  Future<void> _lanjut() async {
    if (_soal < _kuis.length - 1) {
      setState(() {
        _soal++;
        _pilihan = null;
      });
      _keAtas();
      return;
    }
    // Nilai disimpan saat kuis selesai; hanya naik bila lebih baik.
    await simpanNilaiKuis(ref, daftarMateri[_materi].nomor, _skor);
    if (!mounted) return;
    setState(() => _selesai = true);
    _keAtas();
  }

  void _mulai(int materi) {
    setState(() {
      _materi = materi;
      _soal = 0;
      _pilihan = null;
      _skor = 0;
      _selesai = false;
    });
    _keAtas();
  }

  void _kembaliKeDaftar() => Navigator.of(context).maybePop();

  void _bacaUlangMateri() {
    Navigator.of(context).pushReplacement(
      ruteEdukasi<void>(context, MateriPage(indeksAwal: _materi)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 16, 4),
              child: Row(
                children: [
                  TombolBulat(
                    ikon: IkonSiputri.silang,
                    label: Teks.tutupKuis,
                    ukuran: areaSentuhEdukasi,
                    saatDitekan: _kembaliKeDaftar,
                  ),
                  const SizedBox(width: 8),
                  if (!_selesai)
                    Expanded(
                      child: SegmenKemajuan(
                        jumlah: _kuis.length,
                        aktif: _soal,
                        label: (i) => Teks.labelSegmenSoal(i + 1, i == _soal),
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
                  key: ValueKey((_materi, _soal, _selesai)),
                  child: _selesai ? _hasil() : _isiSoal(),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _selesai
          ? null
          : BarBawahTetap(
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _pilihan == null ? null : _lanjut,
                  child: Text(
                    _soal < _kuis.length - 1
                        ? Teks.soalBerikutnya
                        : Teks.lihatHasil,
                  ),
                ),
              ),
            ),
    );
  }

  Widget _isiSoal() {
    final soal = _soalIni;
    final pilihan = _pilihan;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TagPil(
          teks: Teks.tagSoal(daftarMateri[_materi].nomor, _soal + 1),
          latar: WarnaSiputri.blush,
          warna: WarnaSiputri.berry,
        ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(soal.pertanyaan, style: gayaJudulEdukasi(24)),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < soal.pilihan.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _OpsiKuis(
            huruf: hurufPilihan[i],
            teks: soal.pilihan[i],
            keadaan: _keadaanOpsi(i, soal, pilihan),
            saatDipilih: pilihan == null ? () => _jawab(i) : null,
          ),
        ],
        if (pilihan != null) ...[
          const SizedBox(height: 18),
          _UmpanBalik(soal: soal, benar: pilihan == soal.indeksBenar),
        ],
      ],
    );
  }

  static _KeadaanOpsi _keadaanOpsi(int i, SoalKuis soal, int? pilihan) {
    if (pilihan == null) return _KeadaanOpsi.terbuka;
    if (i == soal.indeksBenar) return _KeadaanOpsi.benar;
    if (i == pilihan) return _KeadaanOpsi.salah;
    return _KeadaanOpsi.redup;
  }

  Widget _hasil() {
    final materi = daftarMateri[_materi];
    final pesan = switch (_skor) {
      3 => Teks.hasilSempurna,
      2 => Teks.hasilBagus,
      _ => Teks.hasilCobaLagi,
    };
    final gayaTombol = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(64, areaSentuhEdukasi)),
    );
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: 150,
          height: 150,
          decoration: const BoxDecoration(
            color: WarnaSiputri.blush,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: _skor >= 2
              ? const MaskotGembira(lebar: 92)
              : const Maskot(lebar: 72),
        ),
        const SizedBox(height: 16),
        Text(
          Teks.judulHasil(materi.nomor, materi.judul),
          textAlign: TextAlign.center,
          style: gayaIsiEdukasi(
            tebal: FontWeight.w600,
            warna: WarnaSiputri.tinta2,
          ),
        ),
        const SizedBox(height: 6),
        Semantics(
          header: true,
          child: Text(
            Teks.skorKuis(_skor),
            textAlign: TextAlign.center,
            style: gayaJudulEdukasi(32),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          pesan,
          textAlign: TextAlign.center,
          style: gayaIsiEdukasi(ukuran: 17, tinggi: 1.5),
        ),
        const SizedBox(height: 16),
        Semantics(
          label: Teks.labelBintang(_skor),
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                MasukBertahap(
                  tunda: Gerak.jedaBerurutan * (i + 1),
                  jarak: 10,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: IkonGaris(
                      IkonSiputri.bintang,
                      ukuran: 44,
                      warna: i < _skor
                          ? WarnaSiputri.berry
                          : WarnaSiputri.garis,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _kuisTerakhir
                ? _kembaliKeDaftar
                : () => _mulai(_materi + 1),
            child: Text(
              _kuisTerakhir ? Teks.lihatSemuaKuis : Teks.kuisMateriBerikutnya,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => _mulai(_materi),
            child: const Text(Teks.ulangiKuis, textAlign: TextAlign.center),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: _bacaUlangMateri,
            child: const Text(
              Teks.bacaUlangMateri,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        // Di kuis terakhir tombol utama sudah "Lihat semua kuis".
        if (!_kuisTerakhir) ...[
          const SizedBox(height: 8),
          TextButton(
            style: gayaTombol,
            onPressed: _kembaliKeDaftar,
            child: const Text(Teks.semuaKuis),
          ),
        ],
      ],
    );
  }
}

enum _KeadaanOpsi { terbuka, benar, salah, redup }

/// Satu pilihan jawaban: tombol besar dengan lingkaran huruf. Setelah
/// menjawab, jawaban benar hijau bercentang, pilihan salah kuning bersilang,
/// dan pilihan lain meredup. Hurufnya tetap tampil karena penjelasan menulis
/// "Jawaban yang benar: B"; ikon berada di ujung kanan. Status selalu dengan
/// ikon dan tulisan pembaca layar, tidak hanya warna.
class _OpsiKuis extends StatelessWidget {
  const _OpsiKuis({
    required this.huruf,
    required this.teks,
    required this.keadaan,
    required this.saatDipilih,
  });

  final String huruf;
  final String teks;
  final _KeadaanOpsi keadaan;
  final VoidCallback? saatDipilih;

  @override
  Widget build(BuildContext context) {
    final (latar, garis, tebal, lingkaran) = switch (keadaan) {
      _KeadaanOpsi.benar => (
        WarnaSiputri.diminumMuda,
        WarnaSiputri.diminum,
        2.0,
        WarnaSiputri.diminum,
      ),
      _KeadaanOpsi.salah => (
        WarnaSiputri.terlewatMuda,
        WarnaSiputri.terlewatGaris,
        2.0,
        WarnaSiputri.terlewat,
      ),
      _ => (WarnaSiputri.putih, WarnaSiputri.garis, 1.5, WarnaSiputri.blush),
    };
    final ikon = switch (keadaan) {
      _KeadaanOpsi.benar => IkonSiputri.centang,
      _KeadaanOpsi.salah => IkonSiputri.silang,
      _ => null,
    };
    final tambahan = switch (keadaan) {
      _KeadaanOpsi.benar => ', ${Teks.labelJawabanBenar}',
      _KeadaanOpsi.salah => ', ${Teks.labelPilihanmuKurangTepat}',
      _ => '',
    };
    final bulat = BorderRadius.circular(20);

    return Semantics(
      button: saatDipilih != null,
      label: Teks.labelPilihan(huruf, teks) + tambahan,
      excludeSemantics: true,
      // Jawaban benar berdenyut sekali; pilihan yang kurang tepat bergetar
      // halus dua kali. Keduanya tetap bercentang atau bersilang dan
      // dibacakan pembaca layar, tidak hanya warna.
      child: Getar(
        aktif: keadaan == _KeadaanOpsi.salah,
        child: Denyut(
          aktif: keadaan == _KeadaanOpsi.benar,
          child: AnimatedOpacity(
            opacity: keadaan == _KeadaanOpsi.redup ? .45 : 1,
            duration: durasiGerak(context, Gerak.sedang),
            child: EfekTekan(
              child: Material(
                color: latar,
                shape: RoundedRectangleBorder(
                  borderRadius: bulat,
                  side: BorderSide(color: garis, width: tebal),
                ),
                child: InkWell(
                  onTap: saatDipilih,
                  borderRadius: bulat,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 60),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: lingkaran,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              huruf,
                              textScaler: TextScaler.noScaling,
                              style: gayaJudulEdukasi(
                                17,
                                warna: ikon == null
                                    ? WarnaSiputri.berry
                                    : WarnaSiputri.putih,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              teks,
                              style: gayaIsiEdukasi(tebal: FontWeight.w600),
                            ),
                          ),
                          if (ikon != null) ...[
                            const SizedBox(width: 10),
                            MunculPop(
                              child: IkonGaris(
                                ikon,
                                ukuran: 24,
                                warna: lingkaran,
                                tebal: 2.8,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Kartu umpan balik setelah menjawab. Diumumkan TalkBack saat muncul
/// (live region).
class _UmpanBalik extends StatelessWidget {
  const _UmpanBalik({required this.soal, required this.benar});

  final SoalKuis soal;
  final bool benar;

  @override
  Widget build(BuildContext context) {
    final hurufBenar = hurufPilihan[soal.indeksBenar];
    final judul = benar ? Teks.benar : Teks.kurangTepat(hurufBenar);
    final umumkan = benar
        ? Teks.umumkanBenar
        : Teks.umumkanKurangTepat(hurufBenar);
    final warna = benar ? WarnaSiputri.diminum : WarnaSiputri.terlewat;
    return Semantics(
      liveRegion: true,
      label: '$umumkan. ${soal.penjelasan}',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: benar ? WarnaSiputri.diminumMuda : WarnaSiputri.terlewatMuda,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IkonGaris(
                  benar ? IkonSiputri.lingkaranCentang : IkonSiputri.silang,
                  ukuran: 24,
                  warna: warna,
                  tebal: 2.4,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    judul,
                    style: gayaIsiEdukasi(
                      ukuran: 17,
                      tebal: FontWeight.w700,
                      warna: warna,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(soal.penjelasan, style: gayaIsiEdukasi(tinggi: 1.55)),
          ],
        ),
      ),
    );
  }
}
