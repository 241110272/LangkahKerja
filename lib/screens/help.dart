import 'package:flutter/material.dart';
import '../widgets/feature_ui.dart';
import '../widgets/ui.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});
  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  String query = '';
  static const topics = {
    'Apa itu Jalur Sejahtera?':
        'Buka Karier → Jalur Sejahtera. Tetapkan satu lowongan tujuan dan target penghasilan bulanan. Lowongan dengan gaji tercantum yang memenuhi target dan perannya berkaitan akan ditandai. Gaji yang belum dicantumkan tidak dihitung memenuhi target.',
    'Dari mana informasi tunjangan lowongan?':
        'Perusahaan mengisi gaji, tunjangan, jam kerja, dan peluang tumbuh secara opsional di formulir lowongan. Informasi itu dinyatakan perusahaan dan belum diverifikasi LangkahKerja. Jika kosong, lowongan tetap tampil dengan keterangan belum dicantumkan.',
    'Bagaimana Dana Tenang bekerja?':
        'Dana Tenang adalah catatan target dan transaksi tabungan pribadi yang kamu isi sendiri. Aplikasi tidak terhubung ke bank, tidak memberi nasihat keuangan, dan hanya menampilkan perkiraan aritmetika dari setoranmu.',
    'Bagaimana cara melaporkan lowongan mencurigakan?':
        'Buka detail lowongan, tekan Laporkan lowongan di bawah panduan keamanan dan pilih alasannya. Moderator lokal meninjau laporan melalui Forum Karier → Tinjau laporan.',
    'Di mana chat lama saya?':
        'Ketuk ikon percakapan di sebelah lonceng, lalu cari nama atau posisi. Pilih Semua untuk melihat percakapan yang sudah dibaca.',
    'Bagaimana cara melamar?':
        'Di Lowongan, buka posisi yang menarik. Pilih Lamar lewat LangkahKerja untuk posisi internal. Untuk email atau situs luar, selesaikan pengiriman di sana lalu tandai sudah melamar.',
    'Bagaimana skor kecocokan dihitung?':
        'Di Profil, pisahkan keahlian dengan koma. Skor membagi jumlah nama keahlian yang cocok dengan jumlah keahlian unik pada lowongan. Huruf besar dan kecil dianggap sama. Buka Karier → Rencana belajar untuk meninjau latihan.',
    'Bagaimana membandingkan lowongan?':
        'Simpan minimal dua posisi lewat ikon penanda. Buka Lamaran → Tersimpan → Bandingkan lowongan. Pilih dua atau tiga posisi. Penawaran gaji yang sudah diterima dibandingkan terpisah di Penawaran Kerja.',
    'Di mana progres lamaran saya?':
        'Buka Lamaran → Statistik. Grafik menghitung perubahan status tiap hari. Pilih 7 atau 30 hari untuk melihat riwayatnya. Atur tindak lanjut di detail lamaran.',
    'Bagaimana mengatur batas lamaran?':
        'Saat memasang atau mengedit lowongan, pilih Batas akhir melamar. Posisi ditutup setelah pukul 23.59 waktu perangkat. Untuk membuka lagi, ubah atau hapus tanggal.',
    'Kenapa pesan belum muncul di HP lain?':
        'Akun dan pesan tersimpan lokal. Gunakan akun perusahaan dan pelamar di perangkat dan browser yang sama. Lonceng menampilkan aktivitas di dalam aplikasi. Membaca notifikasi tidak otomatis membaca isi chat.',
    'Bagaimana melaporkan spam atau memblokir penulis?':
        'Buka diskusi lalu pilih ikon bendera pada utas atau balasan. Moderator lokal meninjau laporan. Blokir menyembunyikan tulisan penulis untuk akunmu. Buka Forum Karier untuk membatalkan blokir.',
    'Bagaimana menjaga data saya?':
        'Jangan kirim OTP atau kata sandi kepada perekrut. Periksa kanal resmi perusahaan. Simpan cadangan pribadi sebelum menghapus data aplikasi atau browser.',
  };
  @override
  Widget build(BuildContext context) {
    final results = topics.entries
        .where((e) => '${e.key} ${e.value}'.toLowerCase().contains(query))
        .toList();
    return FeatureScaffold(
      title: 'Pusat bantuan',
      children: [
        const SectionHeader('Apa yang ingin kamu lakukan?'),
        const SizedBox(height: 12),
        TextField(
          onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Cari topik bantuan',
          ),
        ),
        const SizedBox(height: 12),
        if (results.isEmpty)
          const Text('Topik tidak ditemukan. Coba kata lain.'),
        for (final e in results)
          ExpansionTile(
            key: ValueKey(e.key),
            title: Text(e.key),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            children: [Text(e.value)],
          ),
      ],
    );
  }
}
