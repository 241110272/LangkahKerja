import '../models/job.dart';

class MinimumWage {
  const MinimumWage(this.province, this.amount, this.year);
  final String province;
  final int amount;
  final int year;
}

const minimumWages = <String, MinimumWage>{
  'DKI Jakarta': MinimumWage('DKI Jakarta', 5396761, 2025),
  'Jawa Barat': MinimumWage('Jawa Barat', 2191232, 2025),
  'Jawa Tengah': MinimumWage('Jawa Tengah', 2036947, 2025),
  'DI Yogyakarta': MinimumWage('DI Yogyakarta', 2264081, 2025),
  'Jawa Timur': MinimumWage('Jawa Timur', 2305985, 2025),
  'Banten': MinimumWage('Banten', 2727812, 2025),
  'Bali': MinimumWage('Bali', 2996560, 2025),
};

class SalarySummary {
  const SalarySummary(this.low, this.high);
  final int low;
  final int high;
}

SalarySummary? parseMonthlyRupiah(String? salary) {
  if (salary == null || !salary.toLowerCase().contains('rp')) return null;
  final matches = RegExp(
    r'rp\s*([\d.,]+)',
  ).allMatches(salary.toLowerCase()).toList();
  if (matches.isEmpty) return null;
  int? read(RegExpMatch match) {
    final digits = match.group(1)!.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : int.tryParse(digits);
  }

  final values = matches
      .map(read)
      .whereType<int>()
      .where((v) => v > 0)
      .toList();
  if (values.isEmpty) return null;
  var low = values.first;
  var high = values.length > 1 ? values[1] : values.first;
  if (high < low) {
    final temp = low;
    low = high;
    high = temp;
  }
  if (salary.toLowerCase().contains('tahun') ||
      salary.toLowerCase().contains('year')) {
    low = (low / 12).round();
    high = (high / 12).round();
  }
  return SalarySummary(low, high);
}

/// Structured pay wins. Legacy free-text Rupiah values are parsed as a
/// fallback; anything ambiguous stays unknown instead of being guessed.
SalarySummary? salaryForJob(Job job) {
  final low = job.salaryMin;
  if (low != null && low > 0) {
    final high = job.salaryMax;
    return SalarySummary(low, high != null && high >= low ? high : low);
  }
  return parseMonthlyRupiah(job.salary);
}

String jobSalaryLabel(Job job) {
  final salary = salaryForJob(job);
  if (salary == null) {
    final raw = job.salary?.trim();
    return raw == null || raw.isEmpty ? 'Belum dicantumkan' : raw;
  }
  return salary.low == salary.high
      ? '${formatRupiahValue(salary.low)} / bulan'
      : '${formatRupiahValue(salary.low)} – ${formatRupiahValue(salary.high)} / bulan';
}

String salaryRangeText(SalarySummary salary) => salary.low == salary.high
    ? '${formatRupiahValue(salary.low)} / bulan'
    : '${formatRupiahValue(salary.low)} – ${formatRupiahValue(salary.high)} / bulan';

/// Picks the closest preceding UMP if a location spans several regions.
MinimumWage? minimumWageFor(String location) {
  final text = location.toLowerCase();
  if (text.contains('jakarta')) return minimumWages['DKI Jakarta'];
  if (text.contains('bandung') || text.contains('jawa barat')) {
    return minimumWages['Jawa Barat'];
  }
  if (text.contains('yogyakarta') || text.contains('jogja')) {
    return minimumWages['DI Yogyakarta'];
  }
  if (text.contains('surabaya') ||
      text.contains('jawa timur') ||
      text.contains('malang')) {
    return minimumWages['Jawa Timur'];
  }
  if (text.contains('semarang') || text.contains('jawa tengah')) {
    return minimumWages['Jawa Tengah'];
  }
  if (text.contains('banten') ||
      text.contains('tangerang') ||
      text.contains('serang')) {
    return minimumWages['Banten'];
  }
  if (text.contains('bali') || text.contains('denpasar')) {
    return minimumWages['Bali'];
  }
  return null;
}

String formatRupiahValue(num value) {
  final digits = value.round().abs().toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
  return 'Rp $digits';
}

String wageStatusLabel(SalarySummary? salary, MinimumWage? wage) {
  if (salary == null) return 'Gaji belum dicantumkan dalam Rupiah';
  if (wage == null) return 'Patokan UMP daerah belum tersedia';
  if (salary.low >= wage.amount) return 'Gaji di atas UMP ${wage.province}';
  return 'Gaji di bawah UMP ${wage.province}';
}

String workFlexibilitySummary({
  required bool remote,
  required String location,
  required List<String> jobTypes,
}) {
  final place = remote
      ? 'Remote'
      : location.toLowerCase().contains('(hybrid)')
      ? 'Hybrid'
      : 'Di kantor';
  final type = jobTypes.isEmpty
      ? 'Tipe pekerjaan belum dicantumkan'
      : jobTypes.first;
  return '$place · $type';
}
