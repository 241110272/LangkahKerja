import 'package:flutter/material.dart';
import '../models/job.dart';
import '../services/job_store.dart';
import '../services/feature_store.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import '../widgets/feature_ui.dart';
import 'applicant_detail.dart';
import 'detail.dart';
import 'messages.dart';
import 'offers.dart';
import 'talent_search.dart';
import 'moderation.dart';

class ActivityAlert {
  ActivityAlert(
    this.key,
    this.category,
    this.title,
    this.subtitle,
    this.page,
    this.at,
  );
  final String key, category, title, subtitle;
  final Widget page;
  final DateTime? at;
}

List<ActivityAlert> activityAlerts(JobStore s) {
  final f = s.features;
  final list = <ActivityAlert>[];
  if (f.user == null) return list;
  void add(
    String id,
    String category,
    String title,
    String sub,
    Widget page, [
    dynamic time,
  ]) {
    final at = DateTime.tryParse('$time')?.toLocal();
    list.add(
      ActivityAlert(
        '$id|${at?.millisecondsSinceEpoch ?? 0}',
        category,
        title,
        sub,
        page,
        at,
      ),
    );
  }

  void chat(String id, String label) {
    final n = f.unreadMessages(id);
    if (n == 0) return;
    final last = f
        .messagesForApplicant(id)
        .where(
          (m) =>
              m['senderId'] != f.user?.id &&
              m['senderRole'] != 'system' &&
              m['readAt'] == null,
        )
        .last;
    add(
      'chat:$id:${last['id']}',
      'Pesan',
      '$n pesan baru',
      label,
      RecruitmentChatPage(store: s, applicantId: id, title: label),
      last['at'],
    );
  }

  if (f.isSeeker) {
    for (final j in s.saved.values.where(
      (j) =>
          j.endingSoon &&
          !f.jobHidden(j.id) &&
          (!s.applications.containsKey(j.id) ||
              s.applications[j.id] == ApplicationStatus.planned),
    )) {
      add(
        'due:${j.id}:${j.deadline}:${j.remaining}',
        'Tenggat',
        j.deadlineText,
        '${j.title} · ${j.company}',
        JobDetail(store: s, job: j),
      );
    }
    for (final j in s.applicationJobs.values) {
      final a = s.applicantRecordFor(j.id);
      if (a != null) chat('${a['id']}', '${j.company} · ${j.title}');
      final state = s.applications[j.id];
      final follow = s.followUps[j.id];
      if (follow != null &&
          follow.isBefore(DateTime.now().add(const Duration(days: 1))) &&
          ![
            ApplicationStatus.accepted,
            ApplicationStatus.rejected,
          ].contains(state)) {
        add(
          'follow:${j.id}',
          'Agenda',
          follow.isBefore(DateTime.now())
              ? 'Tindak lanjut terlewat'
              : 'Tindak lanjut dalam 24 jam',
          '${j.title} · ${j.company}',
          JobDetail(store: s, job: j),
          follow,
        );
      }
      if (state != null) {
        add(
          'status:${j.id}:${state.name}',
          'Lamaran',
          state == ApplicationStatus.interview
              ? 'Tahap wawancara'
              : state.label,
          '${j.title} · ${j.company}',
          JobDetail(store: s, job: j),
          s.timeline[j.id]?.firstOrNull?.at,
        );
      }
    }
    for (final i in f.talentInvitesForSeeker.where(
      (i) => i['status'] == 'pending',
    )) {
      add(
        'invite:${i['id']}',
        'Lamaran',
        'Undangan melamar',
        '${i['company']} · ${i['jobTitle']}',
        TalentInvitationsPage(store: s),
        i['createdAt'],
      );
    }
  } else {
    for (final a in s.employerApplicants) {
      final id = '${a['id']}';
      chat(id, '${a['candidateName']} · ${a['jobTitle']}');
      add(
        'app:$id',
        'Lamaran',
        'Lamaran masuk',
        '${a['candidateName']} · ${a['jobTitle']}',
        ApplicantDetailPage(store: s, applicantId: id),
        a['appliedAt'],
      );
    }
    if (f.moderator) {
      for (final r in f.reviewQueue.where((r) => r['state'] == 'pending')) {
        add(
          'report:${r['id']}',
          'Moderasi',
          'Laporan ${r['kind']} baru',
          '${r['reason']}',
          ModerationPage(store: s),
          r['at'],
        );
      }
    }
  }
  for (final i in f.interviews) {
    final j = s.applicationJobs[i['jobId']];
    if (f.isSeeker && j == null) continue;
    add(
      'meet:${i['id']}:${i['status']}',
      'Wawancara',
      'Pembaruan jadwal wawancara',
      '${i['jobTitle']} · ${f.isSeeker ? i['company'] : i['candidateName']}',
      f.isSeeker
          ? JobDetail(store: s, job: j!)
          : ApplicantDetailPage(store: s, applicantId: '${i['applicantId']}'),
      i['updatedAt'],
    );
  }
  for (final o in f.offers.where((o) => o['source'] == 'in_app')) {
    add(
      'offer:${o['id']}:${o['status']}',
      'Penawaran',
      'Pembaruan penawaran kerja',
      '${o['position']} · ${f.isSeeker ? o['company'] : o['candidateName']}',
      OfferDetailPage(store: s, offerId: '${o['id']}'),
      o['updatedAt'],
    );
  }
  list.sort(
    (a, b) => (b.at?.millisecondsSinceEpoch ?? 1 << 52).compareTo(
      a.at?.millisecondsSinceEpoch ?? 1 << 52,
    ),
  );
  return list;
}

