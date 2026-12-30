import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/ilustrasi.dart';
import '../../core/komponen.dart';
import '../../core/status_kejadian.dart';
import '../../core/tampilan_status.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../core/zona_waktu.dart';
import '../../data/local/data_provider.dart';
import '../../data/local/database.dart';
import '../jadwal/jadwal_page.dart';
import '../kerangka/tab_utama_provider.dart';
import '../jadwal/jadwal_provider.dart';
import 'baris_hari.dart';
import 'kalender_bulan.dart';
import 'riwayat_provider.dart';
import 'ringkasan_bulan.dart';

/// Halaman Rekap. "Minggu ini": cincin kepatuhan,
/// jumlah per status, dan tujuh hari. "Bulan ini": kalender bulanan,
/// rincian per jadwal untuk tanggal yang diketuk, dan kepatuhan bulan itu.
/// Semua dari data di HP dengan aturan status yang sama.
class RiwayatPage extends ConsumerStatefulWidget {
  const RiwayatPage({super.key});

  @override
  ConsumerState<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends ConsumerState<RiwayatPage> {
  late Bulan _bulan;
  late String _tanggalTerpilih;

  /// False: tampilan Minggu ini (bawaan, seperti desain). True: Bulan ini.
  bool _tampilBulan = false;

  String get _hariIni => hariIniDiZona(
    ref.read(waktuSekarangProvider)(),
    ref.read(zonaPerangkatProvider),
  );

  @override
  void initState() {
    super.initState();
    // Dibuka pada bulan ini dengan hari ini terpilih.
    _tanggalTerpilih = _hariIni;
    _bulan = _bulanDari(_tanggalTerpilih);
  }

  static Bulan _bulanDari(String tanggal) {
    final bagian = tanggal.split('-');
    return (int.parse(bagian[0]), int.parse(bagian[1]));
  }

  static Bulan _geserBulan(Bulan bulan, int geser) {
    final awal = DateTime.utc(bulan.$1, bulan.$2 + geser, 1);
    return (awal.year, awal.month);
  }

  static int _banding(Bulan a, Bulan b) =>
      a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2);

