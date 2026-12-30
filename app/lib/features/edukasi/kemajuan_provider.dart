import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local/data_provider.dart';
import '../../data/local/kemajuan_edukasi_repository.dart';
import '../auth/sesi_provider.dart';

/// Id akun yang sedang masuk, atau `null`.
final _idPenggunaProvider = Provider.autoDispose<String?>(
  (ref) => ref.watch(sesiProvider.select((s) => s.value?.id)),
);

/// Kemajuan Edukasi akun yang sedang masuk. Tanpa akun masuk,
/// kemajuan kosong dan tidak ada yang disimpan.
final kemajuanEdukasiProvider = StreamProvider.autoDispose<RingkasanKemajuan>((
  ref,
) {
  final id = ref.watch(_idPenggunaProvider);
  if (id == null) return Stream.value(const RingkasanKemajuan());
  return ref.watch(kemajuanEdukasiRepositoryProvider).pantau(id);
});

/// Menandai materi [nomor] sudah dibaca oleh akun yang sedang masuk.
Future<void> tandaiMateriDibaca(WidgetRef ref, int nomor) async {
  final id = ref.read(_idPenggunaProvider);
  if (id == null) return;
  await ref.read(kemajuanEdukasiRepositoryProvider).tandaiDibaca(id, nomor);
}

/// Menyimpan nilai kuis [nomor] bila lebih tinggi dari nilai terbaik.
Future<void> simpanNilaiKuis(WidgetRef ref, int nomor, int nilai) async {
  final id = ref.read(_idPenggunaProvider);
  if (id == null) return;
  await ref
      .read(kemajuanEdukasiRepositoryProvider)
      .simpanNilai(id, nomor, nilai);
}
