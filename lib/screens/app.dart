import 'notifications.dart';
import 'inbox.dart';
import 'interview_simulation.dart';
import '../models/skill_match.dart';
import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/auth.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';
import 'agenda.dart';
import 'applications_tab.dart';
import 'career_tab.dart';
import 'detail.dart';
import 'forum.dart';
import 'jalur_sejahtera.dart';
import 'lowongan_tab.dart';
import 'profile_tab.dart';

class SeekerShell extends StatefulWidget {
  const SeekerShell({super.key, required this.store, required this.auth});
  final JobStore store;
  final AuthController auth;

  @override
  State<SeekerShell> createState() => _SeekerShellState();
}

class _SeekerShellState extends State<SeekerShell> {
  int tab = 0;
  final searchController = TextEditingController();
  final jobsKey = GlobalKey<LowonganTabState>();
  final applicationsKey = GlobalKey<ApplicationsTabState>();

  JobStore get store => widget.store;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void goToTab(int index) => setState(() => tab = index);

  void searchJobs(String query) {
    jobsKey.currentState?.showJobs(query.trim());
    store.rememberSearch(query);
    setState(() => tab = 1);
  }

  void openGoalJobs() {
    jobsKey.currentState?.showGoalJobs();
    setState(() => tab = 1);
  }

  void openApplications({bool saved = false, ApplicationStatus? status}) {
    setState(() => tab = 2);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = applicationsKey.currentState;
      if (state == null) return;
      if (saved) {
        state.openSaved();
      } else {
        state.openStatus(status);
      }
    });
  }

  @override
  Widget build(BuildContext context) => AppShellScaffold(
    destinations: const [
      ShellDestination(
        label: 'Beranda',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
      ),
      ShellDestination(
        label: 'Lowongan',
        icon: Icons.search_rounded,
        selectedIcon: Icons.manage_search_rounded,
      ),
      ShellDestination(
        label: 'Lamaran',
        icon: Icons.assignment_outlined,
        selectedIcon: Icons.assignment_rounded,
      ),
      ShellDestination(
        label: 'Karier',
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore_rounded,
      ),
      ShellDestination(
        label: 'Profil',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ],
    selectedIndex: tab,
    onSelect: goToTab,
    actions: [
      InboxButton(store: store),
      AlertButton(store: store),
      IconButton(
        tooltip: 'Forum Karier',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => ForumPage(store: store)),
        ),
        icon: const Icon(Icons.groups_outlined),
      ),
    ],
    body: IndexedStack(
      index: tab,
      children: [
        HomeTab(
          store: store,
          onSearch: searchJobs,
          onBrowseJobs: () => searchJobs(''),
          onRecommended: () {
            jobsKey.currentState?.showJobs('', recommended: true);
            goToTab(1);
          },
          onOpenApplications: openApplications,
          onOpenGuide: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => JalurSejahteraPage(
                store: store,
                onBrowseGoalJobs: openGoalJobs,
              ),
            ),
          ),
        ),
        LowonganTab(
          key: jobsKey,
          store: store,
          searchController: searchController,
        ),
        ApplicationsTab(
          key: applicationsKey,
          store: store,
          onBrowseJobs: () => searchJobs(''),
        ),
        CareerTab(
          store: store,
          onEvents: () {
            jobsKey.currentState?.showEvents();
            goToTab(1);
          },
          onGoalJobs: openGoalJobs,
        ),
        ProfileTab(store: store, auth: widget.auth),
      ],
    ),
  );
}

class HomeTab extends StatefulWidget {
  const HomeTab({
    super.key,
    required this.store,
    required this.onSearch,
    required this.onRecommended,
    required this.onBrowseJobs,
    required this.onOpenApplications,
    required this.onOpenGuide,
  });
  final JobStore store;
  final ValueChanged<String> onSearch;
  final VoidCallback onRecommended;
  final VoidCallback onBrowseJobs;
  final void Function({bool saved, ApplicationStatus? status})
  onOpenApplications;
  final VoidCallback onOpenGuide;

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final search = TextEditingController();
  JobStore get store => widget.store;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _submitSearch() => widget.onSearch(search.text);

