import 'notifications.dart';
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
import 'career_guide.dart';
import 'detail.dart';
import 'forum.dart';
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
  final applicationsKey = GlobalKey<ApplicationsTabState>();

  JobStore get store => widget.store;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void goToTab(int index) => setState(() => tab = index);

  void searchJobs(String query) {
    searchController.text = query.trim();
    store.rememberSearch(query);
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
      AlertButton(store: store),
      IconButton(
        tooltip: 'Forum Karier',
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => ForumPage(store: store)),
        ),
        icon: const Icon(Icons.forum_outlined),
      ),
    ],
    body: IndexedStack(
      index: tab,
      children: [
        HomeTab(
          store: store,
          onSearch: searchJobs,
          onBrowseJobs: () => goToTab(1),
          onOpenApplications: openApplications,
          onOpenGuide: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => CareerGuide(store: store)),
          ),
        ),
        LowonganTab(store: store, searchController: searchController),
        ApplicationsTab(
          key: applicationsKey,
          store: store,
          onBrowseJobs: () => goToTab(1),
        ),
        CareerTab(store: store),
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
    required this.onBrowseJobs,
    required this.onOpenApplications,
    required this.onOpenGuide,
  });
  final JobStore store;
  final ValueChanged<String> onSearch;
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
    listenable: store,
    builder: (context, _) {
      final displayName = store.name.trim().isEmpty
          ? 'Sobat LangkahKerja'
          : store.name.trim().split(' ').first;
      final agenda = store.followUps.entries.toList()
        ..sort((a, b) => a.value.compareTo(b.value));
      final nextAgenda = agenda
          .where((entry) => entry.value.isAfter(DateTime.now()))
          .firstOrNull;
      final overdueAgenda = agenda
          .where((entry) => !entry.value.isAfter(DateTime.now()))
          .firstOrNull;
      final interviewCount = store.applications.values
          .where((status) => status == ApplicationStatus.interview)
          .length;
      final latest = _latestJobs;
      return RefreshIndicator(
        onRefresh: () async => store.refreshJobs(),
        child: ListView(
          key: const PageStorageKey('beranda-tab'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Text(
              'Hai, $displayName.',
              style: const TextStyle(
                fontSize: 13,
                color: muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Mau melangkah\nke mana hari ini?',
              style: TextStyle(
                fontSize: 31,
                height: 1.08,
                letterSpacing: -1.4,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 16),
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
                    label: 'Dilamar',
                    icon: Icons.assignment_outlined,
                    onTap: () => widget.onOpenApplications(),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SummaryTile(
                    count: interviewCount,
                    label: 'Interview',
                    icon: Icons.forum_outlined,
                    onTap: () => widget.onOpenApplications(
                      status: ApplicationStatus.interview,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SectionHeader(
              'Lowongan terbaru',
              subtitle: 'Lowongan terbaru dari perusahaan di LangkahKerja.',
              action: TextButton(
                onPressed: widget.onBrowseJobs,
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
    final entry = nextAgenda ?? overdueAgenda;
    final job = entry == null ? null : store.applicationJobs[entry.key];
    if (entry != null && job != null) {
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
    } else if (store.applications.isEmpty) {
      icon = Icons.travel_explore_rounded;
      title = 'Langkah berikutnya';
      message =
          'Cari lowongan yang cocok, simpan yang menarik, lalu catat lamaranmu.';
      actionLabel = 'Cari lowongan';
      action = onBrowseJobs;
    } else {
      icon = Icons.checklist_rounded;
      title = 'Langkah berikutnya';
      message = 'Lihat progres persiapan atau perbarui catatan lamaranmu.';
      actionLabel = 'Lihat progres persiapan';
      action = onOpenGuide;
    }
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [plum, Color(0xFF1D5145)],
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
                child: Icon(icon, color: lime, size: 19),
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
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: action,
            style: TextButton.styleFrom(
              foregroundColor: lime,
              padding: EdgeInsets.zero,
              minimumSize: const Size(44, 40),
            ),
            child: Text(actionLabel),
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
        Icon(icon, size: 20, color: plum),
        const SizedBox(height: 5),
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
