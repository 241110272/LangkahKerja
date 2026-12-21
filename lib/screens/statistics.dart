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
            gradient: const LinearGradient(
              colors: [pine, pineDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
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
                      : '${(100 * interviewed.length / sent.length).round()}% masuk wawancara · ${interviewed.length} dari ${sent.length}',
                  style: const TextStyle(
                    color: honey,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader('Status saat ini'),
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (var i = 0; i < ApplicationStatus.values.length; i++)
                  Builder(
                    builder: (_) {
                      final status = ApplicationStatus.values[i];
                      final n = ids
                          .where((id) => s.applications[id] == status)
                          .length;
                      return Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    status.label,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$n',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: pine,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            AppProgressBar(
                              value: ids.isEmpty ? 0 : n / ids.length,
                              minHeight: 6,
                              color: status == ApplicationStatus.rejected
                                  ? dangerColor
                                  : pine,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader('Aktivitas harian'),
          const SizedBox(height: 8),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${changes.length} perubahan status · tertinggi ${changes.isEmpty ? 0 : peak}/hari',
                  style: AppText.caption,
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
                                  ? sage
                                  : i == days - 1
                                  ? honey
                                  : pine,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        format.formatShortDate(start),
                        style: AppText.caption,
                      ),
                    ),
                    const Text('Hari ini', style: AppText.caption),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader('Agenda aktif'),
          const SizedBox(height: 8),
          if (reminders.isEmpty)
            const AppCard(
              padding: EdgeInsets.all(14),
              child: Text('Belum ada agenda aktif.', style: AppText.caption),
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < reminders.length; i++) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      title: Text(
                        s.applicationJobs[reminders[i].key]!.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${reminders[i].value.isBefore(now) ? 'Terlewat · ' : ''}${format.formatMediumDate(reminders[i].value)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: reminders[i].value.isBefore(now)
                              ? dangerColor
                              : muted,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: muted,
                      ),
                      onTap: () => pushFeature(
                        context,
                        JobDetail(
                          store: s,
                          job: s.applicationJobs[reminders[i].key]!,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 22),
          SectionHeader('Riwayat $days hari'),
          const SizedBox(height: 8),
          if (changes.isEmpty)
            const AppCard(
              padding: EdgeInsets.all(14),
              child: Text(
                'Belum ada perubahan pada periode ini.',
                style: AppText.caption,
              ),
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (var i = 0; i < changes.length; i++) ...[
                    if (i > 0) const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      title: Text(
                        changes[i].job.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${changes[i].job.company} · ${changes[i].status.label} · ${format.formatMediumDate(changes[i].at)}',
                        style: AppText.caption,
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: muted,
                      ),
                      onTap: () => pushFeature(
                        context,
                        JobDetail(store: s, job: changes[i].job),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      );
    },
  );
}
