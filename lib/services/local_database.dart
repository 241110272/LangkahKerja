import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/account.dart';
import '../models/job.dart';
import 'job_insight.dart';
import 'persistence.dart';

/// Account-scoped local database on top of the existing persistence layer.
///
/// SQLite document storage is used on Android/iOS and SharedPreferences on web
/// and desktop. The single JSON document contains account records and
/// per-account workspace collections so registration works without a server.
class LocalDatabase {
  LocalDatabase._(this.prefs, this.persistence, this._doc);

  final SharedPreferences prefs;
  final AppPersistence persistence;
  final Map<String, dynamic> _doc;
  Future<void> _writes = Future.value();

  static const _sessionKey = 'langkahkerja.session.v1';
  static const _schema = 7;
  static const _onboardingKey = 'langkahkerja.onboarding.v1';
  static const demoSeekerId = 'demo-seeker';
  static const demoEmployerId = 'demo-employer';
  static const demoSeekerEmail = 'pelamar@langkahkerja.id';
  static const demoEmployerEmail = 'perusahaan@langkahkerja.id';
  static const demoPassword = 'demo1234';

  static Future<LocalDatabase> open(
    SharedPreferences prefs, {
    AppPersistence? persistence,
  }) async {
    final store = persistence ?? await AppPersistence.open(prefs);
    final raw =
        store.initialState ??
        prefs.getString(AppPersistence.stateKey) ??
        prefs.getString('langkahkerja.v1');
    Map<String, dynamic>? parsed;
    if (raw != null) {
      try {
        final value = jsonDecode(raw);
        if (value is Map) parsed = Map<String, dynamic>.from(value);
      } catch (_) {
        parsed = null;
      }
    }
    final db = LocalDatabase._(prefs, store, <String, dynamic>{});
    if (parsed != null && const [5, 6, 7].contains(parsed['schema'])) {
      db._doc.addAll(parsed);
      if (parsed['schema'] != _schema) db._upgradeTo7();
    } else if (parsed != null &&
        (parsed['schema'] == 3 || parsed['schema'] == 4)) {
      db._doc.addAll(parsed);
      db._upgradeFrom3();
    } else {
      db._initFresh();
      if (parsed != null && parsed.isNotEmpty) {
        db._migrateLegacy(parsed);
      }
    }
    db._ensureStructure();
    return db;
  }

  bool get hasSeenOnboarding => prefs.getBool(_onboardingKey) == true;

  Future<void> completeOnboarding() => prefs.setBool(_onboardingKey, true);

