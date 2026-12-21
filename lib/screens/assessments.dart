import 'dart:async';

import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';

class _QuestionDraft {
  final prompt = TextEditingController();
  final options = List.generate(4, (_) => TextEditingController());
  int correct = 0;

  void dispose() {
    prompt.dispose();
    for (final c in options) {
      c.dispose();
    }
  }
}

class AssessmentBuilderPage extends StatefulWidget {
  const AssessmentBuilderPage({
    super.key,
    required this.store,
    required this.job,
  });
  final JobStore store;
  final Job job;

  @override
  State<AssessmentBuilderPage> createState() => _AssessmentBuilderPageState();
}

class _AssessmentBuilderPageState extends State<AssessmentBuilderPage> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController();
  late final instructions = TextEditingController();
  late final duration = TextEditingController(text: '15');
  late final passScore = TextEditingController(text: '60');
  late final casePrompt = TextEditingController();
  late final deadlineDays = TextEditingController(text: '3');
  final List<_QuestionDraft> drafts = [];
  bool busy = false;
  bool dirty = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.store.features.assessmentForJob(widget.job.id);
    if (existing != null) {
      title.text = '${existing['title'] ?? ''}';
      instructions.text = '${existing['instructions'] ?? ''}';
      duration.text = '${existing['durationMinutes'] ?? 15}';
      passScore.text = '${existing['passScore'] ?? 60}';
      casePrompt.text = '${existing['casePrompt'] ?? ''}';
      deadlineDays.text = '${existing['deadlineDays'] ?? 3}';
      for (final q
          in (existing['quiz'] as List? ?? const []).whereType<Map>()) {
        final draft = _QuestionDraft();
        draft.prompt.text = '${q['prompt'] ?? ''}';
        final opts = (q['options'] as List? ?? const [])
            .whereType<String>()
            .toList();
        for (var i = 0; i < draft.options.length; i++) {
          if (i < opts.length) draft.options[i].text = opts[i];
        }
        draft.correct = ((q['correctIndex'] as num?)?.toInt() ?? 0).clamp(0, 3);
        drafts.add(draft);
      }
    }
  }

  @override
  void dispose() {
    for (final c in [
      title,
      instructions,
      duration,
      passScore,
      casePrompt,
      deadlineDays,
    ]) {
      c.dispose();
    }
    for (final d in drafts) {
      d.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => dirty = true);
    if (!form.currentState!.validate() || busy) return;
    final quiz = drafts
        .map(
          (d) => {
            'prompt': d.prompt.text.trim(),
            'options': d.options.map((c) => c.text.trim()).toList(),
            'correctIndex': d.correct,
          },
        )
        .toList();
    if (quiz.isEmpty && casePrompt.text.trim().isEmpty) {
      showSnack(
        context,
        'Isi minimal satu pertanyaan kuis atau tugas studi kasus.',
      );
      return;
    }
    setState(() => busy = true);
    await widget.store.features.saveAssessment({
      'jobId': widget.job.id,
      'employerId': widget.store.currentUser?.id,
      'title': title.text.trim(),
      'instructions': instructions.text.trim(),
      'durationMinutes': int.parse(duration.text.trim()),
      'passScore': int.parse(passScore.text.trim()),
      'casePrompt': casePrompt.text.trim(),
      'deadlineDays': int.parse(deadlineDays.text.trim()),
      'quiz': quiz,
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    });
    if (!mounted) return;
    setState(() => busy = false);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context, true);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Tes Seleksi disimpan.')));
  }

  Future<void> _delete() async {
    final ok = await confirmAction(
      context,
      title: 'Hapus Tes Seleksi?',
      message:
          'Lowongan ini tidak lagi meminta tes. Jawaban pelamar yang sudah masuk tetap tersimpan.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok) return;
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await widget.store.features.deleteAssessment(widget.job.id);
    if (mounted) {
      Navigator.pop(context, true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Tes Seleksi dihapus.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasExisting = widget.store.features.hasAssessment(widget.job.id);
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        final discard = await confirmAction(
          context,
          title: 'Buang perubahan?',
          message: 'Isian tes yang belum disimpan akan hilang.',
          confirmLabel: 'Buang',
          destructive: true,
        );
        if (discard && mounted) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Tes seleksi')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Form(
              key: form,
              child: ListView(
                padding: pagePadding,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Pill(widget.job.title),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    child: Column(
                      children: [
                        TextFormField(
                          key: const ValueKey('assessment-title'),
                          controller: title,
                          maxLength: 120,
                          onChanged: (_) => setState(() => dirty = true),
                          decoration: const InputDecoration(
                            labelText: 'Nama tes',
                          ),
                          validator: (v) => v?.trim().isNotEmpty == true
                              ? null
                              : 'Isi nama tes.',
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: instructions,
                          maxLines: 3,
                          maxLength: 1000,
                          onChanged: (_) => setState(() => dirty = true),
                          decoration: const InputDecoration(
                            labelText: 'Petunjuk pengerjaan',
                            alignLabelWithHint: true,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: duration,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Durasi (menit)',
                                ),
                                validator: (v) {
                                  final n = int.tryParse(v?.trim() ?? '');
                                  return n != null && n >= 5 && n <= 180
                                      ? null
                                      : '5–180 menit.';
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: passScore,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Nilai lulus',
                                ),
                                validator: (v) {
                                  final n = int.tryParse(v?.trim() ?? '');
                                  return n != null && n >= 0 && n <= 100
                                      ? null
                                      : '0–100.';
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: deadlineDays,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Batas pengerjaan (hari)',
                          ),
                          validator: (v) {
                            final n = int.tryParse(v?.trim() ?? '');
                            return n != null && n >= 1 && n <= 30
                                ? null
                                : '1–30 hari.';
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SectionHeader(
                    'Kuis pilihan ganda (${drafts.length}/5)',
                    action: drafts.length >= 5
                        ? null
                        : TextButton.icon(
                            onPressed: () => setState(() {
                              drafts.add(_QuestionDraft());
                              dirty = true;
                            }),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Tambah'),
                          ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < drafts.length; i++)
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
                                    'Pertanyaan ${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Hapus pertanyaan',
                                  onPressed: () => setState(() {
                                    drafts.removeAt(i).dispose();
                                    dirty = true;
                                  }),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: dangerColor,
                                  ),
                                ),
                              ],
                            ),
                            TextFormField(
                              controller: drafts[i].prompt,
                              maxLength: 300,
                              onChanged: (_) => setState(() => dirty = true),
                              decoration: const InputDecoration(
                                labelText: 'Pertanyaan',
                              ),
                              validator: (v) => v?.trim().isNotEmpty == true
                                  ? null
                                  : 'Isi pertanyaan.',
                            ),
                            for (var o = 0; o < 4; o++) ...[
                              const SizedBox(height: 6),
                              TextFormField(
                                controller: drafts[i].options[o],
                                maxLength: 200,
                                onChanged: (_) => setState(() => dirty = true),
                                decoration: InputDecoration(
                                  labelText:
                                      'Pilihan ${String.fromCharCode(65 + o)}',
                                  counterText: '',
                                ),
                                validator: (v) => v?.trim().isNotEmpty == true
                                    ? null
                                    : 'Isi pilihan.',
                              ),
                            ],
                            const SizedBox(height: 8),
                            const Text(
                              'Jawaban benar',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (var o = 0; o < 4; o++)
                                  ChoiceChip(
                                    label: Text(String.fromCharCode(65 + o)),
                                    selected: drafts[i].correct == o,
                                    onSelected: (_) => setState(() {
                                      drafts[i].correct = o;
                                      dirty = true;
                                    }),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  const SectionHeader('Tugas studi kasus (opsional)'),
                  const SizedBox(height: 8),
                  AppCard(
                    child: TextFormField(
                      controller: casePrompt,
                      maxLines: 4,
                      maxLength: 1500,
                      onChanged: (_) => setState(() => dirty = true),
                      decoration: const InputDecoration(
                        labelText: 'Instruksi studi kasus',
                        hintText:
                            'Contoh: Rancang rencana peluncuran fitur dalam 1 halaman dan jelaskan alasanmu.',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (hasExisting)
                    TextButton.icon(
                      onPressed: busy ? null : _delete,
                      style: TextButton.styleFrom(foregroundColor: dangerColor),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus tes dari lowongan'),
                    ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
            child: Align(
              alignment: Alignment.center,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 840),
                child: FilledButton(
                  key: const ValueKey('assessment-save'),
                  onPressed: busy ? null : _save,
                  child: Text(busy ? 'Menyimpan...' : 'Simpan Tes Seleksi'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AssessmentTestPage extends StatefulWidget {
  const AssessmentTestPage({super.key, required this.store, required this.job});
  final JobStore store;
  final Job job;

  @override
  State<AssessmentTestPage> createState() => _AssessmentTestPageState();
}

class _AssessmentTestPageState extends State<AssessmentTestPage> {
  Timer? _timer;
  Map<String, dynamic>? _attempt;
  late List<int?> _answers;
  final _caseAnswer = TextEditingController();
  final _caseLink = TextEditingController();
  bool _busy = true;
  bool _submitting = false;
  String? _error;
  int _remainingSeconds = 0;

  JobStore get store => widget.store;
  dynamic get features => store.features;

  @override
  void initState() {
    super.initState();
    _answers = [];
    _prepare();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _caseAnswer.dispose();
    _caseLink.dispose();
    super.dispose();
  }

  Future<void> _prepare() async {
    try {
      final attempt =
          await features.startAttempt(widget.job.id) as Map<String, dynamic>;
      if (!mounted) return;
      final assessment =
          features.assessmentForJob(widget.job.id) as Map<String, dynamic>?;
      final questions = (assessment?['quiz'] as List? ?? const [])
          .whereType<Map>()
          .toList();
      _answers = List<int?>.filled(questions.length, null);
      final saved = (attempt['answers'] as List? ?? const []);
      for (var i = 0; i < saved.length && i < _answers.length; i++) {
        if (saved[i] is num) _answers[i] = (saved[i] as num).toInt();
      }
      _caseAnswer.text = '${attempt['caseAnswer'] ?? ''}';
      _caseLink.text = '${attempt['caseLink'] ?? ''}';
      setState(() {
        _attempt = attempt;
        _busy = false;
      });
      if (attempt['status'] == 'in_progress') _startTimer(attempt, assessment);
    } on FormatException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Tes belum dapat dimuat.';
        });
      }
    }
  }

  void _startTimer(
    Map<String, dynamic> attempt,
    Map<String, dynamic>? assessment,
  ) {
    _timer?.cancel();
    final minutes = (assessment?['durationMinutes'] as num?)?.toInt() ?? 15;
    final started =
        DateTime.tryParse('${attempt['startedAt'] ?? ''}') ??
        DateTime.now().toUtc();
    final elapsed = DateTime.now().toUtc().difference(started).inSeconds;
    _remainingSeconds = (minutes * 60 - elapsed).clamp(0, minutes * 60);
    if (_remainingSeconds <= 0) {
      unawaited(_submit(auto: true));
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() => _remainingSeconds = 0);
        unawaited(_submit(auto: true));
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  int get _answered => _answers.where((a) => a != null).length;

  Future<void> _submit({bool auto = false}) async {
    final attempt = _attempt;
    if (attempt == null || _submitting || attempt['status'] != 'in_progress') {
      return;
    }
    final assessment =
        features.assessmentForJob(widget.job.id) as Map<String, dynamic>?;
    if (assessment == null) return;
    final questions = (assessment['quiz'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    if (!auto) {
      if (_answered < questions.length) {
        showSnack(
          context,
          'Masih ada ${questions.length - _answered} pertanyaan yang belum dijawab.',
        );
        return;
      }
      final ok = await confirmAction(
        context,
        title: 'Kirim jawaban tes?',
        message: 'Jawaban tidak dapat diubah setelah dikirim.',
        confirmLabel: 'Kirim',
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _submitting = true);
    _timer?.cancel();
    try {
      final values = _answers.map((e) => e ?? -1).toList();
      await features.submitAttempt(
        '${attempt['id']}',
        answers: values,
        caseAnswer: _caseAnswer.text,
        caseLink: _caseLink.text,
        force: auto,
      );
      if (!mounted) return;
      final updated =
          features.attemptFor(widget.job.id, store.currentUser!.id)
              as Map<String, dynamic>?;
      setState(() {
        _attempt = updated ?? attempt;
        _submitting = false;
      });
      showSnack(
        context,
        auto
            ? 'Waktu habis. Jawaban dikirim otomatis.'
            : 'Jawaban tes terkirim.',
      );
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showSnack(context, 'Jawaban belum dapat dikirim. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      final assessment =
          features.assessmentForJob(widget.job.id) as Map<String, dynamic>?;
      final attempt =
          (store.currentUser == null
                  ? null
                  : features.attemptFor(widget.job.id, store.currentUser!.id))
              as Map<String, dynamic>? ??
          _attempt;
      final quiz = (assessment?['quiz'] as List? ?? const [])
          .whereType<Map>()
          .toList();
      final casePrompt = '${assessment?['casePrompt'] ?? ''}'.trim();
      final submitted = attempt != null && attempt['status'] != 'in_progress';
      return Scaffold(
        appBar: AppBar(title: const Text('Tes Seleksi')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: _busy
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      EmptyState(
                        icon: Icons.error_outline_rounded,
                        title: 'Tes tidak dapat dibuka',
                        message: _error!,
                        actionLabel: 'Kembali',
                        onAction: () => Navigator.pop(context),
                      ),
                    ],
                  )
                : submitted
                ? ListView(
                    padding: pagePadding,
                    children: [
                      PageTitle(
                        '${assessment?['title'] ?? 'Tes seleksi'}',
                        subtitle: '${widget.job.title} · ${widget.job.company}',
                      ),
                      const SizedBox(height: 12),
                      ..._result(attempt, assessment, quiz.length, casePrompt),
                    ],
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                        child: _timerCard(quiz.length),
                      ),
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                          children: [
                            PageTitle(
                              '${assessment?['title'] ?? 'Tes seleksi'}',
                              subtitle:
                                  '${widget.job.title} · ${widget.job.company}',
                            ),
                            const SizedBox(height: 12),
                            ..._form(assessment, quiz, casePrompt),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        bottomNavigationBar: submitted || _busy || _error != null
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: Align(
                    alignment: Alignment.center,
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 840),
                      child: FilledButton.icon(
                        key: const ValueKey('assessment-submit'),
                        onPressed: _submitting ? null : _submit,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: Text(
                          _submitting ? 'Mengirim...' : 'Kirim jawaban',
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      );
    },
  );

  Widget _timerCard(int quizCount) {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Icon(Icons.timer_outlined, color: pine),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sisa waktu',
                  style: TextStyle(fontSize: 11, color: muted),
                ),
                Text(
                  '$minutes:$seconds',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _remainingSeconds <= 60 ? dangerColor : pine,
                  ),
                ),
              ],
            ),
          ),
          StatusBadge('Dijawab $_answered/$quizCount'),
        ],
      ),
    );
  }

  List<Widget> _form(
    Map<String, dynamic>? assessment,
    List<Map> quiz,
    String casePrompt,
  ) {
    final instructions = '${assessment?['instructions'] ?? ''}'.trim();
    return [
      if (instructions.isNotEmpty) ...[
        InfoNotice(icon: Icons.info_outline_rounded, text: instructions),
        const SizedBox(height: 12),
      ],
      for (var i = 0; i < quiz.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i + 1}. ${quiz[i]['prompt'] ?? ''}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 6),
                RadioGroup<int>(
                  groupValue: _answers[i],
                  onChanged: (value) => setState(() => _answers[i] = value),
                  child: Column(
                    children: [
                      for (
                        var o = 0;
                        o < (quiz[i]['options'] as List? ?? const []).length;
                        o++
                      )
                        RadioListTile<int>(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: Text(
                            '${quiz[i]['options'][o]}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          value: o,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      if (casePrompt.isNotEmpty) ...[
        const SizedBox(height: 6),
        const SectionHeader('Tugas studi kasus'),
        const SizedBox(height: 8),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                casePrompt,
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _caseAnswer,
                minLines: 4,
                maxLines: 8,
                maxLength: 5000,
                decoration: const InputDecoration(
                  labelText: 'Jawabanmu',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _caseLink,
                keyboardType: TextInputType.url,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Tautan pendukung HTTPS (opsional)',
                  hintText: 'https://drive.google.com/...',
                ),
              ),
            ],
          ),
        ),
      ],
    ];
  }

  List<Widget> _result(
    Map<String, dynamic> attempt,
    Map<String, dynamic>? assessment,
    int quizCount,
    String casePrompt,
  ) {
    final status = '${attempt['status'] ?? ''}';
    final score = attempt['score'];
    final passed = attempt['passed'];
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: successColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Jawaban sudah dikirim',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                StatusBadge(
                  status == 'reviewed'
                      ? 'Sudah ditinjau'
                      : 'Menunggu penilaian',
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (quizCount > 0) ...[
              LabelValue('Nilai kuis', '${score ?? '-'} / 100'),
              LabelValue(
                'Keterangan',
                passed == true
                    ? 'Memenuhi nilai lulus'
                    : passed == false
                    ? 'Di bawah nilai lulus'
                    : 'Belum dinilai',
              ),
            ],
            if (casePrompt.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text(
                'Tugas studi kasus',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 4),
              Text(
                '${attempt['caseAnswer'] ?? ''}'.trim().isEmpty
                    ? '${attempt['caseLink'] ?? '-'}'
                    : '${attempt['caseAnswer']}',
                style: const TextStyle(fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 8),
              LabelValue(
                'Nilai studi kasus',
                attempt['caseScore'] == null
                    ? 'Belum dinilai'
                    : '${attempt['caseScore']} / 100',
              ),
              if ('${attempt['feedback'] ?? ''}'.trim().isNotEmpty)
                LabelValue('Catatan perusahaan', '${attempt['feedback']}'),
            ],
            const SizedBox(height: 6),
            const Text(
              'Perusahaan akan meninjau hasilmu.',
              style: TextStyle(fontSize: 11, color: muted, height: 1.5),
            ),
          ],
        ),
      ),
    ];
  }
}
