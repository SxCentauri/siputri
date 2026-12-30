import 'model_edukasi.dart';

// Soal kuis Edukasi, disalin apa adanya dari docs/11-konten-edukasi.md
// (bagian Kuis). Satu daftar berisi tiga soal untuk setiap materi, urut
// sama dengan [daftarMateri]: indeks 0 untuk materi 1, dan seterusnya.

const daftarKuis = <List<SoalKuis>>[
  // Kuis materi 1: Mengenal Anemia
  [
    SoalKuis(
      pertanyaan: 'Anemia adalah keadaan ketika...',
      pilihan: [
        'Kadar gula darah terlalu tinggi',
        'Kadar hemoglobin (Hb) lebih rendah dari batas normal',
        'Jumlah sel darah putih meningkat',
      ],
      indeksBenar: 1,
      penjelasan:
          'Anemia terjadi saat kadar hemoglobin (Hb) dalam darah lebih '
          'rendah dari batas normal, sehingga oksigen yang dibawa ke tubuh '
          'berkurang.',
    ),
    SoalKuis(
      pertanyaan:
          'Remaja putri usia 12 sampai 14 tahun dikatakan anemia jika kadar '
          'Hb...',
      pilihan: [
        'Lebih dari 15 g/dL',
        '12 g/dL atau lebih',
        'Kurang dari 12 g/dL',
      ],
      indeksBenar: 2,
      penjelasan:
          'Batasnya 12 g/dL. Hb kurang dari 12 g/dL termasuk anemia, '
          'sedangkan 12 g/dL atau lebih tidak anemia.',
    ),
    SoalKuis(
      pertanyaan:
          'Seorang remaja putri memiliki Hb 10,5 g/dL. Ia termasuk anemia '
          'tingkat...',
      pilihan: ['Ringan', 'Sedang', 'Berat'],
      indeksBenar: 1,
      penjelasan:
          'Anemia sedang adalah Hb 8,0 sampai 10,9 g/dL. Ringan 11,0 sampai '
          '11,9 g/dL, dan berat kurang dari 8,0 g/dL.',
    ),
  ],
  // Kuis materi 2: Penyebab Anemia
  [
    SoalKuis(
      pertanyaan: 'Salah satu penyebab anemia yang paling sering adalah...',
      pilihan: [
        'Terlalu banyak minum air putih',
        'Tubuh kekurangan zat besi',
        'Kurang berolahraga',
      ],
      indeksBenar: 1,
      penjelasan:
          'Zat besi dibutuhkan untuk membentuk hemoglobin. Jika zat besi '
          'kurang, pembentukan hemoglobin terganggu.',
    ),
    SoalKuis(
      pertanyaan:
          'Mengapa menstruasi dapat menambah risiko kekurangan zat besi?',
      pilihan: [
        'Darah yang keluar, bila banyak dan asupan zat besi kurang, membuat '
            'risiko meningkat',
        'Menstruasi membuat sel darah merah bertambah banyak',
        'Menstruasi tidak ada hubungannya dengan zat besi',
      ],
      indeksBenar: 0,
      penjelasan:
          'Saat menstruasi darah keluar dari tubuh. Jika jumlahnya banyak dan '
          'asupan zat besi kurang, risiko kekurangan zat besi meningkat.',
    ),
    SoalKuis(
      pertanyaan: 'Bagaimana sebaiknya kebiasaan minum teh dan kopi?',
      pilihan: [
        'Diminum bersamaan dengan makan agar lebih kenyang',
        'Diminum bersama TTD supaya tidak mual',
        'Dihindari saat makan atau berdekatan dengan waktu makan, karena '
            'menghambat penyerapan zat besi',
      ],
      indeksBenar: 2,
      penjelasan:
          'Teh dan kopi dapat menghambat penyerapan zat besi jika diminum '
          'bersamaan atau terlalu dekat dengan waktu makan.',
    ),
  ],
  // Kuis materi 3: Tanda dan Gejala Anemia
  [
    SoalKuis(
      pertanyaan: 'Apa kepanjangan dari istilah 5L pada gejala anemia?',
      pilihan: [
        'Lemah, letih, lesu, lelah, lalai',
        'Lapar, lelah, lesu, lemas, lambat',
        'Lari, lompat, lemas, lelah, lupa',
      ],
      indeksBenar: 0,
      penjelasan: '5L adalah lemah, letih, lesu, lelah, dan lalai.',
    ),
    SoalKuis(
      pertanyaan: 'Manakah tanda anemia yang bisa terlihat?',
      pilihan: [
        'Kulit tampak kemerahan',
        'Wajah atau bagian dalam kelopak mata tampak pucat',
        'Rambut tumbuh lebih cepat',
      ],
      indeksBenar: 1,
      penjelasan:
          'Wajah atau bagian dalam kelopak mata yang pucat adalah salah satu '
          'tanda anemia.',
    ),
    SoalKuis(
      pertanyaan: 'Apakah gejala saja cukup untuk memastikan seseorang anemia?',
      pilihan: [
        'Ya, cukup jika terasa lemas',
        'Ya, jika semua gejala 5L muncul',
        'Tidak, tetap perlu pemeriksaan kadar Hb',
      ],
      indeksBenar: 2,
      penjelasan:
          'Gejala saja belum dapat memastikan anemia. Pemeriksaan Hb tetap '
          'diperlukan.',
    ),
  ],
  // Kuis materi 4: Dampak Anemia
  [
    SoalKuis(
      pertanyaan: 'Kadar Hb yang rendah membuat tubuh kekurangan...',
      pilihan: ['Pasokan oksigen', 'Pasokan garam', 'Pasokan air'],
      indeksBenar: 0,
      penjelasan:
          'Hb membawa oksigen. Kalau Hb rendah, pasokan oksigen ke tubuh '
          'berkurang sehingga mudah lelah dan sulit berkonsentrasi.',
    ),
    SoalKuis(
      pertanyaan: 'Manakah dampak anemia pada remaja putri?',
      pilihan: [
        'Tubuh lebih bertenaga',
        'Konsentrasi dan prestasi belajar dapat terganggu',
        'Daya tahan tubuh meningkat',
      ],
      indeksBenar: 1,
      penjelasan:
          'Anemia dapat membuat tubuh mudah lelah, konsentrasi terganggu, '
          'prestasi belajar terpengaruh, dan daya tahan menurun.',
    ),
    SoalKuis(
      pertanyaan: 'Mengapa anemia perlu dicegah sejak remaja?',
      pilihan: [
        'Karena anemia akan sembuh sendiri',
        'Karena anemia hanya memengaruhi warna kulit',
        'Karena bila berlanjut sampai masa kehamilan, dapat meningkatkan '
            'risiko masalah kesehatan bagi ibu dan bayi',
      ],
      indeksBenar: 2,
      penjelasan:
          'Anemia yang berlanjut hingga masa kehamilan dapat meningkatkan '
          'risiko, misalnya kelahiran prematur dan bayi berat lahir rendah. '
          'Karena itu pencegahan dimulai sejak remaja.',
    ),
  ],
  // Kuis materi 5: Mengenal TTD
  [
    SoalKuis(
      pertanyaan: 'Satu tablet TTD mengandung...',
      pilihan: [
        'Vitamin C dan kalsium',
        'Zat besi dan asam folat',
        'Vitamin D dan zat besi',
      ],
      indeksBenar: 1,
      penjelasan:
          'TTD mengandung zat besi (60 mg zat besi elemental) dan asam folat '
          '(400 mikrogram).',
    ),
    SoalKuis(
      pertanyaan: 'Berapa kali remaja putri minum TTD?',
      pilihan: [
        'Hanya saat merasa lemas',
        'Satu tablet setiap hari',
        'Satu tablet setiap minggu sepanjang tahun',
      ],
      indeksBenar: 2,
      penjelasan: 'Aturannya satu tablet setiap minggu sepanjang tahun.',
    ),
    SoalKuis(
      pertanyaan:
          'Jika tubuh terasa sehat dan tidak ada gejala, TTD sebaiknya...',
      pilihan: [
        'Tetap diminum sesuai anjuran',
        'Dihentikan dulu',
        'Diminum dua kali lipat',
      ],
      indeksBenar: 0,
      penjelasan:
          'TTD untuk mencegah anemia, jadi tetap diminum sesuai anjuran '
          'meskipun tubuh terasa sehat. Jangan menambah dosis sendiri.',
    ),
  ],
  // Kuis materi 6: Cara Mencegah Anemia
  [
    SoalKuis(
      pertanyaan: 'Manakah contoh makanan sumber zat besi hewani?',
      pilihan: [
        'Hati ayam, daging, ikan, telur, dan kerang',
        'Bayam dan brokoli',
        'Jeruk dan tomat',
      ],
      indeksBenar: 0,
      penjelasan:
          'Sumber hewani: hati ayam atau sapi, daging, ikan, telur, dan '
          'kerang. Bayam dan brokoli adalah sumber nabati, sedangkan jeruk '
          'dan tomat sumber vitamin C.',
    ),
    SoalKuis(
      pertanyaan: 'Cara minum TTD yang tepat adalah...',
      pilihan: [
        'Bersama teh supaya tidak pahit',
        'Bersama kopi atau susu',
        'Dengan air putih, setelah makan atau malam sebelum tidur',
      ],
      indeksBenar: 2,
      penjelasan:
          'Minum TTD dengan air putih, setelah makan atau malam sebelum '
          'tidur. Hindari teh, kopi, dan susu yang berdekatan dengan waktu '
          'minum.',
    ),
    SoalKuis(
      pertanyaan: 'Agar tidak lupa minum TTD, sebaiknya...',
      pilihan: [
        'Minum kapan saja saat ingat',
        'Buat jadwal hari yang sama tiap minggu, pasang pengingat, dan catat',
        'Menunggu sampai badan terasa lemas',
      ],
      indeksBenar: 1,
      penjelasan:
          'Buat jadwal pada hari yang sama setiap minggu, pasang pengingat '
          'di ponsel, dan catat setiap kali sudah minum.',
    ),
  ],
];