  /// v7 adds structured pay and fair-work facts. Existing jobs keep their
  /// values: only unambiguous Rupiah text becomes a range, and only seeded
  /// demo jobs receive example benefits. Real employer claims are never filled
  /// in automatically.
  void _upgradeTo7() {
    _doc['schema'] = _schema;
    _ensureStructure();
    final demo = {for (final job in _demoJobs(DateTime.now())) job.id: job};
    final entries = (_doc['employerJobs'] as List).whereType<Map>().toList();
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final raw = entry['job'];
      if (raw is! Map) continue;
      try {
        final job = Job.fromJson(Map<String, dynamic>.from(raw));
        final enriched = job.toJson();
        if (job.salaryMin == null) {
          final parsed = parseMonthlyRupiah(job.salary);
          if (parsed != null) {
            enriched['salary_min'] = parsed.low;
            enriched['salary_max'] = parsed.high;
          }
        }
        final sample = entry['employerId'] == demoEmployerId
            ? demo[job.id]
            : null;
        if (sample != null) {
          enriched['benefits'] = sample.benefits;
          enriched['weekly_hours'] = sample.weeklyHours;
          enriched['growth_note'] = sample.growthNote;
        }
        entries[i] = {...Map<String, dynamic>.from(entry), 'job': enriched};
      } catch (_) {
        continue;
      }
    }
    _doc['employerJobs'] = entries;
    unawaited(flush());
  }

  void _upgradeFrom3() {
    _doc['schema'] = _schema;
    _ensureStructure();
    final seeded = _demoJobs(DateTime.now());
    final jobs = (_doc['employerJobs'] as List)
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList();
    for (final job in seeded) {
      final index = jobs.indexWhere(
        (entry) =>
            entry['employerId'] == demoEmployerId &&
            (entry['job'] as Map?)?['slug'] == job.id,
      );
      final entry = {'employerId': demoEmployerId, 'job': job.toJson()};
      if (index >= 0) {
        jobs[index] = entry;
      } else {
        jobs.add(entry);
      }
    }
    _doc['employerJobs'] = jobs;
    _syncSampleApplicant(seeded.first);
  }

  void _syncSampleApplicant(Job sample) {
    if (_recordById(demoSeekerId) == null ||
        _recordById(demoEmployerId) == null) {
      return;
    }
    final now = DateTime.now();
    final applicantId = 'app-${sample.id}-$demoSeekerId';
    final applicants = (_doc['applicants'] as List)
        .whereType<Map>()
        .where(
          (item) =>
              !['sample-cand-1', 'sample-cand-2'].contains(item['id']) &&
              item['id'] != applicantId,
        )
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    applicants.add({
      'id': applicantId,
      'employerId': demoEmployerId,
      'jobId': sample.id,
      'jobTitle': sample.title,
      'applicantUserId': demoSeekerId,
      'candidateName': 'Alya Putri',
      'candidateEmail': demoSeekerEmail,
      'candidatePhone': '081234567890',
      'status': 'Wawancara',
      'appliedAt': now.subtract(const Duration(days: 3)).toIso8601String(),
      'notes':
          'Pelamar dari akun LangkahKerja. Portofolio dan komunikasi kuat.',
    });
    _doc['applicants'] = applicants;
    final apps = _nested('applications', demoSeekerId);
    apps.putIfAbsent(sample.id, () {
      return {
        'status': 'interview',
        'job': sample.toJson(),
        'note': '',
        'followUp': null,
        'timeline': [
          {
            'status': 'interview',
            'at': now.subtract(const Duration(days: 1)).toIso8601String(),
          },
          {
            'status': 'applied',
            'at': now.subtract(const Duration(days: 3)).toIso8601String(),
          },
        ],
      };
    });
    _setNested('applications', demoSeekerId, apps);
  }

  Job _makeJob({
    required String id,
    required String title,
    required String location,
    required String salary,
    required String type,
    required List<String> tags,
    required String description,
    required String requirements,
    required DateTime createdAt,
    bool remote = false,
    String? growthNote,
  }) {
    final pay = parseMonthlyRupiah(salary);
    return Job(
      id: id,
      title: title,
      company: 'Ruang Digital',
      location: location,
      remote: remote,
      applyInApp: true,
      jobTypes: [type],
      tags: tags,
      salary: salary,
      salaryMin: pay?.low,
      salaryMax: pay?.high,
      benefits: const [
        'BPJS Kesehatan',
        'BPJS Ketenagakerjaan',
        'Cuti berbayar',
        'Anggaran belajar',
      ],
      weeklyHours: 40,
      growthNote:
          growthNote ??
          'Ulasan kinerja dua kali setahun dan anggaran belajar untuk keterampilan baru.',
      source: 'Perusahaan di LangkahKerja',
      url: '',
      description:
          '<h3>Deskripsi pekerjaan</h3><p>$description</p><h3>Persyaratan</h3><ul>${requirements.split('; ').map((item) => '<li>$item</li>').join()}</ul>',
      createdAt: createdAt.millisecondsSinceEpoch ~/ 1000,
    );
  }

  List<Job> _demoJobs(DateTime now) => [
    _makeJob(
      id: 'sample-employer-mobile',
      title: 'Senior Mobile Engineer (Flutter)',
      location: 'Bandung, Jawa Barat (Hybrid)',
      salary: 'Rp 14.000.000 – Rp 20.000.000 / bulan',
      type: 'Penuh Waktu',
      tags: const ['Flutter', 'Dart', 'REST API'],
      description:
          'Membangun aplikasi mobile Flutter yang rapi, cepat, dan mudah dirawat bersama tim produk.',
      requirements:
          'Menguasai Flutter dan Dart; Memahami REST API dan pengujian aplikasi; Mampu bekerja dalam tim lintas fungsi',
      createdAt: now.subtract(const Duration(days: 9)),
    ),
    _makeJob(
      id: 'ruangdigital-backend',
      title: 'Backend Engineer (Go)',
      location: 'Jakarta Selatan (Hybrid)',
      salary: 'Rp 12.000.000 – Rp 18.000.000 / bulan',
      type: 'Penuh Waktu',
      tags: const ['Go', 'PostgreSQL', 'Docker'],
      description:
          'Merancang dan mengembangkan layanan backend untuk produk digital Ruang Digital.',
      requirements:
          'Menguasai Go atau bahasa backend lain; Terbiasa dengan PostgreSQL dan REST API; Memahami Docker',
      createdAt: now.subtract(const Duration(days: 8)),
    ),
    _makeJob(
      id: 'ruangdigital-designer',
      title: 'UI/UX Designer',
      location: 'Bandung, Jawa Barat (Hybrid)',
      salary: 'Rp 8.000.000 – Rp 12.000.000 / bulan',
      type: 'Penuh Waktu',
      tags: const ['Figma', 'UX Research', 'Prototyping'],
      description:
          'Merancang pengalaman digital yang sederhana dan menyenangkan untuk pengguna.',
      requirements:
          'Portofolio desain UI/UX; Menguasai Figma; Terbiasa melakukan riset pengguna',
      createdAt: now.subtract(const Duration(days: 7)),
    ),
    _makeJob(
      id: 'ruangdigital-data',
      title: 'Data Analyst',
      location: 'Jakarta, Indonesia',
      remote: true,
      salary: 'Rp 9.000.000 – Rp 13.000.000 / bulan',
      type: 'Penuh Waktu',
      tags: const ['SQL', 'Python', 'Data Visualization'],
      description:
          'Mengolah data produk dan menyusun laporan yang membantu keputusan bisnis.',
      requirements:
          'Menguasai SQL; Terbiasa dengan Python atau spreadsheet lanjutan; Teliti dan komunikatif',
      createdAt: now.subtract(const Duration(days: 6)),
    ),
    _makeJob(
      id: 'ruangdigital-marketing',
      title: 'Digital Marketing Specialist',
      location: 'Remote',
      remote: true,
      salary: 'Rp 7.000.000 – Rp 10.000.000 / bulan',
      type: 'Penuh Waktu',
      tags: const ['SEO', 'Content', 'Analytics'],
      description:
          'Merencanakan dan menjalankan kampanye digital untuk meningkatkan jangkauan produk.',
      requirements:
          'Memahami SEO dan media sosial; Terbiasa membaca data analitik; Kreatif menulis konten',
      createdAt: now.subtract(const Duration(days: 5)),
    ),
    _makeJob(
      id: 'ruangdigital-pm',
      title: 'Product Manager',
      location: 'Jakarta Selatan (Hybrid)',
      salary: 'Rp 15.000.000 – Rp 22.000.000 / bulan',
      type: 'Penuh Waktu',
      tags: const ['Product Strategy', 'Agile', 'Roadmap'],
      description:
          'Memimpin pengembangan produk dari riset kebutuhan hingga rilis.',
      requirements:
          'Pengalaman mengelola produk digital; Terbiasa dengan Agile; Komunikasi dan koordinasi kuat',
      createdAt: now.subtract(const Duration(days: 4)),
    ),
    _makeJob(
      id: 'ruangdigital-qa',
      title: 'Quality Assurance Engineer',
      location: 'Bandung, Jawa Barat',
      salary: 'Rp 8.000.000 – Rp 11.000.000 / bulan',
      type: 'Penuh Waktu',
      tags: const ['Manual Testing', 'Automation', 'QA'],
      description: 'Memastikan kualitas aplikasi sebelum dirilis ke pengguna.',
      requirements:
          'Memahami pengujian manual dan otomatis; Teliti menulis skenario uji; Terbiasa dengan bug tracker',
      createdAt: now.subtract(const Duration(days: 3)),
    ),
    _makeJob(
      id: 'ruangdigital-hr',
      title: 'Human Resources Generalist',
      location: 'Jakarta Selatan',
      salary: 'Rp 7.000.000 – Rp 9.000.000 / bulan',
      type: 'Penuh Waktu',
      tags: const ['Rekrutmen', 'Administrasi', 'Komunikasi'],
      description:
          'Mendukung proses rekrutmen, administrasi karyawan, dan budaya kerja.',
      requirements:
          'Memahami dasar rekrutmen; Rapi dalam administrasi; Komunikasi empatik',
      createdAt: now.subtract(const Duration(days: 2)),
    ),
    _makeJob(
      id: 'ruangdigital-writer',
      title: 'Content Writer (Magang)',
      location: 'Remote',
      remote: true,
      salary: 'Rp 3.000.000 – Rp 4.000.000 / bulan',
      type: 'Magang',
      tags: const ['Menulis', 'SEO', 'Kreatif'],
      description:
          'Menulis artikel dan konten media sosial bersama tim pemasaran.',
      requirements:
          'Suka menulis dan riset sederhana; Memahami ejaan bahasa Indonesia; Terbuka untuk mahasiswa',
      createdAt: now.subtract(const Duration(days: 1)),
    ),
    _makeJob(
      id: 'ruangdigital-cs',
      title: 'Customer Success Associate',
      location: 'Surabaya, Jawa Timur',
      salary: 'Rp 6.000.000 – Rp 8.000.000 / bulan',
      type: 'Penuh Waktu',
      tags: const ['Komunikasi', 'CRM', 'Pelayanan'],
      description:
          'Membantu pelanggan menggunakan produk dan menyampaikan masukan ke tim produk.',
      requirements:
          'Komunikatif dan sabar; Terbiasa menggunakan CRM; Mampu bekerja terstruktur',
      createdAt: now,
    ),
  ];

  void _initFresh() {
    _doc
      ..clear()
      ..addAll(<String, dynamic>{
        'schema': _schema,
        'users': <dynamic>[],
        'seekerProfiles': <String, dynamic>{},
        'saved': <String, dynamic>{},
        'applications': <String, dynamic>{},
        'savedSearches': <String, dynamic>{},
        'recentSearches': <String, dynamic>{},
        'employerProfiles': <String, dynamic>{},
        'employerJobs': <dynamic>[],
        'applicants': <dynamic>[],
        'features': <String, dynamic>{},
      });
    _seedDemoAccounts();
  }

  void _ensureStructure() {
    _doc['schema'] = _schema;
    for (final key in [
      'seekerProfiles',
      'saved',
      'applications',
      'savedSearches',
      'recentSearches',
      'employerProfiles',
    ]) {
      if (_doc[key] is! Map) _doc[key] = <String, dynamic>{};
    }
    for (final key in ['users', 'employerJobs', 'applicants']) {
      if (_doc[key] is! List) _doc[key] = <dynamic>[];
    }
    if (_doc['features'] is! Map) _doc['features'] = <String, dynamic>{};
  }

  // ---------------------------------------------------------------------------
  // Extension data (v1.3 features)
  // ---------------------------------------------------------------------------

  Map<String, dynamic> readFeatures() {
    final raw = _doc['features'];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return <String, dynamic>{};
  }

  Future<void> writeFeatures(Map<String, dynamic> data) async {
    _doc['features'] = data;
    await flush();
  }

  /// Updates one applicant status, appends history, and mirrors it to the
  /// linked seeker application workspace.
  bool updateApplicantStatusById(String applicantId, String status) {
    final applicants = (_doc['applicants'] as List)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    final index = applicants.indexWhere((item) => item['id'] == applicantId);
    if (index < 0) return false;
    final history = applicants[index]['statusHistory'] is List
        ? List<dynamic>.from(applicants[index]['statusHistory'] as List)
        : <dynamic>[];
    history.add({
      'status': status,
      'at': DateTime.now().toUtc().toIso8601String(),
    });
    applicants[index] = {
      ...applicants[index],
      'status': status,
      'statusHistory': history,
    };
    _doc['applicants'] = applicants;
    _syncApplicantsToSeekers(applicants);
    return true;
  }

  List<Map<String, dynamic>> get _users => (_doc['users'] as List)
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();

  void _writeUsers(List<Map<String, dynamic>> users) {
    _doc['users'] = users;
  }

  Map<String, dynamic> _map(String key) {
    final value = _doc[key];
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  Map<String, dynamic> _nested(String key, String id) {
    final outer = _map(key);
    final inner = outer[id];
    if (inner is Map) return Map<String, dynamic>.from(inner);
    return <String, dynamic>{};
  }

  void _setNested(String key, String id, dynamic value) {
    final outer = _map(key);
    outer[id] = value;
    _doc[key] = outer;
  }

  static String _hash(String salt, String password) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  static String _newSalt() {
    final random = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => random.nextInt(256)));
  }

  static String _newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(9999)}';

  Map<String, dynamic> _recordFor(AppUser user) => {
    'id': user.id,
    'name': user.name,
    'email': user.email,
    'role': user.role.name,
    'createdAt': user.createdAt.toUtc().toIso8601String(),
  };

  Map<String, dynamic> _addUserRecord({
    required String id,
    required String name,
    required String email,
    required UserRole role,
    required String password,
    DateTime? createdAt,
  }) {
    final salt = _newSalt();
    final record = <String, dynamic>{
      ..._recordFor(
        AppUser(
          id: id,
          name: name,
          email: email,
          role: role,
          createdAt: createdAt ?? DateTime.now(),
        ),
      ),
      'salt': salt,
      'hash': _hash(salt, password),
    };
    final users = _users..add(record);
    _writeUsers(users);
    return record;
  }

  void _seedDemoAccounts() {
    final now = DateTime.now();
    _addUserRecord(
      id: demoSeekerId,
      name: 'Alya Putri',
      email: demoSeekerEmail,
      role: UserRole.seeker,
      password: demoPassword,
      createdAt: now,
    );
    _addUserRecord(
      id: demoEmployerId,
      name: 'Ruang Digital',
      email: demoEmployerEmail,
      role: UserRole.employer,
      password: demoPassword,
      createdAt: now,
    );

    _setNested('seekerProfiles', demoSeekerId, <String, dynamic>{
      'name': 'Alya Putri',
      'skills': 'Flutter, Desain, Figma, Komunikasi',
      'location': 'Jakarta',
      'phone': '081234567890',
      'address': 'Jl. Kebon Jeruk No. 8, Jakarta Barat',
      'summary':
          'Mobile engineer dan desainer produk yang senang membangun aplikasi rapi dan mudah digunakan.',
      'education': 'S1 Teknik Informatika, Universitas Indonesia (2018–2022)',
      'profilePhoto': '',
      'workHistory': [
        {
          'role': 'Junior Mobile Developer',
          'company': 'Studio Tumbuh',
          'period': '2022 – 2024',
          'description':
              'Mengembangkan fitur aplikasi Flutter dan berkolaborasi dengan tim desain.',
        },
        {
          'role': 'UI/UX Design Intern',
          'company': 'Kawan Usaha',
          'period': '2021 – 2022',
          'description': 'Membuat wireframe dan prototipe untuk aplikasi UMKM.',
        },
      ],
      'checklist': <dynamic>[],
    });
    _setNested('saved', demoSeekerId, <String, dynamic>{});
    _setNested('applications', demoSeekerId, <String, dynamic>{});
    _setNested('savedSearches', demoSeekerId, <dynamic>[]);
    _setNested('recentSearches', demoSeekerId, <dynamic>[]);

    final employerProfile = <String, dynamic>{
      'name': 'Ruang Digital',
      'industry': 'Teknologi & Digital',
      'city': 'Bandung, Jawa Barat',
      'website': 'https://ruangdigital.id',
      'email': 'karier@ruangdigital.id',
      'address': 'Jl. Braga No. 12, Bandung, Jawa Barat 40111',
      'about':
          'Studio digital yang membangun produk web dan mobile untuk berbagai organisasi.',
    };
    _setNested('employerProfiles', demoEmployerId, employerProfile);

    final seededJobs = _demoJobs(now);
    for (final job in seededJobs) {
      (_doc['employerJobs'] as List).add(<String, dynamic>{
        'employerId': demoEmployerId,
        'job': job.toJson(),
      });
    }
    _syncSampleApplicant(seededJobs.first);
  }

  void _migrateLegacy(Map<String, dynamic> old) {
    try {
      final seekerProfile = _nested('seekerProfiles', demoSeekerId);
      for (final key in ['name', 'skills', 'location']) {
        if (old[key] is String && (old[key] as String).trim().isNotEmpty) {
          seekerProfile[key] = old[key];
        }
      }
      if (old['checklist'] is List) {
        seekerProfile['checklist'] = old['checklist'];
      }
      _setNested('seekerProfiles', demoSeekerId, seekerProfile);

      Map<String, dynamic> readJobs(dynamic value) {
        final result = <String, dynamic>{};
        if (value is! List) return result;
        for (final entry in value) {
          if (entry is! Map) continue;
          try {
            final job = Job.fromJson(Map<String, dynamic>.from(entry));
            result[job.id] = job.toJson();
          } catch (_) {
            continue;
          }
        }
        return result;
      }

      final saved = readJobs(old['saved']);
      if (saved.isNotEmpty) _setNested('saved', demoSeekerId, saved);

      final applicationJobs = readJobs(old['applicationJobs']);
      final oldStatuses = old['applications'] is Map
          ? Map<String, dynamic>.from(old['applications'] as Map)
          : <String, dynamic>{};
      final oldNotes = old['notes'] is Map
          ? Map<String, dynamic>.from(old['notes'] as Map)
          : <String, dynamic>{};
      final oldTimeline = old['timeline'] is Map
          ? Map<String, dynamic>.from(old['timeline'] as Map)
          : <String, dynamic>{};
      final oldFollowUps = old['followUps'] is Map
          ? Map<String, dynamic>.from(old['followUps'] as Map)
          : <String, dynamic>{};
      final applications = <String, dynamic>{};
      for (final entry in oldStatuses.entries) {
        final jobRaw = applicationJobs[entry.key] ?? saved[entry.key];
        if (jobRaw == null) continue;
        final status = ApplicationStatus.values
            .where((item) => item.name == entry.value)
            .firstOrNull;
        if (status == null) continue;
        applications[entry.key] = {
          'status': status.name,
          'job': jobRaw,
          'note': '${oldNotes[entry.key] ?? ''}',
          'followUp': oldFollowUps[entry.key],
          'timeline': oldTimeline[entry.key] is List
              ? oldTimeline[entry.key]
              : <dynamic>[],
        };
      }
      if (applications.isNotEmpty) {
        _setNested('applications', demoSeekerId, applications);
      }
      if (old['savedSearches'] is List) {
        _setNested('savedSearches', demoSeekerId, old['savedSearches']);
      }
      if (old['recentSearches'] is List) {
        _setNested('recentSearches', demoSeekerId, old['recentSearches']);
      }

      if (old['companyProfile'] is Map) {
        final profile = Map<String, String>.from(
          (old['companyProfile'] as Map).map(
            (key, value) => MapEntry('$key', '$value'),
          ),
        );
        _setNested('employerProfiles', demoEmployerId, profile);
      }
      final existingIds = (_doc['employerJobs'] as List)
          .whereType<Map>()
          .map((e) => '${(e['job'] as Map?)?['slug'] ?? ''}')
          .toSet();
      if (old['employerJobs'] is List) {
        for (final raw in old['employerJobs'] as List) {
          if (raw is! Map) continue;
          try {
            final job = Job.fromJson(Map<String, dynamic>.from(raw));
            if (existingIds.contains(job.id)) continue;
            (_doc['employerJobs'] as List).add({
              'employerId': demoEmployerId,
              'job': job.toJson(),
            });
            existingIds.add(job.id);
          } catch (_) {
            continue;
          }
        }
      }
      if (old['employerApplicants'] is List) {
        final existingApplicantIds = (_doc['applicants'] as List)
            .whereType<Map>()
            .map((e) => '${e['id'] ?? ''}')
            .toSet();
        for (final raw in old['employerApplicants'] as List) {
          if (raw is! Map) continue;
          final item = Map<String, dynamic>.from(raw);
          final id = '${item['id'] ?? ''}';
          if (id.isEmpty || existingApplicantIds.contains(id)) continue;
          item['employerId'] = demoEmployerId;
          (_doc['applicants'] as List).add(item);
          existingApplicantIds.add(id);
        }
      }
    } catch (_) {
      // A malformed legacy document must never block fresh demo accounts.
    }
  }

  // ---------------------------------------------------------------------------
  // Accounts & session
  // ---------------------------------------------------------------------------

  List<AppUser> get users =>
      _users.map(AppUser.fromJson).whereType<AppUser>().toList();

  Map<String, dynamic>? _recordById(String? id) {
    if (id == null) return null;
    return _users.where((record) => record['id'] == id).firstOrNull;
  }

  AppUser? userById(String? id) {
    final record = _recordById(id);
    return record == null ? null : AppUser.fromJson(record);
  }

  AppUser? restoreSession() {
    final id = prefs.getString(_sessionKey);
    final record = _recordById(id);
    if (record == null) return null;
    return AppUser.fromJson(record);
  }

  Future<void> _storeSession(String? id) async {
    if (id == null) {
      await prefs.remove(_sessionKey);
    } else {
      await prefs.setString(_sessionKey, id);
    }
  }

  Future<AppUser> authenticate(String email, String password) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || password.isEmpty) {
      throw const AuthException('Masukkan email dan kata sandi.');
    }
    final record = _users
        .where((item) => '${item['email'] ?? ''}'.toLowerCase() == normalized)
        .firstOrNull;
    if (record == null ||
        _hash('${record['salt']}', password) != record['hash']) {
      throw const AuthException('Email atau kata sandi salah.');
    }
    final user = AppUser.fromJson(record);
    if (user == null) throw const AuthException('Akun tidak dapat dibuka.');
    await _storeSession(user.id);
    return user;
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) {
      throw const AuthException('Nama wajib diisi.');
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(cleanEmail)) {
      throw const AuthException('Masukkan email yang valid.');
    }
    if (password.length < 8) {
      throw const AuthException('Kata sandi minimal 8 karakter.');
    }
    if (_users.any(
      (item) => '${item['email'] ?? ''}'.toLowerCase() == cleanEmail,
    )) {
      throw const AuthException('Email sudah terdaftar. Silakan masuk.');
    }
    final id = _newId(role == UserRole.seeker ? 'seeker' : 'employer');
    final record = _addUserRecord(
      id: id,
      name: cleanName,
      email: cleanEmail,
      role: role,
      password: password,
    );
    if (role == UserRole.seeker) {
      _setNested('seekerProfiles', id, <String, dynamic>{
        'name': cleanName,
        'skills': '',
        'location': '',
        'checklist': <dynamic>[],
      });
      _setNested('saved', id, <String, dynamic>{});
      _setNested('applications', id, <String, dynamic>{});
      _setNested('savedSearches', id, <dynamic>[]);
      _setNested('recentSearches', id, <dynamic>[]);
    } else {
      _setNested('employerProfiles', id, <String, dynamic>{
        'name': cleanName,
        'industry': '',
        'city': '',
        'website': '',
        'email': cleanEmail,
        'about': '',
      });
    }
    await _storeSession(id);
    await flush();
    return AppUser.fromJson(record)!;
  }

  Future<void> clearSession() => _storeSession(null);

  Future<void> deleteAccount(String userId, String password) async {
    final record = _recordById(userId);
    if (record == null) throw const AuthException('Akun tidak ditemukan.');
    if (userId == demoSeekerId || userId == demoEmployerId) {
      throw const AuthException('Akun demo tidak dapat dihapus.');
    }
    if (_hash('${record['salt']}', password) != record['hash']) {
      throw const AuthException('Kata sandi salah.');
    }
    _cleanFeaturesForUser(userId);
    _writeUsers(_users.where((item) => item['id'] != userId).toList());
    for (final key in [
      'seekerProfiles',
      'saved',
      'applications',
      'savedSearches',
      'recentSearches',
      'employerProfiles',
    ]) {
      final map = _map(key)..remove(userId);
      _doc[key] = map;
    }
    _doc['employerJobs'] = (_doc['employerJobs'] as List)
        .where((item) => item is! Map || item['employerId'] != userId)
        .toList();
    _doc['applicants'] = (_doc['applicants'] as List)
        .where(
          (item) =>
              item is! Map ||
              (item['employerId'] != userId &&
                  item['applicantUserId'] != userId),
        )
        .toList();
    await clearSession();
    await flush();
  }

  // ---------------------------------------------------------------------------
  // Seeker workspace
  // ---------------------------------------------------------------------------

  Map<String, dynamic> seekerState(String userId) {
    final profile = _nested('seekerProfiles', userId);
    return {
      'name': '${profile['name'] ?? ''}',
      'skills': '${profile['skills'] ?? ''}',
      'location': '${profile['location'] ?? ''}',
      'phone': '${profile['phone'] ?? ''}',
      'address': '${profile['address'] ?? ''}',
      'summary': '${profile['summary'] ?? ''}',
      'education': '${profile['education'] ?? ''}',
      'profilePhoto': '${profile['profilePhoto'] ?? ''}',
      'workHistory': profile['workHistory'] is List
          ? List<dynamic>.from(profile['workHistory'] as List)
          : <dynamic>[],
      'checklist': profile['checklist'] is List
          ? List<dynamic>.from(profile['checklist'] as List)
          : <dynamic>[],
      'saved': _nested('saved', userId),
      'applications': _nested('applications', userId),
      'savedSearches': List<dynamic>.from(
        _map('savedSearches')[userId] as List? ?? [],
      ),
      'recentSearches': List<dynamic>.from(
        _map('recentSearches')[userId] as List? ?? [],
      ),
    };
  }

  Future<void> saveSeekerState(
    String userId,
    Map<String, dynamic> state,
  ) async {
    _setNested('seekerProfiles', userId, <String, dynamic>{
      'name': '${state['name'] ?? ''}',
      'skills': '${state['skills'] ?? ''}',
      'location': '${state['location'] ?? ''}',
      'phone': '${state['phone'] ?? ''}',
      'address': '${state['address'] ?? ''}',
      'summary': '${state['summary'] ?? ''}',
      'education': '${state['education'] ?? ''}',
      'profilePhoto': '${state['profilePhoto'] ?? ''}',
      'workHistory': state['workHistory'] is List
          ? state['workHistory']
          : <dynamic>[],
      'checklist': state['checklist'] is List
          ? state['checklist']
          : <dynamic>[],
    });
    _setNested('saved', userId, state['saved'] ?? <String, dynamic>{});
    _setNested(
      'applications',
      userId,
      state['applications'] ?? <String, dynamic>{},
    );
    _setNested(
      'savedSearches',
      userId,
      state['savedSearches'] is List ? state['savedSearches'] : <dynamic>[],
    );
    _setNested(
      'recentSearches',
      userId,
      state['recentSearches'] is List ? state['recentSearches'] : <dynamic>[],
    );
    await flush();
  }

  void _cleanFeaturesForUser(String userId) {
    final raw = _doc['features'];
    if (raw is! Map) return;
    final data = Map<String, dynamic>.from(raw);
    final applicants = (_doc['applicants'] as List? ?? const [])
        .whereType<Map>()
        .where(
          (a) => a['employerId'] == userId || a['applicantUserId'] == userId,
        )
        .toList();
    final applicantIds = applicants.map((a) => '${a['id']}').toSet();
    final removedJobIds = (_doc['employerJobs'] as List? ?? const [])
        .whereType<Map>()
        .where((e) => e['employerId'] == userId)
        .map((e) => '${(e['job'] as Map?)?['slug'] ?? ''}')
        .toSet();
    final removedEventIds = ((data['events'] as List?) ?? const [])
        .whereType<Map>()
        .where((e) => e['employerId'] == userId)
        .map((e) => '${e['id']}')
        .toSet();
    for (final key in [
      'stories',
      'practiceSessions',
      'debriefs',
      'interestResults',
      'followedThreads',
      'learning',
      'learned',
      'blockedAuthors',
      'seenAlerts',
      'talentCards',
      'growthGoals',
      'wealthBuffers',
      'growthReviews',
    ]) {
      final map = data[key];
      if (map is Map) {
        final copy = Map<String, dynamic>.from(map)..remove(userId);
        data[key] = copy;
      }
    }
    final threads = data['threads'];
    if (threads is Map) {
      final copy = Map<String, dynamic>.from(threads);
      for (final id in applicantIds) {
        copy.remove(id);
      }
      data['threads'] = copy;
    }
    final assessments = data['assessments'];
    if (assessments is Map) {
      final copy = Map<String, dynamic>.from(assessments)
        ..removeWhere(
          (jobId, value) =>
              removedJobIds.contains(jobId) ||
              (value is Map && value['employerId'] == userId),
        );
      data['assessments'] = copy;
    }
    for (final key in [
      'attempts',
      'offers',
      'interviews',
      'talentInvitations',
    ]) {
      final list = data[key];
      if (list is List) {
        data[key] = list.where((item) {
          if (item is! Map) return false;
          return item['seekerId'] != userId &&
              item['employerId'] != userId &&
              !applicantIds.contains('${item['applicantId']}') &&
              !removedJobIds.contains('${item['jobId']}');
        }).toList();
      }
    }
    final events = data['events'];
    if (events is List) {
      data['events'] = events
          .whereType<Map>()
          .where((e) => e['employerId'] != userId)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    final registrations = data['eventRegistrations'];
    if (registrations is List) {
      data['eventRegistrations'] = registrations
          .whereType<Map>()
          .where(
            (r) =>
                r['seekerId'] != userId &&
                !removedEventIds.contains('${r['eventId']}'),
          )
          .map((r) => Map<String, dynamic>.from(r))
          .toList();
    }
    if (data['reports'] is List) {
      data['reports'] = (data['reports'] as List)
          .whereType<Map>()
          .where((r) => r['by'] != userId)
          .toList();
    }
    final removedThreadIds = ((data['forumThreads'] as List?) ?? const [])
        .whereType<Map>()
        .where((t) => t['authorId'] == userId)
        .map((t) => '${t['id']}')
        .toSet();
    final forumThreads = data['forumThreads'];
    if (forumThreads is List) {
      data['forumThreads'] = forumThreads
          .whereType<Map>()
          .where((t) => t['authorId'] != userId)
          .map((t) => Map<String, dynamic>.from(t))
          .toList();
    }
    final forumReplies = data['forumReplies'];
    if (forumReplies is List) {
      data['forumReplies'] = forumReplies
          .whereType<Map>()
          .where(
            (r) =>
                r['authorId'] != userId &&
                !removedThreadIds.contains('${r['threadId']}'),
          )
          .map((r) => Map<String, dynamic>.from(r))
          .toList();
    }
    _doc['features'] = data;
  }

  Future<void> clearUserData(String userId) async {
    final user = userById(userId);
    if (user == null) return;
    _cleanFeaturesForUser(userId);
    if (user.role == UserRole.seeker) {
      _setNested('seekerProfiles', userId, <String, dynamic>{
        'name': user.name,
        'skills': '',
        'location': '',
        'checklist': <dynamic>[],
      });
      _setNested('saved', userId, <String, dynamic>{});
      _setNested('applications', userId, <String, dynamic>{});
      _setNested('savedSearches', userId, <dynamic>[]);
      _setNested('recentSearches', userId, <dynamic>[]);
    } else {
      _setNested('employerProfiles', userId, <String, dynamic>{
        'name': user.name,
        'industry': '',
        'city': '',
        'website': '',
        'email': user.email,
        'about': '',
      });
      _doc['employerJobs'] = (_doc['employerJobs'] as List)
          .where((item) => item is! Map || item['employerId'] != userId)
          .toList();
      _doc['applicants'] = (_doc['applicants'] as List)
          .where((item) => item is! Map || item['employerId'] != userId)
          .toList();
    }
    await flush();
  }

  // ---------------------------------------------------------------------------
  // Employer workspace and shared job posts
  // ---------------------------------------------------------------------------

  Map<String, dynamic> employerState(String userId) {
    final profile = _nested('employerProfiles', userId);
    final jobs = <String, dynamic>{};
    for (final entry in _doc['employerJobs'] as List) {
      if (entry is! Map || entry['employerId'] != userId) continue;
      final raw = entry['job'];
      if (raw is! Map) continue;
      try {
        final job = Job.fromJson(Map<String, dynamic>.from(raw));
        jobs[job.id] = job.toJson();
      } catch (_) {
        continue;
      }
    }
    final applicants = <Map<String, dynamic>>[];
    for (final entry in _doc['applicants'] as List) {
      if (entry is! Map || entry['employerId'] != userId) continue;
      applicants.add(Map<String, dynamic>.from(entry));
    }
    final cleanProfile = <String, String>{};
    for (final entry in profile.entries) {
      cleanProfile[entry.key] = entry.value is String
          ? entry.value as String
          : '${entry.value ?? ''}';
    }
    return {'profile': cleanProfile, 'jobs': jobs, 'applicants': applicants};
  }

  Future<void> saveEmployerState(
    String userId, {
    required Map<String, String> profile,
    required Map<String, Job> jobs,
    required List<Map<String, dynamic>> applicants,
  }) async {
    _setNested('employerProfiles', userId, profile);
    final jobEntries = (_doc['employerJobs'] as List)
        .where((item) => item is! Map || item['employerId'] != userId)
        .toList();
    for (final job in jobs.values) {
      jobEntries.add({'employerId': userId, 'job': job.toJson()});
    }
    _doc['employerJobs'] = jobEntries;

    final applicantEntries = (_doc['applicants'] as List)
        .where((item) => item is! Map || item['employerId'] != userId)
        .toList();
    for (final applicant in applicants) {
      applicantEntries.add({...applicant, 'employerId': userId});
    }
    _doc['applicants'] = applicantEntries;
    _syncApplicantsToSeekers(applicantEntries);
    await flush();
  }

  Map<String, String> employerProfileForJob(String jobId) {
    final owner = employerIdForJob(jobId);
    if (owner == null) return {};
    final raw = _nested('employerProfiles', owner);
    return raw.map((key, value) => MapEntry(key, '${value ?? ''}'));
  }

  String? employerIdForJob(String jobId) {
    for (final entry in (_doc['employerJobs'] as List).whereType<Map>()) {
      final job = entry['job'];
      if (job is Map && job['slug'] == jobId) return '${entry['employerId']}';
    }
    return null;
  }

  Map<String, dynamic>? applicantForJob(String jobId, String seekerId) {
    for (final raw in (_doc['applicants'] as List).whereType<Map>()) {
      if (raw['jobId'] == jobId && raw['applicantUserId'] == seekerId) {
        return Map<String, dynamic>.from(raw);
      }
    }
    return null;
  }

  void upsertInAppApplicant({
    required String seekerId,
    required String employerId,
    required Job job,
    required String candidateName,
    required String candidateEmail,
    required String candidatePhone,
    required String note,
  }) {
    final applicants = (_doc['applicants'] as List)
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    if (applicants.any(
      (item) => item['jobId'] == job.id && item['applicantUserId'] == seekerId,
    )) {
      return;
    }
    applicants.insert(0, {
      'id': 'app-${job.id}-$seekerId',
      'employerId': employerId,
      'jobId': job.id,
      'jobTitle': job.title,
      'applicantUserId': seekerId,
      'candidateName': candidateName,
      'candidateEmail': candidateEmail,
      'candidatePhone': candidatePhone,
      'status': 'Ditinjau',
      'appliedAt': DateTime.now().toIso8601String(),
      'notes': note,
    });
    _doc['applicants'] = applicants;
  }

  void _syncApplicantsToSeekers(List<dynamic> applicantEntries) {
    for (final raw in applicantEntries) {
      if (raw is! Map) continue;
      final seekerId = raw['applicantUserId'];
      if (seekerId is! String || seekerId.isEmpty) continue;
      final jobId = '${raw['jobId']}';
      Map<String, dynamic>? jobRaw;
      for (final entry in (_doc['employerJobs'] as List).whereType<Map>()) {
        final job = entry['job'];
        if (job is Map && job['slug'] == jobId) {
          jobRaw = Map<String, dynamic>.from(job);
          break;
        }
      }
      if (jobRaw == null) continue;
      final status = switch ('${raw['status']}') {
        'Tes' => 'assessment',
        'Wawancara' => 'interview',
        'Diterima' => 'accepted',
        'Ditolak' => 'rejected',
        _ => 'applied',
      };
      final apps = _nested('applications', seekerId);
      final current = apps[jobId];
      if (current is Map && current['status'] == status) continue;
      final timeline = current is Map && current['timeline'] is List
          ? List<dynamic>.from(current['timeline'] as List)
          : <dynamic>[];
      timeline.insert(0, {
        'status': status,
        'at': DateTime.now().toUtc().toIso8601String(),
      });
      apps[jobId] = current is Map
          ? {
              ...Map<String, dynamic>.from(current),
              'status': status,
              'job': jobRaw,
              'timeline': timeline.take(100).toList(),
            }
          : {
              'status': status,
              'job': jobRaw,
              'note': '',
              'followUp': null,
              'timeline': timeline,
            };
      _setNested('applications', seekerId, apps);
    }
  }

  List<Map<String, dynamic>> allEmployerJobEntries() =>
      (_doc['employerJobs'] as List)
          .whereType<Map>()
          .map((entry) => Map<String, dynamic>.from(entry))
          .toList();

  // ---------------------------------------------------------------------------
  // Worker cache (public job feed)
  // ---------------------------------------------------------------------------

  Map<String, dynamic>? loadFeedCache() {
    final raw = _doc['feedCache'];
    if (raw is! Map) return null;
    return Map<String, dynamic>.from(raw);
  }

  Future<void> saveFeedCache({
    required List<Job> jobs,
    required DateTime fetchedAt,
    required int page,
    required bool hasMore,
  }) async {
    _doc['feedCache'] = {
      'jobs': jobs.take(80).map((job) => job.toJson()).toList(),
      'page': page,
      'hasMore': hasMore,
      'at': fetchedAt.toUtc().toIso8601String(),
    };
    await flush();
  }

  Future<void> clearFeedCache() async {
    _doc.remove('feedCache');
    await flush();
  }

  Future<void> flush() {
    final encoded = jsonEncode(_doc);
    final next = _writes.then((_) => persistence.write(encoded));
    _writes = next.catchError((_) {});
    return next;
  }
}
