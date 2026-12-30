import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format_waktu.dart';
import '../../core/gerak.dart';
import '../../core/ikon_siputri.dart';
import '../../core/komponen.dart';
import '../../core/nomor_hp.dart';
import '../../core/teks.dart';
import '../../core/tema.dart';
import '../../core/vektor.dart';
import '../../core/versi_aplikasi.dart';
import '../../core/zona_waktu.dart';
import '../../data/local/data_provider.dart';
import '../../data/remote/kesalahan_api.dart';
import '../../data/sync/sinkron_provider.dart';
import '../auth/pesan_kesalahan.dart';
import '../bantuan/bantuan_page.dart';
import '../auth/sesi_provider.dart';
import '../haid/haid_provider.dart';
import '../haid/kartu_kalender_haid.dart' show PilihanPernahHaid;
import '../panduan/panduan_page.dart';
import 'kartu_jam_hp.dart';

/// Profil: nama, nomor HP, keadaan pengiriman data,
/// Bantuan, dan keluar. Hanya data yang memang tersimpan di akun
/// (nama dan nomor HP) yang ditampilkan.
class ProfilPage extends ConsumerWidget {
  const ProfilPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pengguna = ref.watch(sesiProvider).value;

    return Scaffold(
      appBar: appBarBilaPerlu(context, Teks.judulProfil),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
          // Elemen muncul berurutan sekali saat Profil dibuka.
          children: masukBerurutan([
            const JudulHalaman(judul: Teks.judulProfil),
            const SizedBox(height: 16),
            const KartuJamHp(),
            if (pengguna != null) ...[
              _KartuPengguna(nama: pengguna.nama, nomorHp: pengguna.nomorHp),
              const SizedBox(height: 12),
              // Di bawah data diri: jawaban "Sudah pernah haid?" yang bisa
              // diubah.
              const _KartuPernahHaid(),
            ],
            const SizedBox(height: 12),
            const _KartuPengiriman(),
            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    // Bisa dibuka lagi kapan saja, tanpa meminta izin.
                    _BarisMenu(
                      ikon: IkonSiputri.edukasi,
                      tulisan: Teks.panduanPenggunaan,
                      saatDiketuk: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PanduanPage.ulang(),
                        ),
                      ),
                    ),
                    _BarisMenu(
                      ikon: IkonSiputri.tanya,
                      tulisan: Teks.bantuanPengingat,
                      saatDiketuk: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const BantuanPage(),
                        ),
                      ),
                    ),
                    _BarisMenu(
                      ikon: IkonSiputri.keluar,
                      tulisan: Teks.keluar,
                      berry: true,
                      saatDiketuk: () => _keluar(context, ref),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            const _KreditPembuat(),
          ]),
        ),
      ),
    );
  }

  Future<void> _keluar(BuildContext context, WidgetRef ref) async {
    final belum = ref.read(ringkasanAntreanProvider).value?.belumTerkirim ?? 0;
    final setuju = await showDialog<bool>(
      context: context,
      builder: (konteks) => AlertDialog(
        title: const Text(Teks.keluarJudul),
        content: Text(
          belum > 0
              ? '${Teks.keluarIsi} ${Teks.keluarBelumTerkirim(belum)}'
              : Teks.keluarIsi,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(konteks).pop(false),
            child: const Text(Teks.batal),
          ),
          FilledButton(
            onPressed: () => Navigator.of(konteks).pop(true),
            child: const Text(Teks.keluar),
          ),
        ],
      ),
    );
    if (setuju != true) return;
    // main.dart menutup halaman ini dan menampilkan layar masuk.
    await ref.read(sesiProvider.notifier).keluar();
  }
}

class _KartuPengiriman extends ConsumerWidget {
  const _KartuPengiriman();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final temaTeks = Theme.of(context).textTheme;
    final skema = Theme.of(context).colorScheme;
    final ringkasan = ref.watch(ringkasanAntreanProvider).value;
    final semuaTerkirim = ringkasan != null && ringkasan.belumTerkirim == 0;
    final terakhir = ref.watch(terakhirSinkronProvider).value;
    final keadaan = ref.watch(pengendaliSinkronProvider);
    final berjalan = keadaan.berjalan;
    final zona = ref.watch(zonaPerangkatProvider);

