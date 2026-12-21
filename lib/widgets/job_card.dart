import 'package:flutter/material.dart';
import '../models/skill_match.dart';

import '../models/job.dart';
import '../services/feature_store.dart';
import '../screens/detail.dart';
import '../services/job_store.dart';
import '../theme.dart';
import 'ui.dart';

class CompanyMark extends StatelessWidget {
  const CompanyMark(this.company, {super.key, this.size = 52});
  final String company;
  final double size;

  @override
  Widget build(BuildContext context) {
    final index = company.codeUnits.fold<int>(0, (a, b) => a + b) % 4;
    const colors = [
      lavender,
      Color(0xFFFFE3C2),
      Color(0xFFDDE7F5),
      Color(0xFFE8F0C8),
    ];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors[index],
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        company.isEmpty ? '?' : company.substring(0, 1).toUpperCase(),
        style: TextStyle(
          fontSize: size * .42,
          height: 1,
          fontWeight: FontWeight.w800,
          color: plum,
        ),
      ),
    );
  }
}

class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.store,
    this.compact = false,
    this.showSaved = true,
  });
  final Job job;
  final JobStore store;
  final bool compact;
  final bool showSaved;

  String _agendaText(BuildContext context, DateTime at) {
    final local = at.toLocal();
    final material = MaterialLocalizations.of(context);
    return '${material.formatMediumDate(local)} · ${material.formatTimeOfDay(TimeOfDay.fromDateTime(local), alwaysUse24HourFormat: true)}';
  }

  @override
  Widget build(BuildContext context) {
    final saved = store.saved.containsKey(job.id);
    final status = store.applications[job.id];
    final followUp = store.followUps[job.id];
    final match = SkillMatch(job, store.skills);
    final tags = <Widget>[
      if (store.features.jobHidden(job.id))
        const StatusBadge('Dinonaktifkan', tone: BadgeTone.danger)
      else if (job.deadline != null)
        StatusBadge(
          job.deadlineText,
          tone: job.closed ? BadgeTone.danger : BadgeTone.honey,
        ),
      if (status == null &&
          (match.score ?? 0) > 0 &&
          store.skills.trim().isNotEmpty)
        Pill(match.label),
      if (job.jobTypes.isNotEmpty) Pill(job.jobTypes.first),
      ...match.unique
          .take(compact ? 1 : 2)
          .map((tag) => Pill(tag, warm: false)),
      if (job.demo) const StatusBadge('Contoh', tone: BadgeTone.honey),
      if (status != null) StatusBadge(status.label),
    ];
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => JobDetail(job: job, store: store),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CompanyMark(job.company, size: compact ? 46 : 52),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          job.company,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: ink),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14,
                              color: muted,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                job.displayLocation,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (showSaved)
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: saved
                            ? 'Hapus dari tersimpan'
                            : 'Simpan lowongan',
                        onPressed: () => store.toggleSave(job),
                        icon: Icon(
                          saved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: 23,
                          color: saved ? plum : muted,
                        ),
                      ),
                    ),
                ],
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 11),
                Wrap(spacing: 6, runSpacing: 6, children: tags),
              ],
              if (job.salary != null) ...[
                const SizedBox(height: 9),
                Text(
                  job.salary!,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: plum,
                  ),
                ),
              ],
              if (!compact && followUp != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: followUp.isBefore(DateTime.now())
                        ? dangerSoft
                        : lavender.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_outlined,
                        size: 15,
                        color: followUp.isBefore(DateTime.now())
                            ? dangerColor
                            : plum,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Agenda: ${_agendaText(context, followUp)}${followUp.isBefore(DateTime.now()) ? ' · sudah lewat' : ''}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: followUp.isBefore(DateTime.now())
                                ? dangerColor
                                : plum,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.warm = false});
  final String text;
  final bool warm;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: warm ? lime.withValues(alpha: .55) : lavender,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
    ),
  );
}
