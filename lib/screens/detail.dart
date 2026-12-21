import 'skills.dart';
import '../services/feature_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/job.dart';
import '../services/exports.dart';
import '../services/job_insight.dart';
import '../services/job_store.dart';
import '../services/pdf_documents.dart';
import '../services/reminders.dart';
import '../theme.dart';
import '../widgets/job_card.dart';
import '../widgets/job_insight_card.dart';
import '../widgets/ui.dart';
import 'agenda.dart';
import 'assessments.dart';
import 'interview_simulation.dart';
import 'jalur_sejahtera.dart';
import 'messages.dart';
import 'offers.dart';
import 'scheduling.dart';

class JobDetail extends StatefulWidget {
  const JobDetail({
    super.key,
    required this.job,
    required this.store,
    this.preview = false,
  });
  final Job job;
  final JobStore store;
  final bool preview;

  @override
  State<JobDetail> createState() => _JobDetailState();
}

class _JobDetailState extends State<JobDetail> {
  late final note = TextEditingController(
    text: widget.store.notes[widget.job.id] ?? '',
  );
  bool saving = false, letterBusy = false;

  Job get job => widget.job;
  JobStore get store => widget.store;

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  bool get _canApply => !job.applyInApp && !job.demo && job.canApplyExternally;

  Future<void> _share() async {
    try {
      await shareJob(
        context,
        job.title,
        job.company,
        job.applyInApp
            ? 'Dilamar melalui LangkahKerja'
            : job.validApplyEmail != null && job.url.isEmpty
            ? 'Email: ${job.validApplyEmail}'
            : job.url,
      );
    } catch (_) {
      if (mounted) showSnack(context, 'Belum bisa membuka menu berbagi.');
    }
  }

