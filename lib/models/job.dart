import 'package:html/parser.dart' as html;
import 'package:characters/characters.dart';

enum ApplicationStatus {
  planned('Akan dilamar'),
  applied('Sudah dilamar'),
  assessment('Tes Seleksi'),
  interview('Wawancara'),
  accepted('Diterima'),
  rejected('Ditolak');

  const ApplicationStatus(this.label);
  final String label;
}

/// Fakta kerja layak yang dinyatakan sendiri oleh perusahaan. Aplikasi tidak
/// memverifikasi klaim ini.
const fairWorkBenefits = <String>[
  'BPJS Kesehatan',
  'BPJS Ketenagakerjaan',
  'Asuransi kesehatan tambahan',
  'Cuti berbayar',
  'Upah lembur',
  'Anggaran belajar',
];

class Job {
  const Job({
    required this.id,
    required this.title,
    required this.company,
    required this.location,
    required this.description,
    required this.url,
    this.remote = false,
    this.tags = const [],
    this.demo = false,
    this.createdAt,
    this.deadline,
    this.jobTypes = const [],
    this.source = 'LangkahKerja',
    this.salary,
    this.salaryMin,
    this.salaryMax,
    this.benefits = const [],
    this.weeklyHours,
    this.growthNote,
    this.applyEmail,
    this.applyInApp = false,
  });
  final String id, title, company, location, description, url;
  final bool remote, demo;
  final int? createdAt;
  final int? salaryMin, salaryMax, weeklyHours;
  final List<String> benefits;
  final String? growthNote;
  // Local calendar date, inclusive through the last day.
  final DateTime? deadline;
  int? daysLeft(DateTime now) {
    final d = deadline;
    if (d == null) return null;
    return DateTime.utc(
      d.year,
      d.month,
      d.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  }

  int? get remaining => daysLeft(DateTime.now());
  bool get closed => (remaining ?? 1) < 0;
  bool get endingSoon => switch (remaining ?? -1) {
    >= 0 && <= 3 => true,
    _ => false,
  };
  String get deadlineText => switch (remaining) {
    null => 'Tanpa batas tanggal',
    < 0 => 'Ditutup',
    0 => 'Terakhir hari ini',
    1 => 'Berakhir besok',
    final n => 'Tersisa $n hari',
  };

  final List<String> tags;
  final List<String> jobTypes;
  final String source;
  final String? salary;
  final String? applyEmail;
  final bool applyInApp;

  factory Job.fromJson(Map<String, dynamic> json) {
    final id = '${json['slug'] ?? ''}'.trim();
    final title = '${json['title'] ?? ''}'.trim();
    final company = '${json['company_name'] ?? ''}'.trim();
    if (id.isEmpty ||
        title.isEmpty ||
        company.isEmpty ||
        id.length > 500 ||
        title.characters.length > 500 ||
        company.characters.length > 300) {
      throw const FormatException('Data lowongan tidak lengkap');
    }
    return Job(
      id: id,
      title: title,
      company: company,
      location: json['location'] as String? ?? 'Tidak disebutkan',
      description: json['description'] as String? ?? '',
      url: json['url'] as String? ?? '',
      applyEmail:
          json['apply_email'] is String &&
              isValidEmail(json['apply_email'] as String)
          ? (json['apply_email'] as String).trim()
          : null,
      applyInApp: json['apply_in_app'] == true,
      remote: json['remote'] == true,
      tags: (json['tags'] as List? ?? []).whereType<String>().take(20).toList(),
      jobTypes: (json['job_types'] as List? ?? [])
          .whereType<String>()
          .take(20)
          .toList(),
      source: '${json['source'] ?? 'LangkahKerja'}',
      salary:
          json['salary'] is String &&
              (json['salary'] as String).trim().isNotEmpty
          ? (json['salary'] as String).trim()
          : null,
      salaryMin: _validSalary(json['salary_min']),
      salaryMax:
          _validSalary(json['salary_min']) != null &&
              _validSalary(json['salary_max']) != null &&
              _validSalary(json['salary_max'])! <
                  _validSalary(json['salary_min'])!
          ? _validSalary(json['salary_min'])
          : _validSalary(json['salary_max']),
      benefits: (json['benefits'] as List? ?? const [])
          .whereType<String>()
          .where(fairWorkBenefits.contains)
          .toSet()
          .take(fairWorkBenefits.length)
          .toList(),
      weeklyHours:
          json['weekly_hours'] is num &&
              (json['weekly_hours'] as num) >= 1 &&
              (json['weekly_hours'] as num) <= 168
          ? (json['weekly_hours'] as num).toInt()
          : null,
      growthNote:
          json['growth_note'] is String &&
              (json['growth_note'] as String).trim().isNotEmpty
          ? (json['growth_note'] as String)
                .trim()
                .characters
                .take(300)
                .toString()
          : null,
      deadline: DateTime.tryParse('${json['deadline']}'),
      demo: json['demo'] == true,
      createdAt:
          json['created_at'] is num &&
              (json['created_at'] as num) >= 0 &&
              (json['created_at'] as num) <= 4102444800
          ? (json['created_at'] as num).toInt()
          : null,
    );
  }
  Map<String, dynamic> toJson() => {
    'slug': id,
    'title': title,
    'company_name': company,
    'location': location,
    'description': description,
    'url': url,
    'remote': remote,
    'tags': tags,
    'demo': demo,
    'created_at': createdAt,
    if (deadline != null)
      'deadline': deadline!.toIso8601String().split('T').first,
    'job_types': jobTypes,
    'source': source,
    'salary': salary,
    if (salaryMin != null) 'salary_min': salaryMin,
    if (salaryMax != null) 'salary_max': salaryMax,
    if (benefits.isNotEmpty) 'benefits': benefits,
    if (weeklyHours != null) 'weekly_hours': weeklyHours,
    if (growthNote != null) 'growth_note': growthNote,
    if (applyEmail != null) 'apply_email': applyEmail,
    if (applyInApp) 'apply_in_app': true,
  };

  String get displayLocation {
    final place = location.trim();
    if (!remote) return place.isEmpty ? 'Lokasi belum dicantumkan' : place;
    if (place.isEmpty || place.toLowerCase() == 'remote') return 'Remote';
    return place.toLowerCase().contains('remote') ? place : 'Remote · $place';
  }

  String get plainDescription => html.parseFragment(description).text ?? '';
  String get searchableText =>
      '$title $company $location ${tags.join(' ')} ${jobTypes.join(' ')} $plainDescription'
          .toLowerCase();
  Uri? get applicationUri => safeExternalUri(url);
  String? get validApplyEmail => applyEmail != null && isValidEmail(applyEmail!)
      ? applyEmail!.trim()
      : null;
  bool get canApplyExternally =>
      validApplyEmail != null || applicationUri != null;

  String get safeDescription {
    final fragment = html.parseFragment(description);
    for (final element in fragment.querySelectorAll(
      'script,style,iframe,object,embed,img,video,audio,form,input,svg,link,meta,base,source,track',
    )) {
      element.remove();
    }
    for (final element in fragment.querySelectorAll('*')) {
      final href = element.attributes['href'];
      element.attributes.clear();
      if (element.localName == 'a' &&
          href != null &&
          safeExternalUri(href) != null) {
        element.attributes['href'] = href;
      }
    }
    return fragment.outerHtml;
  }
}

int? _validSalary(dynamic value) {
  if (value is! num) return null;
  final amount = value.toInt();
  return amount > 0 && amount <= 1000000000000 && value == amount
      ? amount
      : null;
}

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

bool isValidEmail(String value) => _emailPattern.hasMatch(value.trim());

Uri? safeExternalUri(String value) {
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  return uri;
}

const demoJobs = [
  Job(
    id: 'demo-design',
    title: 'Junior UI/UX Designer',
    company: 'Studio Tumbuh',
    location: 'Jakarta, Indonesia',
    remote: true,
    demo: true,
    url: '',
    tags: ['Design', 'Figma', 'Junior'],
    description:
        '<h3>Tentang pekerjaan</h3><p>Bantu tim merancang pengalaman digital yang mudah digunakan. Ini adalah lowongan simulasi untuk demo aplikasi.</p><h3>Tanggung jawab</h3><ul><li>Membuat wireframe dan prototipe di Figma.</li><li>Melakukan riset pengguna bersama tim.</li><li>Berkolaborasi dengan developer.</li></ul><h3>Persyaratan</h3><ul><li>Memiliki portofolio desain, termasuk proyek kuliah.</li><li>Memahami dasar UI dan UX.</li><li>Terbuka untuk fresh graduate.</li></ul>',
  ),
  Job(
    id: 'demo-flutter',
    title: 'Flutter Developer Intern',
    company: 'Ruang Digital',
    location: 'Bandung, Indonesia',
    demo: true,
    url: '',
    tags: ['Flutter', 'Technology', 'Internship'],
    description:
        '<h3>Tentang pekerjaan</h3><p>Lowongan simulasi magang pengembangan aplikasi mobile.</p><h3>Yang akan kamu kerjakan</h3><ul><li>Membangun tampilan Flutter yang responsif.</li><li>Menghubungkan aplikasi dengan REST API.</li></ul><h3>Persyaratan</h3><p>Memahami Dart, Git, dan dasar Flutter. Mahasiswa dipersilakan.</p>',
  ),
  Job(
    id: 'demo-marketing',
    title: 'Digital Marketing Associate',
    company: 'Kawan Usaha',
    location: 'Surabaya, Indonesia',
    remote: true,
    demo: true,
    url: '',
    tags: ['Marketing', 'Content'],
    description:
        '<h3>Tentang pekerjaan</h3><p>Lowongan simulasi untuk membantu UMKM menjangkau pelanggan melalui kampanye digital.</p><h3>Persyaratan</h3><ul><li>Terampil menyusun konten.</li><li>Memahami analitik media sosial.</li></ul>',
  ),
  Job(
    id: 'demo-data',
    title: 'Junior Data Analyst',
    company: 'Arah Data',
    location: 'Yogyakarta, Indonesia',
    demo: true,
    url: '',
    tags: ['Data', 'SQL', 'Junior'],
    description:
        '<h3>Tentang pekerjaan</h3><p>Lowongan simulasi analis data untuk lulusan baru.</p><h3>Persyaratan</h3><p>Memahami spreadsheet, SQL, dan visualisasi data.</p>',
  ),
];
