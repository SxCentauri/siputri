import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

/// Kunci agar hanya satu penyegaran token yang berjalan pada satu waktu, di
/// aplikasi utama maupun di isolate tombol notifikasi.
///
/// Kedua isolate itu berjalan di proses Android yang sama tetapi tidak
/// berbagi memori. Kunci berkas tidak bisa dipakai, karena Android
/// menghitungnya per proses. Yang dipakai adalah daftar nama port milik
/// Flutter ([IsolateNameServer]): satu nama hanya bisa didaftarkan sekali,
/// dan daftarnya hilang sendiri bila prosesnya mati.
///
/// Bila isolate pemegang kunci mati tanpa melepasnya (misalnya layar
/// aplikasi ditutup), port-nya tidak menjawab lagi. Setelah [batasJawab],
/// kunci itu diambil alih agar token tidak terkunci selamanya.
class KunciPenyegaran {
  const KunciPenyegaran({
    this.batasJawab = const Duration(seconds: 5),
    this.jedaPeriksa = const Duration(milliseconds: 100),
  });

  static const nama = 'siputri_kunci_penyegaran';

  final Duration batasJawab;
  final Duration jedaPeriksa;

  /// Menjalankan [kerja] setelah kunci didapat, lalu melepasnya walau gagal.
  Future<T> jalankan<T>(Future<T> Function() kerja) async {
    final port = ReceivePort();
    // Menjawab "masih hidup" kepada isolate lain yang menunggu.
    port.listen((penanya) {
      if (penanya is SendPort) penanya.send(true);
    });
    try {
      while (!IsolateNameServer.registerPortWithName(port.sendPort, nama)) {
        await _tungguPemegang();
      }
      return await kerja();
    } finally {
      // Hanya melepas milik sendiri; kunci bisa saja sudah diambil alih.
      if (IsolateNameServer.lookupPortByName(nama) == port.sendPort) {
        IsolateNameServer.removePortNameMapping(nama);
      }
      port.close();
    }
  }

  Future<void> _tungguPemegang() async {
    final pemegang = IsolateNameServer.lookupPortByName(nama);
    if (pemegang == null) return;
    if (await portMenjawab(pemegang, batasJawab)) {
      await Future<void>.delayed(jedaPeriksa);
    } else if (IsolateNameServer.lookupPortByName(nama) == pemegang) {
      IsolateNameServer.removePortNameMapping(nama);
    }
  }
}

/// Mengirim port balasan ke [tujuan] dan menunggu jawabannya. `false` bila
/// tidak dijawab dalam [batas], artinya isolate pemiliknya sudah mati.
Future<bool> portMenjawab(SendPort tujuan, Duration batas) async {
  final balasan = ReceivePort();
  try {
    tujuan.send(balasan.sendPort);
    await balasan.first.timeout(batas);
    return true;
  } on TimeoutException {
    return false;
  } finally {
    balasan.close();
  }
}
