import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/ui.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});
  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  final _search = TextEditingController();
  String query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  static const topics = {
    'Apa itu Jalur Sejahtera?':
        'Buka Karier → Jalur Sejahtera. Tetapkan satu lowongan tujuan dan target penghasilan bulanan. Lowongan dengan gaji tercantum yang memenuhi target akan ditandai.',
    'Dari mana informasi tunjangan lowongan?':
        'Perusahaan mengisi gaji, tunjangan, jam kerja, dan peluang tumbuh di formulir lowongan. Informasi tersebut dinyatakan perusahaan dan belum diverifikasi LangkahKerja.',
    'Bagaimana Dana Tenang bekerja?':
        'Dana Tenang adalah catatan target dan setoran tabungan pribadi. Aplikasi tidak terhubung ke rekening bank dan hanya menampilkan perhitungan sederhana dari setoranmu.',
    'Bagaimana cara melaporkan lowongan mencurigakan?':
        'Buka detail lowongan, tekan Laporkan lowongan, lalu pilih alasannya. Moderator meninjau laporan melalui Forum Karier → Tinjau laporan.',
    'Di mana pesan lamamu?':
        'Ketuk ikon percakapan di sebelah lonceng, lalu cari nama atau posisi. Pilih Semua untuk melihat percakapan yang sudah dibaca.',
    'Bagaimana cara melamar?':
        'Di Lowongan, buka posisi yang menarik. Pilih Lamar lewat LangkahKerja untuk posisi internal. Untuk email atau situs luar, selesaikan di sana lalu tandai sudah melamar.',
    'Bagaimana skor kecocokan dihitung?':
        'Skor membagi jumlah keahlian yang cocok antara Profil dan lowongan dengan jumlah keahlian unik pada lowongan. Buka Karier → Rencana belajar untuk melihat latihan.',
    'Bagaimana membandingkan lowongan?':
        'Simpan minimal dua lowongan lewat ikon penanda. Buka Lamaran → Tersimpan → Bandingkan. Penawaran kerja dibandingkan terpisah di Penawaran kerja.',
    'Di mana progres lamaranmu?':
        'Buka Lamaran → Statistik untuk melihat perubahan status 7 atau 30 hari terakhir dan agenda aktif.',
    'Bagaimana mengatur batas lamaran?':
        'Saat memasang atau mengubah lowongan, pilih Batas akhir melamar. Lowongan ditutup setelah pukul 23.59 waktu perangkat.',
    'Kenapa pesan belum muncul di perangkat lain?':
        'Akun dan pesan tersimpan di perangkat ini. Gunakan kedua akun di perangkat yang sama. Membaca notifikasi tidak otomatis membaca isi pesan.',
    'Bagaimana melaporkan spam atau memblokir penulis?':
        'Buka diskusi lalu pilih ikon bendera pada diskusi atau balasan. Moderator meninjau laporan. Blokir menyembunyikan tulisan penulis dari akunmu.',
    'Bagaimana menjaga keamanan data?':
        'Jangan kirim OTP atau kata sandi kepada perusahaan. Periksa kanal resmi dan simpan cadangan sebelum menghapus data aplikasi.',
  };
  @override
  Widget build(BuildContext context) {
    final results = topics.entries
        .where((e) => '${e.key} ${e.value}'.toLowerCase().contains(query))
        .toList();
    return FeatureScaffold(
      title: 'Pusat bantuan',
      children: [
        TextField(
          controller: _search,
          onChanged: (s) => setState(() => query = s.trim().toLowerCase()),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: 'Cari topik bantuan',
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Hapus pencarian',
                    onPressed: () {
                      _search.clear();
                      setState(() => query = '');
                    },
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        if (results.isEmpty)
          const EmptyState(
            icon: Icons.help_outline_rounded,
            title: 'Topik tidak ditemukan',
            message: 'Coba kata kunci lain.',
          )
        else
          for (final e in results) ...[
            AppCard(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                key: ValueKey(e.key),
                shape: const Border(),
                collapsedShape: const Border(),
                title: Text(
                  e.key,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  Text(
                    e.value,
                    style: const TextStyle(
                      fontSize: 13,
                      color: muted,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}
