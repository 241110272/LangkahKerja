import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/feature_store.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';
import 'detail.dart';

class TalentCardPage extends StatefulWidget {
  const TalentCardPage({super.key, required this.store});
  final JobStore store;

  @override
  State<TalentCardPage> createState() => _TalentCardPageState();
}

class _TalentCardPageState extends State<TalentCardPage> {
  final form = GlobalKey<FormState>();
  final headline = TextEditingController();
  final summary = TextEditingController();
  final skills = TextEditingController();
  final roles = TextEditingController();
  final locations = TextEditingController();
  final links = TextEditingController();
  final Set<String> modes = {};
  String availability = 'Segera';
  bool visible = false;
  bool loaded = false;
  bool busy = false;
  bool dirty = false;

  JobStore get store => widget.store;
  dynamic get features => store.features;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loaded) return;
    loaded = true;
    final card = features.myTalentCard as Map<String, dynamic>?;
    if (card != null) {
      headline.text = '${card['headline'] ?? ''}';
      summary.text = '${card['summary'] ?? ''}';
      skills.text = (card['skills'] as List? ?? const []).join(', ');
      roles.text = (card['roles'] as List? ?? const []).join(', ');
      locations.text = (card['locations'] as List? ?? const []).join(', ');
      links.text = (card['links'] as List? ?? const []).join('\n');
      modes.addAll((card['modes'] as List? ?? const []).whereType<String>());
      availability = '${card['availability'] ?? 'Segera'}';
      visible = card['visible'] == true;
    } else {
      skills.text = store.skills;
      summary.text = store.summary;
      if (store.location.trim().isNotEmpty) {
        locations.text = store.location.trim();
      }
    }
  }

  @override
  void dispose() {
    for (final c in [headline, summary, skills, roles, locations, links]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _split(String value) => value
      .split(RegExp(r'[,\n]'))
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  Future<void> _save() async {
    if (!form.currentState!.validate() || busy) return;
    final rawLinks = links.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    for (final link in rawLinks) {
      if (safeExternalUri(link) == null) {
        showSnack(
          context,
          'Tautan portofolio harus diawali https:// dan valid.',
        );
        return;
      }
    }
    if (visible && (skills.text.trim().isEmpty || roles.text.trim().isEmpty)) {
      showSnack(
        context,
        'Isi minimal satu keterampilan dan satu peran yang dicari sebelum menampilkan kartu.',
      );
      return;
    }
    setState(() => busy = true);
    await features.saveTalentCard({
      'headline': headline.text.trim(),
      'summary': summary.text.trim(),
      'skills': _split(skills.text),
      'roles': _split(roles.text),
      'locations': _split(locations.text),
      'modes': modes.toList(),
      'availability': availability,
      'links': rawLinks.take(3).toList(),
      'visible': visible,
    });
    if (!mounted) return;
    setState(() {
      busy = false;
      dirty = false;
    });
    showSnack(
      context,
      visible
          ? 'Kartu kandidat ditampilkan di Pencarian Kandidat.'
          : 'Kartu kandidat disimpan dan disembunyikan.',
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      final pending = features.pendingTalentInviteCount as int;
      return Scaffold(
        appBar: AppBar(title: const Text('Kartu Kandidat')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [
                  const PageTitle(
                    'Kartu Kandidat',
                    subtitle:
                        'Tampilkan profil singkat agar perusahaan dapat mengundangmu melamar. Kamu mengendalikan sepenuhnya apa yang terlihat.',
                  ),
                  const SizedBox(height: 12),
                  if (pending > 0) ...[
                    FilledButton.tonalIcon(
                      key: const ValueKey('open-talent-invites'),
                      onPressed: () => pushFeature(
                        context,
                        TalentInvitationsPage(store: store),
                      ),
                      icon: const Icon(Icons.mail_outline_rounded, size: 18),
                      label: Text('Lihat undangan masuk ($pending)'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  AppCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pratinjau kartu',
                          style: TextStyle(
                            fontSize: 12,
                            color: muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          store.name.trim().isEmpty
                              ? 'Nama kamu'
                              : store.name.trim(),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          headline.text.trim().isEmpty
                              ? 'Headline kamu'
                              : headline.text.trim(),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: plum,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            StatusBadge(
                              visible ? 'Tampil di pencarian' : 'Tersembunyi',
                              tone: visible
                                  ? BadgeTone.success
                                  : BadgeTone.neutral,
                            ),
                            for (final skill in _split(skills.text).take(4))
                              Pill(skill),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Email, nomor telepon, alamat, foto, dan riwayat lamaran tidak pernah ditampilkan.',
                          style: TextStyle(
                            fontSize: 11,
                            color: muted,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      children: [
                        TextFormField(
                          key: const ValueKey('talent-headline'),
                          controller: headline,
                          maxLength: 80,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Headline',
                            hintText:
                                'Contoh: Mobile Developer · Flutter & Desain',
                          ),
                          validator: (v) => v?.trim().isNotEmpty == true
                              ? null
                              : 'Isi headline.',
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: summary,
                          maxLines: 3,
                          maxLength: 500,
                          onChanged: (_) => setState(() => dirty = true),
                          decoration: const InputDecoration(
                            labelText: 'Ringkasan singkat',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: skills,
                          maxLength: 300,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Keterampilan (pisahkan dengan koma)',
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: roles,
                          maxLength: 200,
                          decoration: const InputDecoration(
                            labelText:
                                'Peran yang dicari (pisahkan dengan koma)',
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: locations,
                          maxLength: 200,
                          decoration: const InputDecoration(
                            labelText:
                                'Lokasi yang diinginkan (pisahkan dengan koma)',
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Mode kerja yang diinginkan',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final mode in const [
                                'Di kantor',
                                'Hybrid',
                                'Remote',
                              ])
                                FilterChip(
                                  label: Text(mode),
                                  selected: modes.contains(mode),
                                  onSelected: (value) => setState(() {
                                    value
                                        ? modes.add(mode)
                                        : modes.remove(mode);
                                    dirty = true;
                                  }),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: availability,
                          decoration: const InputDecoration(
                            labelText: 'Ketersediaan',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'Segera',
                              child: Text('Segera'),
                            ),
                            DropdownMenuItem(
                              value: '1 bulan',
                              child: Text('1 bulan'),
                            ),
                            DropdownMenuItem(
                              value: '2–3 bulan',
                              child: Text('2–3 bulan'),
                            ),
                            DropdownMenuItem(
                              value: 'Fleksibel',
                              child: Text('Fleksibel'),
                            ),
                          ],
                          onChanged: (value) => setState(() {
                            availability = value ?? 'Segera';
                            dirty = true;
                          }),
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: links,
                          maxLines: 2,
                          maxLength: 600,
                          decoration: const InputDecoration(
                            labelText:
                                'Tautan portofolio (satu per baris, opsional)',
                            hintText: 'https://portofolio.id',
                          ),
                        ),
                        const SizedBox(height: 6),
                        SwitchListTile(
                          key: const ValueKey('talent-visible'),
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Tampilkan kartu di Pencarian Kandidat',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: const Text(
                            'Jika dimatikan, kartu disembunyikan dan undangan yang masih menunggu ditarik.',
                            style: TextStyle(fontSize: 11),
                          ),
                          value: visible,
                          onChanged: (value) => setState(() {
                            visible = value;
                            dirty = true;
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const ValueKey('talent-save'),
                    onPressed: busy ? null : _save,
                    child: Text(
                      busy ? 'Menyimpan...' : 'Simpan kartu kandidat',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class TalentInvitationsPage extends StatelessWidget {
  const TalentInvitationsPage({super.key, required this.store});
  final JobStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store.features,
    builder: (context, _) {
      final invites = store.features.talentInvitesForSeeker;
      return FeatureScaffold(
        title: 'Undangan Melamar',
        children: [
          const PageTitle(
            'Undangan Melamar',
            subtitle:
                'Perusahaan mengundangmu melamar ke lowongan mereka. Menerima undangan tetap membuka lembar Lamar yang biasa.',
          ),
          const SizedBox(height: 12),
          if (invites.isEmpty)
            const EmptyState(
              icon: Icons.mail_outline_rounded,
              title: 'Belum ada undangan',
              message:
                  'Aktifkan Kartu Kandidat agar perusahaan dapat menemukan dan mengundangmu melamar.',
            )
          else
            for (final invite in invites)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _InvitationCard(store: store, invite: invite),
              ),
        ],
      );
    },
  );
}

class _InvitationCard extends StatelessWidget {
  const _InvitationCard({required this.store, required this.invite});
  final JobStore store;
  final Map<String, dynamic> invite;

  @override
  Widget build(BuildContext context) {
    final status = '${invite['status']}';
    final job = store.jobs
        .where((j) => j.id == invite['jobId'] && !j.closed)
        .firstOrNull;
    final applied = job != null && store.applications.containsKey(job.id);
    return AppCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${invite['jobTitle'] ?? 'Lowongan'}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${invite['company'] ?? ''} · ${formatIdDateFromString('${invite['createdAt']}')}',
                      style: const TextStyle(fontSize: 11, color: muted),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                switch (status) {
                  'pending' => 'Menunggu',
                  'accepted' => 'Diterima',
                  'declined' => 'Ditolak',
                  'withdrawn' => 'Ditarik',
                  _ => status,
                },
                tone: switch (status) {
                  'pending' => BadgeTone.warning,
                  'accepted' => BadgeTone.success,
                  'declined' || 'withdrawn' => BadgeTone.danger,
                  _ => BadgeTone.neutral,
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${invite['message'] ?? ''}',
            style: const TextStyle(fontSize: 12, height: 1.5),
          ),
          if ('${invite['reason'] ?? ''}'.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Alasan: ${invite['reason']}',
                style: const TextStyle(fontSize: 11, color: muted),
              ),
            ),
          const SizedBox(height: 10),
          if (status == 'pending') ...[
            if (job == null)
              const InfoNotice(
                icon: Icons.info_outline_rounded,
                tone: BadgeTone.honey,
                text:
                    'Lowongan ini sudah tidak tersedia. Kamu dapat menolak undangan ini.',
              )
            else if (applied)
              const InfoNotice(
                icon: Icons.check_circle_outline_rounded,
                text: 'Kamu sudah melamar lowongan ini.',
              ),
            if (!applied)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (job != null)
                    FilledButton(
                      key: ValueKey('invite-apply-${invite['id']}'),
                      onPressed: () async {
                        final sent = await showApplySheet(context, store, job);
                        if (sent) {
                          await store.features.markTalentInviteAccepted(
                            '${invite['id']}',
                          );
                          if (context.mounted) {
                            showSnack(
                              context,
                              'Lamaran terkirim dan undangan diterima.',
                            );
                          }
                        }
                      },
                      child: const Text('Lamar sekarang'),
                    ),
                  OutlinedButton(
                    onPressed: () async {
                      final ok = await confirmAction(
                        context,
                        title: 'Tolak undangan?',
                        message:
                            'Perusahaan akan melihat bahwa kamu menolak undangan ini.',
                        confirmLabel: 'Tolak',
                        destructive: true,
                      );
                      if (ok) {
                        await store.features.declineTalentInvite(
                          '${invite['id']}',
                          'Tidak sesuai saat ini',
                        );
                        if (context.mounted) {
                          showSnack(context, 'Undangan ditolak.');
                        }
                      }
                    },
                    child: const Text('Tolak'),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class TalentSearchPage extends StatefulWidget {
  const TalentSearchPage({super.key, required this.store});
  final JobStore store;

  @override
  State<TalentSearchPage> createState() => _TalentSearchPageState();
}

class _TalentSearchPageState extends State<TalentSearchPage> {
  final search = TextEditingController();
  String mode = '';
  String availability = '';
  bool showSent = false;

  JobStore get store => widget.store;
  dynamic get features => store.features;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      final cards =
          features.visibleTalentCards(
                query: search.text,
                mode: mode,
                availability: availability,
              )
              as List<Map<String, dynamic>>;
      final sent =
          features.talentInvitesForEmployer as List<Map<String, dynamic>>;
      return FeatureScaffold(
        title: 'Pencarian Kandidat',
        children: [
          PageTitle(
            'Pencarian Kandidat',
            subtitle:
                'Temukan pelamar yang mengaktifkan Kartu Kandidat, lalu undang mereka melamar.',
            trailing: TextButton(
              onPressed: () => setState(() => showSent = !showSent),
              child: Text(
                showSent ? 'Cari kandidat' : 'Undangan (${sent.length})',
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (showSent) ..._buildSent(sent) else ..._buildSearch(cards),
        ],
      );
    },
  );

  List<Widget> _buildSearch(List<Map<String, dynamic>> cards) {
    if (!store.employerJobs.values.any(
      (j) => !j.closed && !store.features.jobHidden(j.id),
    )) {
      return const [
        EmptyState(
          icon: Icons.work_outline_rounded,
          title: 'Pasang lowongan terlebih dahulu',
          message:
              'Undangan melamar harus dikaitkan dengan lowongan aktif milikmu.',
        ),
      ];
    }
    return [
      TextField(
        controller: search,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'Cari peran, keterampilan, atau headline',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  onPressed: () => setState(() => search.clear()),
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilterChip(
            label: const Text('Semua mode'),
            selected: mode.isEmpty,
            onSelected: (_) => setState(() => mode = ''),
          ),
          for (final m in const ['Di kantor', 'Hybrid', 'Remote'])
            FilterChip(
              label: Text(m),
              selected: mode == m,
              onSelected: (_) => setState(() => mode = m),
            ),
        ],
      ),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        key: ValueKey('talent-availability-$availability'),
        initialValue: availability,
        decoration: const InputDecoration(labelText: 'Ketersediaan'),
        items: const [
          DropdownMenuItem(value: '', child: Text('Semua ketersediaan')),
          DropdownMenuItem(value: 'Segera', child: Text('Segera')),
          DropdownMenuItem(value: '1 bulan', child: Text('1 bulan')),
          DropdownMenuItem(value: '2–3 bulan', child: Text('2–3 bulan')),
          DropdownMenuItem(value: 'Fleksibel', child: Text('Fleksibel')),
        ],
        onChanged: (value) => setState(() => availability = value ?? ''),
      ),
      const SizedBox(height: 12),
      if (cards.isEmpty)
        const EmptyState(
          icon: Icons.person_search_outlined,
          title: 'Belum ada kandidat yang cocok',
          message:
              'Ubah filter atau kata kunci. Kandidat hanya muncul jika mereka mengaktifkan Kartu Kandidat.',
        )
      else
        for (final card in cards)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _CandidateCard(store: store, card: card),
          ),
    ];
  }

  List<Widget> _buildSent(List<Map<String, dynamic>> sent) {
    if (sent.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.mail_outline_rounded,
          title: 'Belum ada undangan terkirim',
          message:
              'Cari kandidat di tab Pencarian Kandidat lalu kirim undangan melamar.',
        ),
      ];
    }
    return [
      for (final invite in sent)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${invite['jobTitle'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    StatusBadge(
                      switch ('${invite['status']}') {
                        'pending' => 'Menunggu',
                        'accepted' => 'Diterima',
                        'declined' => 'Ditolak',
                        'withdrawn' => 'Ditarik',
                        _ => '${invite['status']}',
                      },
                      tone: switch ('${invite['status']}') {
                        'pending' => BadgeTone.warning,
                        'accepted' => BadgeTone.success,
                        'declined' || 'withdrawn' => BadgeTone.danger,
                        _ => BadgeTone.neutral,
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Dikirim ${formatIdDateFromString('${invite['createdAt']}')}',
                  style: const TextStyle(fontSize: 11, color: muted),
                ),
                const SizedBox(height: 6),
                Text(
                  '${invite['message'] ?? ''}',
                  style: const TextStyle(fontSize: 12, height: 1.45),
                ),
                if ('${invite['status']}' == 'pending')
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await confirmAction(
                          context,
                          title: 'Tarik undangan?',
                          message: 'Kandidat tidak lagi melihat undangan ini.',
                          confirmLabel: 'Tarik',
                          destructive: true,
                        );
                        if (ok) {
                          try {
                            await store.features.withdrawTalentInvite(
                              '${invite['id']}',
                            );
                            messenger
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                const SnackBar(
                                  content: Text('Undangan ditarik.'),
                                ),
                              );
                          } on FormatException catch (e) {
                            messenger
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(content: Text(e.message)),
                              );
                          }
                        }
                      },
                      child: const Text('Tarik undangan'),
                    ),
                  ),
              ],
            ),
          ),
        ),
    ];
  }
}

class _CandidateCard extends StatelessWidget {
  const _CandidateCard({required this.store, required this.card});
  final JobStore store;
  final Map<String, dynamic> card;

  @override
  Widget build(BuildContext context) {
    final skills = (card['skills'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final modes = (card['modes'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final roles = (card['roles'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final locations = (card['locations'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final links = (card['links'] as List? ?? const [])
        .whereType<String>()
        .toList();
    return AppCard(
      padding: const EdgeInsets.all(15),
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
                  '${card['_name'] ?? 'K'}'.substring(0, 1),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${card['_name'] ?? 'Kandidat'}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${card['headline'] ?? ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: plum,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge('${card['availability'] ?? 'Segera'}'),
            ],
          ),
          if ('${card['summary'] ?? ''}'.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${card['summary']}',
              style: const TextStyle(fontSize: 12, height: 1.5),
            ),
          ],
          if (skills.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final s in skills.take(6)) Pill(s)],
            ),
          ],
          const SizedBox(height: 8),
          if (roles.isNotEmpty)
            Text(
              'Peran: ${roles.join(', ')}',
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          if (locations.isNotEmpty)
            Text(
              'Lokasi: ${locations.join(', ')}',
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          if (modes.isNotEmpty)
            Text(
              'Mode: ${modes.join(', ')}',
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          if (links.isNotEmpty)
            Wrap(
              spacing: 4,
              children: [
                for (final link in links)
                  TextButton.icon(
                    onPressed: () => openJobLink(context, link),
                    icon: const Icon(Icons.link_rounded, size: 16),
                    label: const Text('Portofolio'),
                  ),
              ],
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => _InviteSheet(store: store, candidate: card),
              ),
              icon: const Icon(Icons.send_outlined, size: 18),
              label: const Text('Kirim undangan melamar'),
            ),
          ),
        ],
      ),
    );
  }
}

class _InviteSheet extends StatefulWidget {
  const _InviteSheet({required this.store, required this.candidate});
  final JobStore store;
  final Map<String, dynamic> candidate;

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  final form = GlobalKey<FormState>();
  late final message = TextEditingController(
    text:
        'Halo, kami melihat kartu kandidatmu dan tertarik mengundangmu melamar posisi di perusahaan kami.',
  );
  String? jobId;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    jobId = widget.store.employerJobs.values
        .where((j) => !j.closed && !widget.store.features.jobHidden(j.id))
        .firstOrNull
        ?.id;
  }

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!form.currentState!.validate() || busy || jobId == null) return;
    setState(() => busy = true);
    try {
      await widget.store.features.sendTalentInvite(
        seekerId: '${widget.candidate['_seekerId']}',
        jobId: jobId!,
        message: message.text,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Undangan melamar terkirim.')),
        );
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, 'Undangan belum dapat dikirim. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobs = widget.store.employerJobs.values
        .where((j) => !j.closed && !widget.store.features.jobHidden(j.id))
        .toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Undang ${widget.candidate['_name'] ?? 'kandidat'}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Kandidat akan melihat undangan di halaman Lamaran dan dapat langsung melamar.',
                style: TextStyle(fontSize: 12, color: muted, height: 1.45),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: jobId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Lowongan yang ditawarkan',
                ),
                items: [
                  for (final job in jobs)
                    DropdownMenuItem(
                      value: job.id,
                      child: Text(job.title, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) => jobId = value,
                validator: (v) => v == null ? 'Pilih lowongan.' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const ValueKey('invite-message'),
                controller: message,
                maxLines: 4,
                maxLength: 600,
                decoration: const InputDecoration(
                  labelText: 'Pesan undangan',
                  alignLabelWithHint: true,
                ),
                validator: (v) => v?.trim().isNotEmpty == true
                    ? null
                    : 'Tulis pesan undangan.',
              ),
              const SizedBox(height: 6),
              FilledButton(
                key: const ValueKey('invite-send'),
                onPressed: busy ? null : _send,
                child: Text(busy ? 'Mengirim...' : 'Kirim undangan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
