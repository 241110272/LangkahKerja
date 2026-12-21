import 'skills.dart';
import 'package:flutter/material.dart';

import '../services/feature_store.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'interest_test.dart';
import 'interview_simulation.dart';
import 'jalur_sejahtera.dart';
import 'talent_search.dart';

/// Displays career growth tools separately from profile form fields.
class CareerTab extends StatelessWidget {
  const CareerTab({
    super.key,
    required this.store,
    this.onEvents,
    this.onGoalJobs,
  });
  final VoidCallback? onEvents;
  final VoidCallback? onGoalJobs;
  final JobStore store;

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.features,
    builder: (context, _) {
      final f = store.features;
      final pendingInvites = f.pendingTalentInviteCount;
      final card = f.myTalentCard;
      final cardVisible = card != null && card['visible'] == true;
      final latestInterest = f.latestInterestResult;
      final goal = f.growthGoal;
      final learningTotal = f.learning.length;
      final learningDone = f.learning.intersection(f.learned).length;
      final eventCount = f.events.length;
      return ListView(
        key: const PageStorageKey('karier-tab'),
        padding: pagePadding,
        children: [
          const PageTitle('Karier'),
          const SizedBox(height: 14),
          AppCard(
            key: const ValueKey('open-jalur-sejahtera'),
            gradient: const LinearGradient(
              colors: [pine, pineDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            padding: const EdgeInsets.all(18),
            onTap: () => _open(
              context,
              JalurSejahteraPage(store: store, onBrowseGoalJobs: onGoalJobs),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.trending_up_rounded,
                    color: honey,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (goal != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            color: honey.withValues(alpha: .2),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            goal['hired'] == true
                                ? 'Sedang berjalan'
                                : 'Tujuan aktif',
                            style: const TextStyle(
                              color: honey,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                      const Text(
                        'Jalur Sejahtera',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        goal == null
                            ? 'Tujuan karier & Dana Tenang'
                            : goal['hired'] == true
                            ? 'Pantau perkembanganmu'
                            : '${(goal['job'] as Map?)?['title'] ?? 'Lihat rencana'}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: sage,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: honey,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: pineDark,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
          if (pendingInvites > 0) ...[
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: MenuTile(
                icon: Icons.mail_outline_rounded,
                iconBg: honeySoft,
                iconColor: warningColor,
                title: '$pendingInvites undangan melamar',
                trailingBadge: StatusBadge(
                  '$pendingInvites',
                  tone: BadgeTone.honey,
                ),
                onTap: () => _open(context, TalentInvitationsPage(store: store)),
              ),
            ),
          ],
          const SizedBox(height: 22),
          const SectionHeader('Persiapan & pengembangan'),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                MenuTile(
                  icon: Icons.school_outlined,
                  title: 'Rencana belajar',
                  subtitle: learningTotal == 0
                      ? 'Latihan sesuai keahlian'
                      : '$learningDone dari $learningTotal selesai',
                  onTap: () => _open(context, LearningPage(store: store)),
                ),
                const Divider(indent: 66, endIndent: 16),
                MenuTile(
                  icon: Icons.record_voice_over_outlined,
                  title: 'Simulasi wawancara',
                  subtitle: 'Latihan 90 detik & cerita STAR',
                  onTap: () =>
                      _open(context, InterviewSimulationPage(store: store)),
                ),
                const Divider(indent: 66, endIndent: 16),
                MenuTile(
                  icon: Icons.quiz_outlined,
                  title: 'Tes minat karier',
                  subtitle: latestInterest == null
                      ? 'Kenali minat kariermu'
                      : 'Kode RIASEC: ${latestInterest['topCode'] ?? '-'}',
                  onTap: () => _open(context, InterestTestPage(store: store)),
                ),
                const Divider(indent: 66, endIndent: 16),
                MenuTile(
                  icon: Icons.badge_outlined,
                  title: 'Kartu kandidat',
                  subtitle: cardVisible
                      ? 'Tampil di pencarian kandidat'
                      : 'Aktifkan agar bisa diundang perusahaan',
                  trailingBadge: StatusBadge(
                    cardVisible ? 'Aktif' : 'Tersembunyi',
                    tone: cardVisible ? BadgeTone.success : BadgeTone.neutral,
                  ),
                  onTap: () => _open(context, TalentCardPage(store: store)),
                ),
              ],
            ),
          ),
          if (onEvents != null) ...[
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: MenuTile(
                icon: Icons.event_outlined,
                iconBg: infoSoft,
                iconColor: infoColor,
                title: 'Acara rekrutmen',
                subtitle: eventCount > 0
                    ? '$eventCount acara tersedia'
                    : 'Bursa kerja & webinar',
                onTap: onEvents!,
              ),
            ),
          ],
        ],
      );
    },
  );
}
