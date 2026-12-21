import 'notifications.dart';
import 'inbox.dart';
import '../services/feature_store.dart';
import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/auth.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';
import 'applicant_detail.dart';
import 'assessments.dart';
import 'detail.dart';
import 'events.dart';
import 'forum.dart';
import 'job_form.dart';
import 'talent_search.dart';

class EmployerShell extends StatefulWidget {
  const EmployerShell({super.key, required this.store, required this.auth});
  final JobStore store;
  final AuthController auth;

  @override
  State<EmployerShell> createState() => _EmployerShellState();
}

class _EmployerShellState extends State<EmployerShell> {
  int tab = 0;
  final applicantsKey = GlobalKey<ApplicantsTabState>();

  JobStore get store => widget.store;

  void goToTab(int index) => setState(() => tab = index);

  Future<void> openJobForm({Job? job}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => JobFormPage(store: store, job: job),
      ),
    );
    if (saved == true && mounted) {
      showSnack(
        context,
        job == null ? 'Lowongan diterbitkan.' : 'Perubahan lowongan disimpan.',
      );
    }
  }

  void showApplicantsFor(String jobId) {
    setState(() => tab = 1);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => applicantsKey.currentState?.showForJob(jobId),
    );
  }

  @override
  Widget build(BuildContext context) => AppShellScaffold(
    destinations: const [
      ShellDestination(
        label: 'Lowongan',
        icon: Icons.work_outline_rounded,
        selectedIcon: Icons.work_rounded,
      ),
      ShellDestination(
        label: 'Pelamar',
        icon: Icons.people_outline_rounded,
        selectedIcon: Icons.people_rounded,
      ),
      ShellDestination(
        label: 'Profil',
        icon: Icons.business_outlined,
        selectedIcon: Icons.business_rounded,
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
        EmployerJobsTab(
          store: store,
          onPostJob: openJobForm,
          onEditJob: (job) => openJobForm(job: job),
          onViewApplicants: showApplicantsFor,
        ),
        ApplicantsTab(key: applicantsKey, store: store, onPostJob: openJobForm),
        EmployerProfileTab(store: store, auth: widget.auth),
      ],
    ),
  );
}

class EmployerJobsTab extends StatelessWidget {
  const EmployerJobsTab({
    super.key,
    required this.store,
    required this.onPostJob,
    required this.onEditJob,
    required this.onViewApplicants,
  });
  final JobStore store;
  final VoidCallback onPostJob;
  final ValueChanged<Job> onEditJob;
  final ValueChanged<String> onViewApplicants;

