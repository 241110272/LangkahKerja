import 'package:flutter/material.dart';

import '../services/career_services.dart';
import '../services/exports.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/job_card.dart';
import '../widgets/ui.dart';

class InterestTestPage extends StatefulWidget {
  const InterestTestPage({super.key, required this.store});
  final JobStore store;

  @override
  State<InterestTestPage> createState() => _InterestTestPageState();
}

class _InterestTestPageState extends State<InterestTestPage> {
  bool taking = false;
  bool busy = false;
  late List<int?> answers = List<int?>.filled(interestQuestions.length, null);
  final _scroll = ScrollController();

  JobStore get store => widget.store;
  dynamic get features => store.features;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  int get _answered => answers.where((a) => a != null).length;

  void _start() {
    setState(() {
      answers = List<int?>.filled(interestQuestions.length, null);
      taking = true;
    });
  }

  Future<void> _submit() async {
    if (_answered < answers.length) {
      final remaining = answers.length - _answered;
      showSnack(context, 'Masih ada $remaining pernyataan yang belum dijawab.');
      return;
    }
    setState(() => busy = true);
    final values = answers.map((e) => e!).toList();
    final scores = scoreInterest(values);
    await features.saveInterestResult(answers: values, scores: scores);
    if (!mounted) return;
    setState(() {
      busy = false;
      taking = false;
    });
    showSnack(context, 'Hasil tes minat karier disimpan.');
  }

  Future<void> _sharePdf(Map<String, dynamic> result) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final bytes = await buildInterestResultPdf(store, result);
      if (!mounted) return;
      await sharePdfDocument(context, bytes, 'Hasil-Tes-Minat-Karier.pdf');
    } catch (_) {
      if (mounted) showSnack(context, 'PDF hasil belum dapat dibuat.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      final results = features.interestResults as List<Map<String, dynamic>>;
      final latest = results.firstOrNull;
      if (taking) {
        return Scaffold(
          appBar: AppBar(title: const Text('Tes minat karier')),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                    child: AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Dijawab $_answered dari ${interestQuestions.length}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '${(_answered / interestQuestions.length * 100).round()}%',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: pine,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          AppProgressBar(
                            value: _answered / interestQuestions.length,
                            minHeight: 7,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            '1 Sangat tidak setuju — 5 Sangat setuju',
                            style: TextStyle(fontSize: 11, color: muted),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      children: [
                        for (var i = 0; i < interestQuestions.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: AppCard(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${i + 1}. ${interestQuestions[i].text}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      height: 1.45,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (var score = 1; score <= 5; score++)
                                        ChoiceChip(
                                          label: Text('$score'),
                                          selected: answers[i] == score,
                                          onSelected: (_) => setState(
                                            () => answers[i] = score,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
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
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => setState(() => taking = false),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: FilledButton(
                          key: const ValueKey('interest-submit'),
                          onPressed: busy ? null : _submit,
                          child: Text(busy ? 'Menghitung...' : 'Lihat hasil'),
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
      return FeatureScaffold(
        title: 'Tes minat karier',
        children: [
          if (latest == null) ...[
            const AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '36 pernyataan · ±7 menit',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Memetakan 6 minat RIASEC: Realistis, Investigatif, Artistik, Sosial, Kewirausahaan, dan Konvensional.',
                    style: TextStyle(fontSize: 13, color: muted, height: 1.5),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Hasil bersifat pribadi sebagai bahan eksplorasi.',
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              key: const ValueKey('interest-start'),
              onPressed: _start,
              icon: const Icon(Icons.quiz_outlined, size: 19),
              label: const Text('Mulai tes'),
            ),
          ] else
            ..._result(latest, results),
        ],
      );
    },
  );

  List<Widget> _result(
    Map<String, dynamic> result,
    List<Map<String, dynamic>> history,
  ) {
    final scores = result['scores'] is Map
        ? Map<String, dynamic>.from(result['scores'] as Map)
        : <String, dynamic>{};
    final topCode = '${result['topCode'] ?? ''}';
    final recommended = recommendedJobsForInterest(store, result);
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kode RIASEC: ${topCode.isEmpty ? '-' : topCode}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final yes = confirmAction(
                      context,
                      title: 'Ulangi tes?',
                      message: 'Hasil sebelumnya tetap tersimpan di riwayat.',
                      confirmLabel: 'Mulai ulang',
                    );
                    yes.then((value) {
                      if (value) _start();
                    });
                  },
                  child: const Text('Ulangi'),
                ),
              ],
            ),
            Text(
              'Diambil ${formatIdDateFromString('${result['at'] ?? ''}')}',
              style: const TextStyle(fontSize: 11, color: muted),
            ),
            const SizedBox(height: 12),
            for (final dim in interestDimensions) ...[
              Builder(
                builder: (_) {
                  final isTop = topCode.contains(dim.code);
                  final value = (scores[dim.code] as num?)?.toInt() ?? 0;
                  return Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${dim.code} · ${dim.label}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isTop
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isTop ? ink : muted,
                              ),
                            ),
                          ),
                          Text(
                            '$value',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isTop ? pine : muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      AppProgressBar(
                        value: value / 100,
                        minHeight: 7,
                        color: isTop ? pine : pine.withValues(alpha: .35),
                      ),
                      const SizedBox(height: 10),
                    ],
                  );
                },
              ),
            ],
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: busy ? null : () => _sharePdf(result),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: Text(busy ? 'Menyiapkan...' : 'Bagikan hasil (PDF)'),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      SectionHeader('Lowongan yang mungkin sesuai (${recommended.length})'),
      const SizedBox(height: 8),
      if (recommended.isEmpty)
        const InfoNotice(
          icon: Icons.work_outline_rounded,
          text: 'Belum ada lowongan yang dapat direkomendasikan saat ini.',
        )
      else
        for (final job in recommended)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: JobCard(job: job, store: store, compact: true),
          ),
      if (history.length > 1) ...[
        const SizedBox(height: 10),
        const SectionHeader('Riwayat hasil'),
        const SizedBox(height: 8),
        for (final item in history.skip(1)) ...[
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.history_rounded, size: 18, color: muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Kode ${item['topCode'] ?? '-'} · ${formatIdDateFromString('${item['at'] ?? ''}')}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
      ],
    ];
  }
}
