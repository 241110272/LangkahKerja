import 'dart:convert';

import 'package:characters/characters.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/account.dart';
import '../models/job.dart';
import '../models/skill_match.dart';
import '../models/user_data.dart';
import 'feature_store.dart';
import 'local_database.dart';

/// Observable workspace for the signed-in account.
///
/// Seeker collections and employer collections are loaded from [database] per
/// account. Public employer job posts are merged into the seeker job feed.
class JobStore extends ChangeNotifier {
  JobStore(this.prefs, this.database) {
    features = FeatureStore(this, database);
  }

  final SharedPreferences prefs;
  final LocalDatabase database;
  late final FeatureStore features;

  List<Job> jobs = [];
  final Map<String, Job> saved = {}, applicationJobs = {};
  final Map<String, ApplicationStatus> applications = {};
  final Map<String, String> notes = {};
  final Map<String, List<StatusChange>> timeline = {};
  final Map<String, DateTime> followUps = {};
  final List<String> recentSearches = [];
  final List<SavedSearch> savedSearches = [];
  final Set<String> completedChecklist = {};

  String? storageError;
  String name = '', skills = '', location = '';
  String phone = '', address = '', summary = '', education = '';
  String profilePhoto = '';
  List<Map<String, String>> workHistory = [];

  final Map<String, Job> employerJobs = {};
  final List<Map<String, dynamic>> employerApplicants = [];
  Map<String, String> companyProfile = {};

  AppUser? currentUser;

  // ---------------------------------------------------------------------------
  // Account loading
  // ---------------------------------------------------------------------------

  void restore() {}

  Map<String, Job> _readJobs(dynamic values) {
    final result = <String, Job>{};
    if (values is! List) return result;
    if (values.length > 2000) {
      throw const FormatException('Terlalu banyak lowongan');
    }
    for (final value in values) {
      if (value is! Map) throw const FormatException('Format lowongan salah');
      final job = Job.fromJson(Map<String, dynamic>.from(value));
      if (job.description.length > 200000) {
        throw const FormatException('Deskripsi terlalu besar');
      }
      result[job.id] = job;
    }
    return result;
  }

  void switchUser(AppUser? user) {
    currentUser = user;
    _clearAccountFields();
    storageError = null;
    if (user != null) _loadAccount(user);
    features.switchUser(user);
    _rebuildJobs();
    notifyListeners();
  }

  /// Reloads the signed-in account workspace from the local database.
  void reloadWorkspace() {
    final user = currentUser;
    if (user == null) return;
    _clearAccountFields();
    _loadAccount(user);
    _rebuildJobs();
    notifyListeners();
  }

  void _clearAccountFields() {
    saved.clear();
    applicationJobs.clear();
    applications.clear();
    notes.clear();
    timeline.clear();
    followUps.clear();
    recentSearches.clear();
    savedSearches.clear();
    completedChecklist.clear();
    employerJobs.clear();
    employerApplicants.clear();
    companyProfile.clear();
    name = '';
    skills = '';
    location = '';
    phone = '';
    address = '';
    summary = '';
    education = '';
    profilePhoto = '';
    workHistory = [];
    storageError = null;
  }

  void _loadAccount(AppUser user) {
    if (user.role == UserRole.employer) {
      _loadEmployerState(database.employerState(user.id), user);
    } else {
      _loadSeekerState(database.seekerState(user.id), user);
    }
  }

