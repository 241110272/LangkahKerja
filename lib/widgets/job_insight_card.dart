import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/job_insight.dart';
import '../theme.dart';
import 'ui.dart';

/// Shows stated monthly salary, regional minimum wage reference, and work
/// arrangement for a job posting.
class JobInsightCard extends StatelessWidget {
  const JobInsightCard({super.key, required this.job});
  final Job job;

  @override
  Widget build(BuildContext context) {
    final salary = salaryForJob(job);
    final wage = minimumWageFor(job.location);
    final salaryText = jobSalaryLabel(job);
    final status = wageStatusLabel(salary, wage);
    final hasComparison = salary != null && wage != null;
    final above = hasComparison && salary.low >= wage.amount;
    final hasOfferDetails =
        job.benefits.isNotEmpty ||
        job.weeklyHours != null ||
        job.growthNote?.isNotEmpty == true;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.fact_check_outlined, size: 20, color: pine),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ringkasan lowongan',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _InsightRow(
            icon: Icons.payments_outlined,
            label: 'Gaji bulanan',
            value: salaryText,
          ),
          const SizedBox(height: 10),
          _InsightRow(
            icon: Icons.balance_rounded,
            label: wage == null
                ? 'Patokan UMP'
                : 'UMP ${wage.province} ${wage.year}',
            value: wage == null ? status : formatRupiahValue(wage.amount),
            trailing: hasComparison
                ? StatusBadge(
                    above ? 'Di atas UMP' : 'Di bawah UMP',
                    tone: above ? BadgeTone.success : BadgeTone.warning,
                  )
                : null,
          ),
          const SizedBox(height: 10),
          _InsightRow(
            icon: Icons.schedule_outlined,
            label: 'Sistem kerja',
            value: workFlexibilitySummary(
              remote: job.remote,
              location: job.location,
              jobTypes: job.jobTypes,
            ),
          ),
          if (hasOfferDetails) ...[
            const Divider(height: 24),
            const Row(
              children: [
                Icon(Icons.handshake_outlined, size: 20, color: pine),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Yang ditawarkan perusahaan',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (job.benefits.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final benefit in job.benefits)
                    StatusBadge(benefit, tone: BadgeTone.success),
                ],
              ),
            if (job.weeklyHours != null) ...[
              if (job.benefits.isNotEmpty) const SizedBox(height: 10),
              _InsightRow(
                icon: Icons.access_time_rounded,
                label: 'Jam kerja',
                value: 'Sekitar ${job.weeklyHours} jam / minggu',
              ),
            ],
            if (job.growthNote?.isNotEmpty == true) ...[
              const SizedBox(height: 10),
              _InsightRow(
                icon: Icons.trending_up_rounded,
                label: 'Peluang tumbuh',
                value: job.growthNote!,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: muted),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: muted)),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: ink,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 8), trailing!],
    ],
  );
}
