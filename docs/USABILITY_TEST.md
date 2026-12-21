# Usability Testing Kit — LangkahKerja 1.5

## Tujuan

Memastikan pengguna dapat menyelesaikan tugas utama sebagai **Pencari Kerja** dan **Perusahaan** tanpa bantuan, tanpa kebingungan menu, dan tanpa informasi yang berulang.

## Persiapan

- Jalankan aplikasi pada layar ponsel (atau lebar 390 px) dan satu sesi layar lebar (≥ 840 px).
- Siapkan akun demo:
  - Pencari Kerja — `pelamar@langkahkerja.id` / `demo1234`
  - Perusahaan — `perusahaan@langkahkerja.id` / `demo1234`
- Gunakan pengaturan teks normal terlebih dahulu, lalu ulangi satu tugas dengan ukuran teks 2×.

## Skenario tugas

| # | Peran | Tugas | Kriteria berhasil |
|---|---|---|---|
| 1 | Pencari Kerja | Daftar akun baru sebagai Pencari Kerja, cari lowongan dengan kata kunci dan filter remote, simpan satu lowongan, buka detail, ubah status menjadi "Sudah dilamar", tulis catatan, dan atur agenda. | Akun dibuat dan langsung masuk; lowongan tersimpan; status, catatan, dan agenda tersimpan serta terlihat kembali. |
| 2 | Pencari Kerja | Buka **Lamaran → Tersimpan**, hapus satu lowongan tersimpan, lalu buka **Agenda**. | Lowongan hilang dari Tersimpan; agenda menampilkan jadwal yang dibuat; tidak perlu membuka menu tersembunyi. |
| 3 | Perusahaan | Daftar sebagai Perusahaan, coba terbitkan lowongan kosong (lihat pesan validasi), lalu isi dan terbitkan lowongan dengan cara melamar berupa tautan HTTPS. | Validasi muncul di field terkait; lowongan muncul di daftar; tombol Pratinjau/Ubah/Hapus berfungsi. |
| 4 | Perusahaan | Buka **Pelamar**, tambah pelamar baru, ubah statusnya menjadi "Wawancara", lalu hapus dengan konfirmasi. | Pelamar muncul dan status berubah; penghapusan meminta konfirmasi terlebih dahulu. |
| 5 | Lintas peran | Daftar akun Pencari Kerja baru, buka lowongan yang dipasang akun perusahaan, pilih **Lamar lewat LangkahKerja**, isi nomor WhatsApp dan pesan, lalu kirim. Keluar dan masuk sebagai perusahaan pemilik lowongan. | Lamaran tercatat di akun pelamar; pelamar muncul di tab Pelamar dengan akun pengguna yang nyata; perubahan status oleh perusahaan terlihat lagi di akun pelamar. |
| 6 | Ringkasan lowongan & dokumen | Buka detail lowongan, lihat **Ringkasan lowongan** (gaji, UMP, fleksibilitas), simpan lowongan, lalu buka Profil → **Surat lamaran** dan cari lowongan tersimpan. Di Profil, tambahkan foto 1:1 dan riwayat pekerjaan, simpan, lalu buka **Buat CV**, **Pasfoto 3×4**, dan **Progres persiapan**. | Menu Surat lamaran hanya menampilkan lowongan tersimpan dan bisa dicari; PDF terbentuk; pasfoto 3×4 mengikuti foto profil; centang Progres persiapan bertambah otomatis tanpa diklik manual. |
| 7 | Aksesibilitas | Ulangi login dan navigasi tab pada lebar 320 px dengan ukuran teks 2×. | Tidak ada teks terpotong atau overflow; semua tombol utama dapat ditekan. |

## Skenario uji v1.5 — Jalur Sejahtera

