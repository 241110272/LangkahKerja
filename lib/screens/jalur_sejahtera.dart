import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/jalur_sejahtera.dart';
import '../models/job.dart';
import '../models/skill_match.dart';
import '../services/feature_store.dart';
import '../services/job_insight.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';
import 'career_guide.dart';
import 'detail.dart';
import 'interview_simulation.dart';
import 'skills.dart';

String _dateLabel(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatMediumDate(date);

DateTime _parseDate(dynamic value) =>
    DateTime.tryParse('$value')?.toLocal() ?? DateTime.now();

class JalurSejahteraPage extends StatelessWidget {
  const JalurSejahteraPage({
    super.key,
    required this.store,
    this.onBrowseGoalJobs,
  });

  final JobStore store;
  final VoidCallback? onBrowseGoalJobs;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, store.features]),
    builder: (context, _) {
      final f = store.features;
      final goal = f.growthGoal;
      return Scaffold(
        appBar: AppBar(title: const Text('Jalur Sejahtera')),
        body: FeatureScroll(
          children: [
            if (goal == null)
              _GoalEmpty(store: store)
            else ...[
              _GoalSummary(store: store, goal: goal),
              const SizedBox(height: 14),
              if (goal['hired'] == true)
                _GrowthReviews(store: store)
              else ...[
                _GrowthPlan(store: store, goal: goal),
                const SizedBox(height: 14),
                _GoalOpportunities(
                  store: store,
                  goal: goal,
                  onBrowseGoalJobs: onBrowseGoalJobs,
                ),
                if (store.applications['${goal['targetJobId']}'] ==
                    ApplicationStatus.accepted) ...[
                  const SizedBox(height: 14),
                  _StartTrackingCard(store: store, goal: goal),
                ],
              ],
            ],
            const SizedBox(height: 14),
            _WealthCard(store: store),
            const SizedBox(height: 14),
            const InfoNotice(
              icon: Icons.lock_outline_rounded,
              text:
                  'Tujuan, Dana Tenang, dan tinjauan tumbuh bersifat pribadi di perangkat ini. Kami tidak menghubungkan rekening bank dan tidak memberikan nasihat keuangan.',
            ),
          ],
        ),
      );
    },
  );
}

class _GoalEmpty extends StatelessWidget {
  const _GoalEmpty({required this.store});
  final JobStore store;