  Future<void> _generateCoverLetter() async {
    if (letterBusy) return;
    setState(() => letterBusy = true);
    try {
      final bytes = await buildCoverLetterPdf(store, job);
      await store.markActivity('letter_generated');
      if (!mounted) return;
      await sharePdfDocument(
        context,
        bytes,
        'Surat-Lamaran-${job.company.replaceAll(' ', '-')}.pdf',
      );
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Surat lamaran belum dapat dibuat. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => letterBusy = false);
    }
  }

  Future<void> _openApplySheet() async {
    await showApplySheet(context, store, job);
  }

  Future<void> _apply() async {
    if (job.closed || store.features.jobHidden(job.id)) {
      showSnack(context, "Lowongan ditutup.");
      return;
    }
    final email = job.validApplyEmail;
    bool opened = false;
    if (email != null) {
      final uri = Uri(
        scheme: 'mailto',
        path: email,
        queryParameters: {'subject': 'Lamaran ${job.title}'},
      );
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {
        opened = false;
      }
      if (!opened && mounted) {
        showSnack(
          context,
          'Aplikasi email belum bisa dibuka. Coba lagi nanti.',
        );
        return;
      }
    } else {
      opened = await openJobLink(context, job.url);
    }
    if (!opened || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Sudah melamar di luar aplikasi?'),
          action: SnackBarAction(
            label: 'Tandai sudah melamar',
            onPressed: () => store.track(job, ApplicationStatus.applied),
          ),
        ),
      );
  }

  Future<void> _setStatus(ApplicationStatus status) async {
    await store.track(job, status);
    if ([
      ApplicationStatus.accepted,
      ApplicationStatus.rejected,
    ].contains(status)) {
      try {
        await ReminderService.instance.cancel(job.id);
      } catch (_) {
        /* Agenda tetap dibersihkan meski notifikasi gagal dibatalkan. */
      }
      await store.setFollowUp(job.id, null);
    }
    if (mounted) showSnack(context, 'Status lamaran disimpan.');
  }

  Future<void> _saveNote() async {
    final status = store.applications[job.id];
    if (status == null) return;
    setState(() => saving = true);
    await store.track(job, status, note: note.text);
    if (!mounted) return;
    setState(() => saving = false);
    showSnack(context, store.storageError ?? 'Catatan tersimpan.');
  }

  Future<void> _pickAgenda() async {
    final now = DateTime.now();
    final existing = store.followUps[job.id];
    final initial =
        existing != null &&
            existing.isAfter(now) &&
            existing.isBefore(now.add(const Duration(days: 730)))
        ? existing
        : now;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: existing != null
          ? TimeOfDay.fromDateTime(existing)
          : const TimeOfDay(hour: 9, minute: 0),
    );
    if (time == null || !mounted) return;
    final at = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!at.isAfter(DateTime.now())) {
      showSnack(context, 'Pilih waktu yang belum lewat.');
      return;
    }
    bool remind = false;
    if (ReminderService.instance.supported) {
      final choice = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Aktifkan pengingat?'),
          content: const Text(
            'Izinkan LangkahKerja mengingatkanmu pada perangkat ini. Pengingat dapat tertunda oleh pengaturan baterai atau sistem.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Tanpa pengingat'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Aktifkan'),
            ),
          ],
        ),
      );
      remind = choice == true;
    }
    await store.setFollowUp(job.id, at);
    if (store.storageError != null) {
      if (mounted) showSnack(context, store.storageError!);
      return;
    }
    try {
      await ReminderService.instance.cancel(job.id);
      if (remind) {
        final scheduled = await ReminderService.instance.schedule(
          job.id,
          job.title,
          at,
        );
        if (mounted) {
          showSnack(
            context,
            scheduled
                ? 'Agenda dan pengingat disimpan.'
                : 'Agenda disimpan. Izin notifikasi belum diberikan.',
          );
        }
        return;
      }
      if (mounted) {
        showSnack(
          context,
          ReminderService.instance.supported
              ? 'Agenda disimpan tanpa pengingat.'
              : 'Agenda disimpan. Pengingat tersedia di aplikasi Android/iOS.',
        );
      }
    } catch (_) {
      if (mounted) {
        showSnack(
          context,
          'Agenda disimpan, tetapi pengingat belum dapat dijadwalkan.',
        );
      }
    }
  }

  Future<void> _removeAgenda() async {
    try {
      await ReminderService.instance.cancel(job.id);
      await store.setFollowUp(job.id, null);
      if (mounted) showSnack(context, 'Agenda dihapus.');
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Belum bisa menghapus agenda. Coba lagi.');
      }
    }
  }

  Future<void> _removeTracking() async {
    final yes = await confirmAction(
      context,
      title: 'Hapus catatan lamaran?',
      message:
          'Status, riwayat, agenda, dan catatan untuk lowongan ini akan dihapus. Lowongan tersimpan tidak ikut terhapus.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (yes != true) return;
    try {
      await ReminderService.instance.cancel(job.id);
      await store.untrack(job.id);
      note.clear();
      if (mounted) showSnack(context, 'Catatan lamaran dihapus.');
    } catch (_) {
      if (mounted) {
        showSnack(
          context,
          'Belum bisa membatalkan pengingat. Catatan belum dihapus.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, store.features]),
    builder: (context, _) {
      final saved = store.saved.containsKey(job.id);
      final tracked = store.applications.containsKey(job.id);
      final hidden = store.features.jobHidden(job.id);
      final unavailable =
          hidden ||
          job.closed ||
          (job.applyInApp && store.database.employerIdForJob(job.id) == null);
      final pending = store.features.jobReportStatus(job.id) == 'pending';
      final followUp = store.followUps[job.id];
      final history = store.timeline[job.id] ?? const [];
      final applicant = store.applicantRecordFor(job.id);
      final inAppApplied = applicant != null;
      final material = MaterialLocalizations.of(context);
      final seekerId = store.currentUser?.id ?? '';
      final applicantId =
          applicant?['id'] as String? ?? 'app-${job.id}-$seekerId';
      final assessment = store.features.assessmentForJob(job.id);
      final attempt = assessment == null
          ? null
          : store.features.attemptFor(job.id, seekerId);
      final offers = store.features.offersForApplicant(applicantId);
      final unread = store.features.unreadMessages(applicantId);
      final goalFit = store.features.goalFitFor(job);
      final goal = store.features.growthGoal;
      return Scaffold(
        appBar: AppBar(
          title: Text(
            widget.preview ? 'Pratinjau lowongan' : 'Detail lowongan',
          ),
          actions: [
            if (!widget.preview &&
                !unavailable &&
                (job.applyInApp || (!job.demo && job.canApplyExternally)))
              IconButton(
                tooltip: 'Bagikan lowongan',
                onPressed: _share,
                icon: const Icon(Icons.ios_share_outlined),
              ),
            if (!widget.preview)
              IconButton(
                tooltip: saved ? 'Hapus dari tersimpan' : 'Simpan lowongan',
                onPressed: () => store.toggleSave(job),
                icon: Icon(
                  saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                ),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CompanyMark(job.company, size: 56),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.title,
                              style: const TextStyle(
                                fontSize: 20,
                                height: 1.25,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.4,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              job.company,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 15,
                                  color: muted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    job.displayLocation,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (job.salary != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: sage.withValues(alpha: .6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        job.salary!,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: pine,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (job.jobTypes.isNotEmpty) Pill(job.jobTypes.first),
                      ...job.tags.take(5).map((tag) => Pill(tag)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (widget.preview)
              const InfoNotice(
                icon: Icons.visibility_outlined,
                text: 'Beginilah tampilan lowongan ini di mata pencari kerja.',
              )
            else if (job.demo)
              const InfoNotice(
                icon: Icons.science_outlined,
                tone: BadgeTone.honey,
                text:
                    'Lowongan contoh untuk mencoba aplikasi. Ini bukan lowongan aktif.',
              )
            else
              InfoNotice(
                icon: Icons.verified_outlined,
                text:
                    'Sumber: ${job.source}. Periksa kembali informasi dan keabsahan lowongan di situs resminya sebelum melamar.',
              ),
            if (!job.demo && job.createdAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Ditayangkan ${material.formatMediumDate(DateTime.fromMillisecondsSinceEpoch(job.createdAt! * 1000).toLocal())}',
                style: const TextStyle(fontSize: 11, color: muted),
              ),
            ],
            const SizedBox(height: 18),
            const Text(
              'Tentang lowongan',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (job.description.trim().isEmpty)
              const Text(
                'Deskripsi belum tersedia. Buka situs sumber untuk membaca informasi lengkap.',
                style: TextStyle(fontSize: 13, color: muted, height: 1.6),
              )
            else
              Html(
                data: job.safeDescription,
                onLinkTap: (url, _, _) => openJobLink(context, url),
                style: {
                  'body': Style(
                    margin: Margins.zero,
                    fontSize: FontSize(13.5),
                    lineHeight: const LineHeight(1.65),
                    color: ink,
                  ),
                },
              ),
            const SizedBox(height: 18),
            const InfoNotice(
              icon: Icons.shield_outlined,
              tone: BadgeTone.honey,
              text:
                  'Jaga keamanan saat melamar. Periksa identitas perusahaan lewat kanal resmi dan jangan pernah mengirim OTP, kata sandi, atau detail rekening kepada perekrut.',
            ),
            if (hidden)
              const InfoNotice(
                icon: Icons.visibility_off_outlined,
                text: 'Moderator telah menonaktifkan lowongan ini.',
              )
            else if (!widget.preview &&
                store.database.employerIdForJob(job.id) != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.flag_outlined),
                  label: Text(
                    pending ? 'Laporan sedang ditinjau' : 'Laporkan lowongan',
                  ),
                  onPressed: pending
                      ? null
                      : () async {
                          final reason = await showDialog<String>(
                            context: context,
                            builder: (ctx) => SimpleDialog(
                              title: const Text('Alasan laporan'),
                              children: [
                                for (final r in [
                                  'Meminta biaya atau uang muka',
                                  'Meminta OTP atau data sensitif',
                                  'Identitas perusahaan meragukan',
                                  'Deskripsi menyesatkan',
                                ])
                                  SimpleDialogOption(
                                    onPressed: () => Navigator.pop(ctx, r),
                                    child: Text(r),
                                  ),
                                SimpleDialogOption(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text('Batal'),
                                ),
                              ],
                            ),
                          );
                          if (reason != null && context.mounted) {
                            await store.features.reportPost(
                              'job:${job.id}',
                              reason,
                            );
                            if (context.mounted) {
                              showSnack(
                                context,
                                'Laporan diteruskan ke moderator lokal.',
                              );
                            }
                          }
                        },
                ),
              ),
            if (job.deadline != null)
              InfoNotice(
                icon: Icons.event_outlined,
                text:
                    '${job.deadlineText} · ${material.formatFullDate(job.deadline!)} pukul 23.59',
              ),
            if (!widget.preview) ...[
              const SizedBox(height: 12),
              SkillPanel(store: store, job: job),
              const SizedBox(height: 12),
              JobInsightCard(job: job),
              const SizedBox(height: 12),
              if (goalFit != null)
                AppCard(
                  key: const ValueKey('goal-fit-card'),
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.flag_outlined,
                            size: 20,
                            color: pine,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Cocok dengan tujuanmu',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          StatusBadge(
                            goalFit.qualifies ? 'Sesuai' : 'Belum sesuai',
                            tone: goalFit.qualifies
                                ? BadgeTone.success
                                : BadgeTone.warning,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        goalFit.incomeLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Target penghasilanmu: ${formatRupiahValue(goalFit.incomeFloor)} / bulan (kotor).',
                        style: const TextStyle(fontSize: 11, color: muted),
                      ),
                      if (goalFit.reasons.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        for (final reason in goalFit.reasons)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              '✓ $reason',
                              style: const TextStyle(
                                fontSize: 12,
                                color: successColor,
                                height: 1.4,
                              ),
                            ),
                          ),
                      ],
                      if (goalFit.gaps.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        for (final gap in goalFit.gaps)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              '• $gap',
                              style: const TextStyle(
                                fontSize: 12,
                                color: warningColor,
                                height: 1.4,
                              ),
                            ),
                          ),
                      ],
                      if (goalFit.targetJobId != job.id &&
                          goal?['hired'] != true) ...[
                        const SizedBox(height: 6),
                        TextButton.icon(
                          key: const ValueKey('job-set-as-goal'),
                          onPressed: () => showGoalSetupSheet(
                            context,
                            store,
                            initialJobId: job.id,
                          ),
                          icon: const Icon(Icons.flag_outlined, size: 17),
                          label: const Text('Jadikan tujuan'),
                        ),
                      ],
                    ],
                  ),
                )
              else ...[
                InfoNotice(
                  icon: Icons.flag_outlined,
                  text:
                      'Tetapkan target penghasilan untuk melihat alasan kecocokan lowongan ini dengan tujuanmu.',
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const ValueKey('job-set-as-goal'),
                    onPressed: () => showGoalSetupSheet(
                      context,
                      store,
                      initialJobId: job.id,
                    ),
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: const Text('Jadikan tujuan'),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const ValueKey('generate-cover-letter'),
                  onPressed: letterBusy ? null : _generateCoverLetter,
                  icon: letterBusy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: Text(
                    letterBusy
                        ? 'Menyiapkan surat...'
                        : 'Generate surat lamaran',
                  ),
                ),
              ),
              if (job.applyInApp && assessment != null && tracked) ...[
                const SizedBox(height: 10),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.quiz_outlined, color: pine),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Tes Seleksi Kerja',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          StatusBadge(
                            attempt == null
                                ? 'Belum dikerjakan'
                                : attempt['status'] == 'in_progress'
                                ? 'Sedang dikerjakan'
                                : attempt['status'] == 'submitted'
                                ? 'Menunggu penilaian'
                                : 'Sudah ditinjau',
                            tone: attempt == null
                                ? BadgeTone.warning
                                : attempt['status'] == 'reviewed'
                                ? BadgeTone.success
                                : BadgeTone.info,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${assessment['title']} · durasi ${assessment['durationMinutes']} menit',
                        style: const TextStyle(
                          fontSize: 12,
                          color: muted,
                          height: 1.5,
                        ),
                      ),
                      if (attempt != null && attempt['score'] != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Nilai kuis: ${attempt['score']} / 100${attempt['caseScore'] != null ? ' · studi kasus: ${attempt['caseScore']} / 100' : ''}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: pine,
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const ValueKey('open-assessment'),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  AssessmentTestPage(store: store, job: job),
                            ),
                          ),
                          icon: const Icon(Icons.assignment_outlined, size: 18),
                          label: Text(
                            attempt == null
                                ? 'Kerjakan tes'
                                : attempt['status'] == 'in_progress'
                                ? 'Lanjutkan tes'
                                : 'Lihat hasil tes',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 22),
              SectionHeader(
                job.applyInApp ? 'Status lamaran' : 'Catat lamaran',
                subtitle: unavailable && !tracked
                    ? 'Penerimaan lamaran sudah berakhir.'
                    : job.applyInApp
                    ? (inAppApplied
                          ? 'Status diperbarui oleh perusahaan. Kamu tetap bisa menambah catatan dan agenda.'
                          : 'Kirim lamaran lewat tombol di bawah, lalu pantau statusnya di sini.')
                    : 'Kamu memperbarui status ini sendiri, bukan perusahaan.',
              ),
              const SizedBox(height: 12),
              if (unavailable && !tracked)
                const SizedBox.shrink()
              else if (job.applyInApp)
                inAppApplied
                    ? AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.verified_user_outlined,
                              color: pine,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Lamaranmu sudah diterima perusahaan.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Terakhir diperbarui oleh perusahaan.',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            StatusBadge('${applicant['status'] ?? 'Ditinjau'}'),
                          ],
                        ),
                      )
                    : const InfoNotice(
                        icon: Icons.info_outline_rounded,
                        text:
                            'Lowongan ini menerima lamaran langsung di LangkahKerja. Tekan "Lamar lewat LangkahKerja" di bawah.',
                      )
              else
                DropdownButtonFormField<ApplicationStatus>(
                  key: ValueKey(
                    'detail-status-${store.applications[job.id]?.name ?? 'none'}',
                  ),
                  initialValue: store.applications[job.id],
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Status lamaran',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                  hint: const Text('Belum dicatat'),
                  items: ApplicationStatus.values
                      .map(
                        (status) => DropdownMenuItem(
                          value: status,
                          child: Text(status.label),
                        ),
                      )
                      .toList(),
                  onChanged: (status) {
                    if (status != null) _setStatus(status);
                  },
                ),
              if (tracked) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (job.applyInApp && inAppApplied)
                      OutlinedButton.icon(
                        key: const ValueKey('detail-chat'),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => RecruitmentChatPage(
                              store: store,
                              applicantId: applicantId,
                              title: job.title,
                              subtitle: job.company,
                            ),
                          ),
                        ),
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                        ),
                        label: Text(
                          unread > 0
                              ? 'Pesan Rekrutmen ($unread)'
                              : 'Pesan Rekrutmen',
                        ),
                      ),
                    OutlinedButton.icon(
                      key: const ValueKey('detail-interview-sim'),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              InterviewSimulationPage(store: store, job: job),
                        ),
                      ),
                      icon: const Icon(
                        Icons.record_voice_over_outlined,
                        size: 18,
                      ),
                      label: const Text('Simulasi Wawancara'),
                    ),
                    if (offers.isNotEmpty)
                      OutlinedButton.icon(
                        key: const ValueKey('detail-offer'),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => OfferDetailPage(
                              store: store,
                              offerId: '${offers.first['id']}',
                            ),
                          ),
                        ),
                        icon: const Icon(
                          Icons.request_quote_outlined,
                          size: 18,
                        ),
                        label: Text(
                          'Penawaran: ${_offerStatusShort('${offers.first['status']}')}',
                        ),
                      ),
                  ],
                ),
                SeekerInterviewCard(store: store, job: job),
                const SizedBox(height: 14),
                TextField(
                  controller: note,
                  maxLength: 10000,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Catatan pribadi',
                    hintText:
                        'Contoh: dokumen yang perlu disiapkan, hasil wawancara...',
                    alignLabelWithHint: true,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: saving ? null : _saveNote,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(saving ? 'Menyimpan...' : 'Simpan catatan'),
                  ),
                ),
                const SizedBox(height: 18),
                SectionHeader(
                  'Agenda berikutnya',
                  subtitle:
                      'Pengingat lokal untuk tindak lanjut atau wawancara.',
                ),
                const SizedBox(height: 10),
                if (followUp != null)
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                    child: Row(
                      children: [
                        Icon(
                          followUp.isBefore(DateTime.now())
                              ? Icons.notifications_active_outlined
                              : Icons.event_outlined,
                          color: followUp.isBefore(DateTime.now())
                              ? dangerColor
                              : pine,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatDateTime(context, followUp),
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (followUp.isBefore(DateTime.now()))
                                const Text(
                                  'Sudah lewat — perbarui jika perlu.',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: dangerColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _pickAgenda,
                          child: const Text('Ubah'),
                        ),
                        IconButton(
                          tooltip: 'Hapus agenda',
                          onPressed: _removeAgenda,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: _pickAgenda,
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: const Text('Atur agenda'),
                  ),
                if (history.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'Riwayat status',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  for (final entry in history)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            color: pine,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              entry.status.label,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            formatDateTime(context, entry.at),
                            style: const TextStyle(fontSize: 11, color: muted),
                          ),
                        ],
                      ),
                    ),
                ],
                if (!job.applyInApp) ...[
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: _removeTracking,
                      style: TextButton.styleFrom(foregroundColor: dangerColor),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus catatan lamaran'),
                    ),
                  ),
                ],
              ],
            ],
            if (store.storageError != null) ...[
              const SizedBox(height: 12),
              InfoNotice(
                icon: Icons.error_outline_rounded,
                tone: BadgeTone.danger,
                text: store.storageError!,
              ),
            ],
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: unavailable && !widget.preview
                ? const FilledButton(
                    onPressed: null,
                    child: Text('Lowongan ditutup'),
                  )
                : widget.preview
                ? SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Selesai'),
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (job.applyInApp) ...[
                        Text(
                          inAppApplied
                              ? 'Lamaran sudah terkirim. Status diperbarui oleh perusahaan.'
                              : 'Lamaran dikirim langsung melalui LangkahKerja.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, color: muted),
                        ),
                        const SizedBox(height: 6),
                      ] else if (_canApply) ...[
                        Text(
                          job.validApplyEmail != null
                              ? 'Lamaran dikirim melalui email ${job.validApplyEmail}'
                              : 'Lamaran dibuka di browser: ${job.applicationUri!.host}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11, color: muted),
                        ),
                        const SizedBox(height: 6),
                      ],
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const ValueKey('detail-apply'),
                          onPressed: job.applyInApp
                              ? (inAppApplied ? null : _openApplySheet)
                              : (_canApply ? _apply : null),
                          icon: Icon(
                            job.applyInApp
                                ? (inAppApplied
                                      ? Icons.check_circle_outline_rounded
                                      : Icons.send_rounded)
                                : job.validApplyEmail != null
                                ? Icons.mail_outline_rounded
                                : Icons.open_in_new_rounded,
                            size: 18,
                          ),
                          label: Text(
                            job.applyInApp
                                ? (inAppApplied
                                      ? 'Lamaran sudah terkirim'
                                      : 'Lamar lewat LangkahKerja')
                                : job.demo
                                ? 'Lowongan contoh'
                                : job.validApplyEmail != null
                                ? 'Kirim email lamaran'
                                : job.applicationUri != null
                                ? 'Buka halaman lamaran'
                                : 'Tautan lamaran belum tersedia',
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      );
    },
  );
}

