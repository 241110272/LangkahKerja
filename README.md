# LangkahKerja

**Versi 1.5.1** · Flutter · SDG 8 · Benelovent

**Kerja layak, penghasilan tumbuh, karier berkembang.**

LangkahKerja membantu pencari kerja menemukan peluang, menetapkan tujuan yang
sejahtera, dan mengelola pertumbuhan karier, serta membantu perusahaan memasang
lowongan yang transparan dan mencatat pelamar. Antarmuka memakai palet **Pine,
Sage & Honey**, font Manrope, dan gaya komponen yang sama untuk kedua peran.

## Jalankan

```powershell
flutter pub get
flutter run -d chrome
```

Data akun dan data kerja tersimpan lokal di perangkat. Di Android/iOS
penyimpanan memakai SQLite (`sqflite`) melalui lapisan persistensi; di web
memakai penyimpanan lokal browser.

## Akun

Pengguna dapat mendaftar sebagai **Pencari Kerja** atau **Perusahaan** dari
halaman Masuk. Dua akun demo juga tersedia:

| Peran         | Email                        | Kata sandi |
| ------------- | ---------------------------- | ---------- |
| Pencari Kerja | `pelamar@langkahkerja.id`    | `demo1234` |
| Perusahaan    | `perusahaan@langkahkerja.id` | `demo1234` |

Kata sandi akun disimpan dalam bentuk hash lokal. Tidak ada mode Admin dan tidak
ada tombol ganti peran; ruang kerja ditentukan oleh akun yang sedang masuk.

## Fitur

| No | Fitur                                 | Penjelasan singkat                                                                                                                                                 |
| -- | ------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 1  | Pencarian dan Filter Lowongan         | Pengguna dapat mencari lowongan pekerjaan berdasarkan kata kunci, lokasi, jenis pekerjaan, sistem kerja, serta mengurutkan hasil pencarian sesuai kebutuhan.       |
| 2  | Smart Job Matching                    | Pengguna dapat melihat persentase kecocokan keahlian dengan persyaratan lowongan, mengetahui keahlian yang perlu ditingkatkan, serta menyusun rencana belajar.     |
| 3  | Penyimpanan dan Perbandingan Lowongan | Pengguna dapat menyimpan lowongan yang diminati dan membandingkan hingga tiga lowongan berdasarkan gaji, lokasi, sistem kerja, persyaratan, dan tingkat kecocokan. |
| 4  | Manajemen dan Pelacakan Lamaran       | Pengguna dapat mengirim lamaran, memantau perkembangan status seleksi, mengatur agenda, serta melihat statistik dan riwayat lamaran.                               |
| 5  | Pengembangan Karier                   | Pengguna dapat mengikuti tes minat karier, melakukan simulasi wawancara, serta membuat CV dan surat lamaran secara otomatis dalam format PDF.                      |
| 6  | Manajemen Rekrutmen Perusahaan        | Perusahaan dapat memasang dan mengelola lowongan, meninjau pelamar, memberikan tes seleksi, menjadwalkan wawancara, serta mengirim penawaran kerja.                |

- **Onboarding** 3 halaman yang menjelaskan alur, peran, dan fitur utama sebelum
  masuk.
- **Pencari Kerja**: Beranda, Lowongan (cari, filter, urutkan, pencarian
  tersimpan), Detail lowongan (simpan, lamar langsung, ringkasan gaji vs UMP &
  fleksibilitas, generate surat lamaran, catatan, agenda, riwayat),
  Lamaran/Tersimpan, Profil (foto profil 1:1, data pelamar, riwayat pekerjaan,
  preferensi, CV PDF otomatis, surat lamaran PDF **khusus lowongan tersimpan +
  pencarian**, pasfoto 3×4 otomatis, **Progres persiapan otomatis**, data &
  privasi).
- **Progres persiapan** tidak lagi memakai checklist manual atau artikel umum.
  Semua centang muncul otomatis dari aktivitas nyata di aplikasi: melengkapi
  profil, menambah foto, mengisi pengalaman, menyimpan lowongan, melamar,
  mengatur agenda, membuat CV PDF, dan membuat surat lamaran PDF.
- **Perusahaan**: 10 lowongan dummy dari perusahaan demo **Ruang Digital**;
  Lowongan saya (pasang, ubah, pratinjau, hapus), Pelamar (tambah, cari, filter
  lowongan/status, ubah status, hapus), Profil perusahaan termasuk alamat untuk
  surat lamaran.
- **Tanpa API lowongan luar**: semua lowongan berasal dari database lokal
  perusahaan di LangkahKerja. Tidak ada lagi Arbeitnow, Jobicy, Jobsuche, atau
  Data360.