  void _loadSeekerState(Map<String, dynamic> state, AppUser user) {
    name = '${state['name'] ?? ''}';
    if (name.isEmpty) name = user.name;
    skills = '${state['skills'] ?? ''}';
    location = '${state['location'] ?? ''}';
    phone = '${state['phone'] ?? ''}';
    address = '${state['address'] ?? ''}';
    summary = '${state['summary'] ?? ''}';
    education = '${state['education'] ?? ''}';
    profilePhoto = '${state['profilePhoto'] ?? ''}';
    workHistory = (state['workHistory'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) => {
            'role': '${item['role'] ?? ''}',
            'company': '${item['company'] ?? ''}',
            'period': '${item['period'] ?? ''}',
            'description': '${item['description'] ?? ''}',
          },
        )
        .toList();
    completedChecklist
      ..clear()
      ..addAll((state['checklist'] as List? ?? const []).whereType<String>());
    recentSearches
      ..clear()
      ..addAll(
        (state['recentSearches'] as List? ?? const []).whereType<String>().take(
          10,
        ),
      );
    savedSearches
      ..clear()
      ..addAll(
        (state['savedSearches'] as List? ?? const [])
            .whereType<Map>()
            .map((item) {
              try {
                return SavedSearch.fromJson(item);
              } catch (_) {
                return null;
              }
            })
            .whereType<SavedSearch>()
            .take(20),
      );
    final savedRaw = state['saved'];
    if (savedRaw is Map) {
      for (final entry in savedRaw.entries) {
        if (entry.value is! Map) continue;
        try {
          final job = Job.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
          saved[job.id] = job;
        } catch (_) {
          continue;
        }
      }
    }
    final appsRaw = state['applications'];
    if (appsRaw is Map) {
      for (final entry in appsRaw.entries) {
        if (entry.value is! Map) continue;
        final record = Map<String, dynamic>.from(entry.value as Map);
        final jobRaw = record['job'];
        if (jobRaw is! Map) continue;
        final status = ApplicationStatus.values
            .where((item) => item.name == record['status'])
            .firstOrNull;
        if (status == null) continue;
        try {
          final job = Job.fromJson(Map<String, dynamic>.from(jobRaw));
          final id = '${entry.key}';
          applications[id] = status;
          applicationJobs[id] = job;
          notes[id] = '${record['note'] ?? ''}';
          final followUp = DateTime.tryParse('${record['followUp']}');
          if (followUp != null) followUps[id] = followUp.toLocal();
          timeline[id] = (record['timeline'] as List? ?? const [])
              .map(StatusChange.parse)
              .whereType<StatusChange>()
              .take(100)
              .toList();
        } catch (_) {
          continue;
        }
      }
    }
  }

  void _loadEmployerState(Map<String, dynamic> state, AppUser user) {
    final profile = state['profile'];
    if (profile is Map) {
      companyProfile = Map<String, String>.from(
        profile.map((key, value) => MapEntry('$key', '$value')),
      );
    }
    name = companyProfile['name']?.isNotEmpty == true
        ? companyProfile['name']!
        : user.name;
    final rawJobs = state['jobs'];
    if (rawJobs is Map) {
      employerJobs.addAll(_readJobs(rawJobs.values.toList()));
    }
    final rawApplicants = state['applicants'];
    if (rawApplicants is List) {
      employerApplicants.addAll(
        rawApplicants.whereType<Map>().map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );
    }
  }

  void refreshJobs() {
    _rebuildJobs();
    notifyListeners();
  }

  void _rebuildJobs() {
    final merged = <String, Job>{};
    for (final entry in database.allEmployerJobEntries()) {
      final raw = entry['job'];
      if (raw is! Map) continue;
      try {
        final job = Job.fromJson(Map<String, dynamic>.from(raw));
        if (job.demo) continue;
        merged[job.id] = job;
      } catch (_) {
        continue;
      }
    }
    saved.updateAll((id, job) => merged[id] ?? job);
    applicationJobs.updateAll((id, job) => merged[id] ?? job);
    jobs = merged.values
        .where((j) => !j.closed && !features.jobHidden(j.id))
        .toList();
  }

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _seekerSnapshot() => {
    'name': name,
    'skills': skills,
    'location': location,
    'phone': phone,
    'address': address,
    'summary': summary,
    'education': education,
    'profilePhoto': profilePhoto,
    'workHistory': workHistory,
    'checklist': completedChecklist.toList(),
    'recentSearches': List.of(recentSearches),
    'savedSearches': savedSearches.map((e) => e.toJson()).toList(),
    'saved': saved.map((key, value) => MapEntry(key, value.toJson())),
    'applications': {
      for (final entry in applications.entries)
        if (applicationJobs[entry.key] case final job?)
          entry.key: {
            'status': entry.value.name,
            'job': job.toJson(),
            'note': notes[entry.key] ?? '',
            'followUp': followUps[entry.key]?.toUtc().toIso8601String(),
            'timeline': (timeline[entry.key] ?? const [])
                .map((item) => item.toJson())
                .toList(),
          },
    },
  };

