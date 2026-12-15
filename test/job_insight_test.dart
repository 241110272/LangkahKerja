import 'package:flutter_test/flutter_test.dart';
import 'package:langkah_kerja/services/job_insight.dart';

void main() {
  test('membaca gaji Rupiah bulanan dan tahunan', () {
    final monthly = parseMonthlyRupiah('Rp 14.000.000 – Rp 20.000.000 / bulan');
    expect(monthly?.low, 14000000);
    expect(monthly?.high, 20000000);
    expect(parseMonthlyRupiah('Rp 180.000.000 / tahun')?.low, 15000000);
    expect(parseMonthlyRupiah('USD 2.000 / bulan'), isNull);
  });

  test('ringkasan gaji membandingkan dengan UMP daerah', () {
    final salary = parseMonthlyRupiah('Rp 14.000.000 – Rp 20.000.000 / bulan');
    final wage = minimumWageFor('Bandung, Jawa Barat');
    expect(wage?.province, 'Jawa Barat');
    expect(wageStatusLabel(salary, wage), 'Gaji di atas UMP Jawa Barat');
    final low = parseMonthlyRupiah('Rp 1.500.000 / bulan');
    expect(wageStatusLabel(low, wage), 'Gaji di bawah UMP Jawa Barat');
    expect(minimumWageFor('Remote'), isNull);
  });

  test('fleksibilitas dan tipe pekerjaan diringkas sederhana', () {
    expect(
      workFlexibilitySummary(
        remote: true,
        location: 'Remote',
        jobTypes: const ['Magang'],
      ),
      'Remote · Magang',
    );
    expect(
      workFlexibilitySummary(
        remote: false,
        location: 'Bandung (Hybrid)',
        jobTypes: const ['Penuh Waktu'],
      ),
      'Hybrid · Penuh Waktu',
    );
  });
}
