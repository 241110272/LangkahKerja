import 'package:flutter/material.dart';

import '../services/job_store.dart';
import '../theme.dart';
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
        (entry.value.isAfter(now) ? upcoming : past).add(entry);
      }
      upcoming.sort((a, b) => a.value.compareTo(b.value));
      past.sort((a, b) => b.value.compareTo(a.value));
      return Scaffold(
        appBar: AppBar(title: const Text('Agenda')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            const PageTitle(
              'Agenda lamaran',
              subtitle:
                  'Pengingat tindak lanjut dan wawancara yang kamu catat.',
            ),
            const SizedBox(height: 16),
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
                        const Icon(Icons.video_call_outlined, color: pine),
                        const SizedBox(width: 10),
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
                message:
                    'Buka detail lowongan yang sudah dicatat, lalu pilih Atur agenda untuk menambah tanggal penting.',
              ),
            if (upcoming.isNotEmpty) ...[
              SectionHeader('Akan datang (${upcoming.length})'),
              const SizedBox(height: 8),
              for (final entry in upcoming)
                _AgendaTile(entry: entry, store: store),
            ],
            if (past.isNotEmpty) ...[
              if (upcoming.isNotEmpty) const SizedBox(height: 18),
              SectionHeader('Sudah lewat (${past.length})'),
              const SizedBox(height: 8),
              for (final entry in past) _AgendaTile(entry: entry, store: store),
            ],
            if (upcoming.isNotEmpty || past.isNotEmpty) ...[
              const SizedBox(height: 14),
              const Text(
                'Pengingat notifikasi diatur per perangkat dan dapat tertunda oleh pengaturan baterai atau sistem.',
                style: TextStyle(fontSize: 11, color: muted, height: 1.5),
              ),
            ],
          ],
        ),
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
                      'Sudah lewat — perbarui bila perlu.',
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
