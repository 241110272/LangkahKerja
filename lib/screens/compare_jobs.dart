import 'package:flutter/material.dart';
import '../models/job.dart';
import '../services/job_store.dart';
import '../services/feature_store.dart';
import '../models/skill_match.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import '../widgets/feature_ui.dart';
import 'detail.dart';

class CompareJobs extends StatefulWidget {
  const CompareJobs({super.key, required this.store});
  final JobStore store;
  @override
  State<CompareJobs> createState() => _CompareJobsState();
}

class _CompareJobsState extends State<CompareJobs> {
  final ids = <String>{};
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final store = widget.store;
      final jobs = store.saved.values.toList();
      final selected = jobs.where((j) => ids.contains(j.id)).toList();
      final format = MaterialLocalizations.of(context);
      final rows = <String, String Function(Job)>{
        'Posisi': (j) => j.title,
        'Perusahaan': (j) => j.company,
        'Gaji': (j) => j.salary ?? 'Belum dicantumkan',
        'Lokasi': (j) => j.location,
        'Sistem kerja': (j) => j.remote
            ? 'Remote'
            : j.location.toLowerCase().contains('hybrid')
            ? 'Hybrid'
            : 'Di kantor',
        'Tipe pekerjaan': (j) =>
            j.jobTypes.isEmpty ? 'Belum dicantumkan' : j.jobTypes.join(', '),
        'Keahlian': (j) => j.tags.isEmpty
            ? 'Belum dicantumkan'
            : SkillMatch(j, '').unique.join(', '),
        'Kecocokan': (j) => store.skills.trim().isEmpty
            ? 'Isi keahlian di Profil'
            : SkillMatch(j, store.skills).label,
        'Batas lamaran': (j) => store.features.jobHidden(j.id)
            ? 'Dinonaktifkan'
            : j.deadline == null
            ? j.deadlineText
            : '${format.formatMediumDate(j.deadline!)} · ${j.deadlineText}',
      };
      return FeatureScaffold(
        title: 'Bandingkan lowongan',
        children: [
          if (jobs.length < 2)
            const EmptyState(
              icon: Icons.compare_arrows_rounded,
              title: 'Simpan minimal 2 lowongan',
              message: 'Simpan beberapa lowongan untuk dibandingkan di sini.',
            )
          else ...[
            SectionHeader(
              'Pilih 2–3 lowongan',
              action: StatusBadge('${selected.length}/3'),
            ),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < jobs.length; i++) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    CheckboxListTile(
                      title: Text(
                        jobs[i].title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        jobs[i].company,
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                      value: ids.contains(jobs[i].id),
                      onChanged:
                          selected.length >= 3 && !ids.contains(jobs[i].id)
                          ? null
                          : (v) => setState(() {
                              v == true
                                  ? ids.add(jobs[i].id)
                                  : ids.remove(jobs[i].id);
                            }),
                    ),
                  ],
                ],
              ),
            ),
            if (selected.length >= 2) ...[
              const SizedBox(height: 18),
              const SectionHeader('Perbandingan'),
              const SizedBox(height: 10),
              AppCard(
                padding: EdgeInsets.zero,
                child: LayoutBuilder(
                  builder: (context, c) => SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Table(
                      defaultColumnWidth: FixedColumnWidth(
                        (c.maxWidth / selected.length).clamp(175.0, 400.0),
                      ),
                      border: TableBorder.symmetric(
                        inside: const BorderSide(color: line),
                      ),
                      children: [
                        for (final row in rows.entries)
                          TableRow(
                            decoration: BoxDecoration(
                              color: row.key == 'Posisi' ? sage : cardColor,
                            ),
                            children: [
                              for (final j in selected)
                                Builder(
                                  builder: (_) {
                                    final value = row.value(j);
                                    final isEmpty =
                                        value == 'Belum dicantumkan';
                                    return Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            row.key,
                                            style: const TextStyle(
                                              color: muted,
                                              fontSize: 11,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            value,
                                            style: TextStyle(
                                              color: isEmpty ? muted : ink,
                                              fontSize: 13,
                                              fontWeight: isEmpty
                                                  ? FontWeight.w500
                                                  : FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        TableRow(
                          children: [
                            for (final j in selected)
                              Padding(
                                padding: const EdgeInsets.all(6),
                                child: TextButton(
                                  onPressed: () => pushFeature(
                                    context,
                                    JobDetail(store: store, job: j),
                                  ),
                                  child: const Text('Buka detail'),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      );
    },
  );
}
