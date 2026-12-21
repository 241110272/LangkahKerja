import 'package:flutter/material.dart';

import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';
import 'detail.dart';

String formatDateTime(BuildContext context, DateTime value) {
  final date = value.toLocal();
  final local = MaterialLocalizations.of(context);
  return '${local.formatMediumDate(date)} · ${local.formatTimeOfDay(TimeOfDay.fromDateTime(date), alwaysUse24HourFormat: true)}';
}

List<Map<String, dynamic>> scheduledInterviews(JobStore store, DateTime now) =>
    store.features.interviews.where((i) {
      final date = DateTime.tryParse('${i['chosenStart']}');
      return i['status'] == 'confirmed' && date != null && date.isAfter(now);
    }).toList()..sort(
      (a, b) => DateTime.parse(
        a['chosenStart'],
      ).compareTo(DateTime.parse(b['chosenStart'])),
    );

class AgendaPage extends StatelessWidget {
  const AgendaPage({super.key, required this.store});
  final JobStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, store.features]),
    builder: (context, _) {
      final now = DateTime.now();
      final interviews = scheduledInterviews(store, now);
      final upcoming = <MapEntry<String, DateTime>>[];
      final past = <MapEntry<String, DateTime>>[];
      for (final entry in store.followUps.entries) {
        if (!store.applicationJobs.containsKey(entry.key)) continue;
        (entry.value.isAfter(now) ? upcoming : past).add(entry);
      }
      upcoming.sort((a, b) => a.value.compareTo(b.value));
      past.sort((a, b) => b.value.compareTo(a.value));
      return FeatureScaffold(
        title: 'Agenda',
        children: [
          if (interviews.isNotEmpty) ...[
            SectionHeader('Wawancara terkonfirmasi (${interviews.length})'),
            const SizedBox(height: 8),
            for (final invite in interviews)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () {
                    final job =
                        store.applicationJobs['${invite['jobId']}'] ??
                        store.jobs
                            .where((j) => j.id == invite['jobId'])
                            .firstOrNull;
                    if (job != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => JobDetail(job: job, store: store),
                        ),
                      );
                    }
                  },
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: sage,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          '${invite['mode'] ?? ''}'.toLowerCase().contains(
                                'video',
                              )
                              ? Icons.video_call_outlined
                              : Icons.location_on_outlined,
                          color: pine,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${invite['jobTitle'] ?? 'Wawancara'} · ${invite['company'] ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${formatDateTime(context, DateTime.parse('${invite['chosenStart']}').toLocal())} · ${invite['mode'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: muted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: muted,
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 6),
          ],
          if (upcoming.isEmpty && past.isEmpty && interviews.isEmpty)
            const EmptyState(
              icon: Icons.event_available_outlined,
              title: 'Belum ada agenda',
              message: 'Atur agenda dari detail lamaran yang sudah dicatat.',
            ),
          if (upcoming.isNotEmpty) ...[
            SectionHeader('Akan datang (${upcoming.length})'),
            const SizedBox(height: 8),
            for (final entry in upcoming)
              _AgendaTile(entry: entry, store: store),
          ],
          if (past.isNotEmpty) ...[
            if (upcoming.isNotEmpty) const SizedBox(height: 18),
            SectionHeader('Terlewat (${past.length})'),
            const SizedBox(height: 8),
            for (final entry in past) _AgendaTile(entry: entry, store: store),
          ],
        ],
      );
    },
  );
}

class _AgendaTile extends StatelessWidget {
  const _AgendaTile({required this.entry, required this.store});
  final MapEntry<String, DateTime> entry;
  final JobStore store;

  @override
  Widget build(BuildContext context) {
    final job = store.applicationJobs[entry.key];
    if (job == null) return const SizedBox.shrink();
    final overdue = !entry.value.isAfter(DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => JobDetail(job: job, store: store),
          ),
        ),
        child: Row(
          children: [
            CompanyMark(job.company, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatDateTime(context, entry.value),
                    style: TextStyle(
                      fontSize: 12,
                      color: overdue ? dangerColor : muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (overdue)
                    const Text(
                      'Terlewat',
                      style: TextStyle(fontSize: 11, color: dangerColor),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: muted),
          ],
        ),
      ),
    );
  }
}
