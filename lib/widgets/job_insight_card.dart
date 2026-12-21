import 'package:flutter/material.dart';

import '../models/job.dart';
import '../services/job_insight.dart';
import '../theme.dart';
import 'ui.dart';

/// Simple, factual job card replacing the old calculator: no inputs, no
/// assumptions. Shows stated monthly salary, regional minimum wage reference,
/// and work flexibility so decisions are easier.
class JobInsightCard extends StatelessWidget {
  const JobInsightCard({super.key, required this.job});
  final Job job;

  @override
  Widget build(BuildContext context) {
    final salary = salaryForJob(job);
    final wage = minimumWageFor(job.location);
    final salaryText = jobSalaryLabel(job);
    final status = wageStatusLabel(salary, wage);
    final above = salary != null && wage != null && salary.low >= wage.amount;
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
          const SizedBox(height: 4),
          const Text(
            'Fakta penting tanpa hitungan rumit.',
            style: TextStyle(fontSize: 12, color: muted),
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
            label: 'Patokan UMP',
            value: wage == null
                ? status
                : '${formatRupiahValue(wage.amount)} (${wage.year})',
            trailing: wage == null
                ? null
                : StatusBadge(
                    above ? 'Di atas UMP' : 'Di bawah UMP',
                    tone: above ? BadgeTone.success : BadgeTone.warning,
                  ),
          ),
          if (wage != null) ...[
            const SizedBox(height: 4),
            Text(
              '$status. UMP adalah referensi umum; ketentuan perusahaan bisa berbeda.',
              style: const TextStyle(fontSize: 11, color: muted, height: 1.45),
            ),
          ],
          const SizedBox(height: 10),
          _InsightRow(
            icon: Icons.schedule_outlined,
            label: 'Fleksibilitas kerja',
            value: workFlexibilitySummary(
              remote: job.remote,
              location: job.location,
              jobTypes: job.jobTypes,
            ),
          ),
          const Divider(height: 26),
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
          const SizedBox(height: 8),
          if (job.benefits.isEmpty &&
              job.weeklyHours == null &&
              (job.growthNote == null || job.growthNote!.isEmpty))
            const Text(
              'Perusahaan belum mencantumkan tunjangan, jam kerja, atau catatan pertumbuhan untuk lowongan ini.',
              style: TextStyle(fontSize: 12, color: muted, height: 1.45),
            )
          else ...[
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
              const SizedBox(height: 8),
              Text(
                'Jam kerja: sekitar ${job.weeklyHours} jam per minggu',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (job.growthNote?.isNotEmpty == true) ...[
              const SizedBox(height: 8),
              Text(
                'Peluang tumbuh: ${job.growthNote}',
                style: const TextStyle(fontSize: 12, height: 1.45),
              ),
            ],
            const SizedBox(height: 6),
            const Text(
              'Dinyatakan perusahaan · belum diverifikasi LangkahKerja.',
              style: TextStyle(fontSize: 11, color: muted),
            ),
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
