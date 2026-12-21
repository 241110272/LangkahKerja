import 'package:flutter/material.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/ui.dart';
import 'messages.dart';

typedef Conversation = ({
  String id,
  String name,
  String job,
  String preview,
  DateTime? at,
  int unread,
});
List<Conversation> conversations(JobStore store) {
  final f = store.features;
  final rows = <Conversation>[];
  void add(String id, String name, String job) {
    final messages = f.messagesForApplicant(id);
    final last = messages.lastOrNull;
    final body = last?['text']?.toString().trim() ?? '';
    rows.add((
      id: id,
      name: name,
      job: job,
      preview: last == null
          ? 'Mulai percakapan'
          : body.isEmpty
          ? 'Lampiran'
          : body,
      at: DateTime.tryParse('${last?['at']}')?.toLocal(),
      unread: f.unreadMessages(id),
    ));
  }

  if (f.isSeeker) {
    for (final job in store.applicationJobs.values) {
      final a = store.applicantRecordFor(job.id);
      if (a != null) add('${a['id']}', job.company, job.title);
    }
  } else if (f.isEmployer) {
    for (final a in store.employerApplicants.where(
      (a) => '${a['applicantUserId'] ?? ''}'.isNotEmpty,
    )) {
      add('${a['id']}', '${a['candidateName']}', '${a['jobTitle']}');
    }
  }
  rows.sort(
    (a, b) => (b.at?.millisecondsSinceEpoch ?? 0).compareTo(
      a.at?.millisecondsSinceEpoch ?? 0,
    ),
  );
  return rows;
}

class InboxButton extends StatelessWidget {
  const InboxButton({super.key, required this.store});
  final JobStore store;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, store.features]),
    builder: (context, _) {
      final n = conversations(store).fold(0, (total, c) => total + c.unread);
      return IconButton(
        tooltip: 'Kotak masuk',
        icon: Badge.count(
          count: n,
          isLabelVisible: n > 0,
          child: const Icon(Icons.chat_bubble_outline_rounded),
        ),
        onPressed: () => pushFeature(context, InboxPage(store: store)),
      );
    },
  );
}

class InboxPage extends StatefulWidget {
  const InboxPage({super.key, required this.store});
  final JobStore store;
  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> {
  final _search = TextEditingController();
  bool onlyUnread = false;
  String query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    return ListenableBuilder(
      listenable: Listenable.merge([s, s.features]),
      builder: (context, _) {
        final all = conversations(s);
        final rows = all
            .where(
              (c) =>
                  (!onlyUnread || c.unread > 0) &&
                  '${c.name} ${c.job}'.toLowerCase().contains(query),
            )
            .toList();
        return FeatureScaffold(
          title: 'Kotak masuk',
          children: [
            if (all.isEmpty)
              const EmptyState(
                icon: Icons.chat_bubble_outline,
                title: 'Belum ada percakapan',
                message:
                    'Percakapan tersedia setelah lamaran dikirim melalui LangkahKerja.',
              )
            else ...[
              TextField(
                controller: _search,
                decoration: InputDecoration(
                  hintText: 'Cari nama atau posisi',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            _search.clear();
                            setState(() => query = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                ),
                onChanged: (v) =>
                    setState(() => query = v.trim().toLowerCase()),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final unread in [false, true])
                    ChoiceChip(
                      selected: onlyUnread == unread,
                      label: Text(unread ? 'Belum dibaca' : 'Semua'),
                      onSelected: (_) => setState(() => onlyUnread = unread),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (rows.isEmpty)
                EmptyState(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: query.isEmpty
                      ? 'Semua pesan sudah dibaca'
                      : 'Tidak ada percakapan yang cocok',
                  message: query.isEmpty
                      ? 'Pilih Semua untuk melihat percakapan sebelumnya.'
                      : 'Coba kata kunci lain.',
                ),
              for (final row in rows) ...[
                AppCard(
                  onTap: () => pushFeature(
                    context,
                    RecruitmentChatPage(
                      store: s,
                      applicantId: row.id,
                      title: row.name,
                      subtitle: row.job,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              row.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: pine,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          if (row.unread > 0) Badge.count(count: row.unread),
                        ],
                      ),
                      Text(
                        row.job,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        row.preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted),
                      ),
                      if (row.at != null)
                        Text(
                          '${MaterialLocalizations.of(context).formatMediumDate(row.at!)} · ${TimeOfDay.fromDateTime(row.at!).format(context)}',
                          style: const TextStyle(color: muted, fontSize: 11),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ],
        );
      },
    );
  }
}
