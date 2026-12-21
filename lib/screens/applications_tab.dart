import 'statistics.dart';
import 'compare_jobs.dart';
import '../widgets/feature_ui.dart';
import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';
import 'agenda.dart';
import 'manual_application.dart';
import 'offers.dart';
import 'talent_search.dart';

class ApplicationsTab extends StatefulWidget {
  const ApplicationsTab({
    super.key,
    required this.store,
    required this.onBrowseJobs,
  });
  final JobStore store;
  final VoidCallback onBrowseJobs;

  @override
  State<ApplicationsTab> createState() => ApplicationsTabState();
}

class ApplicationsTabState extends State<ApplicationsTab> {
  final search = TextEditingController();
  bool showApplications = true;
  ApplicationStatus? status;

  JobStore get store => widget.store;

  void openSaved() => setState(() => showApplications = false);

  void openStatus(ApplicationStatus? value) => setState(() {
    showApplications = true;
    status = value;
    search.clear();
  });

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  List<Job> get _applicationJobs {
    final query = search.text.trim().toLowerCase();
    final list = store.applicationJobs.values.where((job) {
      if (status != null && store.applications[job.id] != status) return false;
      if (query.isEmpty) return true;
      return '${job.title} ${job.company} ${store.notes[job.id] ?? ''}'
          .toLowerCase()
          .contains(query);
    }).toList();
    list.sort((a, b) {
      final atA = store.timeline[a.id]?.firstOrNull?.at;
      final atB = store.timeline[b.id]?.firstOrNull?.at;
      if (atA == null && atB == null) return 0;
      if (atA == null) return 1;
      if (atB == null) return -1;
      return atB.compareTo(atA);
    });
    return list;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, store.features]),
    builder: (context, _) {
      final pendingInvites = store.features.pendingTalentInviteCount;
      final hasApplications = store.applications.isNotEmpty;
      final matching = _applicationJobs;
      final savedJobs = store.saved.values.toList().reversed.toList();
      final upcoming =
          scheduledInterviews(store, DateTime.now()).length +
          store.followUps.values
              .where((date) => date.isAfter(DateTime.now()))
              .length;
      return ListView(
        key: const PageStorageKey('lamaran-tab'),
        padding: pagePadding,
        children: [
          const PageTitle(
            'Lamaran',
            subtitle: 'Catat dan pantau proses lamaranmu di satu tempat.',
          ),
          const SizedBox(height: 16),
          if (showApplications) ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ManualApplication(store: store),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 19),
                    label: const Text('Catat lamaran'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => AgendaPage(store: store),
                    ),
                  ),
                  icon: const Icon(Icons.event_note_outlined, size: 18),
                  label: Text(upcoming > 0 ? 'Agenda ($upcoming)' : 'Agenda'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.bar_chart_rounded),
                  onPressed: () =>
                      pushFeature(context, StatisticsPage(store: store)),
                  label: const Text('Statistik'),
                ),
                TextButton.icon(
                  key: const ValueKey('open-offers'),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => OffersPage(store: store),
                    ),
                  ),
                  icon: const Icon(Icons.request_quote_outlined, size: 18),
                  label: const Text('Penawaran Kerja'),
                ),
                if (pendingInvites > 0)
                  TextButton.icon(
                    key: const ValueKey('open-invites'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => TalentInvitationsPage(store: store),
                      ),
                    ),
                    icon: const Icon(Icons.mail_outline_rounded, size: 18),
                    label: Text('Undangan Melamar ($pendingInvites)'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          AppSegmentedControl<bool>(
            key: const ValueKey('applications-saved-switch'),
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('Lamaran'),
                icon: Icon(Icons.assignment_outlined, size: 18),
              ),
              ButtonSegment(
                value: false,
                label: Text('Tersimpan'),
                icon: Icon(Icons.bookmark_outline_rounded, size: 18),
              ),
            ],
            selected: {showApplications},
            onSelectionChanged: (selection) =>
                setState(() => showApplications = selection.first),
          ),
          const SizedBox(height: 14),
          if (showApplications) ...[
            if (!hasApplications)
              EmptyState(
                icon: Icons.work_outline_rounded,
                title: 'Belum ada lamaran',
                message:
                    'Lowongan yang sedang atau sudah kamu lamar bisa dicatat di sini beserta status dan catatannya.',
                actionLabel: 'Cari lowongan',
                onAction: widget.onBrowseJobs,
              )
            else ...[
              TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Cari posisi, perusahaan, atau catatan',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          onPressed: () {
                            search.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: ChoiceChip(
                        label: const Text('Semua'),
                        selected: status == null,
                        onSelected: (_) => setState(() => status = null),
                      ),
                    ),
                    for (final item in ApplicationStatus.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          label: Text(item.label),
                          selected: status == item,
                          onSelected: (_) => setState(() => status = item),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SectionHeader('${matching.length} lamaran tercatat'),
              const SizedBox(height: 10),
              if (matching.isEmpty)
                EmptyState(
                  icon: Icons.filter_alt_off_outlined,
                  title: 'Tidak ada lamaran yang cocok',
                  message: 'Ubah filter status atau kata pencarianmu.',
                  actionLabel: 'Hapus filter',
                  onAction: () {
                    search.clear();
                    setState(() => status = null);
                  },
                )
              else
                for (final job in matching)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: JobCard(job: job, store: store, showSaved: false),
                  ),
            ],
          ] else ...[
            if (savedJobs.isEmpty)
              EmptyState(
                icon: Icons.bookmarks_outlined,
                title: 'Belum ada lowongan tersimpan',
                message:
                    'Tekan ikon simpan pada lowongan yang menarik agar mudah dibuka lagi nanti.',
                actionLabel: 'Cari lowongan',
                onAction: widget.onBrowseJobs,
              )
            else ...[
              SectionHeader('${savedJobs.length} lowongan tersimpan'),
              if (savedJobs.length == 1)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    "Simpan satu posisi lagi untuk membandingkan keduanya.",
                  ),
                ),
              if (savedJobs.length >= 2)
                OutlinedButton.icon(
                  onPressed: () =>
                      pushFeature(context, CompareJobs(store: store)),
                  icon: const Icon(Icons.compare_arrows),
                  label: const Text('Bandingkan lowongan'),
                ),
              const SizedBox(height: 10),
              for (final job in savedJobs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: JobCard(job: job, store: store),
                ),
            ],
          ],
        ],
      );
    },
  );
}