String _offerStatusShort(String status) => switch (status) {
  'sent' => 'Perlu jawaban',
  'countered' => 'Ditinjau',
  'accepted' => 'Diterima',
  'declined' => 'Ditolak',
  'withdrawn' => 'Ditarik',
  'expired' => 'Kedaluwarsa',
  _ => status,
};

Future<bool> showApplySheet(
  BuildContext context,
  JobStore store,
  Job job,
) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ApplySheet(store: store, job: job),
  );
  if (sent == true && context.mounted) {
    showSnack(context, 'Lamaran terkirim ke ${job.company}.');
  }
  return sent == true;
}

class _ApplySheet extends StatefulWidget {
  const _ApplySheet({required this.store, required this.job});
  final JobStore store;
  final Job job;

  @override
  State<_ApplySheet> createState() => _ApplySheetState();
}

class _ApplySheetState extends State<_ApplySheet> {
  final phone = TextEditingController();
  final message = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    phone.dispose();
    message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (busy) return;
    setState(() => busy = true);
    final ok = await widget.store.applyToEmployerJob(
      widget.job,
      phone: phone.text,
      message: message.text,
    );
    if (!mounted) return;
    if (!ok) {
      setState(() => busy = false);
      showSnack(
        context,
        widget.store.storageError ?? 'Lamaran belum dapat dikirim. Coba lagi.',
      );
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.store.name.isEmpty
        ? (widget.store.currentUser?.name ?? 'Pencari Kerja')
        : widget.store.name;
    final email = widget.store.currentUser?.email ?? '';
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Lamar ${widget.job.title}',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.job.company,
                style: const TextStyle(fontSize: 13, color: muted),
              ),
              const SizedBox(height: 14),
              InfoNotice(
                icon: Icons.badge_outlined,
                text: 'Dikirim sebagai akun LangkahKerja:\n$name · $email',
              ),
              if (widget.store.features.hasAssessment(widget.job.id)) ...[
                const SizedBox(height: 10),
                const InfoNotice(
                  icon: Icons.quiz_outlined,
                  tone: BadgeTone.honey,
                  text:
                      'Lowongan ini memiliki Tes Seleksi Kerja. Setelah lamaran terkirim, kamu akan diminta mengerjakan tes di aplikasi.',
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('apply-phone'),
                controller: phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nomor WhatsApp (opsional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('apply-message'),
                controller: message,
                minLines: 3,
                maxLines: 5,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Pesan untuk perusahaan (opsional)',
                  hintText: 'Contoh: Saya tertarik dan siap berdiskusi.',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Data akun, nomor WhatsApp, dan pesanmu akan tampil di daftar Pelamar perusahaan sebagai pelamar nyata dari akun ini.',
                style: TextStyle(fontSize: 11, color: muted, height: 1.45),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                key: const ValueKey('apply-submit'),
                onPressed: busy ? null : _send,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(busy ? 'Mengirim...' : 'Kirim lamaran'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool> openJobLink(BuildContext context, String? value) async {
  final uri = safeExternalUri(value ?? '');
  if (uri == null) {
    if (context.mounted) {
      showSnack(context, 'Tautan lamaran tidak valid atau belum tersedia.');
    }
    return false;
  }
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('Unable to launch');
    }
    return true;
  } catch (_) {
    if (context.mounted) {
      showSnack(context, 'Tautan belum bisa dibuka. Coba lagi nanti.');
    }
    return false;
  }
}
