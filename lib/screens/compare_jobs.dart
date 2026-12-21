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
        'Gaji': (j) => j.salary ?? 'Tidak dicantumkan',
        'Lokasi': (j) => j.location,
        'Sistem kerja': (j) => j.remote
            ? 'Remote'
            : j.location.toLowerCase().contains('hybrid')
            ? 'Hybrid'
            : 'Di kantor',
        'Jenis': (j) =>
            j.jobTypes.isEmpty ? 'Tidak dicantumkan' : j.jobTypes.join(', '),
        'Keahlian': (j) => j.tags.isEmpty
            ? 'Tidak dicantumkan'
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
          SectionHeader(
            'Pilih 2–3 lowongan',
            subtitle: '${selected.length} dipilih dari daftar tersimpan.',
          ),
          for (final j in jobs)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(j.title),
              subtitle: Text(j.company),
              value: ids.contains(j.id),
              onChanged: selected.length >= 3 && !ids.contains(j.id)
                  ? null
                  : (v) => setState(() {
                      v == true ? ids.add(j.id) : ids.remove(j.id);
                    }),
            ),
          if (selected.length >= 2) ...[
            const SizedBox(height: 12),
            const SectionHeader(
              'Perbandingan',
              subtitle: 'Geser tabel ke samping untuk melihat semua posisi.',
            ),
            const SizedBox(height: 10),
            LayoutBuilder(
              builder: (context, c) => SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Table(
                  defaultColumnWidth: FixedColumnWidth(
                    (c.maxWidth / selected.length).clamp(175.0, 400.0),
                  ),
                  border: TableBorder.all(color: line),
                  children: [
                    for (final row in rows.entries)
                      TableRow(
                        decoration: BoxDecoration(
                          color: row.key == 'Posisi' ? lavender : cardColor,
                        ),
                        children: [
                          for (final j in selected)
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    row.key,
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(
                                    row.value(j),
                                    style: const TextStyle(
                                      color: plum,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    TableRow(
                      children: [
                        for (final j in selected)
                          TextButton(
                            onPressed: () => pushFeature(
                              context,
                              JobDetail(store: store, job: j),
                            ),
                            child: const Text('Buka detail'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      );
    },
  );
}