  void _pindahBulan(int geser) {
    setState(() {
      _bulan = _geserBulan(_bulan, geser);
      // Bulan ini: pilih hari ini. Bulan lain: pilih tanggal 1.
      final hariIni = _hariIni;
      _tanggalTerpilih = _bulanDari(hariIni) == _bulan
          ? hariIni
          : rentangBulan(_bulan.$1, _bulan.$2).$1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final semuaJadwal = ref.watch(semuaJadwalProvider);

    return Scaffold(
      appBar: appBarBilaPerlu(context, Teks.judulRekap),
      body: SafeArea(
        child: semuaJadwal.when(
          data: (daftar) =>
              daftar.isEmpty ? const _KeadaanKosong() : _isi(context, daftar),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => _Pesan(Teks.riwayatGagalMemuat),
        ),
      ),
    );
  }

  Widget _isi(BuildContext context, List<JadwalData> daftarJadwal) {
    final hariIni = _hariIni;
    // Tidak bisa mundur sebelum bulan jadwal pertama, atau maju melewati
    // bulan ini, karena di sana tidak ada data.
    final mulaiPertama = daftarJadwal
        .map((j) => j.tanggalMulai)
        .reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
    final bolehMundur = _banding(_bulan, _bulanDari(mulaiPertama)) > 0;
    final bolehMaju = _banding(_bulan, _bulanDari(hariIni)) < 0;

    // Jarak samping 4 agar setiap tanggal kalender tetap selebar area
    // sentuh 48 dp di HP berlayar sempit; bagian lain diberi tambahan 16
    // (_Samping) sehingga totalnya 20 seperti desain.
    return ListView(
      padding: const EdgeInsets.fromLTRB(4, 26, 4, 24),
      // Elemen muncul berurutan sekali saat Rekap dibuka.
      children: masukBerurutan([
        const _Samping(
          child: JudulHalaman(
            judul: Teks.judulRekap,
            keterangan: Teks.rekapSubjudul,
          ),
        ),
        const SizedBox(height: 16),
        _Samping(
          child: ToggleSegmen(
            pilihan: const [Teks.mingguIni, Teks.bulanIni],
            terpilih: _tampilBulan ? 1 : 0,
            saatDipilih: (i) => setState(() => _tampilBulan = i == 1),
          ),
        ),
        const SizedBox(height: 16),
        if (_tampilBulan)
          ..._isiBulan(hariIni, bolehMundur: bolehMundur, bolehMaju: bolehMaju)
        else
          _Samping(child: _TampilanMinggu(hariIni: hariIni)),
      ]),
    );
  }

  List<Widget> _isiBulan(
    String hariIni, {
    required bool bolehMundur,
    required bool bolehMaju,
  }) {
    final ringkasan = ref.watch(ringkasanBulanProvider(_bulan));
    return [
      _PemilihBulan(
        judul: Teks.judulBulan(_bulan.$1, _bulan.$2),
        saatMundur: bolehMundur ? () => _pindahBulan(-1) : null,
        saatMaju: bolehMaju ? () => _pindahBulan(1) : null,
      ),
      ...ringkasan.when(
        data: (r) => [
          KalenderBulan(
            ringkasan: r,
            hariIni: hariIni,
            tanggalTerpilih: _tanggalTerpilih,
            saatDipilih: (t) => setState(() => _tanggalTerpilih = t),
          ),
          const _Bagian(child: _Keterangan()),
          _Bagian(
            child: _KartuRincian(
              tanggal: _tanggalTerpilih,
              kejadian: r.kejadianPerHari[_tanggalTerpilih] ?? const [],
              belumTiba: _tanggalTerpilih.compareTo(hariIni) > 0,
            ),
          ),
          _Bagian(child: _KartuKepatuhan(ringkasan: r)),
        ],
        loading: () => [
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
        error: (_, _) => [_Pesan(Teks.riwayatGagalMemuat)],
      ),
    ];
  }
}

/// Tampilan Minggu ini: cincin kepatuhan dengan jumlah per status, lalu
/// tujuh hari Senin sampai Minggu.
class _TampilanMinggu extends ConsumerWidget {
  const _TampilanMinggu({required this.hariIni});

  final String hariIni;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ringkasan = ref.watch(ringkasanMingguProvider);
    return ringkasan.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => _Pesan(Teks.riwayatGagalMemuat),
      data: (r) {
        final kepatuhan = r.kepatuhan;
        final persen = kepatuhan == null ? null : (kepatuhan * 100).round();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 18,
                ),
                child: Column(
                  children: [
                    Semantics(
                      label: Teks.labelKepatuhan(persen),
                      container: true,
                      excludeSemantics: true,
                      child: CincinPersen(
                        nilai: kepatuhan,
                        ukuran: 140,
                        jari: 56,
                        tebal: 13,
                        keterangan: Teks.kepatuhan,
                        gayaAngka: const TextStyle(
                          fontFamily: HurufSiputri.judul,
                          fontWeight: FontWeight.w700,
                          fontSize: 36,
                          height: 1.1,
                          color: WarnaSiputri.tinta,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final (status, keadaan) in const [
                          (StatusKejadian.diminum, KeadaanHari.diminum),
                          (StatusKejadian.dilewati, KeadaanHari.dilewati),
                          (StatusKejadian.terlewat, KeadaanHari.terlewat),
                        ])
                          Expanded(
                            child: _SelJumlah(
                              keadaan: keadaan,
                              tulisan: tampilanStatus(status).tulisan,
                              jumlah: r.jumlahStatus(status),
                            ),
                          ),
                      ],
                    ),
                    if (kepatuhan == null) ...[
                      const SizedBox(height: 12),
                      Text(
                        Teks.mingguBelumAdaData,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      Teks.rentangTanggal(r.dari, r.sampai),
                      style: const TextStyle(
                        fontFamily: HurufSiputri.isi,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: WarnaSiputri.tinta,
                      ),
                    ),
                    const SizedBox(height: 12),
                    BarisHari(
                      ringkasan: r,
                      hariIni: hariIni,
                      tampilkanTanggal: true,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      Teks.kepatuhanCatatanBelum,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Satu kolom jumlah: bulatan status 28, angka, dan nama status.
class _SelJumlah extends StatelessWidget {
  const _SelJumlah({
    required this.keadaan,
    required this.tulisan,
    required this.jumlah,
  });

  final KeadaanHari keadaan;
  final String tulisan;
  final int jumlah;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: Teks.jumlahStatus(tulisan, jumlah),
      container: true,
      excludeSemantics: true,
      child: Column(
        children: [
          LingkaranHari(keadaan: keadaan, ukuran: 28),
          const SizedBox(height: 2),
          // Angka berganti dengan animasi.
          AngkaBeranimasi(
            nilai: jumlah.toDouble(),
            pembentuk: (context, v) => Text(
              '${v.round()}',
              style: const TextStyle(
                fontFamily: HurufSiputri.judul,
                fontWeight: FontWeight.w700,
                fontSize: 24,
                color: WarnaSiputri.tinta,
              ),
            ),
          ),
          Text(
            tulisan,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: HurufSiputri.isi,
              fontSize: 13,
              color: WarnaSiputri.tinta2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Jarak samping tambahan 16 untuk bagian selain kalender.
class _Samping extends StatelessWidget {
  const _Samping({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: child,
  );
}

/// Jarak samping yang sama untuk bagian di bawah kalender.
class _Bagian extends StatelessWidget {
  const _Bagian({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: child,
    );
  }
}

class _PemilihBulan extends StatelessWidget {
  const _PemilihBulan({
    required this.judul,
    required this.saatMundur,
    required this.saatMaju,
  });

  final String judul;
  final VoidCallback? saatMundur;
  final VoidCallback? saatMaju;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: saatMundur,
            tooltip: Teks.bulanSebelumnya,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              judul,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
          ),
          IconButton(
            onPressed: saatMaju,
            tooltip: Teks.bulanBerikutnya,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

/// Arti setiap ikon di kalender: ikon dan tulisan, bukan warna saja.
class _Keterangan extends StatelessWidget {
  const _Keterangan();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(Teks.ketukTanggal, style: tema.textTheme.bodyLarge),
        const SizedBox(height: 8),
        Text(Teks.keterangan, style: tema.textTheme.titleLarge),
        const SizedBox(height: 4),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final status in StatusKejadian.values)
              _IkonDanTulisan(status: status),
          ],
        ),
      ],
    );
  }
}

class _IkonDanTulisan extends StatelessWidget {
  const _IkonDanTulisan({required this.status, this.tulisanLain});

  final StatusKejadian status;

  /// Bila diisi, dipakai sebagai pengganti tulisan status.
  final String? tulisanLain;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final t = tampilanStatus(status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IkonGaris(t.ikon, warna: t.warna, tebal: 2.4),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            tulisanLain ?? t.tulisan,
            style: tema.textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }
}

class _KartuRincian extends StatelessWidget {
  const _KartuRincian({
    required this.tanggal,
    required this.kejadian,
    required this.belumTiba,
  });

  final String tanggal;
  final List<Kejadian> kejadian;
  final bool belumTiba;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              Teks.rincianTanggal(tanggal),
              style: tema.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (belumTiba)
              Text(Teks.tanggalBelumTiba, style: tema.textTheme.bodyLarge)
            else if (kejadian.isEmpty)
              Text(Teks.hariTanpaJadwal, style: tema.textTheme.bodyLarge)
            else
              for (final k in kejadian)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Text(k.jam, style: tema.textTheme.titleLarge),
                      const SizedBox(width: 16),
                      Expanded(child: _IkonDanTulisan(status: k.status)),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _KartuKepatuhan extends StatelessWidget {
  const _KartuKepatuhan({required this.ringkasan});

  final RingkasanBulan ringkasan;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final kepatuhan = ringkasan.kepatuhan;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              Teks.kepatuhanJudul(
                Teks.judulBulan(ringkasan.tahun, ringkasan.bulan),
              ),
              style: tema.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            if (kepatuhan == null)
              // Pembagi nol: bukan 0%, karena memang belum ada yang dihitung.
              Text(Teks.kepatuhanBelumAdaData, style: tema.textTheme.bodyLarge)
            else
              Row(
                children: [
                  Semantics(
                    container: true,
                    label: Teks.labelKepatuhan((kepatuhan * 100).round()),
                    child: CincinPersen(
                      nilai: kepatuhan,
                      ukuran: 84,
                      jari: 34,
                      tebal: 9,
                      gayaAngka: const TextStyle(
                        fontFamily: HurufSiputri.judul,
                        fontWeight: FontWeight.w700,
                        fontSize: 21,
                        color: WarnaSiputri.tinta,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      Teks.kepatuhanRincian(
                        ringkasan.jumlahStatus(StatusKejadian.diminum),
                        ringkasan.pembagi,
                      ),
                      style: tema.textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            if (!ringkasan.kosong) ...[
              const SizedBox(height: 12),
              for (final status in StatusKejadian.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: _IkonDanTulisan(
                    status: status,
                    tulisanLain: Teks.jumlahStatus(
                      tampilanStatus(status).tulisan,
                      ringkasan.jumlahStatus(status),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Text(Teks.kepatuhanCatatanBelum, style: tema.textTheme.bodyLarge),
            ],
          ],
        ),
      ),
    );
  }
}

/// Belum ada jadwal sama sekali: ajak membuat jadwal dulu.
class _KeadaanKosong extends ConsumerWidget {
  const _KeadaanKosong();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
      children: [
        const JudulHalaman(
          judul: Teks.judulRekap,
          keterangan: Teks.rekapSubjudul,
        ),
        const SizedBox(height: 32),
        const Center(child: Mengapung(child: Maskot())),
        const SizedBox(height: 16),
        Text(
          Teks.riwayatKosongJudul,
          style: tema.textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          Teks.riwayatKosongIsi,
          style: tema.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => bukaJadwal(context, ref),
          child: const Text(Teks.aturJadwal),
        ),
      ],
    );
  }
}

class _Pesan extends StatelessWidget {
  const _Pesan(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Text(teks, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}

/// Membuka Jadwal: pindah ke tab Jadwal bila halaman ini adalah tab,
/// atau membuka halaman Jadwal bila halaman ini dibuka di atas halaman lain.
void bukaJadwal(BuildContext context, WidgetRef ref) {
  if (ModalRoute.of(context)?.canPop ?? false) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const JadwalPage()));
  } else {
    ref.read(tabUtamaProvider.notifier).pilih(TabUtama.jadwal);
  }
}