  Future<void> persist() async {
    final user = currentUser;
    if (user == null) return;
    try {
      if (user.role == UserRole.seeker) {
        await database.saveSeekerState(user.id, _seekerSnapshot());
      } else {
        await database.saveEmployerState(
          user.id,
          profile: Map<String, String>.from(companyProfile),
          jobs: Map<String, Job>.from(employerJobs),
          applicants: employerApplicants
              .map((item) => Map<String, dynamic>.from(item))
              .toList(),
        );
        _rebuildJobs();
      }
      storageError = null;
    } catch (_) {
      storageError =
          'Belum tersimpan di perangkat. Coba simpan lagi atau ekspor cadangan sebelum menutup aplikasi.';
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Seeker actions
  // ---------------------------------------------------------------------------

  Future<void> toggleSave(Job job) async {
    if (saved.containsKey(job.id)) {
      saved.remove(job.id);
    } else {
      saved[job.id] = job;
    }
    notifyListeners();
    await persist();
  }

  Map<String, dynamic>? applicantRecordFor(String jobId) {
    final user = currentUser;
    if (user == null || user.role != UserRole.seeker) return null;
    return database.applicantForJob(jobId, user.id);
  }

  Future<bool> applyToEmployerJob(
    Job job, {
    String phone = '',
    String message = '',
  }) async {
    final user = currentUser;
    if (user == null || user.role != UserRole.seeker) return false;
    final latest = database
        .allEmployerJobEntries()
        .map((e) => e['job'])
        .whereType<Map>()
        .where((j) => j['slug'] == job.id)
        .firstOrNull;
    if (features.jobHidden(job.id)) {
      storageError = 'Lowongan dinonaktifkan oleh moderator.';
      notifyListeners();
      return false;
    }
    if (job.closed ||
        (latest != null &&
            Job.fromJson(Map<String, dynamic>.from(latest)).closed)) {
      storageError = 'Lowongan sudah ditutup.';
      notifyListeners();
      return false;
    }
    final employerId = database.employerIdForJob(job.id);
    if (employerId == null) {
      storageError = 'Lowongan ini sudah tidak tersedia.';
      notifyListeners();
      return false;
    }
    final displayName = name.trim().isEmpty ? user.name : name.trim();
    database.upsertInAppApplicant(
      seekerId: user.id,
      employerId: employerId,
      job: job,
      candidateName: displayName,
      candidateEmail: user.email,
      candidatePhone: phone.trim(),
      note: message.trim(),
    );
    applicationJobs[job.id] = job;
    if (applications[job.id] != ApplicationStatus.applied) {
      timeline
          .putIfAbsent(job.id, () => [])
          .insert(0, StatusChange(ApplicationStatus.applied, DateTime.now()));
      if ((timeline[job.id]?.length ?? 0) > 100) timeline[job.id]!.removeLast();
    }
    applications[job.id] = ApplicationStatus.applied;
    notes.putIfAbsent(job.id, () => '');
    notifyListeners();
    await persist();
    if (storageError == null && features.hasAssessment(job.id)) {
      final applicant = applicantRecordFor(job.id);
      if (applicant != null) {
        database.updateApplicantStatusById('${applicant['id']}', 'Tes');
        await database.flush();
        reloadWorkspace();
      }
    }
    return storageError == null;
  }

  Future<void> track(Job job, ApplicationStatus status, {String? note}) async {
    applicationJobs[job.id] = job;
    if (applications[job.id] != status) {
      timeline
          .putIfAbsent(job.id, () => [])
          .insert(0, StatusChange(status, DateTime.now()));
      if ((timeline[job.id]?.length ?? 0) > 100) timeline[job.id]!.removeLast();
    }
    applications[job.id] = status;
    if (note != null) notes[job.id] = note;
    notifyListeners();
    await persist();
  }

  Future<void> untrack(String id) async {
    applications.remove(id);
    applicationJobs.remove(id);
    notes.remove(id);
    timeline.remove(id);
    followUps.remove(id);
    notifyListeners();
    await persist();
  }

  Future<void> setFollowUp(String id, DateTime? date) async {
    if (!applications.containsKey(id)) return;
    if (date == null) {
      followUps.remove(id);
    } else {
      followUps[id] = date;
    }
    notifyListeners();
    await persist();
  }

  Future<void> preferences(
    String newName,
    String newSkills,
    String newLocation,
  ) async {
    name = newName.trim();
    skills = newSkills.trim();
    location = newLocation.trim();
    notifyListeners();
    await persist();
  }

  Future<void> saveProfile({
    required String newName,
    required String newPhone,
    required String newAddress,
    required String newSkills,
    required String newLocation,
    required String newSummary,
    required String newEducation,
    required List<Map<String, String>> newWorkHistory,
  }) async {
    name = newName.trim();
    phone = newPhone.trim();
    address = newAddress.trim();
    skills = newSkills.trim();
    location = newLocation.trim();
    summary = newSummary.trim();
    education = newEducation.trim();
    workHistory = newWorkHistory
        .where((item) => (item['role'] ?? '').trim().isNotEmpty)
        .map(
          (item) => {
            'role': (item['role'] ?? '').trim(),
            'company': (item['company'] ?? '').trim(),
            'period': (item['period'] ?? '').trim(),
            'description': (item['description'] ?? '').trim(),
          },
        )
        .toList();
    notifyListeners();
    await persist();
  }

  Future<void> saveProfilePhoto(String? base64Png) async {
    profilePhoto = base64Png ?? '';
    notifyListeners();
    await persist();
  }

  Future<void> rememberSearch(String value) async {
    final query = value.trim();
    if (query.isEmpty || query.characters.length > 250) return;
    recentSearches
      ..remove(query)
      ..insert(0, query);
    if (recentSearches.length > 10) recentSearches.removeLast();
    await persist();
  }

  Future<void> saveSearch(SavedSearch value) async {
    if (value.name.characters.length > 60 ||
        value.query.characters.length > 250 ||
        value.location.characters.length > 150 ||
        value.jobType.characters.length > 300) {
      throw const FormatException(
        'Nama atau parameter pencarian terlalu panjang.',
      );
    }
    savedSearches.removeWhere((item) => item.name == value.name);
    savedSearches.insert(0, value);
    if (savedSearches.length > 20) savedSearches.removeLast();
    await persist();
  }

  Future<void> removeSearch(SavedSearch value) async {
    savedSearches.remove(value);
    await persist();
  }

  /// Records an automatic achievement (e.g. generated a CV PDF).
  Future<void> markActivity(String id) async {
    if (!completedChecklist.add(id)) return;
    notifyListeners();
    await persist();
  }

  // ---------------------------------------------------------------------------
  // Employer actions
  // ---------------------------------------------------------------------------

  Future<void> postEmployerJob(Job job) async {
    employerJobs[job.id] = job;
    notifyListeners();
    await persist();
  }

  Future<void> updateEmployerJob(Job job) async {
    employerJobs[job.id] = job;
    for (var index = 0; index < employerApplicants.length; index++) {
      if (employerApplicants[index]['jobId'] == job.id) {
        employerApplicants[index] = {
          ...employerApplicants[index],
          'jobTitle': job.title,
        };
      }
    }
    notifyListeners();
    await persist();
  }

  Future<void> deleteEmployerJob(String id) async {
    employerJobs.remove(id);
    employerApplicants.removeWhere((item) => item['jobId'] == id);
    notifyListeners();
    await persist();
  }

  Future<void> addEmployerApplicant(Map<String, dynamic> applicant) async {
    employerApplicants.insert(0, applicant);
    notifyListeners();
    await persist();
  }

  Future<void> updateApplicantStatus(String applicantId, String status) async {
    final index = employerApplicants.indexWhere(
      (item) => item['id'] == applicantId,
    );
    if (index == -1) return;
    employerApplicants[index] = {
      ...employerApplicants[index],
      'status': status,
    };
    notifyListeners();
    await persist();
  }

  Future<void> deleteEmployerApplicant(String applicantId) async {
    employerApplicants.removeWhere((item) => item['id'] == applicantId);
    notifyListeners();
    await persist();
  }

  Future<void> saveCompanyProfile(Map<String, String> profile) async {
    companyProfile = Map.of(profile);
    name = profile['name'] ?? name;
    notifyListeners();
    await persist();
  }

  // ---------------------------------------------------------------------------
  // Clear, backup, import
  // ---------------------------------------------------------------------------

  Future<void> clearPersonal() async {
    final user = currentUser;
    if (user == null) return;
    await database.clearUserData(user.id);
    _clearAccountFields();
    _loadAccount(user);
    _rebuildJobs();
    features.switchUser(user);
    notifyListeners();
  }

  Map<String, dynamic> get userPayload {
    final base = <String, dynamic>{'app': 'LangkahKerja', 'schema': 3};
    if (currentUser?.role == UserRole.employer) {
      return {
        ...base,
        'accountType': 'employer',
        'companyProfile': companyProfile,
        'employerJobs': employerJobs.values.map((job) => job.toJson()).toList(),
        'employerApplicants': employerApplicants,
      };
    }
    return {
      ...base,
      'accountType': 'seeker',
      'name': name,
      'skills': skills,
      'location': location,
      'phone': phone,
      'address': address,
      'summary': summary,
      'education': education,
      'profilePhoto': profilePhoto,
      'workHistory': workHistory,
      'saved': saved.values.map((job) => job.toJson()).toList(),
      'applicationJobs': applicationJobs.values
          .map((job) => job.toJson())
          .toList(),
      'applications': applications.map(
        (key, value) => MapEntry(key, value.name),
      ),
      'notes': Map.of(notes),
      'timeline': timeline.map(
        (key, value) =>
            MapEntry(key, value.map((item) => item.toJson()).toList()),
      ),
      'followUps': followUps.map(
        (key, value) => MapEntry(key, value.toUtc().toIso8601String()),
      ),
      'recentSearches': List.of(recentSearches),
      'savedSearches': savedSearches.map((item) => item.toJson()).toList(),
      'checklist': completedChecklist.toList(),
    };
  }

  String exportBackup() => const JsonEncoder.withIndent('  ').convert({
    ...userPayload,
    'features': features.exportSnapshot(),
    'exportedAt': DateTime.now().toUtc().toIso8601String(),
  });

  Future<void> importBackup(String raw) async {
    if (utf8.encode(raw).length > 8 * 1024 * 1024) {
      throw const FormatException('Maksimal ukuran cadangan 8 MB.');
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic> ||
        decoded['app'] != 'LangkahKerja' ||
        (decoded['schema'] != 2 && decoded['schema'] != 3)) {
      throw const FormatException(
        'Berkas bukan cadangan LangkahKerja yang didukung.',
      );
    }
    if (currentUser?.role == UserRole.employer) {
      _applyEmployerBackup(decoded);
    } else {
      if (decoded['accountType'] == 'employer') {
        throw const FormatException(
          'Cadangan ini milik akun perusahaan, bukan pencari kerja.',
        );
      }
      _applySeekerBackup(decoded);
    }
    notifyListeners();
    await persist();
    if (decoded['features'] is Map) {
      await features.importSnapshot(decoded['features']);
    }
  }

  void _applySeekerBackup(Map<String, dynamic> data) {
    final newSaved = _readJobs(data['saved']);
    final newRecords = _readJobs(data['applicationJobs']);
    final statuses = <String, ApplicationStatus>{};
    for (final entry in (data['applications'] as Map? ?? const {}).entries) {
      final status = ApplicationStatus.values
          .where((item) => item.name == entry.value)
          .firstOrNull;
      if (status != null &&
          (newSaved.containsKey(entry.key) ||
              newRecords.containsKey(entry.key))) {
        statuses[entry.key as String] = status;
        newRecords[entry.key as String] ??= newSaved[entry.key]!;
      }
    }
    final newNotes = Map<String, String>.from(
      data['notes'] as Map? ?? const {},
    );
    if (newNotes.values.any((note) => note.characters.length > 10000)) {
      throw const FormatException('Catatan terlalu panjang');
    }
    final newTimeline = <String, List<StatusChange>>{};
    for (final entry in (data['timeline'] as Map? ?? const {}).entries) {
      if (entry.value is! List) {
        throw const FormatException('Format riwayat salah');
      }
      newTimeline[entry.key as String] = (entry.value as List)
          .map(StatusChange.parse)
          .whereType<StatusChange>()
          .take(100)
          .toList();
    }
    final newFollowUps = <String, DateTime>{};
    for (final entry in (data['followUps'] as Map? ?? const {}).entries) {
      final at = DateTime.tryParse('${entry.value}');
      if (at != null && statuses.containsKey(entry.key)) {
        newFollowUps[entry.key as String] = at.toLocal();
      }
    }
    final newSearches = (data['savedSearches'] as List? ?? const [])
        .map((entry) => SavedSearch.fromJson(entry as Map))
        .take(20)
        .toList();
    final newRecent = (data['recentSearches'] as List? ?? const [])
        .whereType<String>()
        .take(10)
        .toList();
    if (newSearches.any(
      (item) =>
          item.name.characters.length > 60 ||
          item.query.characters.length > 250 ||
          item.location.characters.length > 150 ||
          item.jobType.characters.length > 300,
    )) {
      throw const FormatException('Pencarian tersimpan terlalu panjang');
    }
    if (newRecent.any((query) => query.characters.length > 250)) {
      throw const FormatException('Kata pencarian terlalu panjang');
    }
    final newName = '${data['name'] ?? ''}';
    final newSkills = '${data['skills'] ?? ''}';
    final newLocation = '${data['location'] ?? ''}';
    if (newName.characters.length > 80 ||
        newSkills.characters.length > 500 ||
        newLocation.characters.length > 150) {
      throw const FormatException('Preferensi terlalu panjang');
    }
    saved
      ..clear()
      ..addAll(newSaved);
    applicationJobs
      ..clear()
      ..addAll(newRecords);
    applications
      ..clear()
      ..addAll(statuses);
    notes
      ..clear()
      ..addAll(newNotes);
    timeline
      ..clear()
      ..addAll(newTimeline);
    followUps
      ..clear()
      ..addAll(newFollowUps);
    savedSearches
      ..clear()
      ..addAll(newSearches);
    recentSearches
      ..clear()
      ..addAll(newRecent);
    completedChecklist
      ..clear()
      ..addAll((data['checklist'] as List? ?? const []).whereType<String>());
    name = newName;
    skills = newSkills;
    location = newLocation;
    phone = '${data['phone'] ?? ''}'.trim();
    address = '${data['address'] ?? ''}'.trim();
    summary = '${data['summary'] ?? ''}'.trim();
    education = '${data['education'] ?? ''}'.trim();
    profilePhoto = '${data['profilePhoto'] ?? ''}';
    workHistory = (data['workHistory'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (item) => {
            'role': '${item['role'] ?? ''}'.trim(),
            'company': '${item['company'] ?? ''}'.trim(),
            'period': '${item['period'] ?? ''}'.trim(),
            'description': '${item['description'] ?? ''}'.trim(),
          },
        )
        .toList();
  }

  void _applyEmployerBackup(Map<String, dynamic> data) {
    final newJobs = _readJobs(data['employerJobs']);
    final newApplicants = <Map<String, dynamic>>[];
    for (final item in data['employerApplicants'] as List? ?? const []) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      if ('${map['candidateName'] ?? ''}'.trim().isEmpty) continue;
      newApplicants.add(map);
    }
    Map<String, String> newProfile = {};
    if (data['companyProfile'] is Map) {
      newProfile = Map<String, String>.from(
        (data['companyProfile'] as Map).map(
          (key, value) => MapEntry('$key', '$value'),
        ),
      );
    }
    employerJobs
      ..clear()
      ..addAll(newJobs);
    employerApplicants
      ..clear()
      ..addAll(newApplicants);
    companyProfile = newProfile;
    name = companyProfile['name']?.isNotEmpty == true
        ? companyProfile['name']!
        : name;
  }

  // ---------------------------------------------------------------------------
  // Search
  // ---------------------------------------------------------------------------

  List<Job> search(
    String query, {
    bool remote = false,
    bool matching = false,
    String city = '',
    String type = '',
    int days = 0,
  }) {
    final terms = query
        .toLowerCase()
        .trim()
        .split(RegExp(r'\s+'))
        .where((item) => item.isNotEmpty);
    final cutoff = days == 0
        ? null
        : DateTime.now()
                  .subtract(Duration(days: days))
                  .millisecondsSinceEpoch ~/
              1000;
    return jobs.where((job) {
      final text = job.searchableText;
      return !job.closed &&
          terms.every(text.contains) &&
          (!remote || job.remote) &&
          (city.isEmpty ||
              job.location.toLowerCase().contains(city.toLowerCase())) &&
          (type.isEmpty ||
              job.jobTypes.any(
                (item) => item.toLowerCase().contains(type.toLowerCase()),
              )) &&
          (cutoff == null ||
              (job.createdAt != null && job.createdAt! >= cutoff)) &&
          (!matching ||
              ((skills.trim().isEmpty ||
                      SkillMatch(job, skills).matched.isNotEmpty) &&
                  (location.isEmpty ||
                      job.location.toLowerCase().contains(
                        location.toLowerCase(),
                      ))));
    }).toList();
  }
}
