# Usability Testing Kit — LangkahKerja 1.2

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
