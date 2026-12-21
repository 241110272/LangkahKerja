import '../services/job_insight.dart';
import 'job.dart';
import 'skill_match.dart';

String _skillKey(String value) =>
    value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Explicit, explainable fit between a job and the seeker's active goal.
/// Missing pay data never counts as meeting the income target.
class GoalFit {
  const GoalFit({
    required this.relatedToTarget,
    required this.salaryKnown,
    required this.meetsIncomeTarget,
    required this.matchedSkills,
    required this.missingSkills,
    required this.targetJobId,
    required this.incomeFloor,
  });

  final bool relatedToTarget;
  final bool salaryKnown;
  final bool meetsIncomeTarget;
  final List<String> matchedSkills;
  final List<String> missingSkills;
  final String targetJobId;
  final int incomeFloor;

  bool get qualifies => relatedToTarget && salaryKnown && meetsIncomeTarget;

  String get incomeLabel {
    if (!salaryKnown) return 'Gaji belum dicantumkan';
    return meetsIncomeTarget
        ? 'Memenuhi target penghasilan'
        : 'Di bawah target penghasilan';
  }

  List<String> get reasons => [
    if (relatedToTarget) 'Sesuai peran atau keahlian lowongan tujuan',
    if (meetsIncomeTarget) 'Gaji minimum mencapai targetmu',
    if (matchedSkills.isNotEmpty)
      '${matchedSkills.length} keahlian cocok dengan profil',
  ];

  List<String> get gaps => [
    if (!salaryKnown) 'Gaji belum dicantumkan perusahaan',
    if (salaryKnown && !meetsIncomeTarget) 'Gaji masih di bawah targetmu',
    if (missingSkills.isNotEmpty)
      'Belum tercantum di profil: ${missingSkills.join(', ')}',
  ];
}

GoalFit evaluateGoalFit({
  required Map<String, dynamic> goal,
  required Job job,
  required String profileSkills,
}) {
  final target = goal['job'] is Map
      ? Map<String, dynamic>.from(goal['job'] as Map)
      : <String, dynamic>{};
  final targetId = '${target['slug'] ?? goal['targetJobId'] ?? ''}';
  final targetTags = (target['tags'] as List? ?? const [])
      .whereType<String>()
      .map(_skillKey)
      .where((tag) => tag.isNotEmpty)
      .toSet();
  final jobTags = job.tags
      .map(_skillKey)
      .where((tag) => tag.isNotEmpty)
      .toSet();
  final related =
      job.id == targetId ||
      targetTags.isEmpty ||
      targetTags.intersection(jobTags).isNotEmpty;
  final salary = salaryForJob(job);
  final floor = (goal['incomeFloor'] as num?)?.toInt() ?? 0;
  final match = SkillMatch(job, profileSkills);
  return GoalFit(
    relatedToTarget: related,
    salaryKnown: salary != null,
    meetsIncomeTarget: salary != null && floor > 0 && salary.low >= floor,
    matchedSkills: match.matched,
    missingSkills: match.missing,
    targetJobId: targetId,
    incomeFloor: floor,
  );
}

/// Four milestone groups keep the growth plan short; details are derived from
/// real app activity rather than manual checkboxes.
class GrowthMilestone {
  const GrowthMilestone({
    required this.id,
    required this.title,
    required this.description,
    required this.done,
    this.actionLabel,
  });
  final String id, title, description;
  final bool done;
  final String? actionLabel;
}