  List<Job> get _latestJobs {
    final list = store.jobs.where((j) => !j.closed).toList();
    list.sort((a, b) {
      if (a.createdAt == null && b.createdAt == null) return 0;
      if (a.createdAt == null) return 1;
      if (b.createdAt == null) return -1;
      return b.createdAt!.compareTo(a.createdAt!);
    });
    return list.take(3).toList();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, store.features]),
    builder: (context, _) {
      final displayName = store.name.trim().isEmpty
          ? 'Sobat LangkahKerja'
          : store.name.trim().split(' ').first;
      final agenda =
          store.followUps.entries
              .where(
                (e) =>
                    store.applicationJobs.containsKey(e.key) &&
                    ![
                      ApplicationStatus.accepted,
                      ApplicationStatus.rejected,
                    ].contains(store.applications[e.key]),
              )
              .toList()
            ..sort((a, b) => a.value.compareTo(b.value));
      final nextAgenda = agenda
          .where((entry) => entry.value.isAfter(DateTime.now()))
          .firstOrNull;
      final overdueAgenda = agenda.reversed
          .where((entry) => !entry.value.isAfter(DateTime.now()))
          .firstOrNull;
      final interviewCount = store.applications.values
          .where((status) => status == ApplicationStatus.interview)
          .length;
      final suggestions = store.jobs
          .where(
            (j) =>
                !j.closed &&
                !store.applications.containsKey(j.id) &&
                SkillMatch(j, store.skills).matched.isNotEmpty,
          )
          .toList();
      final scores = {
        for (final j in suggestions) j.id: SkillMatch(j, store.skills).score!,
      };
      suggestions.sort((a, b) {
        final c = scores[b.id]!.compareTo(scores[a.id]!);
        return c == 0 ? (b.createdAt ?? 0).compareTo(a.createdAt ?? 0) : c;
      });
      final latest = suggestions.isEmpty
          ? _latestJobs
          : suggestions.take(3).toList();
      return RefreshIndicator(
        onRefresh: () async => store.refreshJobs(),
        child: ListView(
          key: const PageStorageKey('beranda-tab'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: pagePadding,
          children: [
            Text(
              'Hai, $displayName.',
              style: const TextStyle(
                fontSize: 13,
                color: muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            const Text(
              'Peluang untukmu',
              style: TextStyle(
                fontSize: 27,
                height: 1.2,
                letterSpacing: -.9,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('home-search'),
              controller: search,
              maxLength: 250,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _submitSearch(),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Cari posisi atau perusahaan',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: IconButton(
                  tooltip: 'Cari lowongan',
                  onPressed: _submitSearch,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                ),
              ),
            ),
            const SizedBox(height: 14),
            _NextStepCard(
              store: store,
              nextAgenda: nextAgenda,
              overdueAgenda: overdueAgenda,
              onBrowseJobs: widget.onBrowseJobs,
              onOpenGuide: widget.onOpenGuide,
              onOpenApplications: () => widget.onOpenApplications(),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _SummaryTile(
                    count: store.saved.length,
                    label: 'Tersimpan',
                    icon: Icons.bookmark_border_rounded,
                    onTap: () => widget.onOpenApplications(saved: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryTile(
                    count: store.applications.length,
                    label: 'Lamaran',
                    icon: Icons.assignment_outlined,
                    onTap: () => widget.onOpenApplications(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryTile(
                    count: interviewCount,
                    label: 'Wawancara',
                    icon: Icons.record_voice_over_outlined,
                    onTap: () => widget.onOpenApplications(
                      status: ApplicationStatus.interview,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SectionHeader(
              suggestions.isEmpty ? 'Lowongan terbaru' : 'Sesuai keahlianmu',
              action: TextButton(
                onPressed: suggestions.isEmpty
                    ? widget.onBrowseJobs
                    : widget.onRecommended,
                child: const Text('Lihat semua'),
              ),
            ),
            const SizedBox(height: 8),
            if (latest.isEmpty)
              EmptyState(
                icon: Icons.work_outline_rounded,
                title: 'Belum ada lowongan',
                message: 'Buka halaman Lowongan untuk memuat daftar lowongan.',
                actionLabel: 'Buka Lowongan',
                onAction: widget.onBrowseJobs,
              )
            else
              for (final job in latest)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: JobCard(job: job, store: store, compact: true),
                ),
          ],
        ),
      );
    },
  );
}

class _NextStepCard extends StatelessWidget {
  const _NextStepCard({
    required this.store,
    required this.nextAgenda,
    required this.overdueAgenda,
    required this.onBrowseJobs,
    required this.onOpenGuide,
    required this.onOpenApplications,
  });
  final JobStore store;
  final MapEntry<String, DateTime>? nextAgenda;
  final MapEntry<String, DateTime>? overdueAgenda;
  final VoidCallback onBrowseJobs;
  final VoidCallback onOpenGuide;
  final VoidCallback onOpenApplications;

  @override
  Widget build(BuildContext context) {
    String title;
    String message;
    String actionLabel;
    VoidCallback action;
    IconData icon;
    final interview = store.applicationJobs.values
        .where((j) => store.applications[j.id] == ApplicationStatus.interview)
        .firstOrNull;
    final entry = nextAgenda ?? overdueAgenda;
    final job = entry == null ? null : store.applicationJobs[entry.key];
    final appointment = scheduledInterviews(store, DateTime.now()).firstOrNull;
    final scheduled = appointment == null
        ? null
        : DateTime.parse(appointment['chosenStart']).toLocal();
    if (appointment != null &&
        scheduled != null &&
        (nextAgenda == null || scheduled.isBefore(nextAgenda!.value))) {
      title = 'Wawancara berikutnya';
      icon = Icons.event_available;
      message =
          '${appointment['jobTitle']}\n${formatDateTime(context, scheduled)}';
      actionLabel = 'Lihat agenda';
      action = () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => AgendaPage(store: store)),
      );
    } else if (entry != null && job != null) {
      final overdue = !entry.value.isAfter(DateTime.now());
      icon = overdue
          ? Icons.notifications_active_outlined
          : Icons.event_outlined;
      title = overdue ? 'Agenda sudah lewat' : 'Agenda berikutnya';
      message = '${job.title}\n${formatDateTime(context, entry.value)}';
      actionLabel = 'Buka lamaran';
      action = () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => JobDetail(job: job, store: store),
        ),
      );
    } else if (interview != null) {
      icon = Icons.record_voice_over_outlined;
      title = 'Siapkan wawancaramu';
      message = '${interview.title}\n${interview.company}';
      actionLabel = 'Mulai simulasi';
      action = () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => InterviewSimulationPage(store: store, job: interview),
        ),
      );
    } else if (store.applications.isEmpty) {
      icon = Icons.travel_explore_rounded;
      title = 'Langkah berikutnya';
      message = 'Cari lowongan yang cocok lalu catat lamaranmu.';
      actionLabel = 'Cari lowongan';
      action = onBrowseJobs;
    } else {
      icon = Icons.checklist_rounded;
      title = 'Langkah berikutnya';
      message = 'Pantau target atau perbarui catatan lamaranmu.';
      actionLabel = 'Buka Jalur Sejahtera';
      action = onOpenGuide;
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [pine, pineDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: honey, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: const TextStyle(color: sage, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: action,
            icon: const Icon(Icons.arrow_forward_rounded, size: 17),
            iconAlignment: IconAlignment.end,
            style: FilledButton.styleFrom(
              backgroundColor: honey,
              foregroundColor: pineDark,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              minimumSize: const Size(44, 40),
            ),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.count,
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final int count;
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 13),
    onTap: onTap,
    child: Column(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: sage,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: pine),
        ),
        const SizedBox(height: 8),
        Text(
          '$count',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, color: muted),
        ),
      ],
    ),
  );
}