class AlertButton extends StatelessWidget {
  const AlertButton({super.key, required this.store});
  final JobStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, store.features]),
    builder: (context, _) {
      final seen = store.features.seenAlerts;
      final count = activityAlerts(
        store,
      ).where((a) => !seen.contains(a.key)).length;
      return IconButton(
        tooltip: 'Notifikasi',
        onPressed: () => pushFeature(context, AlertsPage(store: store)),
        icon: Badge.count(
          count: count,
          isLabelVisible: count > 0,
          child: const Icon(Icons.notifications_outlined),
        ),
      );
    },
  );
}

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key, required this.store});
  final JobStore store;
  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  String filter = 'Semua';
  bool unreadOnly = false;
  @override
  Widget build(BuildContext context) {
    final store = widget.store, f = store.features;
    return ListenableBuilder(
      listenable: Listenable.merge([store, f]),
      builder: (context, _) {
        final alerts = activityAlerts(store), seen = f.seenAlerts;
        final categories = {'Semua', ...alerts.map((a) => a.category)};
        final active = categories.contains(filter) ? filter : 'Semua';
        final unread = alerts.where((a) => !seen.contains(a.key));
        return FeatureScaffold(
          title: 'Notifikasi',
          children: [
            SectionHeader(
              '${unread.length} belum dibaca',
              action: unread.isEmpty
                  ? null
                  : TextButton(
                      onPressed: () => f.readAlerts(alerts.map((a) => a.key)),
                      child: const Text('Tandai semua dibaca'),
                    ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                FilterChip(
                  selected: unreadOnly,
                  label: const Text('Belum dibaca'),
                  onSelected: (v) => setState(() => unreadOnly = v),
                ),
                for (final c in categories)
                  ChoiceChip(
                    label: Text(c),
                    selected: c == active,
                    onSelected: (_) => setState(() => filter = c),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (alerts.isEmpty)
              const EmptyState(
                icon: Icons.notifications_none,
                title: 'Belum ada notifikasi',
                message: 'Pesan dan aktivitas rekrutmen tampil di sini.',
              ),
            if (unreadOnly &&
                alerts.isNotEmpty &&
                !unread.any((a) => active == 'Semua' || a.category == active))
              const EmptyState(
                icon: Icons.mark_email_read_outlined,
                title: 'Semua sudah dibaca',
                message: 'Tidak ada notifikasi belum dibaca di kategori ini.',
              ),
            for (final a in alerts.where(
              (a) =>
                  (!unreadOnly || !seen.contains(a.key)) &&
                  (active == 'Semua' || a.category == active),
            )) ...[
              AppCard(
                color: seen.contains(a.key) ? cardColor : sage,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  leading: Icon(switch (a.category) {
                    'Pesan' => Icons.chat_bubble_outline,
                    'Tenggat' => Icons.schedule,
                    'Penawaran' => Icons.request_quote_outlined,
                    'Wawancara' => Icons.date_range_outlined,
                    'Moderasi' => Icons.flag_outlined,
                    _ => Icons.work_outline,
                  }, color: pine),
                  title: Text(
                    a.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: seen.contains(a.key)
                          ? FontWeight.w600
                          : FontWeight.w800,
                    ),
                  ),
                  subtitle: Text(
                    '${a.subtitle}${a.at == null ? "" : "\n${MaterialLocalizations.of(context).formatMediumDate(a.at!)} · ${TimeOfDay.fromDateTime(a.at!).format(context)}"}',
                    style: const TextStyle(fontSize: 12, height: 1.4),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: muted,
                  ),
                  onTap: () async {
                    await f.readAlerts([a.key]);
                    if (context.mounted) await pushFeature(context, a.page);
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}
