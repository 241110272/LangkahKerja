import 'package:flutter/material.dart';
import '../config.dart';
import '../theme.dart';

const privacySections = <String, String>{
  'Pengelola dan kontak':
      'LangkahKerja dikelola oleh Benelovent. Hubungi bantuan@langkahkerja.id untuk dukungan, pertanyaan privasi, atau permintaan penghapusan akun.',
  'Akun dan data di perangkat':
      'Akun, profil, lowongan, pelamar, favorit, catatan lamaran, riwayat status, agenda, dan checklist disimpan di database lokal perangkat ini. Kata sandi disimpan dalam bentuk hash dan tidak pernah dikirim ke server. Aplikasi tidak meminta akses lokasi, kontak, atau kamera.',
  'Pemisahan data akun dan lamaran':
      'Setiap akun hanya melihat data miliknya sendiri. Lowongan yang dipasang akun perusahaan dapat dilihat oleh akun pencari kerja di perangkat yang sama. Saat pencari kerja mengirim lamaran lewat LangkahKerja, nama, email, nomor WhatsApp (bila diisi), dan pesannya dibagikan kepada perusahaan pemilik lowongan. Status lamaran diperbarui perusahaan dan tercermin di akun pelamar. Keluar dari akun tidak menghapus data; menghapus akun akan menghapus data dan lamaran terkait dari perangkat.',
  'Lowongan dan lamaran':
      'Semua lowongan berasal dari akun perusahaan yang terdaftar di LangkahKerja pada perangkat ini; aplikasi tidak lagi mengambil lowongan dari situs luar. Saat melamar lewat LangkahKerja, data akun dan pesan pelamar dibagikan kepada perusahaan pemilik lowongan. Patokan UMP pada ringkasan lowongan adalah referensi umum, bukan ketentuan resmi perusahaan.',
  'Jalur Sejahtera dan informasi kerja layak':
      'Tujuan karier, target penghasilan, catatan Dana Tenang, dan Tinjauan Tumbuh bersifat pribadi untuk akunmu dan tersimpan lokal di perangkat. Gaji, tunjangan, jam kerja, dan peluang tumbuh pada lowongan dinyatakan sendiri oleh perusahaan dan belum diverifikasi. LangkahKerja tidak terhubung ke rekening bank, tidak memproses transaksi keuangan, dan tidak memberikan nasihat keuangan atau investasi.',
  'Dokumen dan foto':
      'Foto profil 1:1, pasfoto 3×4, CV, dan surat lamaran dibuat di perangkat. Foto profil disimpan di database lokal akun. CV dan surat lamaran berformat PDF dibagikan hanya saat kamu menekan tombol bagikan.',
  'Pengingat':
      'Pengingat agenda bersifat lokal dan opsional. Isi notifikasi dibuat umum agar tidak menampilkan nama perusahaan atau catatan pribadi pada layar kunci. Waktu pengiriman dapat dipengaruhi pengaturan baterai dan sistem operasi.',
  'Cadangan dan berbagi':
      'Ekspor JSON dan CSV memuat data akun yang sedang masuk. Kamu memilih lokasi atau aplikasi tujuan berbagi. Lindungi berkas ekspor karena tidak dienkripsi oleh LangkahKerja. Mengimpor cadangan mengganti data akun saat ini setelah konfirmasi.',
  'Retensi dan penghapusan':
      'Data akun tersimpan sampai kamu menghapusnya melalui Profil → Data & privasi atau Profil → Hapus akun. Berkas cadangan yang sudah kamu ekspor tetap ada di perangkat atau layanan tujuan.',
  'Pilihan pengguna':
      'Tidak ada iklan, pembayaran, analitik pemasaran, atau penjualan data. LangkahKerja bukan perusahaan perekrutan dan tidak mengirim lamaran secara otomatis.',
};

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Kebijakan privasi')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const Text(
          'Privasi, dalam kendalimu.',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
          ),
        ),
        const SizedBox(height: 18),
        for (final entry in privacySections.entries) ...[
          Text(
            entry.key,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          SelectableText(
            entry.value,
            style: const TextStyle(fontSize: 13, color: muted, height: 1.7),
          ),
          const SizedBox(height: 20),
        ],
        const Text(
          'Kontak: ${AppConfig.supportEmail}',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