  Future<void> _delete(BuildContext context, Job job) async {
    final count = store.employerApplicants
        .where((item) => item['jobId'] == job.id)
        .length;
    final yes = await confirmAction(
      context,
      title: 'Hapus lowongan?',
      message:
          'Lowongan "${job.title}" akan dihapus dari daftar Lowongan${count > 0 ? ' beserta $count catatan pelamarnya' : ''}.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (yes != true) return;
    await store.deleteEmployerJob(job.id);
    if (context.mounted) showSnack(context, 'Lowongan dihapus.');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final jobs = store.employerJobs.values.toList();
      final hidden = jobs
          .where((j) => store.features.jobHidden(j.id))
          .map((j) => j.id)
          .toSet();
      return ListView(
        key: const PageStorageKey('employer-jobs-tab'),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          const PageTitle(
            'Lowongan',
            subtitle: 'Kelola lowongan yang kamu pasang untuk pencari kerja.',
          ),
          const SizedBox(height: 16),
          ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onPostJob,
                icon: const Icon(Icons.add_rounded, size: 19),
                label: const Text('Pasang lowongan'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const ValueKey('employer-events'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('Acara Rekrutmen')),
                      body: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                        child: EmployerEventsView(store: store),
                      ),
                    ),
                  ),
                ),
                icon: const Icon(Icons.event_outlined, size: 18),
                label: const Text('Acara Rekrutmen'),
              ),
            ),
            const SizedBox(height: 18),
            if (jobs.isNotEmpty)
              SectionHeader(
                '${jobs.where((j) => !j.closed && !hidden.contains(j.id)).length} aktif · ${jobs.where((j) => j.closed && !hidden.contains(j.id)).length} ditutup${hidden.isEmpty ? "" : " · ${hidden.length} dinonaktifkan"}',
              ),
            const SizedBox(height: 10),
          ],
          if (jobs.isEmpty)
            EmptyState(
              icon: Icons.post_add_rounded,
              title: 'Belum ada lowongan',
              message:
                  'Pasang lowongan pertama agar pencari kerja di LangkahKerja bisa menemukannya.',
            )
          else
            for (final job in jobs.reversed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _EmployerJobCard(
                  hidden: hidden.contains(job.id),
                  job: job,
                  applicantCount: store.employerApplicants
                      .where((item) => item['jobId'] == job.id)
                      .length,
                  onViewApplicants: () => onViewApplicants(job.id),
                  onPreview: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          JobDetail(job: job, store: store, preview: true),
                    ),
                  ),
                  onEdit: () => onEditJob(job),
                  onDelete: () => _delete(context, job),
                  onAssessment: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          AssessmentBuilderPage(store: store, job: job),
                    ),
                  ),
                ),
              ),
        ],
      );
    },
  );
}

