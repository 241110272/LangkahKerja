import 'dart:async';

import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/career_services.dart';
import '../services/exports.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';

class InterviewSimulationPage extends StatefulWidget {
  const InterviewSimulationPage({super.key, required this.store, this.job});
  final JobStore store;
  final Job? job;

  @override
  State<InterviewSimulationPage> createState() =>
      _InterviewSimulationPageState();
}

class _InterviewSimulationPageState extends State<InterviewSimulationPage> {
  int section = 0;
  Job? selectedJob;
  bool pdfBusy = false;

  // Latihan state
  Timer? _timer;
  List<Map<String, String>> _deck = [];
  int _questionIndex = 0;
  int _secondsLeft = 90;
  String _phase = 'idle';
  final Map<String, int> _ratings = {
    'clarity': 3,
    'structure': 3,
    'evidence': 3,
    'relevance': 3,
  };
  final Map<String, int> _totals = {
    'clarity': 0,
    'structure': 0,
    'evidence': 0,
    'relevance': 0,
  };
  int _rated = 0;
  Map<String, int> _summary = {};
  final _debriefHardest = TextEditingController();
  final _debriefWell = TextEditingController();
  final _debriefNext = TextEditingController();
  bool _debriefLoaded = false;

  JobStore get store => widget.store;
  dynamic get features => store.features;

  @override
  void initState() {
    super.initState();
    selectedJob = widget.job;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _debriefHardest.dispose();
    _debriefWell.dispose();
    _debriefNext.dispose();
    super.dispose();
  }

  void _loadDebrief() {
    if (_debriefLoaded || selectedJob == null) return;
    _debriefLoaded = true;
    final debrief = features.debriefFor(selectedJob!.id);
    _debriefHardest.text = '${debrief?['hardest'] ?? ''}';
    _debriefWell.text = '${debrief?['wentWell'] ?? ''}';
    _debriefNext.text = '${debrief?['followUp'] ?? ''}';
  }

  Future<void> _pickJob() async {
    final jobs = <String, Job>{
      ...store.applicationJobs,
      ...store.saved,
    }.values.toList();
    if (jobs.isEmpty) {
      showSnack(context, 'Simpan atau catat lamaran terlebih dahulu.');
      return;
    }
    final chosen = await showModalBottomSheet<Job>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * .7,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            const Text(
              'Pilih lowongan untuk latihan',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final job in jobs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.work_outline_rounded),
                title: Text(
                  job.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(job.company),
                onTap: () => Navigator.pop(ctx, job),
              ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) {
      setState(() {
        selectedJob = chosen;
        _debriefLoaded = false;
        _phase = 'idle';
        _timer?.cancel();
      });
    }
  }

  Future<void> _sharePrepPdf() async {
    final job = selectedJob;
    if (job == null || pdfBusy) return;
    setState(() => pdfBusy = true);
    try {
      final bytes = await buildInterviewPrepPdf(store, job, features.stories);
      if (!mounted) return;
      final safe = job.company.trim().replaceAll(' ', '-');
      await sharePdfDocument(context, bytes, 'Persiapan-Wawancara-$safe.pdf');
    } catch (_) {
      if (mounted) showSnack(context, 'PDF persiapan belum dapat dibuat.');
    } finally {
      if (mounted) setState(() => pdfBusy = false);
    }
  }

  void _startPractice() {
    final job = selectedJob;
    if (job == null) return;
    final all = interviewQuestionsFor(job);
    setState(() {
      _deck = all.take(5).toList();
      _questionIndex = 0;
      _secondsLeft = 90;
      _phase = 'answer';
      _paused = false;
      _rated = 0;
      _summary = {};
      for (final key in _totals.keys) {
        _totals[key] = 0;
      }
    });
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() {
          _secondsLeft = 0;
          _phase = 'rate';
        });
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  bool _paused = false;

  void _togglePause() {
    if (_paused) {
      _paused = false;
      _startTimer();
    } else {
      _paused = true;
      _timer?.cancel();
    }
    setState(() {});
  }

  Future<void> _finishAnswer() async {
    _timer?.cancel();
    setState(() => _phase = 'rate');
  }

