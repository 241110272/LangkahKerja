import 'job.dart';

class SkillMatch {
  final List<String> matched = [], missing = [], unique = [];
  SkillMatch(Job job, String profile) {
    String key(String s) =>
        s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final owned = profile.split(RegExp(r'[,;\n]')).map(key).toSet();
    final seen = <String>{};
    for (final tag in job.tags) {
      final k = key(tag);
      if (k.isEmpty || !seen.add(k)) continue;
      unique.add(tag.trim());
      (owned.contains(k) ? matched : missing).add(tag.trim());
    }
  }
  int get total => matched.length + missing.length;
  int? get score => total == 0 ? null : (100 * matched.length / total).round();
  String get label =>
      score == null ? 'Keahlian tidak tercantum' : '$score% cocok';
}