- Lowongan yang dipasang akun perusahaan muncul di daftar Lowongan pencari
  kerja. Pencari kerja dapat memilih **Di LangkahKerja** saat memasang lowongan,
  lalu akun pencari kerja mengirim lamaran langsung dari aplikasi; lamaran
  tercatat sebagai pelamar nyata (terhubung ke akun pengguna di database) dan
  status dari perusahaan tersinkron ke akun pelamar.
- **Ringkasan lowongan**: fitur sederhana tanpa kalkulator yang menampilkan gaji
  bulanan, perbandingan dengan patokan UMP daerah, serta fleksibilitas kerja
  (Remote/Hybrid/Di kantor dan tipe pekerjaan).
- **CV PDF otomatis** dari profil dengan format formal Times New Roman 12 pt.
  **Surat lamaran PDF** dibuat per lowongan lengkap dengan tanggal, nama &
  alamat perusahaan, posisi, dan tanda tangan. **Pasfoto 3×4** dihasilkan
  otomatis dari foto profil 1:1.
- Akun demo saling terhubung: Alya Putri (akun Pencari Kerja) sudah melamar
  lowongan Senior Mobile Engineer (Flutter) milik Ruang Digital, sehingga data
  Pelamar di akun perusahaan benar-benar berasal dari akun pengguna di database.
- Ekspor/pulihkan cadangan JSON, ekspor lamaran CSV, pengingat agenda lokal, dan
  bagikan lowongan.

## Fitur v1.5 — Jalur Sejahtera

- **Identitas merek** disatukan: ikon peluncur Android, ikon web/PWA, splash,
  ikon notifikasi, dan logo dalam aplikasi memakai mark **Tangga Tumbuh** (tiga
  langkah Pine dengan matahari Honey). Token warna kini memakai nama Pine, Sage,
  dan Honey.
- **Jalur Sejahtera** di tab Karier: tetapkan satu lowongan tujuan, target
  penghasilan kotor bulanan, dan target waktu opsional. Tidak ada tab navigasi
  baru.
- **Cocok dengan tujuan**: detail lowongan menjelaskan alasan kecocokan—gaji
  terhadap target, keahlian yang cocok, dan keahlian yang belum ada. Lowongan
  tanpa gaji tidak pernah dihitung memenuhi target. Filter "Sesuai tujuan"
  tersedia di Lowongan.
- **Rencana Tumbuh**: empat milestone otomatis (dokumen, keahlian, latihan
  wawancara, lamaran) dari aktivitas nyata. Keahlian yang kurang dapat
  ditambahkan ke Rencana belajar. Progres persiapan tetap tersedia sebagai
  rincian dokumen.
- **Informasi kerja layak** (form lowongan): gaji bulanan terstruktur, tunjangan
  (BPJS, asuransi, cuti, lembur, anggaran belajar), jam kerja per minggu, dan
  catatan peluang tumbuh. Semua opsional dan ditampilkan sebagai pernyataan
  perusahaan yang belum diverifikasi.
- **Dana Tenang**: target dan riwayat setoran/penarikan tabungan pribadi yang
  dicatat manual. Tidak terhubung ke bank dan bukan nasihat keuangan. Perkiraan
  waktu memakai aritmetika sederhana dari setoran dan diberi label perkiraan.
- **Tinjauan Tumbuh**: setelah lamaran tujuan diterima, mulai pemantauan.
  Tinjauan 3 dan 6 bulan hanya muncul di dalam aplikasi, tanpa notifikasi push.
- **Tanpa dialog Forum saat aplikasi dibuka**: ikon Forum Karier tetap ada di
  header, tetapi pelamar tidak lagi menerima pemberitahuan pembuka.
- Skema database naik ke v7 dengan migrasi otomatis dari v5/v6. Gaji teks lama
  yang dapat dibaca diubah menjadi rentang; lowongan nyata tidak diisi klaim
  tunjangan secara otomatis.

## Fitur v1.4

- **Kotak masuk** di sebelah lonceng memuat percakapan untuk lamaran internal.
  Gunakan pencarian nama atau posisi dan filter pesan yang belum dibaca.
- **Rekomendasi di Beranda** menampilkan posisi dengan keahlian yang sesuai dan
  belum tercatat di Lamaran. Pencarian tersimpan juga menyimpan urutan dan
  filter tenggat.
- **Pelaporan lowongan** tersedia di bagian keamanan detail lowongan. Moderator
  lokal dapat meninjau, menyembunyikan dan memulihkan posisi lewat Forum Karier
  → Tinjau laporan. Riwayat lamaran sebelumnya tetap tersimpan.

- **Kecocokan keahlian** di detail lowongan membandingkan tag unik dengan
  profil, mengabaikan kapitalisasi dan spasi berlebih. Urutkan berdasarkan
  kecocokan di tab Lowongan. Simpan latihan di Karier → Rencana belajar.
- **Statistik** di Lamaran menampilkan distribusi status, persentase wawancara,
  aktivitas 7 atau 30 hari dan jadwal tindak lanjut.
