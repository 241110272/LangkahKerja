import 'package:flutter/material.dart';
import '../models/job.dart';
import '../services/job_store.dart';
import 'detail.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import '../widgets/feature_ui.dart';

class StatisticsPage extends StatefulWidget {
  const StatisticsPage({super.key, required this.store});
  final JobStore store;
  @override
  State<StatisticsPage> createState() => _StatisticsPageState();
}

class _StatisticsPageState extends State<StatisticsPage> {
  int days = 7;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final s = widget.store;
      final now = DateTime.now(), format = MaterialLocalizations.of(context);
      final start = DateTime(now.year, now.month, now.day - days + 1);
      final ids = s.applications.keys
          .where(s.applicationJobs.containsKey)
          .toList();
      final sent = ids.where(
        (id) => s.applications[id] != ApplicationStatus.planned,
      );
      final interviewed = sent.where(
        (id) =>
            s.applications[id] == ApplicationStatus.interview ||
            (s.timeline[id] ?? []).any(
              (e) => e.status == ApplicationStatus.interview,
            ),
      );
      final changes = [
        for (final id in ids)
          for (final e in s.timeline[id] ?? [])
            if (!e.at.isBefore(start) && !e.at.isAfter(now))
              (
                job: s.applicationJobs[id]!,
                at: e.at.toLocal(),
                status: e.status,
              ),
      ]..sort((a, b) => b.at.compareTo(a.at));
      final bars = List.filled(days, 0);
      for (final e in changes) {
        bars[DateUtils.dateOnly(
          e.at,
        ).difference(start).inDays.clamp(0, days - 1)]++;
      }
      final peak = bars.fold(1, (a, b) => a > b ? a : b);
      final reminders =
          s.followUps.entries
              .where(
                (e) =>
                    ids.contains(e.key) &&
                    ![
                      ApplicationStatus.accepted,
                      ApplicationStatus.rejected,
                    ].contains(s.applications[e.key]),
              )
              .toList()
            ..sort((a, b) => a.value.compareTo(b.value));
      return FeatureScaffold(
        title: 'Statistik lamaran',
        children: [
          AppCard(
            color: plum,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${sent.length} lamaran terkirim',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 23,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  sent.isEmpty
                      ? 'Catat lamaran pertamamu untuk melihat progres.'
                      : '${(100 * interviewed.length / sent.length).round()}% pernah masuk wawancara · ${interviewed.length} dari ${sent.length}',
                  style: const TextStyle(
                    color: lime,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Text(
                  'Berdasarkan status dan riwayat yang tercatat, tanpa rencana lamaran.',
                  style: TextStyle(fontSize: 12, color: lavender),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(
            'Status saat ini',
            subtitle: 'Semua waktu · ${ids.length} catatan termasuk rencana',
          ),
          for (final status in ApplicationStatus.values)
            Builder(
              builder: (_) {
                final n = ids
                    .where((id) => s.applications[id] == status)
                    .length;
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(status.label)),
                          Text('$n'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(6),
                        value: ids.isEmpty ? 0 : n / ids.length,
                        color: status == ApplicationStatus.rejected
                            ? dangerColor
                            : plum,
                        backgroundColor: lavender,
                      ),
                    ],
                  ),
                );
              },
            ),
          const SizedBox(height: 24),
          const SectionHeader('Aktivitas harian'),
          Wrap(
            spacing: 8,
            children: [
              for (final n in [7, 30])
                ChoiceChip(
                  label: Text('$n hari'),
                  selected: days == n,
                  onSelected: (_) => setState(() => days = n),
                ),
            ],
          ),
          const SizedBox(height: 10),
          AppCard(
            child: Column(
              children: [
                Text(
                  '${changes.length} perubahan status · puncak ${changes.isEmpty ? 0 : peak} per hari',
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (int i = 0; i < days; i++)
                      Expanded(
                        child: Tooltip(
                          message:
                              '${format.formatMediumDate(DateTime(start.year, start.month, start.day + i))} · ${bars[i]} perubahan',
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            height: 3 + 72 * bars[i] / peak,
                            decoration: BoxDecoration(
                              color: bars[i] == 0
                                  ? lavender
                                  : i == days - 1
                                  ? lime
                                  : plum,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: Text(format.formatShortDate(start))),
                    const Text('Hari ini'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader('Perlu ditindaklanjuti'),
          if (reminders.isEmpty)
            const Text('Belum ada pengingat untuk lamaran aktif.'),
          for (final r in reminders)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(s.applicationJobs[r.key]!.title),
              subtitle: Text(
                '${r.value.isBefore(now) ? "Terlewat · " : ""}${format.formatMediumDate(r.value)}',
              ),
              onTap: () => pushFeature(
                context,
                JobDetail(store: s, job: s.applicationJobs[r.key]!),
              ),
            ),
          const SizedBox(height: 18),
          SectionHeader('Riwayat $days hari'),
          if (changes.isEmpty)
            const Text('Belum ada perubahan pada periode ini.'),
          for (final e in changes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(e.job.title),
              subtitle: Text(
                '${e.job.company} · ${e.status.label} · ${format.formatMediumDate(e.at)}',
              ),
              onTap: () =>
                  pushFeature(context, JobDetail(store: s, job: e.job)),
            ),
        ],
      );
    },
  );
}
