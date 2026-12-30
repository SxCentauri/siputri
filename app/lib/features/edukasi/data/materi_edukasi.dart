import 'model_edukasi.dart';

// Isi enam materi Edukasi, disalin apa adanya dari
// docs/11-konten-edukasi.md. Jangan diubah tanpa persetujuan peneliti;
// ubah docs/11 lebih dulu, lalu salin ke sini.

const _sumberKemenkes = 'Pedoman Kemenkes (2016); Buku Saku Kemenkes (2023)';

const daftarMateri = <Materi>[
  Materi(
    nomor: 1,
    judul: 'Mengenal Anemia',
    gambar: 1,
    sumber: _sumberKemenkes,
    pengantar:
        'Pernah merasa cepat lelah, pusing, atau sulit fokus saat belajar? '
        'Salah satu penyebabnya bisa anemia. Yuk kenali dulu apa itu anemia.',
    bagian: [
      BagianMateri(
        judul: 'Apa itu anemia?',
        teks:
            'Anemia adalah keadaan ketika kadar hemoglobin (Hb) dalam darah '
            'lebih rendah dari batas normal. Hemoglobin merupakan bagian dari '
            'sel darah merah yang bertugas membawa oksigen ke seluruh tubuh. '
            'Jika kadar Hb terlalu rendah, tubuh tidak mendapatkan oksigen '
            'yang cukup untuk bekerja dengan baik. Akibatnya, seseorang dapat '
            'merasa lemas, cepat lelah, pusing, atau sulit berkonsentrasi.',
      ),
      BagianMateri(
        judul: 'Bagaimana mengetahui seseorang anemia?',
        teks:
            'Anemia dapat diketahui melalui pemeriksaan kadar hemoglobin '
            '(Hb). Remaja putri usia 12 sampai 14 tahun dan perempuan usia 15 '
            'sampai 19 tahun termasuk anemia jika kadar Hb kurang dari 12 '
            'g/dL. Jika kadar Hb 12 g/dL atau lebih, dikategorikan tidak '
            'anemia.',
      ),
      BagianMateri(
        judul: 'Tingkat anemia',
        teks: 'Tingkat anemia dibagi menjadi tiga:',
        butir: [
          'Anemia ringan: Hb 11,0 sampai 11,9 g/dL.',
          'Anemia sedang: Hb 8,0 sampai 10,9 g/dL.',
          'Anemia berat: Hb kurang dari 8,0 g/dL.',
        ],
      ),
    ],
    poinPenting: [
      'Anemia adalah kadar Hb dalam darah lebih rendah dari batas normal.',
      'Hb membawa oksigen ke seluruh tubuh.',
      'Remaja putri dikatakan anemia jika Hb kurang dari 12 g/dL.',
      'Tingkat anemia: ringan, sedang, dan berat.',
    ],
  ),
  Materi(
    nomor: 2,
    judul: 'Penyebab Anemia',
    gambar: 3,
    sumber: _sumberKemenkes,
    pengantar:
        'Anemia bisa terjadi karena beberapa hal. Salah satu yang paling '
        'sering adalah tubuh kekurangan zat besi.',
    bagian: [
      BagianMateri(
        judul: 'Tubuh kekurangan zat besi',
        teks:
            'Zat besi dibutuhkan untuk membentuk hemoglobin. Jika kebutuhan '
            'zat besi tidak terpenuhi, pembentukan hemoglobin dapat '
            'terganggu.',
      ),
      BagianMateri(
        judul: 'Hal yang dapat menyebabkan anemia',
        butir: [
          'Kurang makan makanan sumber zat besi, misalnya jarang makan '
              'daging, ikan, telur, atau sumber zat besi lainnya.',
          'Kehilangan darah saat menstruasi. Jika darah yang keluar banyak '
              'dan asupan zat besi kurang, risiko kekurangan zat besi '
              'meningkat.',
          'Kekurangan zat gizi lain. Selain zat besi, tubuh butuh folat, '
              'vitamin B12, vitamin A, dan riboflavin untuk membantu '
              'pembentukan sel darah merah.',
          'Infeksi atau penyakit yang berlangsung lama, karena dapat '
              'mengganggu pembentukan sel darah merah atau penggunaan zat '
              'besi oleh tubuh.',
          'Kelainan bawaan atau genetik, misalnya talasemia dan penyakit sel '
              'sabit.',
        ],
      ),
      BagianMateri(
        judul: 'Kebiasaan yang perlu diperhatikan',
        teks:
            'Pola makan yang tidak beragam dan kurang bergizi dapat membuat '
            'kebutuhan zat besi tidak terpenuhi. Teh dan kopi juga perlu '
            'diperhatikan karena dapat menghambat penyerapan zat besi jika '
            'diminum bersamaan atau terlalu dekat dengan waktu makan.',
      ),
    ],
    poinPenting: [
      'Penyebab yang sering: tubuh kekurangan zat besi.',
      'Menstruasi yang banyak dengan asupan zat besi kurang menambah risiko.',
      'Tubuh juga butuh folat, vitamin B12, vitamin A, dan riboflavin.',
      'Teh dan kopi dekat waktu makan menghambat penyerapan zat besi.',
    ],
  ),
  Materi(
    nomor: 3,
    judul: 'Tanda dan Gejala Anemia',
    gambar: 2,
    sumber: _sumberKemenkes,
    pengantar:
        'Setiap orang dapat merasakan gejala yang berbeda. Kenali '
        'tanda-tandanya supaya kamu tahu kapan perlu memeriksakan diri.',
    bagian: [
      BagianMateri(
        judul: 'Tanda dan gejala yang dapat dialami',
        butir: [
          'Lemah: tubuh terasa tidak bertenaga.',
          'Letih: merasa capek meskipun tidak banyak kegiatan.',
          'Lesu: tubuh terasa kurang bersemangat.',
          'Lelah: mudah capek saat beraktivitas.',
          'Sulit berkonsentrasi saat belajar atau mengerjakan sesuatu.',
          'Pusing atau sakit kepala.',
          'Wajah atau bagian dalam kelopak mata tampak pucat.',
          'Jantung terasa berdebar.',
          'Sesak napas, terutama saat beraktivitas.',
        ],
      ),
      BagianMateri(
        judul: 'Dikenal dengan istilah 5L',
        teks:
            'Keluhan tersebut sering dikenal dengan istilah 5L, yaitu lemah, '
            'letih, lesu, lelah, dan lalai.',
      ),
      BagianMateri(
        judul: 'Gejala saja belum pasti',
        teks:
            'Gejala saja belum dapat memastikan seseorang mengalami anemia. '
            'Pemeriksaan Hb tetap diperlukan untuk memastikannya.',
      ),
    ],
    poinPenting: [
      'Gejala umum: lemah, letih, lesu, lelah, dan sulit berkonsentrasi.',
      'Tanda lain: pusing, pucat, jantung berdebar, dan sesak napas.',
      '5L = lemah, letih, lesu, lelah, lalai.',
      'Hanya pemeriksaan Hb yang bisa memastikan anemia.',
    ],
  ),
  Materi(
    nomor: 4,
    judul: 'Dampak Anemia',
    gambar: 5,
    sumber: _sumberKemenkes,
    pengantar:
        'Anemia tidak boleh dianggap sepele. Kabar baiknya, dampaknya bisa '
        'dicegah.',
    bagian: [
      BagianMateri(
        judul: 'Anemia bukan hal sepele',
        teks:
            'Kadar Hb yang rendah dapat membuat tubuh kekurangan pasokan '
            'oksigen. Hal ini dapat mengganggu kegiatan sehari-hari, terutama '
            'saat belajar dan beraktivitas.',
      ),
      BagianMateri(
        judul: 'Dampak anemia pada remaja putri',
        butir: [
          'Tubuh lebih mudah lelah dan kurang bertenaga.',
          'Kebugaran dan kemampuan beraktivitas fisik dapat menurun.',
          'Konsentrasi dan kemampuan berpikir dapat terganggu.',
          'Kegiatan belajar dan prestasi di sekolah dapat ikut terpengaruh.',
          'Daya tahan tubuh dapat menurun.',
        ],
      ),
      BagianMateri(
        judul: 'Mengapa perlu dicegah sejak remaja?',
        teks:
            'Anemia yang berlanjut hingga masa kehamilan dapat meningkatkan '
            'risiko masalah kesehatan bagi ibu dan bayi, seperti gangguan '
            'pertumbuhan janin, kelahiran prematur, bayi berat lahir rendah '
            '(BBLR), dan perdarahan saat kehamilan atau persalinan. Karena '
            'itu, mencegah anemia sejak remaja adalah langkah penting untuk '
            'kesehatan di masa mendatang.',
      ),
    ],
    poinPenting: [
      'Hb rendah membuat tubuh kekurangan oksigen.',
      'Dampak: mudah lelah, konsentrasi dan prestasi belajar terganggu, daya '
          'tahan menurun.',
      'Anemia yang berlanjut sampai masa kehamilan meningkatkan risiko bagi '
          'ibu dan bayi.',
      'Mencegah anemia sejak remaja adalah langkah penting.',
    ],
  ),
  Materi(
    nomor: 5,
    judul: 'Mengenal TTD',
    gambar: 4,
    sumber: _sumberKemenkes,
    pengantar:
        'TTD atau Tablet Tambah Darah membantu mencegah anemia. Kenali isi, '
        'manfaat, dan aturan minumnya.',
    bagian: [
      BagianMateri(
        judul: 'Apa itu TTD?',
        teks:
            'Tablet Tambah Darah (TTD) adalah tablet yang mengandung zat besi '
            'dan asam folat. TTD diberikan untuk membantu memenuhi kebutuhan '
            'zat besi dan mencegah anemia. Dalam program untuk remaja putri, '
            'satu tablet mengandung 60 mg zat besi elemental dan 400 '
            'mikrogram asam folat.',
      ),
      BagianMateri(
        judul: 'Apa manfaat TTD?',
        butir: [
          'Membantu mencegah kekurangan zat besi dan anemia.',
          'Membantu memenuhi kebutuhan zat besi selama masa pertumbuhan.',
          'Mendukung pembentukan hemoglobin dan sel darah merah.',
          'Membantu menjaga kesehatan dan kebugaran tubuh.',
        ],
      ),
      BagianMateri(
        judul: 'Siapa yang perlu minum TTD dan seberapa sering?',
        teks:
            'Program TTD ditujukan kepada remaja putri, terutama siswi usia '
            '12 sampai 18 tahun atau kelas 7 sampai 12. Aturannya satu tablet '
            'setiap minggu sepanjang tahun. TTD tetap perlu diminum sesuai '
            'anjuran meskipun tubuh terasa sehat atau tidak ada gejala '
            'anemia.',
      ),
    ],
    poinPenting: [
      'TTD berisi zat besi (60 mg) dan asam folat (400 mikrogram).',
      'Manfaat: mencegah anemia dan mendukung pembentukan Hb.',
      'Untuk remaja putri usia 12 sampai 18 tahun.',
      'Satu tablet setiap minggu sepanjang tahun, juga saat tubuh terasa '
          'sehat.',
    ],
  ),
  Materi(
    nomor: 6,
    judul: 'Cara Mencegah Anemia',
    gambar: 6,
    sumber: _sumberKemenkes,
    pengantar:
        'Anemia bisa dicegah dengan kebiasaan sederhana setiap hari. Ini '
        'enam langkahnya.',
    bagian: [
      BagianMateri(
        judul: 'Makan makanan bergizi seimbang',
        teks:
            'Biasakan menu yang beragam dan sertakan sumber zat besi setiap '
            'hari. Zat besi dari makanan hewani umumnya lebih mudah diserap '
            'tubuh daripada dari makanan nabati.',
        butir: [
          'Hewani: hati ayam atau sapi, daging, ikan, telur, dan kerang.',
          'Nabati: bayam, brokoli, daun singkong, dan kacang-kacangan.',
        ],
      ),
      BagianMateri(
        judul: 'Konsumsi buah sumber vitamin C',
        teks:
            'Vitamin C membantu tubuh menyerap zat besi, terutama dari '
            'makanan nabati. Contohnya jeruk, jambu biji, tomat, dan '
            'stroberi. Makan bersama makanan yang mengandung zat besi.',
      ),
      BagianMateri(
        judul: 'Minum TTD dengan cara yang tepat',
        butir: [
          'Minum satu tablet TTD setiap minggu sesuai anjuran program.',
          'Boleh diminum setelah makan atau malam hari sebelum tidur.',
          'Gunakan air putih.',
          'Konsumsi buah sumber vitamin C untuk membantu penyerapan.',
          'Hindari minum TTD bersamaan atau berdekatan dengan teh, kopi, '
              'susu, suplemen kalsium dosis tinggi, dan obat maag tertentu.',
          'Beri jarak sekitar dua jam sebelum atau sesudahnya.',
        ],
      ),
      BagianMateri(
        judul: 'Kenali keluhan setelah minum TTD',
        teks:
            'Sebagian orang dapat mengalami mual, muntah, nyeri ulu hati, '
            'diare, atau sembelit. Untuk mengurangi mual, minum TTD setelah '
            'makan atau sebelum tidur. Tinja bisa menjadi lebih gelap. Jika '
            'keluhan terasa berat atau tidak membaik, mintalah saran tenaga '
            'kesehatan.',
      ),
      BagianMateri(
        judul: 'Jangan lupa minum TTD teratur',
        teks:
            'Buat jadwal minum TTD pada hari yang sama setiap minggu. Pasang '
            'pengingat di ponsel dan catat setiap kali sudah minum. Jika '
            'sekolah memantau TTD, ikuti pencatatan dari guru atau petugas '
            'kesehatan.',
      ),
      BagianMateri(
        judul: 'Jaga kebersihan dan tangani penyakit',
        teks:
            'Jaga kebersihan diri dan lingkungan, cuci tangan, makan makanan '
            'yang aman, dan periksakan diri jika sakit atau terkena infeksi.',
      ),
    ],
    poinPenting: [
      'Makan bergizi seimbang dengan sumber zat besi.',
      'Tambahkan buah sumber vitamin C.',
      'Minum TTD dengan air putih, jauh dari teh, kopi, dan susu.',
      'Atur jadwal mingguan dan pasang pengingat.',
      'Jaga kebersihan dan periksa bila sakit.',
    ],
  ),
];