  @override
  Widget build(BuildContext context) {
    final done = autoChecklist
        .where((item) => isAutoChecklistDone(store, item.id))
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: pine,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.trending_up_rounded, color: honey, size: 28),
              const SizedBox(height: 12),
              const Text(
                'Kerja layak,\npenghasilan tumbuh.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  height: 1.15,
                  letterSpacing: -.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Pilih satu lowongan tujuan, tentukan target penghasilan, lalu lihat langkah nyata yang membawamu ke sana.',
                style: TextStyle(color: sage, fontSize: 13, height: 1.55),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey('set-goal'),
                onPressed: store.jobs.where((job) => !job.closed).isEmpty
                    ? null
                    : () => showGoalSetupSheet(context, store),
                style: FilledButton.styleFrom(
                  backgroundColor: honey,
                  foregroundColor: pineDark,
                ),
                icon: const Icon(Icons.flag_outlined, size: 18),
                label: const Text('Tetapkan tujuan'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Progres persiapan'),
              const SizedBox(height: 6),
              Text(
                '$done dari ${autoChecklist.length} langkah otomatis selesai.',
                style: AppText.caption,
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: done / autoChecklist.length,
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                backgroundColor: sage,
                color: pine,
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => CareerGuide(store: store),
                  ),
                ),
                child: const Text('Lihat progres persiapan'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GoalSummary extends StatelessWidget {
  const _GoalSummary({required this.store, required this.goal});
  final JobStore store;
  final Map<String, dynamic> goal;

  @override
  Widget build(BuildContext context) {
    final job = goal['job'] is Map
        ? Map<String, dynamic>.from(goal['job'] as Map)
        : <String, dynamic>{};
    final floor = (goal['incomeFloor'] as num?)?.toInt() ?? 0;
    final targetDate = DateTime.tryParse('${goal['targetDate'] ?? ''}');
    final hired = goal['hired'] == true;
    final start = DateTime.tryParse('${goal['roleStartDate'] ?? ''}');
    return AppCard(
      color: pine,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flag_rounded, color: honey, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hired ? 'Sedang berjalan' : 'Tujuan aktif',
                  style: const TextStyle(
                    color: sage,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!hired)
                TextButton(
                  key: const ValueKey('edit-goal'),
                  onPressed: () => showGoalSetupSheet(context, store),
                  style: TextButton.styleFrom(foregroundColor: honey),
                  child: const Text('Ubah'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${job['title'] ?? 'Lowongan tujuan'}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              height: 1.25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${job['company_name'] ?? ''}',
            style: const TextStyle(color: sage, fontSize: 13),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Target penghasilan',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .7),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatRupiahValue(floor)} / bulan',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (hired && start != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Mulai bekerja ${_dateLabel(context, start)}',
                    style: const TextStyle(color: sage, fontSize: 12),
                  ),
                ] else if (targetDate != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Target waktu ${_dateLabel(context, targetDate)}',
                    style: const TextStyle(color: sage, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 4),
                const Text(
                  'Penghasilan kotor per bulan. Perkiraan, bukan janji.',
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GrowthPlan extends StatelessWidget {
  const _GrowthPlan({required this.store, required this.goal});
  final JobStore store;
  final Map<String, dynamic> goal;

  @override
  Widget build(BuildContext context) {
    final f = store.features;
    final target = Job.fromJson(Map<String, dynamic>.from(goal['job'] as Map));
    final match = SkillMatch(target, store.skills);
    final missing = match.missing;
    final learned = f.learned;
    final skillsDone = missing.every(learned.contains);
    final docsDone = [
      'profile_complete',
      'cv_generated',
      'letter_generated',
    ].every((id) => isAutoChecklistDone(store, id));
    final interviewDone = f.practiceSessions.isNotEmpty;
    final applied = store.applications.containsKey(target.id);
    final milestones = [
      GrowthMilestone(
        id: 'docs',
        title: 'Profil & dokumen siap',
        description: 'Profil lengkap, CV, dan surat lamaran sudah dibuat.',
        done: docsDone,
      ),
      GrowthMilestone(
        id: 'skills',
        title: 'Tutup keahlian utama',
        description: missing.isEmpty
            ? 'Semua keahlian lowongan tujuan sudah ada di profilmu.'
            : 'Latih ${missing.length} keahlian yang belum tercantum di profil.',
        done: skillsDone,
      ),
      GrowthMilestone(
        id: 'interview',
        title: 'Latih wawancara',
        description: 'Selesaikan minimal satu latihan simulasi wawancara.',
        done: interviewDone,
      ),
      GrowthMilestone(
        id: 'apply',
        title: 'Lamar dan tinjau tawaran',
        description:
            'Catat lamaran untuk lowongan tujuan, lalu nilai tawarannya.',
        done: applied,
      ),
    ];
    final done = milestones.where((item) => item.done).length;
    final currentJob = store.jobs
        .where((job) => job.id == target.id)
        .firstOrNull;
    final pendingSkills = missing
        .where(
          (skill) => !f.learning.contains(skill) && !learned.contains(skill),
        )
        .toList();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: SectionHeader('Rencana Tumbuh')),
              StatusBadge('$done dari 4', tone: BadgeTone.success),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: done / 4,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: sage,
            color: pine,
          ),
          const SizedBox(height: 10),
          for (final item in milestones) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    item.done
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: item.done ? successColor : muted,
                    size: 21,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: item.done ? muted : ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(item.description, style: AppText.caption),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (item.id == 'skills' && !skillsDone && missing.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 31, bottom: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final skill in missing)
                      InputChip(
                        label: Text(skill),
                        avatar: Icon(
                          learned.contains(skill)
                              ? Icons.check_rounded
                              : Icons.school_outlined,
                          size: 16,
                        ),
                        onPressed: null,
                      ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (!docsDone)
                OutlinedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => CareerGuide(store: store),
                    ),
                  ),
                  child: const Text('Cek dokumen'),
                ),
              if (!skillsDone && pendingSkills.isNotEmpty)
                OutlinedButton.icon(
                  key: const ValueKey('plan-add-skills'),
                  onPressed: () async {
                    for (final skill in pendingSkills) {
                      if (!f.learning.contains(skill)) {
                        await f.toggleGoal(skill);
                      }
                    }
                    if (context.mounted) {
                      showSnack(
                        context,
                        '${pendingSkills.length} keahlian ditambahkan ke Rencana belajar.',
                      );
                    }
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Tambah ke rencana belajar'),
                ),
              if (!skillsDone && f.learning.isNotEmpty)
                OutlinedButton(
                  onPressed: () =>
                      pushFeature(context, LearningPage(store: store)),
                  child: const Text('Buka rencana belajar'),
                ),
              if (!interviewDone)
                OutlinedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          InterviewSimulationPage(store: store, job: target),
                    ),
                  ),
                  child: const Text('Latih wawancara'),
                ),
              if (!applied && currentJob != null && !currentJob.closed)
                OutlinedButton(
                  key: const ValueKey('plan-open-target-job'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => JobDetail(job: currentJob, store: store),
                    ),
                  ),
                  child: const Text('Buka lowongan tujuan'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalOpportunities extends StatelessWidget {
  const _GoalOpportunities({
    required this.store,
    required this.goal,
    this.onBrowseGoalJobs,
  });
  final JobStore store;
  final Map<String, dynamic> goal;
  final VoidCallback? onBrowseGoalJobs;

  @override
  Widget build(BuildContext context) {
    final targetId = '${goal['targetJobId']}';
    final jobs =
        store.jobs
            .where(
              (job) =>
                  !job.closed &&
                  job.id != targetId &&
                  store.features.goalFitFor(job)?.qualifies == true,
            )
            .toList()
          ..sort((a, b) => (b.createdAt ?? 0).compareTo(a.createdAt ?? 0));
    if (jobs.isEmpty) {
      return const InfoNotice(
        icon: Icons.search_rounded,
        text:
            'Belum ada lowongan lain yang gajinya tercantum dan memenuhi targetmu. Lowongan tanpa gaji tidak dihitung cocok.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          'Peluang sesuai tujuan',
          subtitle: 'Gaji tercantum memenuhi target dan perannya berkaitan.',
          action: onBrowseGoalJobs == null
              ? null
              : TextButton(
                  onPressed: onBrowseGoalJobs,
                  child: const Text('Lihat semua'),
                ),
        ),
        const SizedBox(height: 8),
        for (final job in jobs.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: JobCard(job: job, store: store, compact: true),
          ),
      ],
    );
  }
}

class _StartTrackingCard extends StatelessWidget {
  const _StartTrackingCard({required this.store, required this.goal});
  final JobStore store;
  final Map<String, dynamic> goal;

  @override
  Widget build(BuildContext context) => AppCard(
    color: successSoft,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Sudah mulai bekerja?',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Mulai pantau pertumbuhanmu. Tinjauan singkat tersedia setelah 3 dan 6 bulan; tanpa notifikasi push.',
          style: AppText.caption,
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          key: const ValueKey('start-growth-tracking'),
          onPressed: () => _showStartTrackingSheet(context, store),
          icon: const Icon(Icons.eco_outlined, size: 18),
          label: const Text('Mulai pantau pertumbuhan'),
        ),
      ],
    ),
  );
}

class _GrowthReviews extends StatelessWidget {
  const _GrowthReviews({required this.store});
  final JobStore store;

  @override
  Widget build(BuildContext context) {
    final f = store.features;
    final reviews = f.growthReviews;
    final now = DateTime.now();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            'Tinjauan Tumbuh',
            subtitle: 'Catat yang berkembang, bukan sekadar status.',
          ),
          const SizedBox(height: 8),
          if (reviews.isEmpty)
            const Text(
              'Belum ada tinjauan. Mulai pemantauan setelah kamu diterima bekerja.',
              style: AppText.caption,
            ),
          for (final review in reviews) ...[
            const SizedBox(height: 10),
            _ReviewTile(store: store, review: review, now: now),
          ],
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () async {
              final ok = await confirmAction(
                context,
                title: 'Hentikan pemantauan?',
                message:
                    'Semua jadwal dan catatan Tinjauan Tumbuh untuk akun ini akan dihapus. Tujuan dan lamaranmu tetap tersimpan.',
                confirmLabel: 'Hentikan',
                destructive: true,
              );
              if (ok) await f.stopGrowthTracking();
            },
            icon: const Icon(Icons.stop_circle_outlined, size: 18),
            label: const Text('Hentikan pemantauan'),
          ),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({
    required this.store,
    required this.review,
    required this.now,
  });
  final JobStore store;
  final Map<String, dynamic> review;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final due = _parseDate(review['dueAt']);
    final completed = review['completedAt'] != null;
    final isDue = !completed && !now.isBefore(due);
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: completed
            ? successSoft
            : isDue
            ? honeySoft
            : canvas,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${review['roleTitle'] ?? 'Pekerjaan'} · ${review['company'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              StatusBadge(
                completed
                    ? 'Selesai'
                    : isDue
                    ? 'Jatuh tempo'
                    : 'Terjadwal',
                tone: completed
                    ? BadgeTone.success
                    : isDue
                    ? BadgeTone.warning
                    : BadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            completed
                ? 'Diisi ${_dateLabel(context, _parseDate(review['completedAt']))}'
                : 'Jatuh tempo ${_dateLabel(context, due)}',
            style: AppText.caption,
          ),
          if (completed) ...[
            const SizedBox(height: 6),
            Text(
              '${review['wins']}',
              style: const TextStyle(fontSize: 12, height: 1.45),
            ),
            if ('${review['nextGoal'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Langkah berikutnya: ${review['nextGoal']}',
                style: AppText.caption,
              ),
            ],
          ] else if (isDue) ...[
            const SizedBox(height: 8),
            FilledButton(
              key: ValueKey('fill-review-${review['id']}'),
              onPressed: () => _showReviewSheet(context, store, review),
              child: const Text('Isi tinjauan'),
            ),
          ],
        ],
      ),
    );
  }
}

