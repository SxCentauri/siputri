import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/ikon_siputri.dart';
import '../../core/nomor_hp.dart';
import '../../core/teks.dart';
import 'kolom_berlabel.dart';
import 'validasi_isian.dart';

/// Kolom Nomor HP di layar Masuk dan Daftar: ikon HP,
/// contoh "08xx xxxx xxxx", dan papan ketik telepon.
///
/// Hanya angka, +, spasi, dan tanda hubung yang bisa diketik. Pesan galat
/// muncul saat kolom ditinggalkan atau tombol ditekan, tidak sambil
/// mengetik, agar responden tidak ditegur sebelum selesai mengisi.
class KolomNomorHp extends StatelessWidget {
  const KolomNomorHp({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return KolomBerlabel(
      label: Teks.labelNomorHp,
      ikon: IkonSiputri.hp,
      kolom: (dekorasi) => TextFormField(
        controller: controller,
        keyboardType: TextInputType.phone,
        autofillHints: const [AutofillHints.telephoneNumber],
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.allow(polaKarakterNomorHp),
          LengthLimitingTextInputFormatter(panjangNomorHpMentahMaks),
        ],
        autovalidateMode: AutovalidateMode.onUnfocus,
        validator: periksaNomorHp,
        decoration: dekorasi.copyWith(hintText: Teks.contohNomorHp),
      ),
    );
  }
}