    return Card(
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(20)),
        side: BorderSide(
          color: WarnaSiputri.garis,
          width: UkuranSiputri.garisKartu,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(Teks.pengirimanData, style: temaTeks.labelMedium),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                // Hijau bila semua terkirim, kuning bila masih ada yang
                // menunggu. Tulisan di sebelahnya yang menjelaskan.
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: semuaTerkirim
                        ? WarnaSiputri.diminumMuda
                        : WarnaSiputri.terlewatMuda,
                  ),
                  child: IkonGaris(
                    IkonSiputri.sinkron,
                    warna: semuaTerkirim
                        ? WarnaSiputri.diminum
                        : WarnaSiputri.terlewat,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (ringkasan != null)
                        // Perubahan status diumumkan pembaca layar tanpa
                        // memotong yang sedang dibacakan.
                        Semantics(
                          container: true,
                          liveRegion: true,
                          child: Text(
                            ringkasan.belumTerkirim > 0
                                ? Teks.menungguDikirim(ringkasan.belumTerkirim)
                                : Teks.semuaTerkirim,
                            style: const TextStyle(
                              fontFamily: HurufSiputri.isi,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: WarnaSiputri.tinta,
                            ),
                          ),
                        ),
                      Text(
                        terakhir == null
                            ? Teks.belumPernahTerkirim
                            : Teks.terakhirTerkirim(_waktuTeks(terakhir, zona)),
                        style: temaTeks.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (ringkasan != null && ringkasan.ditolak > 0) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber, color: skema.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      Teks.tidakDiterimaServer(ringkasan.ditolak),
                      style: temaTeks.bodyLarge,
                    ),
                  ),
                ],
              ),
            ],
            // Pengiriman berjalan sendiri; tombol hanya ditawarkan bila sudah
            // beberapa kali gagal, dan hilang setelah berhasil.
            if (keadaan.perluCobaLagi) ...[
              const SizedBox(height: 12),
              Semantics(
                container: true,
                liveRegion: true,
                child: Text(
                  _alasanGagal(keadaan.galatTerakhir),
                  style: temaTeks.bodyLarge,
                ),
              ),
              const SizedBox(height: 8),
              // Tombol kedua yang ringkas: tinggi 48 (areaSentuh), garis 2.
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(64, UkuranSiputri.areaSentuh),
                  textStyle: const TextStyle(
                    fontFamily: HurufSiputri.isi,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: berjalan ? null : () => _kirim(context, ref),
                icon: berjalan
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IkonGaris(IkonSiputri.sinkron, warna: WarnaSiputri.berry),
                label: Text(
                  berjalan ? Teks.sedangMengirim : Teks.cobaKirimLagi,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _alasanGagal(JenisKesalahan? jenis) => switch (jenis) {
    JenisKesalahan.tanpaInternet ||
    JenisKesalahan.server => Teks.belumTerhubungServer,
    _ => Teks.belumBisaDikirim,
  };

  Future<void> _kirim(BuildContext context, WidgetRef ref) async {
    String pesan;
    try {
      await ref.read(pengendaliSinkronProvider.notifier).sinkronSekarang();
      pesan = Teks.dataTerkirim;
    } on KesalahanApi catch (e) {
      pesan = e.jenis == JenisKesalahan.tanpaInternet
          ? Teks.tanpaInternetSimpan
          : pesanKesalahan(e);
    }
    if (!context.mounted) return;
    // Pesan lama diganti, tidak mengantre, agar hasil terbaru langsung tampil.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }

  /// Contoh: "10 Desember 2026 pukul 09:00" menurut zona HP.
  String _waktuTeks(DateTime utc, String zona) {
    final lokal = waktuDiZona(utc, zona);
    final jam = jamKeTeks(lokal.hour, lokal.minute);
    return '${Teks.tanggalPanjang(tanggalKeTeks(lokal))} pukul $jam';
  }
}

/// Kartu nama: bulatan berry berisi huruf awal nama, nama, dan nomor HP
/// (ditulis seperti di desain, misalnya 0812 3456 7890). Baris nomor tidak
/// tampil selama nomor belum diketahui (sesi lama yang belum dilengkapi
/// dari /saya).
class _KartuPengguna extends StatelessWidget {
  const _KartuPengguna({required this.nama, required this.nomorHp});

  final String nama;
  final String nomorHp;

  @override
  Widget build(BuildContext context) {
    final awal = nama.trim().isEmpty
        ? '?'
        : nama.trim().characters.first.toUpperCase();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(UkuranSiputri.jarakKartu),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 60,
                height: 60,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: WarnaSiputri.berry,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  awal,
                  style: const TextStyle(
                    fontFamily: HurufSiputri.judul,
                    fontWeight: FontWeight.w700,
                    fontSize: 28,
                    color: WarnaSiputri.putih,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nama, style: Theme.of(context).textTheme.headlineSmall),
                  if (nomorHp.isNotEmpty)
                    Semantics(
                      label: '${Teks.labelNomorHp} ${tampilanNomorHp(nomorHp)}',
                      excludeSemantics: true,
                      child: Text(
                        tampilanNomorHp(nomorHp),
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: WarnaSiputri.tinta2),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Sudah pernah haid?" dengan pilihan Sudah / Belum. Jawaban disimpan di
/// HP dan masuk antrean kirim lewat jalur `profil` di `/sinkron`,
/// sama dengan kartu di Beranda. Jawaban Belum menyembunyikan kalender haid
/// di Beranda; Sudah menampilkannya.
class _KartuPernahHaid extends ConsumerWidget {
  const _KartuPernahHaid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profil = ref.watch(profilPenggunaProvider);
    final temaTeks = Theme.of(context).textTheme;
    return Card(
      key: const Key('kartu-pernah-haid-profil'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(UkuranSiputri.jarakKartu),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IkonGaris(IkonSiputri.tetes, warna: WarnaSiputri.berry),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      Teks.sudahPernahHaid,
                      style: const TextStyle(
                        fontFamily: HurufSiputri.isi,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: WarnaSiputri.tinta,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              Teks.keteranganPernahHaidProfil,
              style: temaTeks.bodyMedium?.copyWith(color: WarnaSiputri.tinta2),
            ),
            const SizedBox(height: 12),
            PilihanPernahHaid(
              nilai: profil.value?.pernahHaid,
              saatDipilih: (jawaban) => _simpan(context, ref, jawaban),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _simpan(
    BuildContext context,
    WidgetRef ref,
    bool jawaban,
  ) async {
    final id = ref.read(idPenggunaProvider);
    if (id == null) return;
    // Jawaban sama: tidak ada yang perlu dikirim.
    if (ref.read(profilPenggunaProvider).value?.pernahHaid == jawaban) return;
    final pesan = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(profilPenggunaRepositoryProvider)
          .simpanPernahHaid(id, jawaban);
      pesan.showSnackBar(const SnackBar(content: Text(Teks.jawabanDisimpan)));
    } catch (_) {
      pesan.showSnackBar(
        const SnackBar(content: Text(Teks.jawabanGagalDisimpan)),
      );
    }
  }
}

/// Versi aplikasi dan nama pembuat di bawah menu: dua baris kecil
/// rata tengah, nama pembuat tebal.
class _KreditPembuat extends StatelessWidget {
  const _KreditPembuat();

  @override
  Widget build(BuildContext context) {
    final gaya = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: WarnaSiputri.tinta2);
    return Column(
      children: [
        Text(
          Teks.versiAplikasi(versiAplikasi),
          textAlign: TextAlign.center,
          style: gaya,
        ),
        const SizedBox(height: 2),
        Text.rich(
          const TextSpan(
            text: Teks.dibuatOleh,
            children: [
              TextSpan(
                text: Teks.namaPembuat,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          textAlign: TextAlign.center,
          style: gaya,
        ),
      ],
    );
  }
}

/// Satu baris menu Profil: ikon, tulisan, dan panah. Baris Keluar berwarna
/// berry tanpa panah.
class _BarisMenu extends StatelessWidget {
  const _BarisMenu({
    required this.ikon,
    required this.tulisan,
    required this.saatDiketuk,
    this.berry = false,
  });

  final List<Bentuk> ikon;
  final String tulisan;
  final VoidCallback saatDiketuk;
  final bool berry;

  @override
  Widget build(BuildContext context) {
    final warna = berry ? WarnaSiputri.berry : WarnaSiputri.tinta;
    return Semantics(
      button: true,
      label: tulisan,
      excludeSemantics: true,
      child: InkWell(
        onTap: saatDiketuk,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          // Garis pemisah antarbaris; baris terakhir (Keluar) tanpa garis.
          decoration: BoxDecoration(
            border: berry
                ? null
                : const Border(
                    bottom: BorderSide(color: WarnaSiputri.blush, width: 1.5),
                  ),
          ),
          child: Row(
            children: [
              IkonGaris(
                ikon,
                warna: berry ? WarnaSiputri.berry : WarnaSiputri.tinta2,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    tulisan,
                    style: TextStyle(
                      fontFamily: HurufSiputri.isi,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: warna,
                    ),
                  ),
                ),
              ),
              if (!berry)
                IkonGaris(IkonSiputri.chevronKanan, warna: WarnaSiputri.tinta2),
            ],
          ),
        ),
      ),
    );
  }
}