class _EmployerJobCard extends StatelessWidget {
  final bool hidden;
  const _EmployerJobCard({
    required this.hidden,
    required this.job,
    required this.applicantCount,
    required this.onViewApplicants,
    required this.onPreview,
    required this.onEdit,
    required this.onDelete,
    required this.onAssessment,
  });
  final Job job;
  final int applicantCount;
  final VoidCallback onViewApplicants;
  final VoidCallback onPreview;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onAssessment;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CompanyMark(job.company, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    job.displayLocation,
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(
              hidden
                  ? 'Nonaktif'
                  : job.deadline != null
                  ? job.deadlineText
                  : job.demo
                  ? 'Contoh'
                  : 'Aktif',
              tone: hidden || job.closed
                  ? BadgeTone.danger
                  : job.endingSoon || job.demo
                  ? BadgeTone.honey
                  : BadgeTone.success,
            ),
          ],
        ),
        if (job.salary != null) ...[
          const SizedBox(height: 10),
          Text(
            job.salary!,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: plum,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (job.jobTypes.isNotEmpty) Pill(job.jobTypes.first),
            ...job.tags.take(3).map((tag) => Pill(tag)),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 4),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: onViewApplicants,
              icon: const Icon(Icons.people_alt_outlined, size: 17),
              label: Text('Pelamar ($applicantCount)'),
            ),
            TextButton(onPressed: onPreview, child: const Text('Pratinjau')),
            PopupMenuButton<String>(
              tooltip: 'Kelola lowongan',
              onSelected: (v) => {
                'edit': onEdit,
                'test': onAssessment,
                'delete': onDelete,
              }[v]?.call(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Ubah lowongan')),
                PopupMenuItem(value: 'test', child: Text('Atur tes seleksi')),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    'Hapus lowongan',
                    style: TextStyle(color: dangerColor),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}

class ApplicantsTab extends StatefulWidget {
  const ApplicantsTab({
    super.key,
    required this.store,
    required this.onPostJob,
  });
  final JobStore store;
  final VoidCallback onPostJob;

  @override
  State<ApplicantsTab> createState() => ApplicantsTabState();
}

class ApplicantsTabState extends State<ApplicantsTab> {
  final search = TextEditingController();
  String selectedJob = 'all';
  String selectedStatus = 'all';

  JobStore get store => widget.store;

  void showForJob(String jobId) => setState(() {
    selectedJob = store.employerJobs.containsKey(jobId) ? jobId : 'all';
    selectedStatus = 'all';
    search.clear();
  });

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _openApplicantSheet(String initialJobId) async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ApplicantSheet(store: store, initialJobId: initialJobId),
    );
    if (added == true && mounted) showSnack(context, 'Pelamar ditambahkan.');
  }

  Future<void> _changeStatus(Map<String, dynamic> applicant) async {
    final name = '${applicant['candidateName'] ?? 'Pelamar'}';
    final current = '${applicant['status'] ?? 'Ditinjau'}';
    const statuses = ['Ditinjau', 'Tes', 'Wawancara', 'Diterima', 'Ditolak'];
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ubah status $name',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              for (final status in statuses)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    current == status
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    color: current == status ? plum : muted,
                  ),
                  title: Text(status),
                  onTap: () async {
                    await store.updateApplicantStatus(applicant['id'], status);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      showSnack(context, 'Status pelamar diperbarui.');
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteApplicant(Map<String, dynamic> applicant) async {
    final name = '${applicant['candidateName'] ?? 'Pelamar'}';
    final yes = await confirmAction(
      context,
      title: 'Hapus pelamar?',
      message: 'Catatan pelamar "$name" akan dihapus dari daftar.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (yes != true) return;
    await store.deleteEmployerApplicant(applicant['id']);
    if (mounted) showSnack(context, 'Pelamar dihapus.');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final jobs = store.employerJobs;
      final hasJobs = jobs.isNotEmpty;
      final effectiveJob = selectedJob == 'all' || jobs.containsKey(selectedJob)
          ? selectedJob
          : 'all';
      final query = search.text.trim().toLowerCase();
      final applicants = store.employerApplicants.where((item) {
        if (effectiveJob != 'all' && item['jobId'] != effectiveJob) {
          return false;
        }
        if (selectedStatus != 'all' && item['status'] != selectedStatus) {
          return false;
        }
        if (query.isEmpty) return true;
        return '${item['candidateName']} ${item['candidateEmail']} ${item['candidatePhone']} ${item['notes']} ${item['jobTitle']}'
            .toLowerCase()
            .contains(query);
      }).toList();
      final total = store.employerApplicants.length;
      final filtering =
          effectiveJob != 'all' || selectedStatus != 'all' || query.isNotEmpty;
      return ListView(
        key: const PageStorageKey('employer-applicants-tab'),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          PageTitle(
            'Pelamar',
            subtitle:
                'Catat pelamar yang masuk lewat lowongan atau kontak perusahaan.',
            trailing: hasJobs && total > 0
                ? FilledButton.icon(
                    onPressed: () => _openApplicantSheet(effectiveJob),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Tambah'),
                  )
                : null,
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('open-talent-search'),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => TalentSearchPage(store: store),
                ),
              ),
              icon: const Icon(Icons.person_search_outlined, size: 18),
              label: const Text('Cari Kandidat'),
            ),
          ),
          const SizedBox(height: 14),
          if (!hasJobs)
            EmptyState(
              icon: Icons.people_outline_rounded,
              title: 'Belum ada pelamar',
              message:
                  'Pasang lowongan terlebih dahulu, lalu catat pelamar yang mengirim lamaran lewat tautan atau email lowonganmu.',
              actionLabel: 'Pasang lowongan',
              onAction: widget.onPostJob,
            )
          else ...[
            if (total == 0)
              EmptyState(
                icon: Icons.people_outline_rounded,
                title: 'Belum ada pelamar',
                message:
                    'Catat pelamar yang mengirim lamaran lewat tautan atau email lowonganmu agar mudah dipantau.',
                actionLabel: 'Tambah pelamar',
                onAction: () => _openApplicantSheet(effectiveJob),
              )
            else ...[
              TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Cari nama, kontak, atau catatan',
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
              if (jobs.length > 1) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey('applicant-job-$effectiveJob'),
                  initialValue: effectiveJob,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Lowongan',
                    prefixIcon: Icon(Icons.work_outline_rounded),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: 'all',
                      child: Text('Semua lowongan'),
                    ),
                    ...jobs.values.map(
                      (job) => DropdownMenuItem(
                        value: job.id,
                        child: Text(
                          job.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => selectedJob = value!),
                ),
                const SizedBox(height: 10),
              ],
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final status in const [
                      'all',
                      'Ditinjau',
                      'Tes',
                      'Wawancara',
                      'Diterima',
                      'Ditolak',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          label: Text(status == 'all' ? 'Semua' : status),
                          selected: selectedStatus == status,
                          onSelected: (_) =>
                              setState(() => selectedStatus = status),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              SectionHeader('${applicants.length} pelamar'),
              const SizedBox(height: 10),
              if (applicants.isEmpty)
                EmptyState(
                  icon: Icons.filter_alt_off_outlined,
                  title: 'Tidak ada pelamar yang cocok',
                  message: 'Ubah filter lowongan, status, atau kata pencarian.',
                  actionLabel: 'Hapus filter',
                  onAction: () => setState(() {
                    selectedJob = 'all';
                    selectedStatus = 'all';
                    search.clear();
                  }),
                )
              else
                for (final applicant in applicants)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ApplicantCard(
                      applicant: applicant,
                      onChangeStatus: () => _changeStatus(applicant),
                      onDelete: () => _deleteApplicant(applicant),
                      onOpen: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ApplicantDetailPage(
                            store: store,
                            applicantId: '${applicant['id']}',
                          ),
                        ),
                      ),
                    ),
                  ),
              if (filtering && applicants.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    'Filter diterapkan pada daftar pelamar.',
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                ),
            ],
          ],
        ],
      );
    },
  );
}