| # | Peran | Tugas | Kriteria berhasil |
|---|---|---|---|
| 15 | Pencari Kerja | Buka Karier → Jalur Sejahtera → Tetapkan tujuan, pilih lowongan, isi target penghasilan, lalu simpan. Buka detail lowongan tujuan dan lowongan lain. | Kartu tujuan dan Rencana Tumbuh tampil; detail menjelaskan alasan cocok/tidak cocok; lowongan tanpa gaji berlabel belum dapat dibandingkan dan tidak masuk filter Sesuai tujuan. |
| 16 | Pencari Kerja | Di Jalur Sejahtera, atur Dana Tenang, catat setoran, lalu catat penarikan. Coba tarik melebihi saldo. | Saldo dan riwayat benar; penarikan berlebih ditolak dengan pesan; perkiraan waktu diberi label perkiraan. |
| 17 | Perusahaan | Pasang lowongan dengan gaji minimum/maksimum, beberapa tunjangan, jam kerja, dan catatan tumbuh. Coba isi maksimum lebih kecil dari minimum. | Validasi gaji tampil; lowongan tampil di pelamar dengan bagian Yang ditawarkan perusahaan dan label belum diverifikasi. |
| 18 | Pencari Kerja | Setelah lamaran tujuan berstatus Diterima, mulai pemantauan dengan tanggal mulai 4 bulan lalu, lalu isi tinjauan pertama. | Dua tinjauan dibuat (3 dan 6 bulan); hanya tinjauan yang jatuh tempo dapat diisi; tinjauan tersimpan dan tidak memicu notifikasi push. |
| 19 | Pencari Kerja | Masuk ulang sebagai pelamar baru atau dengan sesi tersimpan. | Tidak ada dialog pemberitahuan Forum Karier; ikon Forum tetap dapat membuka halaman Forum. |
| 20 | Aksesibilitas v1.5 | Buka Jalur Sejahtera, lembar tujuan, Dana Tenang, dan detail lowongan dengan label kerja layak pada 320 px dan teks 2×. | Tidak ada overflow; tombol utama dapat ditekan; data tetap terpisah per akun. |

## Pertanyaan setelah setiap tugas (SEQ)

"Seberapa mudah tugas ini?" — skala 1 (sangat sulit) sampai 7 (sangat mudah).

## Kuesioner akhir (SUS)

Gunakan 10 pernyataan System Usability Scale standar dengan skala 1–5, lalu hitung skor akhir 0–100.

## Lembar observasi

Catat untuk setiap peserta: waktu penyelesaian, kesalahan, bantuan yang diberikan, komentar verbal, dan bagian yang terasa berulang atau membingungkan.

## Pemeriksaan heuristik & otomatis yang sudah dilakukan

- Navigasi tunggal per peran: bottom navigation pada ponsel, navigation rail pada layar lebar.
- Tidak ada Admin, ganti peran, drawer, atau halaman duplikat (Perjalanan karier, Upload identitas, Akun & sinkronisasi).
- Setiap aksi destruktif memakai dialog konfirmasi.
- Form lowongan, lamaran manual, pelamar, login, dan registrasi memiliki validasi inline serta status sibuk.
- Uji widget otomatis mencakup login, registrasi, isolasi akun, alur lowongan/lamaran/pelamar, pengingat, logout, layar 320 px dengan teks 2×, dan navigation rail.
- Batas: pengujian dengan peserta manusia nyata belum dilakukan; gunakan skenario di atas untuk sesi berikutnya.

## Skenario tambahan v1.3 (fitur baru)

| # | Peran | Tugas | Kriteria berhasil |
|---|---|---|---|
| 8 | Pencari Kerja | Buka tab **Karier** → **Simulasi Wawancara**, pilih lowongan, buka Latihan, mulai latihan, jawab satu pertanyaan dan nilai, lalu buat satu cerita STAR dan bagikan contekan PDF. | Timer berjalan dan berhenti saat keluar halaman; cerita STAR tersimpan; PDF terbentuk; tidak ada overflow. |
| 9 | Pencari Kerja | Buka tab **Karier** → **Tes Minat Karier**, coba kirim sebelum lengkap (lihat pesan), jawab seluruh 36 pernyataan, lalu lihat hasil dan rekomendasi lowongan. | Pesan validasi muncul; hasil enam dimensi dan kode Holland tampil; rekomendasi lowongan dapat dibuka; hasil tersimpan. |
| 10 | Pencari Kerja | Buka **Lowongan → Acara**, daftar satu acara, salin kode tiket, lalu batalkan pendaftaran. | Status terdaftar/waitlist dan kode tiket tampil; pembatalan meminta konfirmasi; kuota/waitlist berubah benar. |
| 11 | Perusahaan | Pasang lowongan, buka menu **Tes**, buat satu kuis dan/atau studi kasus, lalu buat acara di **Acara Rekrutmen**. | Validasi field tampil; tes dan acara tersimpan; lowongan/acara muncul di akun pelamar. |
| 12 | Lintas peran | Pelamar melamar lowongan ber-tes → mengerjakan kuis → perusahaan menilai, mengirim jadwal wawancara dan penawaran kerja → pelamar mengonfirmasi jadwal, mengajukan perubahan penawaran, perusahaan menyetujui, pelamar menerima penawaran → keduanya bertukar pesan. | Status berpindah Ditinjau/Tes → Wawancara → Diterima; jadwal terkonfirmasi muncul di Agenda dan bisa diekspor .ics; negosiasi dan status baca pesan tercatat; PDF ringkasan penawaran terbentuk. |
| 13 | Perusahaan & Pelamar | Pelamar membuka tab **Karier** → **Kartu Kandidat** untuk mengaktifkan kartu dan mengirim balasan forum lewat ikon forum di pojok kanan atas; perusahaan membuka **Cari Kandidat** di tab Pelamar, mengirim undangan melamar, lalu pelamar menerima undangan dari banner di tab Karier atau tombol di tab Lamaran. | Data kontak pelamar tidak pernah tampil di pencarian; undangan kedua saat masih aktif ditolak; menerima undangan membuka lembar Lamar biasa; posting anonim tidak menampilkan identitas. |
| 14 | Aksesibilitas v1.3 | Buka halaman Forum, Penawaran Kerja, Acara Rekrutmen, Simulasi Wawancara, Kartu Kandidat, Tes Minat Karier, Form Acara, Pencarian Kandidat, dan Detail Pelamar pada lebar 320 px dengan teks 2×. | Tidak ada teks terpotong atau overflow; tombol utama tetap dapat ditekan; navigasi bawah/rail tetap satu. |

