import 'package:flutter/material.dart';

import '../theme.dart';
import 'ui.dart';

class FeatureScroll extends StatelessWidget {
  const FeatureScroll({
    super.key,
    required this.children,
    this.bottomPadding = 28,
  });
  final List<Widget> children;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 880),
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, bottomPadding),
        children: children,
      ),
    ),
  );
}

class FeatureScaffold extends StatelessWidget {
  const FeatureScaffold({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
    this.actions,
  });
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), actions: actions),
    body: FeatureScroll(children: children),
    bottomNavigationBar: bottom == null
        ? null
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: Align(
                alignment: Alignment.center,
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: bottom,
                ),
              ),
            ),
          ),
  );
}

class LabelValue extends StatelessWidget {
  const LabelValue(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 132,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12, color: muted),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}

class RatingSelector extends StatelessWidget {
  const RatingSelector({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.max = 5,
  });
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final int max;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 1; i <= max; i++)
              ChoiceChip(
                label: Text('$i'),
                selected: value == i,
                onSelected: (_) => onChanged(i),
              ),
          ],
        ),
      ],
    ),
  );
}

Future<void> pushFeature(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

String formatIdDate(DateTime? value, {bool withTime = true}) {
  if (value == null) return '-';
  final d = value.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  final date = '${two(d.day)}/${two(d.month)}/${d.year}';
  return withTime ? '$date ${two(d.hour)}:${two(d.minute)}' : date;
}

String formatIdDateFromString(String? value, {bool withTime = true}) {
  if (value == null || value.isEmpty) return '-';
  return formatIdDate(DateTime.tryParse(value), withTime: withTime);
}

String compactNumber(int value) {
  final digits = value.abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return value < 0 ? '-$digits' : digits;
}

DateTime? combineDateAndTime(DateTime date, TimeOfDay time) =>
    DateTime(date.year, date.month, date.day, time.hour, time.minute);

Future<DateTime?> pickFutureDateTime(
  BuildContext context, {
  DateTime? initial,
  int daysAhead = 365,
}) async {
  final now = DateTime.now();
  final base = initial != null && initial.isAfter(now) ? initial : now;
  final date = await showDatePicker(
    context: context,
    initialDate: base,
    firstDate: DateTime(now.year, now.month, now.day),
    lastDate: now.add(Duration(days: daysAhead)),
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(base),
  );
  if (time == null) return null;
  return combineDateAndTime(date, time);
}

void safeSnack(BuildContext context, Object error, String fallback) {
  final message = error is FormatException ? error.message : fallback;
  if (context.mounted) showSnack(context, message);
}