class _ApplicantCard extends StatelessWidget {
  const _ApplicantCard({
    required this.applicant,
    required this.onChangeStatus,
    required this.onDelete,
    required this.onOpen,
  });
  final Map<String, dynamic> applicant;
  final VoidCallback onChangeStatus;
  final VoidCallback onDelete;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final name = '${applicant['candidateName'] ?? 'Pelamar'}';
    final status = '${applicant['status'] ?? 'Ditinjau'}';
    final email = '${applicant['candidateEmail'] ?? ''}'.trim();
    final phone = '${applicant['candidatePhone'] ?? ''}'.trim();
    final notes = '${applicant['notes'] ?? ''}'.trim();
    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: lavender,
                foregroundColor: plum,
                child: Text(
                  name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${applicant['jobTitle'] ?? 'Posisi umum'}',
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status),
            ],
          ),
          if (email.isNotEmpty || phone.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                if (email.isNotEmpty)
                  _ContactLine(icon: Icons.mail_outline_rounded, text: email),
                if (phone.isNotEmpty)
                  _ContactLine(icon: Icons.phone_outlined, text: phone),
              ],
            ),
          ],
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: canvas,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                notes,
                style: const TextStyle(fontSize: 12, height: 1.5),
              ),
            ),
          ],
          const SizedBox(height: 10),
          const Divider(),
          Row(
            children: [
              TextButton.icon(
                onPressed: onOpen,
                icon: const Icon(Icons.person_search_outlined, size: 18),
                label: const Text('Tinjau'),
              ),
              const SizedBox(width: 4),
              TextButton.icon(
                onPressed: onChangeStatus,
                icon: const Icon(Icons.edit_note_rounded, size: 18),
                label: const Text('Ubah status'),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Hapus pelamar',
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: dangerColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContactLine extends StatelessWidget {
  const _ContactLine({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 15, color: muted),
      const SizedBox(width: 5),
      Text(text, style: const TextStyle(fontSize: 12, color: muted)),
    ],
  );
}

class _ApplicantSheet extends StatefulWidget {
  const _ApplicantSheet({required this.store, required this.initialJobId});
  final JobStore store;
  final String initialJobId;

  @override
  State<_ApplicantSheet> createState() => _ApplicantSheetState();
}

class _ApplicantSheetState extends State<_ApplicantSheet> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final notes = TextEditingController();
  late String selectedJobId;
  String status = 'Ditinjau';
  String? contactError;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    final jobs = widget.store.employerJobs;
    selectedJobId = jobs.containsKey(widget.initialJobId)
        ? widget.initialJobId
        : jobs.keys.first;
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!formKey.currentState!.validate() || busy) return;
    final cleanEmail = email.text.trim();
    final cleanPhone = phone.text.trim();
    if (cleanEmail.isEmpty && cleanPhone.isEmpty) {
      setState(() => contactError = 'Isi email atau nomor WhatsApp.');
      return;
    }
    setState(() {
      busy = true;
      contactError = null;
    });
    final jobs = widget.store.employerJobs;
    final job = jobs[selectedJobId];
    await widget.store.addEmployerApplicant({
      'id': 'cand-${DateTime.now().microsecondsSinceEpoch}',
      'jobId': selectedJobId,
      'jobTitle': job?.title ?? 'Posisi umum',
      'candidateName': name.text.trim(),
      'candidateEmail': cleanEmail,
      'candidatePhone': cleanPhone,
      'status': status,
      'appliedAt': DateTime.now().toIso8601String(),
      'notes': notes.text.trim(),
    });
    if (!mounted) return;
    if (widget.store.storageError != null) {
      setState(() => busy = false);
      showSnack(context, widget.store.storageError!);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final jobs = widget.store.employerJobs.values.toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Tambah pelamar',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Catat pelamar yang melamar lewat tautan atau email lowongan.',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedJobId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Lowongan',
                    prefixIcon: Icon(Icons.work_outline_rounded),
                  ),
                  items: jobs
                      .map(
                        (job) => DropdownMenuItem(
                          value: job.id,
                          child: Text(
                            job.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => selectedJobId = value!,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const ValueKey('applicant-name'),
                  controller: name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama lengkap',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (value) => value?.trim().isNotEmpty == true
                      ? null
                      : 'Isi nama pelamar.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (contactError != null) {
                      setState(() => contactError = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Email (opsional)',
                    prefixIcon: const Icon(Icons.mail_outline_rounded),
                    errorText: contactError,
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    return text.isEmpty || isValidEmail(text)
                        ? null
                        : 'Masukkan email yang valid.';
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) {
                    if (contactError != null) {
                      setState(() => contactError = null);
                    }
                  },
                  decoration: const InputDecoration(
                    labelText: 'Nomor WhatsApp (opsional)',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Status awal',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in const [
                      'Ditinjau',
                      'Wawancara',
                      'Diterima',
                      'Ditolak',
                    ])
                      ChoiceChip(
                        label: Text(option),
                        selected: status == option,
                        onSelected: (selected) {
                          if (selected) setState(() => status = option);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notes,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    hintText: 'Contoh: portofolio bagus, jadwalkan wawancara.',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  key: const ValueKey('applicant-submit'),
                  onPressed: busy ? null : _submit,
                  child: Text(busy ? 'Menyimpan...' : 'Simpan pelamar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EmployerProfileTab extends StatefulWidget {
  const EmployerProfileTab({
    super.key,
    required this.store,
    required this.auth,
  });
  final JobStore store;
  final AuthController auth;

  @override
  State<EmployerProfileTab> createState() => _EmployerProfileTabState();
}

class _EmployerProfileTabState extends State<EmployerProfileTab> {
  final formKey = GlobalKey<FormState>();
  late final companyName = TextEditingController(
    text: widget.store.companyProfile['name'] ?? widget.store.name,
  );
  late final industry = TextEditingController(
    text: widget.store.companyProfile['industry'] ?? '',
  );
  late final city = TextEditingController(
    text: widget.store.companyProfile['city'] ?? '',
  );
  late final address = TextEditingController(
    text: widget.store.companyProfile['address'] ?? '',
  );
  late final website = TextEditingController(
    text: widget.store.companyProfile['website'] ?? '',
  );
  late final contactEmail = TextEditingController(
    text: widget.store.companyProfile['email'] ?? widget.auth.user?.email ?? '',
  );
  late final about = TextEditingController(
    text: widget.store.companyProfile['about'] ?? '',
  );
  bool saving = false;

  JobStore get store => widget.store;

  @override
  void dispose() {
    for (final controller in [
      companyName,
      industry,
      city,
      address,
      website,
      contactEmail,
      about,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate() || saving) return;
    setState(() => saving = true);
    await store.saveCompanyProfile({
      'name': companyName.text.trim(),
      'industry': industry.text.trim(),
      'city': city.text.trim(),
      'address': address.text.trim(),
      'website': website.text.trim(),
      'email': contactEmail.text.trim(),
      'about': about.text.trim(),
    });
    if (!mounted) return;
    setState(() => saving = false);
    showSnack(context, store.storageError ?? 'Profil perusahaan disimpan.');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => ListView(
      key: const PageStorageKey('employer-profile-tab'),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        const PageTitle(
          'Profil',
          subtitle: 'Informasi perusahaan yang dipakai saat memasang lowongan.',
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: lavender,
                child: Text(
                  (store.name.isNotEmpty
                          ? store.name
                          : widget.auth.user?.name ?? '?')
                      .characters
                      .first
                      .toUpperCase(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: plum,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.companyProfile['name']?.isNotEmpty == true
                          ? store.companyProfile['name']!
                          : (widget.auth.user?.name ?? 'Perusahaan'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.auth.user?.email ?? '',
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                    const SizedBox(height: 8),
                    const StatusBadge('Perusahaan', tone: BadgeTone.neutral),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        const SectionHeader(
          'Profil perusahaan',
          subtitle:
              'Nama perusahaan otomatis terisi saat kamu memasang lowongan.',
        ),
        const SizedBox(height: 10),
        AppCard(
          child: Form(
            key: formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: companyName,
                  maxLength: 150,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama perusahaan',
                    prefixIcon: Icon(Icons.business_outlined),
                  ),
                  validator: (value) => value?.trim().isNotEmpty == true
                      ? null
                      : 'Isi nama perusahaan.',
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: industry,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Bidang atau industri',
                    hintText: 'Contoh: Teknologi, Retail, Pendidikan',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: city,
                  maxLength: 100,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Kota kantor',
                    hintText: 'Contoh: Bandung, Jawa Barat',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: address,
                  maxLength: 300,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Alamat perusahaan',
                    hintText: 'Dipakai pada surat lamaran pelamar',
                    prefixIcon: Icon(Icons.apartment_outlined),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: website,
                  keyboardType: TextInputType.url,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    labelText: 'Situs web (opsional)',
                    hintText: 'https://perusahaan.id',
                    prefixIcon: Icon(Icons.language_rounded),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    return text.isEmpty || safeExternalUri(text) != null
                        ? null
                        : 'Gunakan tautan HTTPS yang valid.';
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: contactEmail,
                  keyboardType: TextInputType.emailAddress,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: 'Email rekrutmen (opsional)',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    return text.isEmpty || isValidEmail(text)
                        ? null
                        : 'Masukkan email yang valid.';
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: about,
                  minLines: 3,
                  maxLines: 6,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Tentang perusahaan (opsional)',
                    hintText:
                        'Ceritakan singkat kegiatan dan budaya perusahaan.',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: saving ? null : _save,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      saving ? 'Menyimpan...' : 'Simpan profil perusahaan',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        const SectionHeader('Bantuan & privasi'),
        const SizedBox(height: 10),
        const SupportTiles(),
        const SizedBox(height: 22),
        AccountActions(auth: widget.auth),
      ],
    ),
  );
}