class _WealthCard extends StatelessWidget {
  const _WealthCard({required this.store});
  final JobStore store;

  @override
  Widget build(BuildContext context) {
    final f = store.features;
    final buffer = f.wealthBuffer;
    if (buffer == null) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.savings_outlined, color: pine, size: 21),
                SizedBox(width: 8),
                Expanded(child: SectionHeader('Dana Tenang')),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Cadangan pribadi untuk jeda kerja dan kesempatan berikutnya. Catat sendiri target dan setoranmu.',
              style: AppText.caption,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const ValueKey('set-wealth-target'),
              onPressed: () => _showWealthTargetSheet(context, store),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Atur Dana Tenang'),
            ),
          ],
        ),
      );
    }
    final target = (buffer['targetAmount'] as num?)?.toInt() ?? 0;
    final balance = f.wealthBalance;
    final progress = target <= 0 ? 0.0 : (balance / target).clamp(0.0, 1.0);
    final remaining = math.max(0, target - balance);
    final entries = (buffer['entries'] as List? ?? const [])
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList();
    final targetDate = DateTime.tryParse('${buffer['targetDate'] ?? ''}');
    final now = DateTime.now();
    final recent = entries.where((entry) {
      final at = DateTime.tryParse('${entry['at'] ?? ''}');
      return at != null && now.difference(at).inDays <= 90;
    });
    final recentTotal = recent.fold<int>(
      0,
      (sum, entry) =>
          sum +
          (((entry['amount'] as num?)?.toInt() ?? 0) > 0
              ? (entry['amount'] as num).toInt()
              : 0),
    );
    String? estimate;
    if (remaining > 0 && recentTotal > 0) {
      final oldest = recent
          .map((e) => DateTime.tryParse('${e['at']}'))
          .whereType<DateTime>()
          .fold<DateTime?>(null, (a, b) => a == null || b.isBefore(a) ? b : a);
      final days = oldest == null ? 30 : now.difference(oldest).inDays + 1;
      final months = math.max(1.0, math.min(3.0, days / 30));
      final monthly = recentTotal / months;
      final needed = (remaining / monthly).ceil();
      estimate =
          'Dengan rata-rata setoran ${formatRupiahValue(monthly)}/bulan, target sekitar $needed bulan lagi (perkiraan, bukan janji).';
    }
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.savings_outlined, color: pine, size: 21),
              const SizedBox(width: 8),
              const Expanded(child: SectionHeader('Dana Tenang')),
              TextButton(
                key: const ValueKey('edit-wealth-target'),
                onPressed: () => _showWealthTargetSheet(context, store),
                child: const Text('Ubah target'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${formatRupiahValue(balance)} dari ${formatRupiahValue(target)}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            minHeight: 9,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: sage,
            color: pine,
          ),
          const SizedBox(height: 7),
          Text(
            remaining == 0
                ? 'Target tercapai. Kamu bisa menaikkan target atau tetap menyimpan dana ini.'
                : 'Sisa ${formatRupiahValue(remaining)}${targetDate == null ? '' : ' · target ${_dateLabel(context, targetDate)}'}',
            style: AppText.caption,
          ),
          if (estimate != null) ...[
            const SizedBox(height: 4),
            Text(estimate, style: AppText.caption),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FilledButton.icon(
                key: const ValueKey('add-wealth-entry'),
                onPressed: () => _showWealthEntrySheet(context, store),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Catat transaksi'),
              ),
              if (entries.isNotEmpty)
                TextButton(
                  onPressed: () => _showWealthHistory(context, store),
                  child: Text('Riwayat (${entries.length})'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sheets and dialogs
// ---------------------------------------------------------------------------

Future<void> showGoalSetupSheet(
  BuildContext context,
  JobStore store, {
  String? initialJobId,
}) async {
  final openJobs = store.jobs.where((job) => !job.closed).toList()
    ..sort((a, b) => (b.createdAt ?? 0).compareTo(a.createdAt ?? 0));
  final goal = store.features.growthGoal;
  if (openJobs.isEmpty) {
    showSnack(context, 'Belum ada lowongan terbuka untuk dijadikan tujuan.');
    return;
  }
  final currentTargetId = '${goal?['targetJobId'] ?? ''}';
  var selectedId =
      openJobs.any((job) => job.id == (initialJobId ?? currentTargetId))
      ? (initialJobId ?? currentTargetId)
      : openJobs.first.id;
  final income = TextEditingController(
    text: goal?['incomeFloor']?.toString() ?? '',
  );
  DateTime? targetDate = DateTime.tryParse('${goal?['targetDate'] ?? ''}');
  final form = GlobalKey<FormState>();
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => Padding(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  goal == null ? 'Tetapkan tujuan' : 'Ubah tujuan',
                  style: AppText.section,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Satu tujuan aktif berisi satu lowongan acuan dan target penghasilan bulanan.',
                  style: AppText.caption,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: const ValueKey('goal-job-field'),
                  initialValue: selectedId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Lowongan tujuan',
                    prefixIcon: Icon(Icons.work_outline_rounded),
                  ),
                  items: [
                    for (final job in openJobs)
                      DropdownMenuItem(
                        value: job.id,
                        child: Text(
                          '${job.title} · ${job.company}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) update(() => selectedId = value);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('goal-income-field'),
                  controller: income,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 12,
                  decoration: const InputDecoration(
                    labelText: 'Target penghasilan kotor per bulan',
                    prefixText: 'Rp ',
                    counterText: '',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: (value) {
                    final amount = int.tryParse(value ?? '');
                    if (amount == null || amount < 1) {
                      return 'Isi target penghasilan lebih dari nol.';
                    }
                    if (amount > 1000000000000) {
                      return 'Nominal terlalu besar.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_outlined),
                  title: const Text('Target waktu (opsional)'),
                  subtitle: Text(
                    targetDate == null
                        ? 'Tanpa tanggal target'
                        : _dateLabel(ctx, targetDate!),
                  ),
                  trailing: targetDate == null
                      ? const Icon(Icons.chevron_right)
                      : IconButton(
                          tooltip: 'Hapus tanggal target',
                          onPressed: () => update(() => targetDate = null),
                          icon: const Icon(Icons.close),
                        ),
                  onTap: () async {
                    final today = DateTime.now();
                    final date = await showDatePicker(
                      context: ctx,
                      firstDate: DateTime(today.year, today.month, today.day),
                      lastDate: DateTime(today.year + 10, 12, 31),
                      initialDate: targetDate ?? today,
                      helpText: 'Target waktu',
                    );
                    if (date != null) update(() => targetDate = date);
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('save-goal'),
                    onPressed: () async {
                      if (!form.currentState!.validate()) return;
                      final job = openJobs.firstWhere(
                        (j) => j.id == selectedId,
                      );
                      try {
                        await store.features.saveGrowthGoal(
                          targetJob: job,
                          incomeFloor: int.parse(income.text),
                          targetDate: targetDate,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } on FormatException catch (error) {
                        if (ctx.mounted) showSnack(ctx, error.message);
                      }
                    },
                    child: const Text('Simpan tujuan'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  if (saved == true && context.mounted) {
    showSnack(context, 'Tujuan tersimpan.');
  }
}

Future<void> _showStartTrackingSheet(
  BuildContext context,
  JobStore store,
) async {
  var start = DateTime.now();
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mulai pemantauan', style: AppText.section),
            const SizedBox(height: 6),
            const Text(
              'Tinjauan pertama jatuh tempo tiga bulan setelah tanggal mulai, lalu enam bulan. Semua pengingat hanya muncul di halaman ini.',
              style: AppText.caption,
            ),
            const SizedBox(height: 10),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_available_outlined),
              title: const Text('Tanggal mulai bekerja'),
              subtitle: Text(_dateLabel(ctx, start)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final today = DateTime.now();
                final date = await showDatePicker(
                  context: ctx,
                  firstDate: DateTime(today.year - 5),
                  lastDate: DateTime(today.year + 1, 12, 31),
                  initialDate: start,
                  helpText: 'Tanggal mulai bekerja',
                );
                if (date != null) update(() => start = date);
              },
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const ValueKey('confirm-growth-tracking'),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Aktifkan pemantauan'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (confirmed == true) {
    try {
      await store.features.startGrowthTracking(start);
      if (context.mounted) showSnack(context, 'Pemantauan pertumbuhan aktif.');
    } on FormatException catch (error) {
      if (context.mounted) showSnack(context, error.message);
    }
  }
}

Future<void> _showReviewSheet(
  BuildContext context,
  JobStore store,
  Map<String, dynamic> review,
) async {
  final wins = TextEditingController();
  final skills = TextEditingController();
  final next = TextEditingController();
  final form = GlobalKey<FormState>();
  await showModalBottomSheet<void>(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tinjauan ${review['roleTitle'] ?? ''}',
                style: AppText.section,
              ),
              const SizedBox(height: 4),
              const Text(
                'Jawab singkat dan jujur. Catatan ini hanya untukmu.',
                style: AppText.caption,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('review-wins'),
                controller: wins,
                maxLength: 1000,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Pencapaian sejak mulai bekerja',
                  hintText:
                      'Contoh: memimpin satu proyek atau menyelesaikan pelatihan.',
                ),
                validator: (value) => value?.trim().isEmpty != false
                    ? 'Tuliskan minimal satu pencapaian.'
                    : null,
              ),
              TextFormField(
                controller: skills,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Keahlian yang makin kuat (opsional)',
                ),
              ),
              TextFormField(
                controller: next,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Langkah berikutnya (opsional)',
                  hintText:
                      'Contoh: meminta proyek dengan tanggung jawab lebih besar.',
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('save-review'),
                  onPressed: () async {
                    if (!form.currentState!.validate()) return;
                    try {
                      await store.features.completeGrowthReview(
                        '${review['id']}',
                        wins: wins.text,
                        skills: skills.text,
                        nextGoal: next.text,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    } on FormatException catch (error) {
                      if (ctx.mounted) showSnack(ctx, error.message);
                    }
                  },
                  child: const Text('Simpan tinjauan'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _showWealthTargetSheet(
  BuildContext context,
  JobStore store,
) async {
  final buffer = store.features.wealthBuffer;
  final amount = TextEditingController(
    text: buffer?['targetAmount']?.toString() ?? '',
  );
  DateTime? targetDate = DateTime.tryParse('${buffer?['targetDate'] ?? ''}');
  final form = GlobalKey<FormState>();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => Padding(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Target Dana Tenang', style: AppText.section),
                const SizedBox(height: 4),
                const Text(
                  'Tentukan cadangan pribadi yang ingin kamu kumpulkan. Tidak ada rekomendasi produk keuangan.',
                  style: AppText.caption,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('wealth-target-field'),
                  controller: amount,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 12,
                  decoration: const InputDecoration(
                    labelText: 'Target dana',
                    prefixText: 'Rp ',
                    counterText: '',
                    prefixIcon: Icon(Icons.savings_outlined),
                  ),
                  validator: (value) {
                    final valueInt = int.tryParse(value ?? '');
                    if (valueInt == null || valueInt < 1) {
                      return 'Isi target dana lebih dari nol.';
                    }
                    if (valueInt > 1000000000000) {
                      return 'Nominal terlalu besar.';
                    }
                    return null;
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_outlined),
                  title: const Text('Target waktu (opsional)'),
                  subtitle: Text(
                    targetDate == null
                        ? 'Tanpa tanggal target'
                        : _dateLabel(ctx, targetDate!),
                  ),
                  trailing: targetDate == null
                      ? const Icon(Icons.chevron_right)
                      : IconButton(
                          tooltip: 'Hapus tanggal target',
                          onPressed: () => update(() => targetDate = null),
                          icon: const Icon(Icons.close),
                        ),
                  onTap: () async {
                    final today = DateTime.now();
                    final date = await showDatePicker(
                      context: ctx,
                      firstDate: DateTime(today.year, today.month, today.day),
                      lastDate: DateTime(today.year + 20, 12, 31),
                      initialDate: targetDate ?? today,
                      helpText: 'Target waktu',
                    );
                    if (date != null) update(() => targetDate = date);
                  },
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('save-wealth-target'),
                    onPressed: () async {
                      if (!form.currentState!.validate()) return;
                      await store.features.saveWealthTarget(
                        int.parse(amount.text),
                        targetDate: targetDate,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Simpan target'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _showWealthEntrySheet(BuildContext context, JobStore store) async {
  var deposit = true;
  final amount = TextEditingController();
  final note = TextEditingController();
  final form = GlobalKey<FormState>();
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, update) => Padding(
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Catat transaksi', style: AppText.section),
                const SizedBox(height: 10),
                AppSegmentedControl<bool>(
                  key: const ValueKey('wealth-entry-type-switch'),
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('Setoran'),
                      icon: Icon(Icons.south_west_rounded, size: 17),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('Penarikan'),
                      icon: Icon(Icons.north_east_rounded, size: 17),
                    ),
                  ],
                  selected: {deposit},
                  onSelectionChanged: (value) =>
                      update(() => deposit = value.first),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('wealth-entry-amount'),
                  controller: amount,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 12,
                  decoration: const InputDecoration(
                    labelText: 'Nominal',
                    prefixText: 'Rp ',
                    counterText: '',
                  ),
                  validator: (value) {
                    final valueInt = int.tryParse(value ?? '');
                    if (valueInt == null || valueInt < 1) {
                      return 'Isi nominal lebih dari nol.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const ValueKey('wealth-entry-note'),
                  controller: note,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    hintText: 'Contoh: sisihkan dari gaji bulan ini',
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('save-wealth-entry'),
                    onPressed: () async {
                      if (!form.currentState!.validate()) return;
                      final value = int.parse(amount.text) * (deposit ? 1 : -1);
                      try {
                        await store.features.addWealthEntry(
                          value,
                          note: note.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      } on FormatException catch (error) {
                        if (ctx.mounted) showSnack(ctx, error.message);
                      }
                    },
                    child: const Text('Simpan transaksi'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _showWealthHistory(
  BuildContext context,
  JobStore store,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (ctx) => ListenableBuilder(
    listenable: store.features,
    builder: (ctx, _) {
      final buffer = store.features.wealthBuffer;
      final entries = (buffer?['entries'] as List? ?? const [])
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList();
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Riwayat Dana Tenang', style: AppText.section),
              const SizedBox(height: 8),
              if (entries.isEmpty)
                const Text('Belum ada transaksi.', style: AppText.caption)
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (_, index) {
                      final entry = entries[index];
                      final amount = (entry['amount'] as num?)?.toInt() ?? 0;
                      final at = _parseDate(entry['at']);
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          amount >= 0
                              ? Icons.south_west_rounded
                              : Icons.north_east_rounded,
                          color: amount >= 0 ? successColor : warningColor,
                        ),
                        title: Text(
                          '${amount >= 0 ? '+' : '−'}${formatRupiahValue(amount.abs())}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${_dateLabel(ctx, at)}${'${entry['note'] ?? ''}'.isEmpty ? '' : ' · ${entry['note']}'}',
                        ),
                        trailing: IconButton(
                          tooltip: 'Hapus transaksi',
                          onPressed: () async {
                            final ok = await confirmAction(
                              ctx,
                              title: 'Hapus transaksi?',
                              message: 'Saldo Dana Tenang akan dihitung ulang.',
                              confirmLabel: 'Hapus',
                              destructive: true,
                            );
                            if (ok) {
                              try {
                                await store.features.deleteWealthEntry(
                                  '${entry['id']}',
                                );
                              } on FormatException catch (error) {
                                if (ctx.mounted) {
                                  showSnack(ctx, error.message);
                                }
                              }
                            }
                          },
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  ),
);