  Future<void> _saveRatingAndNext() async {
    for (final key in _ratings.keys) {
      _totals[key] = _totals[key]! + _ratings[key]!;
    }
    _rated++;
    if (_questionIndex + 1 >= _deck.length) {
      final averages = {
        for (final key in _totals.keys) key: (_totals[key]! / _rated).round(),
      };
      await features.addPracticeSession(
        jobId: selectedJob?.id,
        scores: averages,
        seconds: 90 * _rated,
      );
      if (!mounted) return;
      setState(() {
        _summary = averages;
        _phase = 'done';
        _secondsLeft = 0;
      });
      return;
    }
    setState(() {
      _questionIndex++;
      _secondsLeft = 90;
      _phase = 'answer';
      _paused = false;
    });
    _startTimer();
  }

  Future<void> _saveDebrief() async {
    final job = selectedJob;
    if (job == null) return;
    await features.saveDebrief(
      job.id,
      hardest: _debriefHardest.text,
      wentWell: _debriefWell.text,
      followUp: _debriefNext.text,
    );
    if (mounted) showSnack(context, 'Catatan evaluasi wawancara disimpan.');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      final job = selectedJob;
      if (job != null && !_debriefLoaded) _loadDebrief();
      final sessions = features.practiceSessions as List<Map<String, dynamic>>;
      final stories = features.stories as List<Map<String, dynamic>>;
      return FeatureScaffold(
        title: 'Simulasi Wawancara',
        children: [
          const PageTitle(
            'Simulasi Wawancara',
            subtitle:
                'Latih jawaban, susun cerita STAR, dan siapkan contekan sebelum wawancara.',
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                const Icon(Icons.work_outline_rounded, color: pine),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job == null ? 'Belum ada lowongan dipilih' : job.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (job != null)
                        Text(
                          job.company,
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _pickJob,
                  child: Text(job == null ? 'Pilih' : 'Ganti'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppSegmentedControl<int>(
            key: const ValueKey('interview-section-switch'),
            segments: const [
              ButtonSegment(value: 0, label: Text('Persiapan')),
              ButtonSegment(value: 1, label: Text('Latihan')),
              ButtonSegment(value: 2, label: Text('Cerita')),
            ],
            selected: {section},
            onSelectionChanged: (value) =>
                setState(() => section = value.first),
          ),
          const SizedBox(height: 14),
          if (section == 0) ..._buildPreparation(job),
          if (section == 1) ..._buildPractice(job, sessions),
          if (section == 2) ..._buildStories(stories),
        ],
      );
    },
  );

  List<Widget> _buildPreparation(Job? job) {
    if (job == null) {
      return const [
        EmptyState(
          icon: Icons.psychology_alt_outlined,
          title: 'Pilih lowongan dulu',
          message:
              'Pertanyaan latihan disusun dari judul, keahlian, dan deskripsi lowongan yang kamu pilih.',
        ),
      ];
    }
    final questions = interviewQuestionsFor(job);
    final debrief = features.debriefFor(job.id);
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pertanyaan latihan',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            const Text(
              'Disusun otomatis dari isi lowongan. Ini bukan bocoran pertanyaan perusahaan.',
              style: TextStyle(fontSize: 11, color: muted, height: 1.5),
            ),
            const SizedBox(height: 10),
            for (final q in questions)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusBadge(q['category'] ?? 'Latihan'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        q['question'] ?? '',
                        style: const TextStyle(fontSize: 12, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: pdfBusy ? null : _sharePrepPdf,
                icon: pdfBusy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: Text(
                  pdfBusy
                      ? 'Menyiapkan PDF...'
                      : 'Bagikan contekan wawancara (PDF)',
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      const SectionHeader('Catatan setelah wawancara'),
      const SizedBox(height: 8),
      AppCard(
        child: Column(
          children: [
            TextField(
              controller: _debriefHardest,
              maxLines: 2,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Pertanyaan tersulit',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _debriefWell,
              maxLines: 2,
              maxLength: 1000,
              decoration: const InputDecoration(
                labelText: 'Hal yang berjalan baik',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _debriefNext,
              maxLines: 2,
              maxLength: 1000,
              decoration: const InputDecoration(labelText: 'Tindak lanjut'),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saveDebrief,
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(
                  debrief == null ? 'Simpan evaluasi' : 'Perbarui evaluasi',
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildPractice(Job? job, List<Map<String, dynamic>> sessions) {
    if (job == null) {
      return const [
        EmptyState(
          icon: Icons.timer_outlined,
          title: 'Pilih lowongan untuk mulai latihan',
          message:
              'Latihan terdiri dari lima pertanyaan dengan timer 90 detik per pertanyaan.',
        ),
      ];
    }
    final children = <Widget>[];
    if (_phase == 'idle') {
      children.add(
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Latihan berwaktu',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Lima pertanyaan, masing-masing 90 detik. Setelah menjawab, nilai kejelasan, struktur STAR, bukti hasil, dan relevansi.',
                style: TextStyle(fontSize: 12, color: muted, height: 1.5),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('interview-start'),
                  onPressed: _startPractice,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Mulai latihan'),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (_phase == 'done') {
      children.add(
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.check_circle_outline_rounded, color: successColor),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Latihan selesai',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final entry in _summary.entries)
                LabelValue(_ratingLabel(entry.key), '${entry.value} / 5'),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => setState(() => _phase = 'idle'),
                  child: const Text('Ulangi latihan'),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      final q = _deck[_questionIndex];
      children.add(
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusBadge(
                    'Pertanyaan ${_questionIndex + 1}/${_deck.length}',
                  ),
                  const Spacer(),
                  Text(
                    '${_secondsLeft ~/ 60}:${(_secondsLeft % 60).toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: _secondsLeft <= 15 ? dangerColor : pine,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: (90 - _secondsLeft) / 90,
                minHeight: 6,
                borderRadius: BorderRadius.circular(6),
              ),
              const SizedBox(height: 14),
              Text(
                q['category'] ?? '',
                style: const TextStyle(
                  fontSize: 11,
                  color: muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                q['question'] ?? '',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                ),
              ),
              if (_phase == 'answer') ...[
                const SizedBox(height: 10),
                const InfoNotice(
                  icon: Icons.lightbulb_outline_rounded,
                  text:
                      'Gunakan kerangka STAR: Situasi, Tugas, Aksi yang kamu lakukan, dan Hasil yang terukur.',
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _togglePause,
                      icon: Icon(
                        _paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        size: 18,
                      ),
                      label: Text(_paused ? 'Lanjutkan' : 'Jeda'),
                    ),
                    FilledButton.icon(
                      onPressed: _finishAnswer,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Selesai menjawab'),
                    ),
                  ],
                ),
              ] else ...[
                const SizedBox(height: 10),
                const Text(
                  'Nilai jawabanmu',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                for (final entry in const {
                  'clarity': 'Kejelasan',
                  'structure': 'Struktur STAR',
                  'evidence': 'Bukti hasil',
                  'relevance': 'Relevansi',
                }.entries)
                  RatingSelector(
                    label: entry.value,
                    value: _ratings[entry.key] ?? 3,
                    onChanged: (value) =>
                        setState(() => _ratings[entry.key] = value),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saveRatingAndNext,
                    child: Text(
                      _questionIndex + 1 >= _deck.length
                          ? 'Simpan hasil latihan'
                          : 'Lanjut pertanyaan berikutnya',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    if (sessions.isNotEmpty) {
      children.add(const SizedBox(height: 16));
      children.add(const SectionHeader('Riwayat latihan'));
      children.add(const SizedBox(height: 8));
      for (final s in sessions.take(5)) {
        final scores = s['scores'] is Map
            ? Map<String, dynamic>.from(s['scores'] as Map)
            : <String, dynamic>{};
        final avg = scores.isEmpty
            ? 0
            : (scores.values
                          .whereType<num>()
                          .map((e) => e.toInt())
                          .fold<int>(0, (a, b) => a + b) /
                      scores.length)
                  .round();
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.timer_outlined, size: 18, color: pine),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Latihan ${formatIdDateFromString('${s['at'] ?? ''}')}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  StatusBadge('Rata-rata $avg/5'),
                ],
              ),
            ),
          ),
        );
      }
    }
    return children;
  }

  String _ratingLabel(String key) => switch (key) {
    'clarity' => 'Kejelasan',
    'structure' => 'Struktur STAR',
    'evidence' => 'Bukti hasil',
    'relevance' => 'Relevansi',
    _ => key,
  };

  List<Widget> _buildStories(List<Map<String, dynamic>> stories) {
    return [
      Row(
        children: [
          const Expanded(
            child: Text(
              'Cerita STAR bisa dipakai ulang untuk berbagai lowongan.',
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ),
          TextButton.icon(
            onPressed: () => _openStorySheet(),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Tambah'),
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (stories.isEmpty)
        EmptyState(
          icon: Icons.auto_stories_outlined,
          title: 'Belum ada cerita STAR',
          message:
              'Simpan cerita tentang pengalaman kerja, organisasi, atau proyek yang bisa kamu ceritakan saat wawancara.',
          actionLabel: 'Tambah cerita',
          onAction: () => _openStorySheet(),
        )
      else
        for (final story in stories)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              padding: const EdgeInsets.all(14),
              onTap: () => _openStorySheet(initial: story),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          '${story['title'] ?? 'Cerita'}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus cerita',
                        onPressed: () => _deleteStory('${story['id']}'),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: dangerColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'R: ${story['result'] ?? '-'}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: muted,
                      height: 1.4,
                    ),
                  ),
                  if ((story['tags'] as List? ?? const []).isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final tag
                            in (story['tags'] as List).whereType<String>())
                          Pill(tag),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
    ];
  }

  Future<void> _openStorySheet({Map<String, dynamic>? initial}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _StorySheet(store: store, initial: initial),
    );
  }

  Future<void> _deleteStory(String id) async {
    final ok = await confirmAction(
      context,
      title: 'Hapus cerita STAR?',
      message: 'Cerita ini akan dihapus dari bank cerita.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (ok) await features.deleteStory(id);
  }
}

class _StorySheet extends StatefulWidget {
  const _StorySheet({required this.store, this.initial});
  final JobStore store;
  final Map<String, dynamic>? initial;

  @override
  State<_StorySheet> createState() => _StorySheetState();
}

class _StorySheetState extends State<_StorySheet> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(
    text: '${widget.initial?['title'] ?? ''}',
  );
  late final situation = TextEditingController(
    text: '${widget.initial?['situation'] ?? ''}',
  );
  late final task = TextEditingController(
    text: '${widget.initial?['task'] ?? ''}',
  );
  late final action = TextEditingController(
    text: '${widget.initial?['action'] ?? ''}',
  );
  late final result = TextEditingController(
    text: '${widget.initial?['result'] ?? ''}',
  );
  late final tags = TextEditingController(
    text: (widget.initial?['tags'] as List? ?? const []).join(', '),
  );
  bool busy = false;

  @override
  void dispose() {
    for (final c in [title, situation, task, action, result, tags]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!form.currentState!.validate() || busy) return;
    setState(() => busy = true);
    await widget.store.features.saveStory({
      if (widget.initial?['id'] != null) 'id': widget.initial!['id'],
      'title': title.text.trim(),
      'situation': situation.text.trim(),
      'task': task.text.trim(),
      'action': action.text.trim(),
      'result': result.text.trim(),
      'tags': tags.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .take(6)
          .toList(),
    });
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Cerita STAR disimpan.')));
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      0,
      20,
      MediaQuery.viewInsetsOf(context).bottom + 20,
    ),
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .9,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.initial == null
                    ? 'Tambah cerita STAR'
                    : 'Ubah cerita STAR',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: title,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Judul cerita'),
                validator: (v) =>
                    v?.trim().isNotEmpty == true ? null : 'Isi judul cerita.',
              ),
              TextFormField(
                controller: situation,
                maxLines: 2,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Situasi (S)'),
                validator: (v) =>
                    v?.trim().isNotEmpty == true ? null : 'Isi situasi.',
              ),
              TextFormField(
                controller: task,
                maxLines: 2,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Tugas (T)'),
                validator: (v) =>
                    v?.trim().isNotEmpty == true ? null : 'Isi tugas.',
              ),
              TextFormField(
                controller: action,
                maxLines: 3,
                maxLength: 1000,
                decoration: const InputDecoration(labelText: 'Aksi (A)'),
                validator: (v) =>
                    v?.trim().isNotEmpty == true ? null : 'Isi aksi.',
              ),
              TextFormField(
                controller: result,
                maxLines: 2,
                maxLength: 500,
                decoration: const InputDecoration(labelText: 'Hasil (R)'),
                validator: (v) =>
                    v?.trim().isNotEmpty == true ? null : 'Isi hasil.',
              ),
              TextFormField(
                controller: tags,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Tag keterampilan (opsional)',
                  hintText: 'Komunikasi, Flutter, Kepemimpinan',
                ),
              ),
              const SizedBox(height: 6),
              FilledButton(
                key: const ValueKey('story-save'),
                onPressed: busy ? null : _save,
                child: Text(busy ? 'Menyimpan...' : 'Simpan cerita'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