## Pertanyaan tambahan setelah tugas baru (SEQ)
Tetap gunakan skala 1–7: "Seberapa mudah tugas ini?" Catat khusus apakah pengguna memahami perbedaan **Lowongan** dan **Acara**, serta perbedaan **pesan rekrutmen** dan **catatan pribadi**.

## Kuesioner akhir (SUS)
Tetap gunakan 10 pernyataan SUS standar setelah seluruh tugas selesai, lalu bandingkan skor dengan sesi v1.2.

## Pemeriksaan heuristik & otomatis v1.3
- Semua fitur baru memakai `ThemeData` pusat, token warna Pine/Sage/Honey, kartu, chip, dialog konfirmasi, snackbar, dan empty state yang sama.
- Halaman baru memakai lebar konten maksimum; fitur pelamar dikelompokkan pada tab **Karier** (persiapan, tes minat, kartu kandidat), **Lowongan** (segmen Lowongan | Acara), dan **Lamaran** (penawaran, undangan, pesan); Profil tetap khusus data akun. Forum Karier diakses lewat ikon di pojok kanan atas header yang memiliki tooltip. Tidak ada dialog pemberitahuan Forum saat aplikasi dibuka atau setelah masuk.
- Form baru memvalidasi input inline; aksi destruktif (hapus cerita, tarik undangan, batalkan acara/wawancara, tolak penawaran, hapus utas/balasan) memakai konfirmasi.
- Uji otomatis baru: `test/features_test.dart` (skor minat, PDF, ICS, alur lintas akun tes → wawancara → pesan → penawaran, pencarian kandidat, acara/waitlist/check-in, forum, backup lintas peran, pembersihan data) dan `test/features_widget_test.dart` (tidak ada pemberitahuan Forum saat pelamar masuk, navigasi fitur pelamar, detail pelamar perusahaan, serta 320 px + teks 2× untuk halaman baru).
- Batas yang tetap berlaku: akun lintas peran bekerja pada perangkat/database lokal yang sama; tidak ada push lintas perangkat, moderasi lokal tersedia mulai v1.4, dan pengujian dengan peserta manusia nyata masih perlu dilakukan.

## Skenario uji v1.4

Gunakan akun demo pelamar dan perusahaan bergantian di perangkat yang sama.

1. Pasang dua lowongan dengan batas besok dan keahlian Flutter, Dart, Firebase. Isi profil pelamar dengan Flutter dan Dart. Pastikan skor 67%, tambahkan Firebase ke rencana belajar, centang latihan, lalu lengkapi profil untuk mencapai 100%.
2. Simpan kedua lowongan, bandingkan dari tab Lamaran dan buka detail melalui tabel. Cek filter tenggat dan lonceng. Tandai semua dibaca kemudian masuk ulang untuk mengecek penyimpanan.
3. Kirim lamaran dan ubah status dari akun perusahaan. Periksa notifikasi kedua peran, proporsi wawancara, pengingat dan grafik 7 serta 30 hari.
4. Cari “spam” di Pusat bantuan. Laporkan utas atau balasan orang lain dan blokir penulis. Batalkan blokir lalu tinjau laporan lewat Forum Karier pada akun demo perusahaan. Sembunyikan dan pulihkan konten. Pastikan nama penulis anonim tetap tersembunyi.
5. Periksa apakah posisi dengan tenggat hari ini hilang dari pencarian besok dan tidak dapat dilamar dari daftar tersimpan. Perpanjang tanggal sebagai perusahaan dan periksa kembali daftar.

Tes otomatis khusus tersedia di `test/v14_test.dart`.
