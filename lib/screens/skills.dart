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
  _ =>
    'Cari modul pengantar $tag, ikuti satu latihan, lalu simpan hasilnya di portofolio.',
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
            )
          else if (store.skills.trim().isEmpty)
            const Text(
              'Isi keahlian di Profil untuk membandingkannya dengan posisi ini.',
            )
          else ...[
            Text(
              '${m.label} · ${m.matched.length} dari ${m.total} keahlian',
              style: const TextStyle(fontWeight: FontWeight.w800, color: plum),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: m.score! / 100,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: lavender,
              color: plum,
            ),
            const SizedBox(height: 10),
            const Text(
              'Dihitung dari nama keahlian yang sama di Profil dan lowongan. Skor ini tidak memprediksi peluang diterima.',
              style: TextStyle(fontSize: 12, color: muted),
            ),
            if (m.matched.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Sudah sesuai · ${m.matched.join(", ")}',
                  style: const TextStyle(
                    color: successColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            if (m.missing.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Belum tercantum di profil',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final skill in m.missing)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(skill),
                  subtitle: Text(lesson(skill)),
                  trailing: IconButton(
                    tooltip: f.learning.contains(skill)
                        ? 'Ada di rencana belajar'
                        : 'Tambah ke rencana belajar',
                    icon: Icon(
                      f.learning.contains(skill)
                          ? Icons.check_circle
                          : Icons.add_circle_outline,
                      color: plum,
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
  @override
  Widget build(BuildContext context) {
    final f = store.features;
    return ListenableBuilder(
      listenable: f,
      builder: (context, _) {
        final goals = f.learning, done = f.learned;
        final count = goals.intersection(done).length;
        return FeatureScaffold(
          title: 'Rencana belajar',
          children: [
            if (goals.isEmpty)
              const EmptyState(
                icon: Icons.school_outlined,
                title: 'Mulai dari lowongan impianmu',
                message:
                    'Buka detail lowongan dan tekan + di bagian Kecocokan keahlian.',
              )
            else ...[
              SectionHeader(
                '$count dari ${goals.length} selesai',
                subtitle:
                    'Setelah menguasai keahlian, tambahkan sendiri ke Profil untuk memperbarui skor.',
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: count / goals.length,
                color: plum,
                backgroundColor: lavender,
              ),
              for (final skill in goals)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: done.contains(skill),
                  onChanged: (_) => f.toggleGoal(skill, done: true),
                  title: Text(skill),
                  subtitle: Text(lesson(skill)),
                  secondary: IconButton(
                    tooltip: 'Hapus dari rencana',
                    onPressed: () => f.toggleGoal(skill),
                    icon: const Icon(Icons.close),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}
