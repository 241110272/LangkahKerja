import 'package:flutter/material.dart';

import '../services/career_services.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/ui.dart';
import 'assessments.dart';
import 'messages.dart';
import 'offers.dart';
import 'scheduling.dart';

class ApplicantDetailPage extends StatefulWidget {
  const ApplicantDetailPage({
    super.key,
    required this.store,
    required this.applicantId,
  });
  final JobStore store;
  final String applicantId;

  @override
  State<ApplicantDetailPage> createState() => _ApplicantDetailPageState();
}

class _ApplicantDetailPageState extends State<ApplicantDetailPage> {
  JobStore get store => widget.store;
  dynamic get features => store.features;

  Map<String, dynamic>? get _applicant => store.employerApplicants
      .where((a) => a['id'] == widget.applicantId)
      .firstOrNull;

  Future<void> _changeStatus(Map<String, dynamic> applicant) async {
    const options = ['Ditinjau', 'Tes', 'Wawancara', 'Diterima', 'Ditolak'];
    final current = '${applicant['status'] ?? 'Ditinjau'}';
    final chosen = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ubah status ${applicant['candidateName'] ?? 'pelamar'}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              for (final status in options)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    current == status
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: current == status ? plum : muted,
                  ),
                  title: Text(status),
                  onTap: () => Navigator.pop(ctx, status),
                ),
            ],
          ),
        ),
      ),
    );
    if (chosen == null || chosen == current) return;
    try {
      await features.setApplicantStatus(widget.applicantId, chosen);
      if (mounted) {
        showSnack(context, 'Status pelamar diperbarui menjadi $chosen.');
      }
    } catch (_) {
      if (mounted) {
        showSnack(context, 'Status belum dapat diperbarui. Coba lagi.');
      }
    }
  }

  Future<void> _reviewAttempt(Map<String, dynamic> attempt) async {
    final score = TextEditingController(
      text: attempt['caseScore'] == null ? '' : '${attempt['caseScore']}',
    );
    final feedback = TextEditingController(
      text: '${attempt['feedback'] ?? ''}',
    );
    final form = GlobalKey<FormState>();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(ctx).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Nilai tugas studi kasus',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Nilai ini hanya terlihat oleh perusahaan.',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: score,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Nilai (0–100)'),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    return n != null && n >= 0 && n <= 100
                        ? null
                        : 'Masukkan angka 0–100.';
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: feedback,
                  maxLines: 3,
                  maxLength: 1000,
                  decoration: const InputDecoration(
                    labelText: 'Catatan untuk pelamar (opsional)',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  key: const ValueKey('attempt-review-save'),
                  onPressed: () {
                    if (form.currentState!.validate()) Navigator.pop(ctx, true);
                  },
                  child: const Text('Simpan penilaian'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (saved == true) {
      await features.reviewAttempt(
        '${attempt['id']}',
        caseScore: int.parse(score.text.trim()),
        feedback: feedback.text,
      );
      if (mounted) showSnack(context, 'Penilaian tes disimpan.');
    }
    score.dispose();
    feedback.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, features]),
    builder: (context, _) {
      final applicant = _applicant;
      if (applicant == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Detail Pelamar')),
          body: const EmptyState(
            icon: Icons.person_off_outlined,
            title: 'Pelamar tidak ditemukan',
            message: 'Data pelamar ini mungkin sudah dihapus.',
          ),
        );
      }
      final name = '${applicant['candidateName'] ?? 'Pelamar'}';
      final jobId = '${applicant['jobId'] ?? ''}';
      final seekerId = applicant['applicantUserId'] as String?;
      final linked = seekerId != null && seekerId.isNotEmpty;
      final job = store.employerJobs[jobId];
      final assessment =
          features.assessmentForJob(jobId) as Map<String, dynamic>?;
      final attempt = linked
          ? features.attemptFor(jobId, seekerId) as Map<String, dynamic>?
          : null;
      final offers =
          features.offersForApplicant(widget.applicantId)
              as List<Map<String, dynamic>>;
      final status = '${applicant['status'] ?? 'Ditinjau'}';
      final unread = linked
          ? features.unreadMessages(widget.applicantId) as int
          : 0;
      return FeatureScaffold(
        title: 'Detail Pelamar',
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: lavender,
                      foregroundColor: plum,
                      child: Text(
                        name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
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
                          const SizedBox(height: 2),
                          Text(
                            '${applicant['jobTitle'] ?? 'Posisi umum'}',
                            style: const TextStyle(fontSize: 12, color: muted),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              StatusBadge(status),
                              if (linked)
                                const StatusBadge(
                                  'Akun LangkahKerja',
                                  tone: BadgeTone.neutral,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if ('${applicant['candidateEmail'] ?? ''}'.trim().isNotEmpty)
                  LabelValue('Email', '${applicant['candidateEmail']}'),
                if ('${applicant['candidatePhone'] ?? ''}'.trim().isNotEmpty)
                  LabelValue('WhatsApp', '${applicant['candidatePhone']}'),
                if ('${applicant['notes'] ?? ''}'.trim().isNotEmpty)
                  LabelValue('Pesan / catatan', '${applicant['notes']}'),
                LabelValue(
                  'Melamar',
                  formatIdDateFromString('${applicant['appliedAt'] ?? ''}'),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      key: const ValueKey('applicant-change-status'),
                      onPressed: () => _changeStatus(applicant),
                      icon: const Icon(Icons.flag_outlined, size: 18),
                      label: const Text('Ubah status'),
                    ),
                    if (linked)
                      OutlinedButton.icon(
                        key: const ValueKey('applicant-chat'),
                        onPressed: () => pushFeature(
                          context,
                          RecruitmentChatPage(
                            store: store,
                            applicantId: widget.applicantId,
                            title: name,
                            subtitle: '${applicant['jobTitle'] ?? ''}',
                          ),
                        ),
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                        ),
                        label: Text(unread > 0 ? 'Pesan ($unread)' : 'Pesan'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            'Tes Seleksi Kerja',
            subtitle: 'Kuis otomatis dan tugas studi kasus untuk lowongan ini.',
            action: job == null
                ? null
                : TextButton(
                    key: const ValueKey('manage-assessment'),
                    onPressed: () => pushFeature(
                      context,
                      AssessmentBuilderPage(store: store, job: job),
                    ),
                    child: Text(assessment == null ? 'Atur tes' : 'Ubah tes'),
                  ),
          ),
          const SizedBox(height: 8),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (job == null)
                  const Text(
                    'Lowongan sudah tidak tersedia.',
                    style: TextStyle(fontSize: 12, color: muted),
                  )
                else if (assessment == null)
                  const Text(
                    'Belum ada tes untuk lowongan ini. Tes hanya berlaku bagi pelamar yang melamar lewat LangkahKerja.',
                    style: TextStyle(fontSize: 12, color: muted, height: 1.5),
                  )
                else ...[
                  Text(
                    '${assessment['title']}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Durasi ${assessment['durationMinutes']} menit · nilai lulus ${assessment['passScore']} · ${(assessment['quiz'] as List? ?? const []).length} pertanyaan kuis${'${assessment['casePrompt'] ?? ''}'.trim().isNotEmpty ? ' + studi kasus' : ''}',
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                  const SizedBox(height: 8),
                  if (!linked)
                    const InfoNotice(
                      icon: Icons.info_outline_rounded,
                      text:
                          'Pelamar manual tidak mengerjakan tes di aplikasi. Tambahkan pelamar dari akun LangkahKerja untuk memakai tes otomatis.',
                    )
                  else if (attempt == null) ...[
                    const Text(
                      'Pelamar belum memulai tes.',
                      style: TextStyle(fontSize: 12),
                    ),
                    if (status != 'Tes' &&
                        status != 'Diterima' &&
                        status != 'Ditolak')
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: OutlinedButton(
                          onPressed: () async {
                            await features.setApplicantStatus(
                              widget.applicantId,
                              'Tes',
                            );
                            if (context.mounted) {
                              showSnack(
                                context,
                                'Status diubah ke Tes Seleksi.',
                              );
                            }
                          },
                          child: const Text('Minta pelamar mengerjakan tes'),
                        ),
                      ),
                  ] else ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusBadge(
                          switch ('${attempt['status']}') {
                            'in_progress' => 'Sedang dikerjakan',
                            'submitted' => 'Menunggu penilaian',
                            'reviewed' => 'Sudah ditinjau',
                            _ => '${attempt['status']}',
                          },
                          tone: switch ('${attempt['status']}') {
                            'in_progress' => BadgeTone.warning,
                            'submitted' => BadgeTone.info,
                            _ => BadgeTone.success,
                          },
                        ),
                        if (attempt['score'] != null)
                          StatusBadge(
                            'Kuis ${attempt['score']} / 100',
                            tone: (attempt['passed'] == true)
                                ? BadgeTone.success
                                : BadgeTone.danger,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if ((assessment['quiz'] as List? ?? const []).isNotEmpty &&
                        attempt['answers'] is List)
                      Text(
                        'Jawaban kuis: ${(attempt['answers'] as List).length} dari ${(assessment['quiz'] as List).length} pertanyaan terkirim.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    if ('${assessment['casePrompt'] ?? ''}'.trim().isNotEmpty &&
                        attempt['status'] != 'in_progress') ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Tugas studi kasus',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${attempt['caseAnswer'] ?? ''}'.trim().isEmpty
                            ? (('${attempt['caseLink'] ?? ''}'.trim().isEmpty)
                                  ? 'Tidak ada jawaban studi kasus.'
                                  : '${attempt['caseLink']}')
                            : '${attempt['caseAnswer']}',
                        style: const TextStyle(fontSize: 12, height: 1.5),
                      ),
                      if ('${attempt['caseLink'] ?? ''}'.trim().isNotEmpty)
                        Text(
                          '${attempt['caseLink']}',
                          style: const TextStyle(fontSize: 11, color: plum),
                        ),
                      if (attempt['caseScore'] != null)
                        LabelValue(
                          'Nilai studi kasus',
                          '${attempt['caseScore']} / 100',
                        ),
                      if ('${attempt['feedback'] ?? ''}'.trim().isNotEmpty)
                        LabelValue('Catatan', '${attempt['feedback']}'),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: attempt['status'] == 'in_progress'
                            ? null
                            : () => _reviewAttempt(attempt),
                        child: Text(
                          attempt['caseScore'] == null
                              ? 'Nilai studi kasus'
                              : 'Ubah penilaian',
                        ),
                      ),
                    ],
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            'Penawaran Kerja',
            subtitle: linked
                ? 'Kirim penawaran, tanggapi usulan, atau tarik penawaran.'
                : 'Hanya untuk pelamar akun LangkahKerja.',
            action: linked
                ? TextButton(
                    key: const ValueKey('send-offer'),
                    onPressed: () => pushFeature(
                      context,
                      OfferFormPage(store: store, applicant: applicant),
                    ),
                    child: const Text('Kirim penawaran'),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          if (offers.isEmpty)
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Text(
                linked
                    ? 'Belum ada penawaran kerja untuk pelamar ini.'
                    : 'Penawaran kerja dua arah memerlukan akun pelamar LangkahKerja.',
                style: const TextStyle(fontSize: 12, color: muted, height: 1.5),
              ),
            )
          else
            for (final offer in offers) ...[
              AppCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${offer['position']}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        StatusBadge(
                          _employerOfferStatus('${offer['status']}'),
                          tone: switch ('${offer['status']}') {
                            'accepted' => BadgeTone.success,
                            'declined' ||
                            'withdrawn' ||
                            'expired' => BadgeTone.danger,
                            'countered' => BadgeTone.info,
                            _ => BadgeTone.warning,
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LabelValue(
                      'Total bulanan',
                      '${formatRupiah(offerMonthly(offer))} (sebelum pajak)',
                    ),
                    LabelValue(
                      'Total tahunan',
                      '${formatRupiah(offerAnnual(offer))} (sebelum pajak)',
                    ),
                    LabelValue('Mode kerja', '${offer['workMode']}'),
                    if (offer['counter'] is Map) ..._offerCounterRows(offer),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if ('${offer['status']}' == 'countered') ...[
                          FilledButton(
                            onPressed: () async {
                              try {
                                await features.employerRespondToCounter(
                                  '${offer['id']}',
                                  accept: true,
                                );
                                if (context.mounted) {
                                  showSnack(
                                    context,
                                    'Usulan diterima. Penawaran diperbarui dan menunggu pelamar.',
                                  );
                                }
                              } on FormatException catch (e) {
                                if (context.mounted) {
                                  showSnack(context, e.message);
                                }
                              }
                            },
                            child: const Text('Terima usulan'),
                          ),
                          OutlinedButton(
                            onPressed: () async {
                              try {
                                await features.employerRespondToCounter(
                                  '${offer['id']}',
                                  accept: false,
                                );
                                if (context.mounted) {
                                  showSnack(
                                    context,
                                    'Usulan ditolak. Penawaran awal tetap berlaku.',
                                  );
                                }
                              } on FormatException catch (e) {
                                if (context.mounted) {
                                  showSnack(context, e.message);
                                }
                              }
                            },
                            child: const Text('Tolak usulan'),
                          ),
                        ],
                        if ([
                          'sent',
                          'countered',
                        ].contains('${offer['status']}'))
                          TextButton(
                            onPressed: () async {
                              final ok = await confirmAction(
                                context,
                                title: 'Tarik penawaran?',
                                message:
                                    'Pelamar tidak lagi dapat menerima penawaran ini.',
                                confirmLabel: 'Tarik',
                                destructive: true,
                              );
                              if (ok) {
                                try {
                                  await features.employerWithdrawOffer(
                                    '${offer['id']}',
                                  );
                                  if (context.mounted) {
                                    showSnack(context, 'Penawaran ditarik.');
                                  }
                                } on FormatException catch (e) {
                                  if (context.mounted) {
                                    showSnack(context, e.message);
                                  }
                                }
                              }
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: dangerColor,
                            ),
                            child: const Text('Tarik'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 18),
          EmployerInterviewSection(store: store, applicant: applicant),
          const SizedBox(height: 20),
        ],
      );
    },
  );

  List<Widget> _offerCounterRows(Map<String, dynamic> offer) {
    final counter = Map<String, dynamic>.from(offer['counter'] as Map);
    return [
      LabelValue(
        'Usulan gaji',
        '${formatRupiah((counter['baseSalary'] as num?) ?? 0)} / bulan',
      ),
      LabelValue(
        'Usulan mulai',
        formatIdDateFromString('${counter['startDate']}', withTime: false),
      ),
      if ('${counter['note'] ?? ''}'.trim().isNotEmpty)
        LabelValue('Alasan usulan', '${counter['note']}'),
    ];
  }

  String _employerOfferStatus(String status) => switch (status) {
    'sent' => 'Menunggu pelamar',
    'countered' => 'Ada usulan perubahan',
    'accepted' => 'Diterima',
    'declined' => 'Ditolak',
    'withdrawn' => 'Ditarik',
    'expired' => 'Kedaluwarsa',
    _ => status,
  };
}
