import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/job.dart';
import '../services/exports.dart';
import '../services/image_tools.dart';
import '../services/job_store.dart';
import '../services/pdf_documents.dart';
import '../theme.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';

class ResumeBuilderPage extends StatefulWidget {
  const ResumeBuilderPage({super.key, required this.store});
  final JobStore store;

  @override
  State<ResumeBuilderPage> createState() => _ResumeBuilderPageState();
}

class _ResumeBuilderPageState extends State<ResumeBuilderPage> {
  bool busy = false;

  JobStore get store => widget.store;

  Future<void> _generate() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final bytes = await buildCvPdf(store);
      await store.markActivity('cv_generated');
      if (!mounted) return;
      final safeName = store.name.trim().isEmpty
          ? 'Pelamar'
          : store.name.trim();
      await sharePdfDocument(
        context,
        bytes,
        'CV-${safeName.replaceAll(' ', '-')}.pdf',
      );
    } catch (_) {
      if (mounted) showSnack(context, 'CV belum dapat dibuat. Coba lagi.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final name = store.name.trim().isEmpty
          ? 'Nama belum diisi'
          : store.name.trim();
      final contact = [
        if (store.phone.trim().isNotEmpty) store.phone.trim(),
        if (store.currentUser?.email.isNotEmpty == true)
          store.currentUser!.email,
        if (store.address.trim().isNotEmpty) store.address.trim(),
      ].join(' · ');
      return Scaffold(
        appBar: AppBar(title: const Text('Buat CV')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const PageTitle(
              'CV otomatis dari profilmu.',
              subtitle: 'Data diambil dari Profil. Tidak perlu mengetik ulang.',
            ),
            const SizedBox(height: 14),
            const InfoNotice(
              icon: Icons.picture_as_pdf_outlined,
              text:
                  'CV dibuat sebagai PDF formal dengan huruf Times New Roman 12 pt, lalu siap dibagikan atau disimpan.',
            ),
            const SizedBox(height: 14),
            if (store.workHistory.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: InfoNotice(
                  icon: Icons.work_outline_rounded,
                  tone: BadgeTone.honey,
                  text:
                      'Belum ada riwayat pekerjaan. Tambahkan di Profil agar CV menampilkan pengalaman kerjamu.',
                ),
              ),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (contact.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      contact,
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                  if (store.summary.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const _PreviewHeading('RINGKASAN'),
                    const SizedBox(height: 4),
                    Text(
                      store.summary.trim(),
                      style: const TextStyle(fontSize: 13, height: 1.5),
                    ),
                  ],
                  if (store.workHistory.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const _PreviewHeading('RIWAYAT PEKERJAAN'),
                    const SizedBox(height: 6),
                    for (final item in store.workHistory) ...[
                      Text(
                        item['role'] ?? '',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        [
                          if ((item['company'] ?? '').trim().isNotEmpty)
                            '${item['company']}'.trim(),
                          if ((item['period'] ?? '').trim().isNotEmpty)
                            '${item['period']}'.trim(),
                        ].join(' · '),
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                      if ((item['description'] ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          '${item['description']}'.trim(),
                          style: const TextStyle(fontSize: 12, height: 1.45),
                        ),
                      ],
                      const SizedBox(height: 10),
                    ],
                  ],
                  if (store.education.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const _PreviewHeading('PENDIDIKAN'),
                    const SizedBox(height: 4),
                    Text(
                      store.education.trim(),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                  if (store.skills.trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const _PreviewHeading('KETERAMPILAN'),
                    const SizedBox(height: 4),
                    Text(
                      store.skills.trim(),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.edit_outlined, size: 17),
              label: const Text('Perbarui data di Profil'),
            ),
            const SizedBox(height: 4),
            FilledButton.icon(
              key: const ValueKey('generate-cv'),
              onPressed: busy ? null : _generate,
              icon: const Icon(Icons.picture_as_pdf_outlined, size: 19),
              label: Text(
                busy ? 'Menyiapkan PDF...' : 'Buat & bagikan CV (PDF)',
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _PreviewHeading extends StatelessWidget {
  const _PreviewHeading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.1,
      color: plum,
    ),
  );
}

class CoverLetterBuilderPage extends StatefulWidget {
  const CoverLetterBuilderPage({super.key, required this.store});
  final JobStore store;

  @override
  State<CoverLetterBuilderPage> createState() => _CoverLetterBuilderPageState();
}

class _CoverLetterBuilderPageState extends State<CoverLetterBuilderPage> {
  final search = TextEditingController();
  String? busyJobId;

  JobStore get store => widget.store;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _generate(Job job) async {
    if (busyJobId != null) return;
    setState(() => busyJobId = job.id);
    try {
      final bytes = await buildCoverLetterPdf(store, job);
      await store.markActivity('letter_generated');
      if (!mounted) return;
      final safeCompany = job.company.trim().replaceAll(' ', '-');
      await sharePdfDocument(context, bytes, 'Surat-Lamaran-$safeCompany.pdf');
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Surat lamaran belum dapat dibuat. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => busyJobId = null);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final query = search.text.trim().toLowerCase();
      final savedJobs =
          store.saved.values
              .where(
                (job) =>
                    query.isEmpty ||
                    '${job.title} ${job.company}'.toLowerCase().contains(query),
              )
              .toList()
            ..sort((a, b) => (b.createdAt ?? 0).compareTo(a.createdAt ?? 0));
      final totalSaved = store.saved.length;
      return Scaffold(
        appBar: AppBar(title: const Text('Surat lamaran')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const PageTitle(
              'Surat lamaran dari lowongan tersimpan.',
              subtitle:
                  'Pilih lowongan yang kamu simpan, lalu buat surat lamaran PDF otomatis dari data profilmu.',
            ),
            const SizedBox(height: 14),
            const InfoNotice(
              icon: Icons.auto_awesome_outlined,
              text:
                  'Surat dilengkapi tanggal, nama dan alamat perusahaan, posisi yang dilamar, serta tanda tangan namamu. Format Times New Roman 12 pt.',
            ),
            const SizedBox(height: 14),
            if (store.name.trim().isEmpty ||
                store.address.trim().isEmpty ||
                store.phone.trim().isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: InfoNotice(
                  icon: Icons.person_outline_rounded,
                  tone: BadgeTone.honey,
                  text:
                      'Lengkapi nama, nomor telepon, dan alamat di Profil agar surat lamaran terlihat lebih lengkap.',
                ),
              ),
            if (totalSaved == 0)
              const EmptyState(
                icon: Icons.bookmark_border_rounded,
                title: 'Belum ada lowongan tersimpan',
                message:
                    'Simpan lowongan yang ingin dilamar dari halaman Lowongan. Lowongan tersimpan akan muncul di sini untuk dibuatkan surat lamaran.',
              )
            else ...[
              TextField(
                key: const ValueKey('letter-search'),
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Cari lowongan tersimpan',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            search.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              SectionHeader('$totalSaved lowongan tersimpan'),
              const SizedBox(height: 10),
              if (savedJobs.isEmpty)
                EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'Tidak ada lowongan tersimpan yang cocok',
                  message: 'Coba kata kunci lain atau hapus pencarian.',
                  actionLabel: 'Hapus pencarian',
                  onAction: () {
                    search.clear();
                    setState(() {});
                  },
                )
              else
                for (final job in savedJobs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CompanyMark(job.company, size: 44),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      job.title,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${job.company} · ${job.location}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              key: ValueKey('letter-${job.id}'),
                              onPressed: busyJobId == null
                                  ? () => _generate(job)
                                  : null,
                              icon: busyJobId == job.id
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.picture_as_pdf_outlined,
                                      size: 18,
                                    ),
                              label: Text(
                                busyJobId == job.id
                                    ? 'Menyiapkan PDF...'
                                    : 'Generate surat lamaran',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ],
        ),
      );
    },
  );
}

class Photo3x4Page extends StatefulWidget {
  const Photo3x4Page({super.key, required this.store});
  final JobStore store;

  @override
  State<Photo3x4Page> createState() => _Photo3x4PageState();
}

class _Photo3x4PageState extends State<Photo3x4Page> {
  Uint8List? sourceBytes, outputBytes;
  bool busy = true, failed = false;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  Future<void> _generate() async {
    final raw = widget.store.profilePhoto.trim();
    if (raw.isEmpty) {
      if (mounted) setState(() => busy = false);
      return;
    }
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final bytes = base64Decode(raw);
      final result = await makePhoto3x4Png(bytes);
      if (!mounted) return;
      setState(() {
        sourceBytes = bytes;
        outputBytes = result;
        failed = result == null;
        busy = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          busy = false;
          failed = true;
        });
      }
    }
  }

  Future<void> _share() async {
    final bytes = outputBytes;
    if (bytes == null) return;
    try {
      final box = context.findRenderObject() as RenderBox?;
      await SharePlus.instance.share(
        ShareParams(
          title: 'Pasfoto 3x4',
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'image/png',
              name: 'pasfoto-3x4.png',
            ),
          ],
          fileNameOverrides: const ['pasfoto-3x4.png'],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Hasil belum bisa dibagikan dari perangkat ini.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Pasfoto 3×4')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const PageTitle(
          'Pasfoto 3×4 otomatis.',
          subtitle: 'Dibuat dari foto profil 1:1 yang tersimpan di Profilmu.',
        ),
        const SizedBox(height: 14),
        if (widget.store.profilePhoto.trim().isEmpty)
          EmptyState(
            icon: Icons.portrait_outlined,
            title: 'Belum ada foto profil',
            message:
                'Tambahkan foto profil 1:1 di halaman Profil terlebih dahulu. Pasfoto 3×4 akan dibuat otomatis dari foto tersebut.',
            actionLabel: 'Kembali ke Profil',
            onAction: () => Navigator.pop(context),
          )
        else if (busy)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 56),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
          )
        else if (failed || outputBytes == null)
          EmptyState(
            icon: Icons.broken_image_outlined,
            title: 'Foto belum dapat diproses',
            message: 'Coba ganti foto profil 1:1 di halaman Profil.',
            actionLabel: 'Kembali',
            onAction: () => Navigator.pop(context),
          )
        else ...[
          const InfoNotice(
            icon: Icons.lock_outline_rounded,
            text:
                'Foto diproses di perangkat. Tidak dikirim ke server atau disimpan ke akun.',
          ),
          const SizedBox(height: 16),
          Center(
            child: Container(
              width: 210,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: line),
              ),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(outputBytes!, fit: BoxFit.cover),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            key: const ValueKey('share-photo'),
            onPressed: _share,
            icon: const Icon(Icons.ios_share_outlined, size: 18),
            label: const Text('Bagikan / simpan pasfoto'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Hasil berupa PNG rasio 3:4 (600×800 piksel). Atur ukuran fisik 3×4 cm saat mencetak bila dibutuhkan.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, height: 1.5, color: muted),
          ),
        ],
      ],
    ),
  );
}
