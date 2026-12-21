import 'package:flutter/material.dart';
import '../models/job.dart';
import '../services/job_store.dart';
import '../services/feature_store.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import '../widgets/feature_ui.dart';
import '../models/skill_match.dart';

String lesson(String tag) => switch (tag.toLowerCase()) {
  'flutter' ||
  'dart' => 'Buat daftar lowongan dengan pencarian dan uji satu widget.',
  'figma' ||
  'desain' ||
  'ui/ux' => 'Buat prototipe dua layar dan uji alurnya dengan teman.',
  'firebase' =>
    'Coba proyek latihan dengan Firebase Auth dan Firestore Emulator.',
  'sql' || 'mysql' => 'Latih JOIN dan GROUP BY pada data lamaran fiktif.',
  'komunikasi' =>
    'Rekam penjelasan proyek satu menit. Minta masukan dari teman.',
  _ => 'Pelajari dasar $tag dan buat satu latihan portofolio.',
};

class SkillPanel extends StatelessWidget {
  const SkillPanel({super.key, required this.store, required this.job});
  final JobStore store;
  final Job job;
  @override
  Widget build(BuildContext context) {
    final m = SkillMatch(job, store.skills);
    final f = store.features;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader('Kecocokan keahlian'),
          const SizedBox(height: 8),
          if (m.total == 0)
            const Text(
              'Perusahaan belum mencantumkan keahlian untuk posisi ini.',
              style: AppText.caption,
            )
          else if (store.skills.trim().isEmpty)
            const Text(
              'Isi keahlian di Profil untuk melihat kecocokan.',
              style: AppText.caption,
            )
          else ...[
            Text(
              '${m.label} · ${m.matched.length} dari ${m.total} keahlian',
              style: const TextStyle(fontWeight: FontWeight.w800, color: pine),
            ),
            const SizedBox(height: 8),
            AppProgressBar(value: m.score! / 100),
            if (m.matched.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final skill in m.matched)
                    StatusBadge(skill, tone: BadgeTone.success),
                ],
              ),
            ],
            if (m.missing.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Belum tercantum di profil',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
              ),
              for (final skill in m.missing)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    skill,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(lesson(skill), style: AppText.caption),
                  trailing: IconButton(
                    tooltip: f.learning.contains(skill)
                        ? 'Ada di rencana belajar'
                        : 'Tambah ke rencana belajar',
                    icon: Icon(
                      f.learning.contains(skill)
                          ? Icons.check_circle
                          : Icons.add_circle_outline,
                      color: pine,
                    ),
                    onPressed: () => f.learning.contains(skill)
                        ? pushFeature(context, LearningPage(store: store))
                        : f.toggleGoal(skill),
                  ),
                ),
            ],
            TextButton(
              onPressed: () => pushFeature(context, LearningPage(store: store)),
              child: const Text('Buka rencana belajar'),
            ),
          ],
        ],
      ),
    );
  }
}

class LearningPage extends StatelessWidget {
  const LearningPage({super.key, required this.store});
  final JobStore store;

  Future<void> _addSkillToProfile(BuildContext context, String skill) async {
    final current = store.skills
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (current.any((e) => e.toLowerCase() == skill.toLowerCase())) {
      showSnack(context, '$skill sudah ada di Profil.');
      return;
    }
    current.add(skill);
    await store.saveProfile(
      newName: store.name,
      newPhone: store.phone,
      newAddress: store.address,
      newSkills: current.join(', '),
      newLocation: store.location,
      newSummary: store.summary,
      newEducation: store.education,
      newWorkHistory: store.workHistory,
    );
    if (context.mounted) {
      showSnack(context, '$skill ditambahkan ke Profil.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = store.features;
    return ListenableBuilder(
      listenable: Listenable.merge([store, f]),
      builder: (context, _) {
        final goals = f.learning, done = f.learned;
        final count = goals.intersection(done).length;
        final profileSkills = store.skills
            .split(',')
            .map((e) => e.trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toSet();
        return FeatureScaffold(
          title: 'Rencana belajar',
          children: [
            if (goals.isEmpty)
              const EmptyState(
                icon: Icons.school_outlined,
                title: 'Belum ada rencana belajar',
                message:
                    'Buka detail lowongan lalu tekan + pada keahlian yang ingin dipelajari.',
              )
            else ...[
              SectionHeader('$count dari ${goals.length} selesai'),
              const SizedBox(height: 8),
              AppProgressBar(value: count / goals.length),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    for (var i = 0; i < goals.length; i++) ...[
                      if (i > 0) const Divider(indent: 16, endIndent: 16),
                      Builder(
                        builder: (_) {
                          final skill = goals.elementAt(i);
                          final isDone = done.contains(skill);
                          final inProfile = profileSkills.contains(
                            skill.toLowerCase(),
                          );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CheckboxListTile(
                                value: isDone,
                                onChanged: (_) =>
                                    f.toggleGoal(skill, done: true),
                                title: Text(
                                  skill,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  lesson(skill),
                                  style: AppText.caption,
                                ),
                                secondary: IconButton(
                                  tooltip: 'Hapus dari rencana',
                                  onPressed: () => f.toggleGoal(skill),
                                  icon: const Icon(Icons.close, size: 20),
                                ),
                              ),
                              if (isDone && !inProfile)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    10,
                                  ),
                                  child: TextButton.icon(
                                    onPressed: () =>
                                        _addSkillToProfile(context, skill),
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 16,
                                    ),
                                    label: const Text('Tambah ke profil'),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