- **Notifikasi** di ikon lonceng merangkum aktivitas lokal kedua peran. Status
  baca disimpan per akun dan terpisah dari tanda baca chat. Jalur Sejahtera
  tidak menambah notifikasi push.
- **Bandingkan lowongan** di Lamaran → Tersimpan tersedia mulai dua posisi.
  Pilih maksimal tiga.
- **Batas akhir melamar** di formulir perusahaan berlaku sampai akhir hari
  menurut kalender perangkat. Ada filter tiga hari terakhir dan pengingat di
  lonceng untuk posisi tersimpan.
- **Pusat bantuan** dapat dicari melalui Profil pelamar atau Notifikasi kedua
  peran.
- **Moderasi forum** mendukung laporan utas dan balasan, blokir penulis,
  tinjauan dan pemulihan. Untuk demonstrasi lokal hanya akun demo perusahaan
  Ruang Digital yang dapat meninjau laporan. Pisahkan peran ini dari akun demo
  sebelum penggunaan produksi.

## Fitur v1.3

Sembilan fitur berikut bekerja lokal untuk akun pada perangkat/database yang
sama:

- **Simulasi Wawancara** (tab Karier / detail lamaran): bank cerita STAR,
  latihan berwaktu dengan penilaian diri, contekan wawancara PDF, dan catatan
  evaluasi setelah wawancara.
- **Tes Minat Karier** (tab Karier): 36 pernyataan RIASEC, hasil enam dimensi,
  rekomendasi lowongan, dan PDF hasil.
- **Tes Seleksi Kerja** (form lowongan → menu Tes): kuis pilihan ganda otomatis
  dan tugas studi kasus, dengan tahap lamaran **Tes Seleksi**.
- **Penawaran Kerja** (detail pelamar / menu Penawaran Kerja di Lamaran): kirim
  penawaran, terima/tolak, ajukan perubahan, bandingkan penawaran, dan PDF
  ringkasan.
- **Penjadwalan Wawancara**: opsi 1–3 slot, konfirmasi atau ajukan ubah jadwal,
  cek bentrok, masuk Agenda, ekspor .ics, dan pengingat perangkat di
  Android/iOS.
- **Pesan Rekrutmen**: utas obrolan per lamaran, template, lampiran CV PDF,
  status dibaca, dan catatan otomatis untuk peristiwa penting.
- **Pencarian Kandidat**: kartu kandidat opt-in tanpa data kontak (diatur dari
  tab Karier pelamar), pencarian kandidat dan undangan melamar dari tab Pelamar
  perusahaan.
- **Acara Rekrutmen**: job fair/webinar/open house/walk-in interview,
  pendaftaran, kuota, waitlist, kode tiket, check-in, dan ekspor CSV peserta
  (segmen **Lowongan | Acara**).
- **Forum Karier**: diskusi per kategori, balasan, dukungan, jawaban terbaik,
  ikuti utas, dan posting anonim. Diakses lewat ikon forum di pojok kanan atas
  header tanpa dialog pemberitahuan saat aplikasi dibuka.

Navigasi pelamar: **Beranda · Lowongan · Lamaran · Karier · Profil**. Navigasi
perusahaan tetap tiga tab: **Lowongan · Pelamar · Profil**.

Skema database naik ke v6 dengan migrasi otomatis dari v3/v4/v5; backup schema
v3 tetap dapat mengimpor schema v2. Panduan pengujian fitur baru ada di
[docs/USABILITY_TEST.md](docs/USABILITY_TEST.md).

## Batas layanan

Lowongan internal menerima lamaran langsung di database lokal. Untuk lowongan
eksternal, gunakan tautan atau email resmi dan catat status secara mandiri.
Aplikasi tidak mengirim CV otomatis dan tidak menjamin verifikasi independen
atas setiap lowongan.

## Pengujian

```powershell
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --no-wasm-dry-run
```

Kit usability testing tersedia di
[docs/USABILITY_TEST.md](docs/USABILITY_TEST.md).

## Struktur

```text
lib/models/       Akun, lowongan, status, riwayat, pencarian tersimpan
lib/services/     Database lokal akun + cache lowongan, auth, fitur v1.3, PDF, ekspor, pengingat
lib/screens/      Auth, ruang kerja Pencari Kerja, ruang kerja Perusahaan, detail, agenda, fitur v1.3
lib/widgets/      Tema bersama, shell adaptif, kartu, badge, empty state, job card, komponen fitur
lib/theme.dart    Palet Pine, Sage & Honey dan ThemeData
test/             Pengujian auth, isolasi akun, alur UI, responsif, keamanan, dan data
docs/             Panduan usability testing
```

Lisensi aplikasi: [GPL-3.0](LICENSE). Lisensi Manrope:
`assets/fonts/OFL-Manrope.txt`.
