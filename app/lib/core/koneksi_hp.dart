import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Kabar koneksi dari `PemantauKoneksi.kt`, tanpa paket tambahan:
/// `true` bila HP punya koneksi, `false` bila tidak. Kabar pertama adalah
/// keadaan saat aplikasi dibuka. "Ada koneksi" belum tentu server terjangkau,
/// jadi kegagalan kirim tetap diurus pengulangan berjeda.
Stream<bool> pantauKoneksiAndroid() =>
    const EventChannel('com.siputri.app/koneksi')
        .receiveBroadcastStream()
        .where((nilai) => nilai is bool)
        .cast<bool>();

/// Aliran kabar koneksi. Bawaannya kosong agar tes tidak memanggil kanal
/// native; main.dart memasang [pantauKoneksiAndroid].
final aliranKoneksiProvider = Provider<Stream<bool>>(
  (ref) => const Stream.empty(),
);
