import '../models/skill_match.dart';
import 'package:flutter/material.dart';

import '../models/job.dart';
import '../models/user_data.dart';
import '../services/feature_store.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';
import 'events.dart';

class LowonganTab extends StatefulWidget {
  const LowonganTab({
    super.key,
    required this.store,
    required this.searchController,
  });
  final JobStore store;
  final TextEditingController searchController;

  @override
  State<LowonganTab> createState() => LowonganTabState();
}

class LowonganTabState extends State<LowonganTab> {
  final _scroll = ScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void showJobs(String query, {bool recommended = false}) {
    _clearAll();
    widget.searchController.text = query;
    setState(() {
      _showEvents = false;
      suggested = recommended;
      sort = recommended ? 'Kecocokan' : 'Terbaru';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  void showEvents() => setState(() => _showEvents = true);

  void showGoalJobs() {
    _clearAll();
    setState(() {
      _showEvents = false;
      goalFit = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
    });
  }

  String city = '', jobType = '';
  int days = 0;
  bool remote = false, matching = false, soon = false, goalFit = false;
  String sort = 'Terbaru';
  bool _showEvents = false, suggested = false;

  JobStore get store => widget.store;
  bool get hasActiveFilters =>
      suggested ||
      remote ||
      matching ||
      soon ||
      goalFit ||
      city.isNotEmpty ||
      jobType.isNotEmpty ||
      days != 0 ||
      widget.searchController.text.trim().isNotEmpty;

  List<Job> get _results {
    final list = store.search(
      widget.searchController.text,
      remote: remote,
      matching: matching,
      city: city,
      type: jobType,
      days: days,
    );
    if (suggested) {
      list.removeWhere(
        (j) =>
            store.applications.containsKey(j.id) ||
            SkillMatch(j, store.skills).matched.isEmpty,
      );
    }
    if (soon) list.removeWhere((j) => !j.endingSoon);
    if (goalFit) {
      list.removeWhere((j) => store.features.goalFitFor(j)?.qualifies != true);
    }
    final scores = {
      if (sort == 'Kecocokan')
        for (final job in list)
          job.id: SkillMatch(job, store.skills).score ?? -1,
    };
    list.sort((a, b) {
      if (sort == 'Tenggat') {
        final c = (a.remaining ?? 9999999).compareTo(b.remaining ?? 9999999);
        if (c != 0) return c;
      }
      if (scores.isNotEmpty) {
        final c = scores[b.id]!.compareTo(scores[a.id]!);
        if (c != 0) return c;
      }
      if (a.createdAt == null && b.createdAt == null) return 0;
      if (a.createdAt == null) return 1;
      if (b.createdAt == null) return -1;
      return sort != "Terlama"
          ? b.createdAt!.compareTo(a.createdAt!)
          : a.createdAt!.compareTo(b.createdAt!);
    });
    return list;
  }

  void _clearAll() {
    widget.searchController.clear();
    setState(() {
      city = '';
      jobType = '';
      days = 0;
      remote = false;
      matching = false;
      soon = false;
      goalFit = false;
      suggested = false;
      sort = 'Terbaru';
    });
  }

  Future<void> _saveSearch() async {
    final controller = TextEditingController(
      text: widget.searchController.text.trim().isEmpty
          ? (city.isNotEmpty ? 'Lowongan $city' : 'Pencarian lowongan')
          : widget.searchController.text.trim(),
    );
    final form = GlobalKey<FormState>();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Simpan pencarian'),
        content: Form(
          key: form,
          child: TextFormField(
            controller: controller,
            maxLength: 60,
            decoration: const InputDecoration(labelText: 'Nama pencarian'),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Isi nama pencarian.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(ctx, controller.text.trim());
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    if (name == null || !mounted) return;
    if (store.savedSearches.any((s) => s.name == name)) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Perbarui pencarian?'),
          content: Text(
            'Nama “$name” sudah dipakai. Ganti kata kunci dan filter sebelumnya?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Perbarui'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
    }
    try {
      await store.saveSearch(
        SavedSearch(
          name: name,
          soon: soon,
          suggested: suggested,
          sort: sort,
          query: widget.searchController.text,
          remote: remote,
          matching: matching,
          location: city,
          jobType: jobType,
          days: days,
        ),
      );
      if (mounted) {
        showSnack(context, store.storageError ?? 'Pencarian disimpan.');
      }
    } on FormatException catch (error) {
      if (mounted) showSnack(context, error.message);
    }
  }

  void _applySaved(SavedSearch item) {
    widget.searchController.text = item.query;
    setState(() {
      remote = item.remote;
      soon = item.soon;
      suggested = item.suggested;
      sort = item.sort;
      matching = item.matching;
      city = item.location;
      jobType = item.jobType;
      days = item.days;
    });
  }

  void _showSavedSearches() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.68,
        ),
        child: ListenableBuilder(
          listenable: store,
          builder: (ctx, _) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Pencarian tersimpan',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  if (store.savedSearches.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'Belum ada pencarian tersimpan.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: [
                          for (final item in store.savedSearches)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(
                                Icons.bookmark_outline_rounded,
                              ),
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                _savedSummary(item),
                                style: const TextStyle(fontSize: 12),
                              ),
                              trailing: IconButton(
                                tooltip: 'Hapus pencarian ${item.name}',
                                onPressed: () => store.removeSearch(item),
                                icon: const Icon(Icons.close_rounded, size: 19),
                              ),
                              onTap: () {
                                _applySaved(item);
                                Navigator.pop(ctx);
                              },
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _savedSummary(SavedSearch item) {
    final parts = <String>[
      if (item.query.trim().isNotEmpty) item.query.trim(),
      if (item.location.isNotEmpty) item.location,
      if (item.jobType.isNotEmpty) item.jobType,
      if (item.remote) 'Remote',
      if (item.suggested) 'Rekomendasi',
      if (item.soon) 'Berakhir dalam 3 hari',
      if (item.sort != 'Terbaru') item.sort,
      if (item.matching) 'Sesuai profil',
      if (item.days != 0) '${item.days} hari terakhir',
    ];
    return parts.isEmpty ? 'Semua lowongan' : parts.join(' · ');
  }

  Future<void> _showFilters() async {
    var draftRemote = remote,
        draftMatching = matching,
        draftSoon = soon,
        draftSuggested = suggested,
        draftGoal = goalFit;
    var draftType = jobType, draftDays = days;
    final cityController = TextEditingController(text: city);
    final types =
        store.jobs
            .expand((job) => job.jobTypes)
            .where((type) => type.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    if (draftType.isNotEmpty && !types.contains(draftType)) {
      types.add(draftType);
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.82,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filter lowongan',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        TextField(
                          controller: cityController,
                          maxLength: 150,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            counterText: '',
                            labelText: 'Kota atau lokasi',
                            hintText: 'Contoh: Jakarta',
                            prefixIcon: Icon(Icons.location_on_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          key: ValueKey('filter-type-$draftType'),
                          initialValue: draftType,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Tipe pekerjaan',
                          ),
                          items: [
                            const DropdownMenuItem(
                              value: '',
                              child: Text('Semua tipe'),
                            ),
                            ...types.map(
                              (type) => DropdownMenuItem(
                                value: type,
                                child: Text(
                                  type,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (value) =>
                              update(() => draftType = value!),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          key: ValueKey('filter-days-$draftDays'),
                          initialValue: draftDays,
                          decoration: const InputDecoration(
                            labelText: 'Tanggal ditayangkan',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 0,
                              child: Text('Semua tanggal'),
                            ),
                            DropdownMenuItem(
                              value: 1,
                              child: Text('24 jam terakhir'),
                            ),
                            DropdownMenuItem(
                              value: 7,
                              child: Text('7 hari terakhir'),
                            ),
                            DropdownMenuItem(
                              value: 30,
                              child: Text('30 hari terakhir'),
                            ),
                          ],
                          onChanged: (value) =>
                              update(() => draftDays = value!),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Hanya lowongan remote',
                            style: TextStyle(fontSize: 14),
                          ),
                          value: draftRemote,
                          onChanged: (value) =>
                              update(() => draftRemote = value),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Sesuai profil',
                            style: TextStyle(fontSize: 14),
                          ),
                          subtitle: Text(
                            store.skills.isEmpty && store.location.isEmpty
                                ? 'Isi keahlian atau lokasi di Profil.'
                                : [
                                    if (store.skills.isNotEmpty) store.skills,
                                    if (store.location.isNotEmpty)
                                      store.location,
                                  ].join(' · '),
                            style: const TextStyle(fontSize: 12),
                          ),
                          value: draftMatching,
                          onChanged:
                              store.skills.trim().isEmpty &&
                                  store.location.trim().isEmpty &&
                                  !draftMatching
                              ? null
                              : (value) => update(() => draftMatching = value),
                        ),
                        if (store.features.growthGoal != null)
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Sesuai tujuan',
                              style: TextStyle(fontSize: 14),
                            ),
                            subtitle: const Text(
                              'Gaji memenuhi target tujuan',
                              style: TextStyle(fontSize: 12),
                            ),
                            value: draftGoal,
                            onChanged: (value) =>
                                update(() => draftGoal = value),
                          ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Berakhir dalam 3 hari'),
                          value: draftSoon,
                          onChanged: (v) => update(() => draftSoon = v),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => update(() {
                        draftRemote = false;
                        draftMatching = false;
                        draftSoon = false;
                        draftSuggested = false;
                        draftGoal = false;
                        draftType = '';
                        draftDays = 0;
                        cityController.clear();
                      }),
                      child: const Text('Atur ulang'),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          setState(() {
                            remote = draftRemote;
                            matching = draftMatching;
                            soon = draftSoon;
                            suggested = draftSuggested;
                            goalFit = draftGoal;
                            city = cityController.text.trim();
                            jobType = draftType;
                            days = draftDays;
                          });
                          Navigator.pop(ctx);
                        },
                        child: const Text('Tampilkan lowongan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([store, store.features]),
    builder: (context, _) {
      final results = _results;
      final activeFilterCount = [
        if (suggested) 1,
        if (goalFit) 1,
        if (remote) 1,
        if (soon) 1,
        if (matching) 1,
        if (city.isNotEmpty) 1,
        if (jobType.isNotEmpty) 1,
        if (days != 0) 1,
      ].length;
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(pageGutter, 4, pageGutter, 0),
            child: AppSegmentedControl<bool>(
              key: const ValueKey('lowongan-events-switch'),
              segments: const [
                ButtonSegment(value: false, label: Text('Lowongan')),
                ButtonSegment(value: true, label: Text('Acara')),
              ],
              selected: {_showEvents},
              onSelectionChanged: (value) =>
                  setState(() => _showEvents = value.first),
            ),
          ),
          Expanded(
            child: _showEvents
                ? SeekerEventsView(store: store)
                : RefreshIndicator(
                    onRefresh: () async => store.refreshJobs(),
                    child: ListView(
                      controller: _scroll,
                      key: const PageStorageKey('lowongan-tab'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        pageGutter,
                        12,
                        pageGutter,
                        28,
                      ),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                key: const ValueKey('explore-search'),
                                controller: widget.searchController,
                                maxLength: 250,
                                textInputAction: TextInputAction.search,
                                onChanged: (_) => setState(() {}),
                                onSubmitted: (value) =>
                                    store.rememberSearch(value),
                                decoration: InputDecoration(
                                  counterText: '',
                                  hintText: 'Cari posisi atau perusahaan',
                                  prefixIcon: const Icon(Icons.search_rounded),
                                  suffixIcon:
                                      widget.searchController.text.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: 'Hapus pencarian',
                                          onPressed: () {
                                            widget.searchController.clear();
                                            setState(() {});
                                          },
                                          icon: const Icon(
                                            Icons.close_rounded,
                                            size: 19,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Badge(
                              isLabelVisible: activeFilterCount > 0,
                              label: Text('$activeFilterCount'),
                              backgroundColor: pine,
                              child: IconButton.filledTonal(
                                tooltip: 'Filter lowongan',
                                style: IconButton.styleFrom(
                                  backgroundColor: sage,
                                  foregroundColor: pine,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  fixedSize: const Size(52, 52),
                                ),
                                onPressed: _showFilters,
                                icon: const Icon(Icons.tune_rounded),
                              ),
                            ),
                          ],
                        ),
                        if (hasActiveFilters ||
                            sort != 'Terbaru' ||
                            store.savedSearches.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 4,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (hasActiveFilters || sort != 'Terbaru')
                                TextButton.icon(
                                  onPressed: _saveSearch,
                                  icon: const Icon(
                                    Icons.bookmark_add_outlined,
                                    size: 17,
                                  ),
                                  label: const Text('Simpan pencarian'),
                                ),
                              if (store.savedSearches.isNotEmpty)
                                TextButton.icon(
                                  onPressed: _showSavedSearches,
                                  icon: const Icon(
                                    Icons.manage_search_rounded,
                                    size: 18,
                                  ),
                                  label: Text(
                                    'Pencarian tersimpan (${store.savedSearches.length})',
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (widget.searchController.text.isEmpty &&
                            store.recentSearches.isNotEmpty)
                          SizedBox(
                            height: 40,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                const Center(
                                  child: Icon(
                                    Icons.history_rounded,
                                    size: 17,
                                    color: muted,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                for (final query in store.recentSearches.take(
                                  5,
                                ))
                                  Padding(
                                    padding: const EdgeInsets.only(right: 7),
                                    child: ActionChip(
                                      label: Text(query),
                                      onPressed: () {
                                        widget.searchController.text = query;
                                        setState(() {});
                                      },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        if (activeFilterCount > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Wrap(
                              spacing: 7,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (city.isNotEmpty)
                                  InputChip(
                                    label: Text(city),
                                    onDeleted: () => setState(() => city = ''),
                                  ),
                                if (jobType.isNotEmpty)
                                  InputChip(
                                    label: Text(jobType),
                                    onDeleted: () =>
                                        setState(() => jobType = ''),
                                  ),
                                if (days != 0)
                                  InputChip(
                                    label: Text('$days hari terakhir'),
                                    onDeleted: () => setState(() => days = 0),
                                  ),
                                if (remote)
                                  InputChip(
                                    label: const Text('Remote'),
                                    onDeleted: () =>
                                        setState(() => remote = false),
                                  ),
                                if (suggested)
                                  InputChip(
                                    label: const Text('Sesuai keahlianmu'),
                                    onDeleted: () =>
                                        setState(() => suggested = false),
                                  ),
                                if (matching)
                                  InputChip(
                                    label: const Text('Sesuai profil'),
                                    onDeleted: () =>
                                        setState(() => matching = false),
                                  ),
                                if (goalFit)
                                  InputChip(
                                    label: const Text('Sesuai tujuan'),
                                    onDeleted: () =>
                                        setState(() => goalFit = false),
                                  ),
                                if (soon)
                                  InputChip(
                                    label: const Text('Berakhir ≤3 hari'),
                                    onDeleted: () =>
                                        setState(() => soon = false),
                                  ),
                                TextButton(
                                  onPressed: _clearAll,
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    minimumSize: const Size(40, 36),
                                  ),
                                  child: const Text('Hapus semua'),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 12),
                        if (!soon && store.jobs.any((j) => j.endingSoon))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FilterChip(
                                label: const Text('Berakhir dalam 3 hari'),
                                selected: soon,
                                onSelected: (v) => setState(() => soon = v),
                              ),
                            ),
                          ),
                        SectionHeader(
                          '${results.length} lowongan',
                          action: PopupMenuButton<String>(
                            tooltip: 'Urutkan lowongan',
                            initialValue: sort,
                            onSelected: (value) => setState(() => sort = value),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'Tenggat',
                                child: Text('Batas terdekat'),
                              ),
                              PopupMenuItem(
                                value: 'Terbaru',
                                child: Text('Terbaru'),
                              ),
                              PopupMenuItem(
                                value: 'Terlama',
                                child: Text('Terlama'),
                              ),
                              PopupMenuItem(
                                value: 'Kecocokan',
                                child: Text('Kecocokan keahlian'),
                              ),
                            ],
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    sort,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: pine,
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  const Icon(
                                    Icons.swap_vert_rounded,
                                    size: 16,
                                    color: pine,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (results.isEmpty)
                          EmptyState(
                            icon: Icons.search_off_rounded,
                            title: 'Belum ada lowongan yang cocok',
                            message: hasActiveFilters
                                ? 'Coba kata kunci lain atau hapus beberapa filter.'
                                : 'Belum ada lowongan tersedia.',
                            actionLabel: hasActiveFilters
                                ? 'Hapus semua filter'
                                : 'Muat ulang',
                            onAction: hasActiveFilters
                                ? _clearAll
                                : store.refreshJobs,
                          )
                        else
                          for (final job in results)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: JobCard(
                                job: job,
                                store: store,
                                compact: true,
                              ),
                            ),
                      ],
                    ),
                  ),
          ),
        ],
      );
    },
  );
}
