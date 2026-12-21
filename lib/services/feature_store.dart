import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/account.dart';
import '../models/jalur_sejahtera.dart';
import '../models/job.dart';
import 'career_services.dart';
import 'job_store.dart';
import 'local_database.dart';
import 'pdf_documents.dart';
import 'reminders.dart';

part 'community.dart';
part 'jalur_sejahtera_store.dart';

/// Observable state for the v1.3 feature set.
///
/// Semua data lintas akun disimpan di dokumen lokal yang sama sehingga akun
/// perusahaan dan pelamar pada perangkat ini dapat saling berinteraksi.
class FeatureStore extends ChangeNotifier {
  FeatureStore(this.store, this.database) {
    _data = _normalize(database.readFeatures());
    _seedForum();
  }

  final JobStore store;
  final LocalDatabase database;

  late Map<String, dynamic> _data;
  AppUser? _user;

  AppUser? get user => _user;
  bool get isSeeker => _user?.role == UserRole.seeker;
  bool get isEmployer => _user?.role == UserRole.employer;

  static const forumCategories = [
    'Karier & Pengembangan',
    'Wawancara & Lamaran',
    'Gaji & Benefit',
    'Tanya HR',
    'Cerita & Motivasi',
  ];

  Map<String, dynamic> _normalize(Map<String, dynamic> raw) {
    final data = Map<String, dynamic>.from(raw);
    for (final key in [
      'stories',
      'practiceSessions',
      'debriefs',
      'interestResults',
      'assessments',
      'threads',
      'talentCards',
      'followedThreads',
      'learning',
      'learned',
      'blockedAuthors',
      'seenAlerts',
      'growthGoals',
      'wealthBuffers',
      'growthReviews',
    ]) {
      if (data[key] is! Map) data[key] = <String, dynamic>{};
    }
    for (final key in [
      'attempts',
      'offers',
      'interviews',
      'talentInvitations',
      'events',
      'eventRegistrations',
      'forumThreads',
      'forumReplies',
    ]) {
      if (data[key] is! List) data[key] = <dynamic>[];
    }
    return data;
  }

  Map<String, dynamic> _map(String key) {
    final raw = _data[key];
    if (raw is Map) return Map<String, dynamic>.from(raw);
    final fresh = <String, dynamic>{};
    _data[key] = fresh;
    return fresh;
  }

  List<Map<String, dynamic>> _list(String key) {
    final raw = _data[key];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }
    _data[key] = <dynamic>[];
    return [];
  }

  void _setList(String key, List<Map<String, dynamic>> items) {
    _data[key] = items;
  }

  int _nextInt() => Random().nextInt(99999);

  String _newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_nextInt()}';

  String _now() => DateTime.now().toUtc().toIso8601String();

  Future<void> _save() async {
    await database.writeFeatures(_data);
    notifyListeners();
  }

  void switchUser(AppUser? user) {
    _user = user;
    _data = _normalize(database.readFeatures());
    _seedForum();
    notifyListeners();
  }

  /// Reloads core workspace (e.g. after a shared status change) without
  /// touching feature data.
  Future<void> _afterSharedChange() async {
    store.reloadWorkspace();
  }

  Future<void> _syncInterviewReminder(Map<String, dynamic> invite) async {
    if (!ReminderService.instance.supported) return;
    final id = 'interview-${invite['id']}';
    try {
      if (invite['status'] == 'confirmed') {
        final start = DateTime.tryParse(
          '${invite['chosenStart'] ?? ''}',
        )?.toLocal();
        if (start != null) {
          final at = start.subtract(const Duration(hours: 1));
          if (at.isAfter(DateTime.now())) {
            await ReminderService.instance.schedule(id, 'Wawancara', at);
            return;
          }
        }
      }
      await ReminderService.instance.cancel(id);
    } catch (_) {
      // Pengingat perangkat bersifat tambahan; jadwal tetap tersimpan.
    }
  }

  void _seedForum() {
    if (_data['forumSeeded'] == true) return;
    _data['forumSeeded'] = true;
    final now = DateTime.now().toUtc();
    _setList('forumThreads', [
      {
        'id': 'sample-thread-1',
        'authorId': LocalDatabase.demoEmployerId,
        'authorRole': 'employer',
        'authorName': 'Ruang Digital',
        'companyName': 'Ruang Digital',
        'anonymous': false,
        'category': 'Tanya HR',
        'title': 'Apa yang paling dicari HR dari portofolio fresh graduate?',
        'body':
            'Kami lebih tertarik melihat proses berpikir dan kontribusi nyata dibandingkan daftar sertifikat. Ceritakan peranmu di proyek, keputusan yang diambil, dan hasilnya.',
        'createdAt': now.subtract(const Duration(days: 1)).toIso8601String(),
        'updatedAt': now.subtract(const Duration(days: 1)).toIso8601String(),
        'upvotes': <dynamic>[LocalDatabase.demoSeekerId],
        'bestReplyId': 'sample-reply-1',
        'sample': true,
      },
      {
        'id': 'sample-thread-2',
        'authorId': LocalDatabase.demoSeekerId,
        'authorRole': 'seeker',
        'authorName': 'Alya Putri',
        'companyName': '',
        'anonymous': true,
        'category': 'Wawancara & Lamaran',
        'title': 'Berapa lama biasanya menunggu kabar setelah wawancara?',
        'body':
            'Sudah seminggu setelah wawancara teknis dan belum ada kabar. Apakah sebaiknya mengirim pesan tindak lanjut?',
        'createdAt': now.subtract(const Duration(hours: 20)).toIso8601String(),
        'updatedAt': now.subtract(const Duration(hours: 20)).toIso8601String(),
        'upvotes': <dynamic>[],
        'bestReplyId': null,
        'sample': true,
      },
    ]);
    _setList('forumReplies', [
      {
        'id': 'sample-reply-1',
        'threadId': 'sample-thread-1',
        'authorId': LocalDatabase.demoSeekerId,
        'authorRole': 'seeker',
        'authorName': 'Alya Putri',
        'companyName': '',
        'anonymous': false,
        'body':
            'Terima kasih. Saya akan memperbaiki ringkasan proyek agar menonjolkan peran dan dampaknya.',
        'createdAt': now.subtract(const Duration(hours: 18)).toIso8601String(),
        'upvotes': <dynamic>[],
        'sample': true,
      },
      {
        'id': 'sample-reply-2',
        'threadId': 'sample-thread-2',
        'authorId': LocalDatabase.demoEmployerId,
        'authorRole': 'employer',
        'authorName': 'Ruang Digital',
        'companyName': 'Ruang Digital',
        'anonymous': false,
        'body':
            'Tindak lanjut sopan setelah 5–7 hari kerja masih umum dan membantu. Sertakan kesan singkat serta kesiapan untuk langkah berikutnya.',
        'createdAt': now.subtract(const Duration(hours: 12)).toIso8601String(),
        'upvotes': <dynamic>[],
        'sample': true,
      },
    ]);
    unawaited(database.writeFeatures(_data));
  }

  // -------------------------------------------------------------------------
  // 1. Simulasi Wawancara
  // -------------------------------------------------------------------------

  List<Map<String, dynamic>> get stories {
    final id = _user?.id;
    if (id == null) return [];
    final perUser = _map('stories')[id];
    if (perUser is! List) return [];
    return perUser
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> saveStory(Map<String, dynamic> story) async {
    final id = _user?.id;
    if (id == null) return;
    final perUser = _map('stories');
    final items = (perUser[id] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final item = {
      ...story,
      'id': story['id'] ?? _newId('story'),
      'updatedAt': _now(),
    };
    final index = items.indexWhere((e) => e['id'] == item['id']);
    if (index >= 0) {
      items[index] = item;
    } else {
      items.insert(0, item);
    }
    perUser[id] = items;
    _data['stories'] = perUser;
    await _save();
  }

  Future<void> deleteStory(String id) async {
    final userId = _user?.id;
    if (userId == null) return;
    final perUser = _map('stories');
    final items = (perUser[userId] as List? ?? [])
        .whereType<Map>()
        .where((e) => e['id'] != id)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    perUser[userId] = items;
    _data['stories'] = perUser;
    await _save();
  }

  List<Map<String, dynamic>> get practiceSessions {
    final id = _user?.id;
    if (id == null) return [];
    final perUser = _map('practiceSessions');
    final items = (perUser[id] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    return items;
  }

  Future<void> addPracticeSession({
    String? jobId,
    required Map<String, int> scores,
    required int seconds,
  }) async {
    final id = _user?.id;
    if (id == null) return;
    final perUser = _map('practiceSessions');
    final items = (perUser[id] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    items.insert(0, {
      'id': _newId('practice'),
      'jobId': jobId ?? '',
      'scores': scores,
      'seconds': seconds.clamp(0, 3600),
      'at': _now(),
    });
    perUser[id] = items.take(50).toList();
    _data['practiceSessions'] = perUser;
    await _save();
  }

  Map<String, dynamic>? debriefFor(String jobId) {
    final id = _user?.id;
    if (id == null) return null;
    final perUser = _map('debriefs');
    final userMap = perUser[id];
    if (userMap is! Map) return null;
    final raw = userMap[jobId];
    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }

  Future<void> saveDebrief(
    String jobId, {
    required String hardest,
    required String wentWell,
    required String followUp,
  }) async {
    final id = _user?.id;
    if (id == null) return;
    final perUser = _map('debriefs');
    final userMap = perUser[id] is Map
        ? Map<String, dynamic>.from(perUser[id] as Map)
        : <String, dynamic>{};
    userMap[jobId] = {
      'hardest': hardest.trim(),
      'wentWell': wentWell.trim(),
      'followUp': followUp.trim(),
      'at': _now(),
    };
    perUser[id] = userMap;
    _data['debriefs'] = perUser;
    await _save();
  }

  // -------------------------------------------------------------------------
  // 2. Tes Minat Karier
  // -------------------------------------------------------------------------

  List<Map<String, dynamic>> get interestResults {
    final id = _user?.id;
    if (id == null) return [];
    final perUser = _map('interestResults');
    return (perUser[id] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Map<String, dynamic>? get latestInterestResult => interestResults.firstOrNull;

  Future<void> saveInterestResult({
    required List<int> answers,
    required Map<String, int> scores,
  }) async {
    final id = _user?.id;
    if (id == null) return;
    final perUser = _map('interestResults');
    final items = (perUser[id] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    items.insert(0, {
      'id': _newId('interest'),
      'answers': answers,
      'scores': scores,
      'topCode': topInterestCode(scores),
      'at': _now(),
    });
    perUser[id] = items.take(10).toList();
    _data['interestResults'] = perUser;
    await _save();
  }

  // -------------------------------------------------------------------------
  // 3. Tes Seleksi Kerja
  // -------------------------------------------------------------------------

  Map<String, dynamic>? assessmentForJob(String jobId) {
    final raw = _map('assessments')[jobId];
    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }

  bool hasAssessment(String jobId) => assessmentForJob(jobId) != null;

  Future<void> saveAssessment(Map<String, dynamic> assessment) async {
    final jobId = '${assessment['jobId'] ?? ''}';
    if (jobId.isEmpty) return;
    final map = _map('assessments');
    map[jobId] = assessment;
    _data['assessments'] = map;
    await _save();
  }

  Future<void> deleteAssessment(String jobId) async {
    final map = _map('assessments')..remove(jobId);
    _data['assessments'] = map;
    await _save();
  }

  List<Map<String, dynamic>> get attempts => _list('attempts');

  Map<String, dynamic>? attemptFor(String jobId, String seekerId) {
    final matches =
        attempts
            .where((a) => a['jobId'] == jobId && a['seekerId'] == seekerId)
            .toList()
          ..sort(
            (a, b) =>
                '${b['startedAt'] ?? ''}'.compareTo('${a['startedAt'] ?? ''}'),
          );
    return matches.firstOrNull;
  }

  Map<String, dynamic>? get myAttemptForJob {
    final user = _user;
    if (user == null) return null;
    return null;
  }

  Future<Map<String, dynamic>> startAttempt(String jobId) async {
    final user = _user;
    if (user == null || user.role != UserRole.seeker) {
      throw const FormatException('Hanya pelamar yang dapat memulai tes.');
    }
    final existing = attemptFor(jobId, user.id);
    if (existing != null) return existing;
    final assessment = assessmentForJob(jobId);
    if (assessment == null) {
      throw const FormatException('Tes untuk lowongan ini tidak tersedia.');
    }
    final employerId = database.employerIdForJob(jobId) ?? '';
    final attempt = <String, dynamic>{
      'id': _newId('attempt'),
      'jobId': jobId,
      'applicantId': 'app-$jobId-${user.id}',
      'seekerId': user.id,
      'employerId': employerId,
      'startedAt': _now(),
      'submittedAt': null,
      'answers': <dynamic>[],
      'score': null,
      'passed': null,
      'caseAnswer': '',
      'caseLink': '',
      'caseScore': null,
      'feedback': '',
      'status': 'in_progress',
    };
    final items = _list('attempts')..insert(0, attempt);
    _setList('attempts', items);
    await _save();
    return attempt;
  }

  Future<Map<String, dynamic>> submitAttempt(
    String attemptId, {
    required List<int> answers,
    String caseAnswer = '',
    String caseLink = '',
    bool force = false,
  }) async {
    final user = _user;
    if (user == null) throw const FormatException('Sesi tidak ditemukan.');
    final items = _list('attempts');
    final index = items.indexWhere((a) => a['id'] == attemptId);
    if (index < 0 || items[index]['seekerId'] != user.id) {
      throw const FormatException('Tes tidak ditemukan.');
    }
    final attempt = items[index];
    if (attempt['status'] != 'in_progress') {
      throw const FormatException('Tes ini sudah dikirim.');
    }
    final assessment = assessmentForJob('${attempt['jobId']}');
    if (assessment == null) {
      throw const FormatException('Tes sudah tidak tersedia.');
    }
    final quiz = (assessment['quiz'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final questions = quiz.length;
    var correct = 0;
    if (questions > 0) {
      if (!force && answers.length != questions) {
        throw const FormatException('Jawab semua pertanyaan sebelum mengirim.');
      }
      for (var i = 0; i < questions; i++) {
        if (i < answers.length && answers[i] == quiz[i]['correctIndex']) {
          correct++;
        }
      }
    }
    final casePrompt = '${assessment['casePrompt'] ?? ''}'.trim();
    if (!force &&
        casePrompt.isNotEmpty &&
        caseAnswer.trim().isEmpty &&
        caseLink.trim().isEmpty) {
      throw const FormatException('Isi jawaban atau tautan tugas studi kasus.');
    }
    if (!force &&
        caseLink.trim().isNotEmpty &&
        safeExternalUri(caseLink) == null) {
      throw const FormatException('Gunakan tautan HTTPS yang valid.');
    }
    final score = questions == 0 ? null : (correct / questions * 100).round();
    final pass = score == null
        ? null
        : score >= ((assessment['passScore'] as num?)?.toInt() ?? 60);
    items[index] = {
      ...attempt,
      'answers': answers,
      'score': score,
      'passed': pass,
      'caseAnswer': caseAnswer.trim(),
      'caseLink': caseLink.trim(),
      'status': 'submitted',
      'submittedAt': _now(),
    };
    _setList('attempts', items);
    _appendSystem(
      '${attempt['applicantId']}',
      'Pelamar mengirim jawaban Tes Seleksi "${assessment['title'] ?? 'Tes Seleksi'}".',
    );
    await _save();
    return items[index];
  }

  Future<void> reviewAttempt(
    String attemptId, {
    required int caseScore,
    String feedback = '',
  }) async {
    final items = _list('attempts');
    final index = items.indexWhere((a) => a['id'] == attemptId);
    if (index < 0) return;
    items[index] = {
      ...items[index],
      'caseScore': caseScore.clamp(0, 100),
      'feedback': feedback.trim(),
      'status': 'reviewed',
      'reviewedAt': _now(),
    };
    _setList('attempts', items);
    _appendSystem(
      '${items[index]['applicantId']}',
      'Perusahaan selesai meninjau Tes Seleksi.',
    );
    await _save();
  }

  Future<void> setApplicantStatus(String applicantId, String status) async {
    final ok = database.updateApplicantStatusById(applicantId, status);
    if (!ok) throw const FormatException('Pelamar tidak ditemukan.');
    await database.flush();
    await _afterSharedChange();
    notifyListeners();
  }

  // -------------------------------------------------------------------------
  // 4. Penawaran Kerja
  // -------------------------------------------------------------------------

  bool _isExpired(Map<String, dynamic> offer) {
    final status = '${offer['status'] ?? ''}';
    if (!['sent', 'countered'].contains(status)) return false;
    final expiry = DateTime.tryParse('${offer['expiresAt'] ?? ''}');
    return expiry != null && expiry.isBefore(DateTime.now());
  }

  Map<String, dynamic> _effectiveOffer(Map<String, dynamic> offer) =>
      _isExpired(offer) ? {...offer, 'status': 'expired'} : offer;

  List<Map<String, dynamic>> get offers {
    final user = _user;
    if (user == null) return [];
    final items = _list('offers')
        .where(
          (o) => user.role == UserRole.seeker
              ? o['seekerId'] == user.id
              : o['employerId'] == user.id,
        )
        .map(_effectiveOffer)
        .toList();
    items.sort(
      (a, b) => '${b['createdAt'] ?? ''}'.compareTo('${a['createdAt'] ?? ''}'),
    );
    return items;
  }

  List<Map<String, dynamic>> offersForApplicant(String applicantId) => _list(
    'offers',
  ).where((o) => o['applicantId'] == applicantId).map(_effectiveOffer).toList();

  Future<Map<String, dynamic>> createOffer({
    required String jobId,
    required String applicantId,
    String? seekerId,
    required String jobTitle,
    required String candidateName,
    required String position,
    required int baseSalary,
    required int allowance,
    required int bonusAnnual,
    required List<String> benefits,
    required String workMode,
    required DateTime startDate,
    required DateTime expiresAt,
    String notes = '',
    int growthRating = 3,
    int locationRating = 3,
  }) async {
    final user = _user;
    if (user == null || user.role != UserRole.employer) {
      throw const FormatException(
        'Hanya perusahaan yang dapat mengirim penawaran.',
      );
    }
    if (position.trim().isEmpty) {
      throw const FormatException('Isi posisi yang ditawarkan.');
    }
    if (baseSalary <= 0) {
      throw const FormatException('Gaji pokok harus lebih dari nol.');
    }
    if (allowance < 0 || bonusAnnual < 0) {
      throw const FormatException('Nilai tunjangan atau bonus tidak valid.');
    }
    if (!expiresAt.isAfter(DateTime.now())) {
      throw const FormatException('Batas respons harus di masa depan.');
    }
    final company = store.companyProfile['name']?.isNotEmpty == true
        ? store.companyProfile['name']!
        : store.name;
    final offer = <String, dynamic>{
      'id': _newId('offer'),
      'source': 'in_app',
      'jobId': jobId,
      'applicantId': applicantId,
      'employerId': user.id,
      'seekerId': seekerId ?? '',
      'jobTitle': jobTitle,
      'company': company,
      'candidateName': candidateName,
      'position': position.trim(),
      'baseSalary': baseSalary,
      'allowance': allowance,
      'bonusAnnual': bonusAnnual,
      'benefits': benefits,
      'workMode': workMode,
      'startDate': startDate.toIso8601String(),
      'expiresAt': expiresAt.toUtc().toIso8601String(),
      'notes': notes.trim(),
      'growthRating': growthRating.clamp(1, 5),
      'locationRating': locationRating.clamp(1, 5),
      'status': 'sent',
      'counter': null,
      'history': [
        {'type': 'sent', 'by': 'employer', 'at': _now(), 'note': ''},
      ],
      'createdAt': _now(),
      'updatedAt': _now(),
    };
    final items = _list('offers')..insert(0, offer);
    _setList('offers', items);
    if (applicantId.isNotEmpty) {
      _appendSystem(
        applicantId,
        'Perusahaan mengirim penawaran kerja untuk posisi ${offer['position']}.',
      );
    }
    await _save();
    return offer;
  }

  Future<Map<String, dynamic>> addExternalOffer({
    required String position,
    required String company,
    required int baseSalary,
    int allowance = 0,
    int bonusAnnual = 0,
    List<String> benefits = const [],
    String workMode = 'Di kantor',
    DateTime? startDate,
    DateTime? expiresAt,
    String notes = '',
    int growthRating = 3,
    int locationRating = 3,
  }) async {
    final user = _user;
    if (user == null || user.role != UserRole.seeker) {
      throw const FormatException(
        'Hanya pelamar yang dapat mencatat penawaran.',
      );
    }
    if (position.trim().isEmpty || company.trim().isEmpty) {
      throw const FormatException('Isi posisi dan perusahaan.');
    }
    if (baseSalary <= 0) {
      throw const FormatException('Gaji pokok harus lebih dari nol.');
    }
    final offer = <String, dynamic>{
      'id': _newId('offer'),
      'source': 'external',
      'jobId': '',
      'applicantId': '',
      'employerId': '',
      'seekerId': user.id,
      'jobTitle': position.trim(),
      'company': company.trim(),
      'candidateName': store.name.isEmpty ? user.name : store.name,
      'position': position.trim(),
      'baseSalary': baseSalary,
      'allowance': allowance,
      'bonusAnnual': bonusAnnual,
      'benefits': benefits,
      'workMode': workMode,
      'startDate': startDate?.toIso8601String() ?? '',
      'expiresAt': expiresAt?.toUtc().toIso8601String() ?? '',
      'notes': notes.trim(),
      'growthRating': growthRating.clamp(1, 5),
      'locationRating': locationRating.clamp(1, 5),
      'status': 'external',
      'counter': null,
      'history': [
        {'type': 'recorded', 'by': 'seeker', 'at': _now(), 'note': ''},
      ],
      'createdAt': _now(),
      'updatedAt': _now(),
    };
    final items = _list('offers')..insert(0, offer);
    _setList('offers', items);
    await _save();
    return offer;
  }

  Future<void> updateOfferRatings(
    String offerId, {
    required int growthRating,
    required int locationRating,
  }) async {
    final items = _list('offers');
    final index = items.indexWhere((o) => o['id'] == offerId);
    if (index < 0) return;
    items[index] = {
      ...items[index],
      'growthRating': growthRating.clamp(1, 5),
      'locationRating': locationRating.clamp(1, 5),
    };
    _setList('offers', items);
    await _save();
  }

  Future<void> seekerRespondOffer(
    String offerId, {
    required String action,
    int? counterSalary,
    DateTime? counterStartDate,
    String counterNote = '',
    String declineReason = '',
  }) async {
    final user = _user;
    if (user == null || user.role != UserRole.seeker) return;
    final items = _list('offers');
    final index = items.indexWhere(
      (o) => o['id'] == offerId && o['seekerId'] == user.id,
    );
    if (index < 0) throw const FormatException('Penawaran tidak ditemukan.');
    final offer = _effectiveOffer(items[index]);
    if (!['sent', 'countered'].contains(offer['status'])) {
      throw const FormatException('Penawaran ini sudah tidak dapat diubah.');
    }
    final history = (offer['history'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (action == 'accept') {
      if (offer['status'] == 'countered') {
        throw const FormatException('Tunggu perusahaan menanggapi usulanmu.');
      }
      offer['status'] = 'accepted';
      history.add({
        'type': 'accepted',
        'by': 'seeker',
        'at': _now(),
        'note': 'Penawaran diterima pelamar.',
      });
      if (offer['source'] == 'in_app' &&
          '${offer['applicantId'] ?? ''}'.isNotEmpty) {
        database.updateApplicantStatusById(
          '${offer['applicantId']}',
          'Diterima',
        );
        await database.flush();
        await _afterSharedChange();
        _appendSystem(
          '${offer['applicantId']}',
          'Pelamar menerima penawaran kerja.',
        );
      }
    } else if (action == 'decline') {
      offer['status'] = 'declined';
      history.add({
        'type': 'declined',
        'by': 'seeker',
        'at': _now(),
        'note': declineReason.trim(),
      });
      if (offer['source'] == 'in_app' &&
          '${offer['applicantId'] ?? ''}'.isNotEmpty) {
        database.updateApplicantStatusById(
          '${offer['applicantId']}',
          'Ditolak',
        );
        await database.flush();
        await _afterSharedChange();
        _appendSystem(
          '${offer['applicantId']}',
          'Pelamar menolak penawaran kerja.',
        );
      }
    } else if (action == 'counter') {
      if (counterSalary == null || counterSalary <= 0) {
        throw const FormatException('Gaji usulan harus lebih dari nol.');
      }
      offer['status'] = 'countered';
      offer['counter'] = {
        'baseSalary': counterSalary,
        'startDate': counterStartDate?.toIso8601String() ?? offer['startDate'],
        'note': counterNote.trim(),
        'at': _now(),
      };
      history.add({
        'type': 'countered',
        'by': 'seeker',
        'at': _now(),
        'note': counterNote.trim(),
      });
      if ('${offer['applicantId'] ?? ''}'.isNotEmpty) {
        _appendSystem(
          '${offer['applicantId']}',
          'Pelamar mengajukan perubahan pada penawaran kerja.',
        );
      }
    } else if (action == 'withdraw_external') {
      if (offer['source'] != 'external') {
        throw const FormatException(
          'Hanya penawaran catatan pribadi yang dapat dihapus.',
        );
      }
      items.removeAt(index);
      _setList('offers', items);
      await _save();
      return;
    } else {
      throw const FormatException('Aksi penawaran tidak dikenal.');
    }
    offer['updatedAt'] = _now();
    offer['history'] = history;
    items[index] = offer;
    _setList('offers', items);
    await _save();
  }

  Future<void> employerRespondToCounter(
    String offerId, {
    required bool accept,
    String note = '',
  }) async {
    final user = _user;
    if (user == null || user.role != UserRole.employer) return;
    final items = _list('offers');
    final index = items.indexWhere(
      (o) => o['id'] == offerId && o['employerId'] == user.id,
    );
    if (index < 0) throw const FormatException('Penawaran tidak ditemukan.');
    final offer = Map<String, dynamic>.from(items[index]);
    if (offer['status'] != 'countered') {
      throw const FormatException('Tidak ada usulan yang menunggu jawaban.');
    }
    final counter = offer['counter'] is Map
        ? Map<String, dynamic>.from(offer['counter'] as Map)
        : <String, dynamic>{};
    final history = (offer['history'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (accept) {
      offer['baseSalary'] = counter['baseSalary'] ?? offer['baseSalary'];
      offer['startDate'] = counter['startDate'] ?? offer['startDate'];
      offer['status'] = 'sent';
      offer['counter'] = null;
      history.add({
        'type': 'counter_accepted',
        'by': 'employer',
        'at': _now(),
        'note': note.trim(),
      });
      _appendSystem(
        '${offer['applicantId'] ?? ''}',
        'Perusahaan menerima usulan perubahan. Penawaran diperbarui dan menunggu persetujuan pelamar.',
      );
    } else {
      offer['status'] = 'sent';
      offer['counter'] = null;
      history.add({
        'type': 'counter_rejected',
        'by': 'employer',
        'at': _now(),
        'note': note.trim(),
      });
      _appendSystem(
        '${offer['applicantId'] ?? ''}',
        'Perusahaan menolak usulan perubahan. Penawaran awal tetap berlaku.',
      );
    }
    offer['history'] = history;
    offer['updatedAt'] = _now();
    items[index] = offer;
    _setList('offers', items);
    await _save();
  }

  Future<void> employerWithdrawOffer(String offerId) async {
    final user = _user;
    if (user == null) return;
    final items = _list('offers');
    final index = items.indexWhere(
      (o) => o['id'] == offerId && o['employerId'] == user.id,
    );
    if (index < 0) throw const FormatException('Penawaran tidak ditemukan.');
    final offer = Map<String, dynamic>.from(items[index]);
    if (!['sent', 'countered'].contains(offer['status'])) {
      throw const FormatException('Penawaran tidak dapat ditarik.');
    }
    final history =
        (offer['history'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
          ..add({
            'type': 'withdrawn',
            'by': 'employer',
            'at': _now(),
            'note': '',
          });
    offer['status'] = 'withdrawn';
    offer['history'] = history;
    offer['updatedAt'] = _now();
    items[index] = offer;
    _setList('offers', items);
    _appendSystem(
      '${offer['applicantId'] ?? ''}',
      'Perusahaan menarik penawaran kerja.',
    );
    await _save();
  }

  // -------------------------------------------------------------------------
  // 5. Penjadwalan Wawancara
  // -------------------------------------------------------------------------

  List<Map<String, dynamic>> get interviews {
    final user = _user;
    if (user == null) return [];
    final items = _list('interviews')
        .where(
          (i) => user.role == UserRole.seeker
              ? i['seekerId'] == user.id
              : i['employerId'] == user.id,
        )
        .toList();
    items.sort(
      (a, b) => '${b['updatedAt'] ?? ''}'.compareTo('${a['updatedAt'] ?? ''}'),
    );
    return items;
  }

  Map<String, dynamic>? interviewForJob(String jobId) {
    final userId = _user?.id;
    if (userId == null) return null;
    final matches =
        _list('interviews').where((i) {
          if (i['jobId'] != jobId) return false;
          return _user?.role == UserRole.seeker
              ? i['seekerId'] == userId
              : i['employerId'] == userId;
        }).toList()..sort(
          (a, b) =>
              '${b['updatedAt'] ?? ''}'.compareTo('${a['updatedAt'] ?? ''}'),
        );
    return matches.firstOrNull;
  }

  List<Map<String, dynamic>> interviewsForApplicant(String applicantId) =>
      _list('interviews').where((i) => i['applicantId'] == applicantId).toList()
        ..sort(
          (a, b) =>
              '${b['updatedAt'] ?? ''}'.compareTo('${a['updatedAt'] ?? ''}'),
        );

  Map<String, dynamic>? nextConfirmedInterview() {
    final userId = _user?.id;
    if (userId == null) return null;
    final now = DateTime.now();
    final items =
        _list('interviews')
            .where((i) {
              if (i['status'] != 'confirmed') return false;
              if (_user?.role == UserRole.seeker) {
                return i['seekerId'] == userId;
              }
              return i['employerId'] == userId;
            })
            .where((i) {
              final at = DateTime.tryParse(
                '${i['chosenStart'] ?? ''}',
              )?.toLocal();
              return at != null &&
                  at.isAfter(now.subtract(const Duration(hours: 2)));
            })
            .toList()
          ..sort(
            (a, b) => '${a['chosenStart'] ?? ''}'.compareTo(
              '${b['chosenStart'] ?? ''}',
            ),
          );
    return items.firstOrNull;
  }

  List<Map<String, dynamic>> _confirmedForSeeker(String seekerId) =>
      _list('interviews')
          .where((i) => i['seekerId'] == seekerId && i['status'] == 'confirmed')
          .toList();

  Future<Map<String, dynamic>> createInterview({
    required String jobId,
    required String applicantId,
    required String? seekerId,
    required String jobTitle,
    required String candidateName,
    required List<DateTime> slots,
    required String mode,
    required String location,
    required String link,
    required String interviewer,
    required String message,
  }) async {
    final user = _user;
    if (user == null || user.role != UserRole.employer) {
      throw const FormatException(
        'Hanya perusahaan yang dapat mengirim jadwal.',
      );
    }
    if (slots.isEmpty || slots.length > 3) {
      throw const FormatException('Pilih 1–3 opsi jadwal.');
    }
    final now = DateTime.now();
    for (final slot in slots) {
      if (!slot.isAfter(now)) {
        throw const FormatException('Semua jadwal harus di masa depan.');
      }
    }
    if (mode == 'Di kantor' && location.trim().isEmpty) {
      throw const FormatException('Isi lokasi wawancara.');
    }
    if (mode == 'Video' && safeExternalUri(link) == null) {
      throw const FormatException('Gunakan tautan video HTTPS yang valid.');
    }
    if (seekerId == null || seekerId.isEmpty) {
      throw const FormatException(
        'Jadwal dua arah hanya untuk pelamar akun LangkahKerja.',
      );
    }
    final companyName = store.companyProfile['name']?.isNotEmpty == true
        ? store.companyProfile['name']!
        : store.name;
    final invite = <String, dynamic>{
      'id': _newId('interview'),
      'jobId': jobId,
      'applicantId': applicantId,
      'employerId': user.id,
      'seekerId': seekerId,
      'jobTitle': jobTitle,
      'company': companyName,
      'candidateName': candidateName,
      'slots': slots.map((s) => s.toUtc().toIso8601String()).toList(),
      'mode': mode,
      'location': location.trim(),
      'link': link.trim(),
      'interviewer': interviewer.trim(),
      'message': message.trim(),
      'status': 'pending',
      'chosenStart': null,
      'proposedStart': null,
      'proposalNote': '',
      'history': [
        {'type': 'sent', 'by': 'employer', 'at': _now(), 'note': ''},
      ],
      'createdAt': _now(),
      'updatedAt': _now(),
    };
    final items = _list('interviews')..insert(0, invite);
    _setList('interviews', items);
    _appendSystem(applicantId, 'Perusahaan mengirim undangan wawancara.');
    await _save();
    return invite;
  }

  Future<void> seekerRespondInterview(
    String interviewId, {
    required String action,
    int? slotIndex,
    DateTime? proposedStart,
    String? note,
  }) async {
    final user = _user;
    if (user == null || user.role != UserRole.seeker) return;
    final items = _list('interviews');
    final index = items.indexWhere(
      (i) => i['id'] == interviewId && i['seekerId'] == user.id,
    );
    if (index < 0) {
      throw const FormatException('Undangan wawancara tidak ditemukan.');
    }
    final invite = Map<String, dynamic>.from(items[index]);
    if (![
      'pending',
      'confirmed',
      'change_requested',
    ].contains(invite['status'])) {
      throw const FormatException('Undangan ini sudah tidak aktif.');
    }
    final history = (invite['history'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (action == 'accept') {
      final slots = (invite['slots'] as List? ?? const []).cast<dynamic>();
      if (slotIndex == null || slotIndex < 0 || slotIndex >= slots.length) {
        throw const FormatException('Pilih salah satu jadwal.');
      }
      final chosen = DateTime.parse('${slots[slotIndex]}').toLocal();
      if (!chosen.isAfter(DateTime.now())) {
        throw const FormatException(
          'Jadwal ini sudah lewat. Ajukan jadwal lain.',
        );
      }
      final conflict = findInterviewConflict(
        chosen,
        _confirmedForSeeker(user.id),
        interviewId,
      );
      if (conflict != null) {
        throw const FormatException(
          'Jadwal bertabrakan dengan wawancara lain yang sudah dikonfirmasi.',
        );
      }
      invite['status'] = 'confirmed';
      invite['chosenStart'] = chosen.toUtc().toIso8601String();
      invite['proposedStart'] = null;
      invite['proposalNote'] = '';
      history.add({
        'type': 'confirmed',
        'by': 'seeker',
        'at': _now(),
        'note': '',
        'start': invite['chosenStart'],
      });
      if ('${invite['applicantId'] ?? ''}'.isNotEmpty) {
        final applicantStatus = store.applications['${invite['jobId']}'];
        if (applicantStatus == null ||
            ![
              ApplicationStatus.interview,
              ApplicationStatus.accepted,
            ].contains(applicantStatus)) {
          database.updateApplicantStatusById(
            '${invite['applicantId']}',
            'Wawancara',
          );
          await database.flush();
          await _afterSharedChange();
        }
        _appendSystem(
          '${invite['applicantId']}',
          'Pelamar mengonfirmasi jadwal wawancara.',
        );
      }
    } else if (action == 'propose') {
      if (proposedStart == null) {
        throw const FormatException('Pilih tanggal dan waktu usulan.');
      }
      if (!proposedStart.isAfter(DateTime.now())) {
        throw const FormatException('Waktu usulan harus di masa depan.');
      }
      if (findInterviewConflict(
            proposedStart,
            _confirmedForSeeker(user.id),
            interviewId,
          ) !=
          null) {
        throw const FormatException(
          'Waktu usulan bertabrakan dengan wawancara lain.',
        );
      }
      invite['status'] = 'change_requested';
      invite['proposedStart'] = proposedStart.toUtc().toIso8601String();
      invite['proposalNote'] = (note ?? '').trim();
      history.add({
        'type': 'change_requested',
        'by': 'seeker',
        'at': _now(),
        'note': (note ?? '').trim(),
        'start': invite['proposedStart'],
      });
      _appendSystem(
        '${invite['applicantId']}',
        'Pelamar mengajukan perubahan jadwal wawancara.',
      );
    } else if (action == 'decline') {
      invite['status'] = 'declined';
      history.add({
        'type': 'declined',
        'by': 'seeker',
        'at': _now(),
        'note': (note ?? '').trim(),
      });
      _appendSystem(
        '${invite['applicantId']}',
        'Pelamar menolak undangan wawancara.',
      );
    } else {
      throw const FormatException('Aksi jadwal tidak dikenal.');
    }
    invite['history'] = history;
    invite['updatedAt'] = _now();
    items[index] = invite;
    _setList('interviews', items);
    unawaited(_syncInterviewReminder(invite));
    await _save();
  }

  Future<void> employerRespondInterviewProposal(
    String interviewId, {
    required bool accept,
    String note = '',
  }) async {
    final user = _user;
    if (user == null || user.role != UserRole.employer) return;
    final items = _list('interviews');
    final index = items.indexWhere(
      (i) => i['id'] == interviewId && i['employerId'] == user.id,
    );
    if (index < 0) throw const FormatException('Jadwal tidak ditemukan.');
    final invite = Map<String, dynamic>.from(items[index]);
    if (invite['status'] != 'change_requested') {
      throw const FormatException('Tidak ada usulan jadwal yang menunggu.');
    }
    final history = (invite['history'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    if (accept) {
      final proposedRaw = '${invite['proposedStart'] ?? ''}';
      final proposed = DateTime.tryParse(proposedRaw)?.toLocal();
      if (proposed == null || !proposed.isAfter(DateTime.now())) {
        throw const FormatException(
          'Usulan jadwal sudah lewat. Kirim opsi baru.',
        );
      }
      final conflict = findInterviewConflict(
        proposed,
        _confirmedForSeeker('${invite['seekerId']}'),
        interviewId,
      );
      if (conflict != null) {
        throw const FormatException(
          'Usulan bertabrakan dengan wawancara lain. Kirim opsi baru.',
        );
      }
      invite['status'] = 'confirmed';
      invite['chosenStart'] = invite['proposedStart'];
      invite['proposedStart'] = null;
      invite['proposalNote'] = '';
      history.add({
        'type': 'confirmed',
        'by': 'employer',
        'at': _now(),
        'note': note.trim(),
        'start': invite['chosenStart'],
      });
      if ('${invite['applicantId'] ?? ''}'.isNotEmpty) {
        final currentStatus = database.applicantForJob(
          '${invite['jobId']}',
          '${invite['seekerId']}',
        )?['status'];
        if (currentStatus == 'Ditinjau' || currentStatus == 'Tes') {
          database.updateApplicantStatusById(
            '${invite['applicantId']}',
            'Wawancara',
          );
          await database.flush();
          await _afterSharedChange();
        }
        _appendSystem(
          '${invite['applicantId']}',
          'Perusahaan menyetujui usulan jadwal wawancara.',
        );
      }
    } else {
      invite['status'] = 'pending';
      invite['proposedStart'] = null;
      invite['proposalNote'] = '';
      history.add({
        'type': 'proposal_rejected',
        'by': 'employer',
        'at': _now(),
        'note': note.trim(),
      });
      _appendSystem(
        '${invite['applicantId']}',
        'Perusahaan menolak usulan jadwal dan meminta pelamar memilih opsi yang tersedia.',
      );
    }
    invite['history'] = history;
    invite['updatedAt'] = _now();
    items[index] = invite;
    _setList('interviews', items);
    unawaited(_syncInterviewReminder(invite));
    await _save();
  }

  Future<void> employerRescheduleInterview(
    String interviewId, {
    required List<DateTime> slots,
    required String mode,
    required String location,
    required String link,
    required String interviewer,
    required String message,
  }) async {
    if (slots.isEmpty || slots.length > 3) {
      throw const FormatException('Pilih 1–3 opsi jadwal.');
    }
    for (final s in slots) {
      if (!s.isAfter(DateTime.now())) {
        throw const FormatException('Semua jadwal harus di masa depan.');
      }
    }
    if (mode == 'Di kantor' && location.trim().isEmpty) {
      throw const FormatException('Isi lokasi wawancara.');
    }
    if (mode == 'Video' && safeExternalUri(link) == null) {
      throw const FormatException('Gunakan tautan video HTTPS yang valid.');
    }
    final items = _list('interviews');
    final index = items.indexWhere(
      (i) => i['id'] == interviewId && i['employerId'] == _user?.id,
    );
    if (index < 0) throw const FormatException('Jadwal tidak ditemukan.');
    final invite = Map<String, dynamic>.from(items[index]);
    final history =
        (invite['history'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
          ..add({
            'type': 'rescheduled',
            'by': 'employer',
            'at': _now(),
            'note': message.trim(),
          });
    invite.addAll({
      'slots': slots.map((s) => s.toUtc().toIso8601String()).toList(),
      'mode': mode,
      'location': location.trim(),
      'link': link.trim(),
      'interviewer': interviewer.trim(),
      'message': message.trim(),
      'status': 'pending',
      'chosenStart': null,
      'proposedStart': null,
      'proposalNote': '',
      'history': history,
      'updatedAt': _now(),
    });
    items[index] = invite;
    _setList('interviews', items);
    _appendSystem(
      '${invite['applicantId']}',
      'Perusahaan mengirim opsi jadwal wawancara baru.',
    );
    unawaited(_syncInterviewReminder(invite));
    await _save();
  }

  Future<void> cancelInterview(String interviewId, String reason) async {
    if (_user == null) return;
    final items = _list('interviews');
    final index = items.indexWhere((i) => i['id'] == interviewId);
    if (index < 0) return;
    final invite = Map<String, dynamic>.from(items[index]);
    if (_user!.role == UserRole.seeker && invite['seekerId'] != _user!.id) {
      return;
    }
    if (_user!.role == UserRole.employer && invite['employerId'] != _user!.id) {
      return;
    }
    final history =
        (invite['history'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
          ..add({
            'type': 'cancelled',
            'by': _user!.role.name,
            'at': _now(),
            'note': reason.trim(),
          });
    invite['status'] = 'cancelled';
    invite['history'] = history;
    invite['updatedAt'] = _now();
    items[index] = invite;
    _setList('interviews', items);
    _appendSystem('${invite['applicantId']}', 'Wawancara dibatalkan.');
    unawaited(_syncInterviewReminder(invite));
    await _save();
  }

  // -------------------------------------------------------------------------
  // 6. Pesan Rekrutmen
  // -------------------------------------------------------------------------

  Map<String, dynamic> _thread(String applicantId) {
    final threads = _map('threads');
    final existing = threads[applicantId];
    if (existing is Map) {
      return Map<String, dynamic>.from(existing);
    }
    final fresh = <String, dynamic>{
      'messages': <dynamic>[],
      'updatedAt': _now(),
    };
    threads[applicantId] = fresh;
    _data['threads'] = threads;
    return fresh;
  }

  List<Map<String, dynamic>> messagesForApplicant(String applicantId) {
    final raw = _map('threads')[applicantId];
    if (raw is! Map) return [];
    final messages = raw['messages'];
    if (messages is! List) return [];
    return messages
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  int unreadMessages(String applicantId) {
    final userId = _user?.id;
    if (userId == null) return 0;
    return messagesForApplicant(applicantId).where((m) {
      return m['senderRole'] != 'system' &&
          m['senderId'] != userId &&
          m['readAt'] == null;
    }).length;
  }

  void _appendSystem(String applicantId, String text) {
    if (applicantId.isEmpty) return;
    final thread = _thread(applicantId);
    final messages = (thread['messages'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    messages.add({
      'id': _newId('msg'),
      'senderId': 'system',
      'senderRole': 'system',
      'text': text,
      'at': _now(),
      'readAt': _now(),
      'attachment': null,
    });
    thread['messages'] = messages.length > 200
        ? messages.sublist(messages.length - 200)
        : messages;
    thread['updatedAt'] = _now();
    final threads = _map('threads');
    threads[applicantId] = thread;
    _data['threads'] = threads;
  }

  Future<void> sendMessage(
    String applicantId, {
    required String text,
    Map<String, dynamic>? attachment,
  }) async {
    final user = _user;
    if (user == null) return;
    final clean = text.trim();
    if (clean.isEmpty && attachment == null) {
      throw const FormatException('Tulis pesan terlebih dahulu.');
    }
    if (clean.length > 2000) {
      throw const FormatException('Pesan maksimal 2000 karakter.');
    }
    if (attachment != null) {
      final bytes = '${attachment['dataBase64'] ?? ''}';
      if (bytes.length > 3 * 1024 * 1024) {
        throw const FormatException(
          'Lampiran terlalu besar (maksimal sekitar 2 MB).',
        );
      }
    }
    final thread = _thread(applicantId);
    final messages = (thread['messages'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    messages.add({
      'id': _newId('msg'),
      'senderId': user.id,
      'senderRole': user.role.name,
      'text': clean,
      'at': _now(),
      'readAt': null,
      'attachment': attachment,
    });
    thread['messages'] = messages.length > 200
        ? messages.sublist(messages.length - 200)
        : messages;
    thread['updatedAt'] = _now();
    final threads = _map('threads');
    threads[applicantId] = thread;
    _data['threads'] = threads;
    await _save();
  }

  Future<void> sendCvAttachment(String applicantId, {String text = ''}) async {
    if (_user?.role != UserRole.seeker) {
      throw const FormatException('Hanya pelamar yang dapat mengirim CV.');
    }
    final bytes = await buildCvPdf(store);
    if (bytes.length > 2 * 1024 * 1024) {
      throw const FormatException('Ukuran CV melebihi batas lampiran.');
    }
    final safeName = (store.name.trim().isEmpty ? 'Pelamar' : store.name.trim())
        .replaceAll(' ', '-');
    await sendMessage(
      applicantId,
      text: text,
      attachment: {
        'name': 'CV-$safeName.pdf',
        'mimeType': 'application/pdf',
        'dataBase64': base64Encode(bytes),
        'size': bytes.length,
      },
    );
  }

  Future<void> markThreadRead(String applicantId) async {
    final userId = _user?.id;
    if (userId == null) return;
    final raw = _map('threads')[applicantId];
    if (raw is! Map) return;
    final thread = Map<String, dynamic>.from(raw);
    final messages = (thread['messages'] as List? ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    var changed = false;
    for (var i = 0; i < messages.length; i++) {
      final m = messages[i];
      if (m['senderRole'] != 'system' &&
          m['senderId'] != userId &&
          m['readAt'] == null) {
        messages[i] = {...m, 'readAt': _now()};
        changed = true;
      }
    }
    if (!changed) return;
    thread['messages'] = messages;
    final threads = _map('threads');
    threads[applicantId] = thread;
    _data['threads'] = threads;
    await _save();
  }

  // -------------------------------------------------------------------------
  // 7. Pencarian Kandidat
  // -------------------------------------------------------------------------

  Map<String, dynamic>? get myTalentCard {
    final id = _user?.id;
    if (id == null) return null;
    final raw = _map('talentCards')[id];
    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }

  Future<void> saveTalentCard(Map<String, dynamic> card) async {
    final user = _user;
    if (user == null || user.role != UserRole.seeker) return;
    final map = _map('talentCards');
    final previousVisible =
        map[user.id] is Map && (map[user.id] as Map)['visible'] == true;
    final saved = {
      'headline': '${card['headline'] ?? ''}'.trim(),
      'summary': '${card['summary'] ?? ''}'.trim(),
      'skills': (card['skills'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      'roles': (card['roles'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      'locations': (card['locations'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      'modes': (card['modes'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      'availability': '${card['availability'] ?? 'Segera'}',
      'links': (card['links'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      'visible': card['visible'] == true,
      'updatedAt': _now(),
    };
    map[user.id] = saved;
    _data['talentCards'] = map;
    if (previousVisible && saved['visible'] != true) {
      final invites = _list('talentInvitations');
      for (var i = 0; i < invites.length; i++) {
        if (invites[i]['seekerId'] == user.id &&
            invites[i]['status'] == 'pending') {
          invites[i] = {
            ...invites[i],
            'status': 'withdrawn',
            'respondedAt': _now(),
          };
        }
      }
      _setList('talentInvitations', invites);
    }
    await _save();
  }

  List<Map<String, dynamic>> visibleTalentCards({
    String query = '',
    String mode = '',
    String availability = '',
  }) {
    final cards = _map('talentCards');
    final q = query.trim().toLowerCase();
    final results = <Map<String, dynamic>>[];
    for (final entry in cards.entries) {
      if (entry.value is! Map) continue;
      final card = Map<String, dynamic>.from(entry.value as Map);
      if (card['visible'] != true) continue;
      final seeker = database.userById(entry.key);
      if (seeker == null || seeker.role != UserRole.seeker) continue;
      final modes = (card['modes'] as List? ?? const []).cast<dynamic>();
      if (mode.isNotEmpty && !modes.contains(mode)) continue;
      if (availability.isNotEmpty && card['availability'] != availability) {
        continue;
      }
      if (q.isNotEmpty) {
        final haystack =
            '${card['headline']} ${card['summary']} ${(card['skills'] as List? ?? const []).join(' ')} ${(card['roles'] as List? ?? const []).join(' ')} ${(card['locations'] as List? ?? const []).join(' ')}'
                .toLowerCase();
        if (!haystack.contains(q)) continue;
      }
      final parts = seeker.name.trim().split(RegExp(r'\s+'));
      final displayName = parts.isEmpty
          ? 'Kandidat'
          : parts.length == 1
          ? parts.first
          : '${parts.first} ${parts.last.substring(0, 1).toUpperCase()}.';
      results.add({...card, '_seekerId': entry.key, '_name': displayName});
    }
    results.sort(
      (a, b) => '${b['updatedAt'] ?? ''}'.compareTo('${a['updatedAt'] ?? ''}'),
    );
    return results;
  }

  List<Map<String, dynamic>> get talentInvitesForSeeker {
    final id = _user?.id;
    if (id == null) return [];
    final items =
        _list('talentInvitations').where((i) => i['seekerId'] == id).toList()
          ..sort(
            (a, b) =>
                '${b['createdAt'] ?? ''}'.compareTo('${a['createdAt'] ?? ''}'),
          );
    return items;
  }

  List<Map<String, dynamic>> get talentInvitesForEmployer {
    final id = _user?.id;
    if (id == null) return [];
    return _list(
      'talentInvitations',
    ).where((i) => i['employerId'] == id).toList()..sort(
      (a, b) => '${b['createdAt'] ?? ''}'.compareTo('${a['createdAt'] ?? ''}'),
    );
  }

  int get pendingTalentInviteCount =>
      talentInvitesForSeeker.where((i) => i['status'] == 'pending').length;

  Future<Map<String, dynamic>> sendTalentInvite({
    required String seekerId,
    required String jobId,
    required String message,
  }) async {
    final employer = _user;
    if (employer == null || employer.role != UserRole.employer) {
      throw const FormatException(
        'Hanya perusahaan yang dapat mengirim undangan.',
      );
    }
    final job = store.employerJobs[jobId];
    if (job == null) throw const FormatException('Lowongan tidak ditemukan.');
    if (job.closed || jobHidden(job.id)) {
      throw const FormatException('Lowongan sudah ditutup.');
    }
    if (message.trim().isEmpty) {
      throw const FormatException('Tulis pesan undangan.');
    }
    if (message.trim().length > 600) {
      throw const FormatException('Pesan undangan maksimal 600 karakter.');
    }
    final cards = _map('talentCards');
    final card = cards[seekerId];
    if (card is! Map || card['visible'] != true) {
      throw const FormatException(
        'Kandidat sedang tidak menampilkan kartunya.',
      );
    }
    final invites = _list('talentInvitations');
    if (invites.any(
      (i) => i['seekerId'] == seekerId && i['status'] == 'pending',
    )) {
      throw const FormatException(
        'Kandidat masih memiliki undangan aktif. Tunggu responsnya.',
      );
    }
    final company = store.companyProfile['name']?.isNotEmpty == true
        ? store.companyProfile['name']!
        : store.name;
    final invite = <String, dynamic>{
      'id': _newId('invite'),
      'employerId': employer.id,
      'seekerId': seekerId,
      'jobId': job.id,
      'jobTitle': job.title,
      'company': company,
      'message': message.trim(),
      'status': 'pending',
      'createdAt': _now(),
      'respondedAt': null,
      'reason': '',
    };
    invites.insert(0, invite);
    _setList('talentInvitations', invites);
    await _save();
    return invite;
  }

  Future<void> withdrawTalentInvite(String id) async {
    final user = _user;
    if (user == null) return;
    final items = _list('talentInvitations');
    final index = items.indexWhere(
      (i) => i['id'] == id && i['employerId'] == user.id,
    );
    if (index < 0) return;
    if (items[index]['status'] != 'pending') {
      throw const FormatException('Undangan ini sudah direspons.');
    }
    items[index] = {
      ...items[index],
      'status': 'withdrawn',
      'respondedAt': _now(),
    };
    _setList('talentInvitations', items);
    await _save();
  }

  Future<void> declineTalentInvite(String id, String reason) async {
    final user = _user;
    if (user == null) return;
    final items = _list('talentInvitations');
    final index = items.indexWhere(
      (i) => i['id'] == id && i['seekerId'] == user.id,
    );
    if (index < 0) return;
    if (items[index]['status'] != 'pending') {
      throw const FormatException('Undangan ini sudah tidak aktif.');
    }
    items[index] = {
      ...items[index],
      'status': 'declined',
      'reason': reason.trim(),
      'respondedAt': _now(),
    };
    _setList('talentInvitations', items);
    await _save();
  }

  Future<void> markTalentInviteAccepted(String id) async {
    final items = _list('talentInvitations');
    final index = items.indexWhere((i) => i['id'] == id);
    if (index < 0) return;
    if (items[index]['status'] != 'pending') return;
    items[index] = {
      ...items[index],
      'status': 'accepted',
      'respondedAt': _now(),
    };
    _setList('talentInvitations', items);
    await _save();
  }

  // -------------------------------------------------------------------------
  // 8. Acara Rekrutmen
  // -------------------------------------------------------------------------

  List<Map<String, dynamic>> get events {
    final items = _list(
      'events',
    ).where((e) => e['status'] != 'cancelled').toList();
    items.sort(
      (a, b) => '${a['startAt'] ?? ''}'.compareTo('${b['startAt'] ?? ''}'),
    );
    return items;
  }

  Map<String, dynamic>? eventById(String eventId) =>
      _list('events').where((e) => e['id'] == eventId).firstOrNull;

  List<Map<String, dynamic>> eventsForEmployer() {
    final id = _user?.id;
    if (id == null) return [];
    return _list('events').where((e) => e['employerId'] == id).toList()..sort(
      (a, b) => '${b['createdAt'] ?? ''}'.compareTo('${a['createdAt'] ?? ''}'),
    );
  }

  int eventRegisteredCount(String eventId) => _list(
    'eventRegistrations',
  ).where((r) => r['eventId'] == eventId && r['status'] == 'registered').length;

  int eventWaitlistCount(String eventId) => _list(
    'eventRegistrations',
  ).where((r) => r['eventId'] == eventId && r['status'] == 'waitlisted').length;

  Map<String, dynamic>? registrationFor(String eventId) {
    final userId = _user?.id;
    if (userId == null) return null;
    return _list('eventRegistrations')
        .where(
          (r) =>
              r['eventId'] == eventId &&
              r['seekerId'] == userId &&
              r['status'] != 'cancelled',
        )
        .firstOrNull;
  }

  List<Map<String, dynamic>> registrationsForEvent(String eventId) => _list(
    'eventRegistrations',
  ).where((r) => r['eventId'] == eventId).toList();

  List<Map<String, dynamic>> get myRegistrations {
    final userId = _user?.id;
    if (userId == null) return [];
    return _list('eventRegistrations')
        .where((r) => r['seekerId'] == userId && r['status'] != 'cancelled')
        .toList();
  }

  Future<Map<String, dynamic>> saveEvent(Map<String, dynamic> data) async {
    final employer = _user;
    if (employer == null || employer.role != UserRole.employer) {
      throw const FormatException('Hanya perusahaan yang dapat membuat acara.');
    }
    final title = '${data['title'] ?? ''}'.trim();
    if (title.isEmpty) throw const FormatException('Isi nama acara.');
    final startAt = data['startAt'] is DateTime
        ? data['startAt'] as DateTime
        : DateTime.tryParse('${data['startAt']}');
    if (startAt == null) {
      throw const FormatException('Pilih tanggal dan waktu acara.');
    }
    final mode = '${data['mode'] ?? 'Online'}';
    final link = '${data['link'] ?? ''}'.trim();
    final location = '${data['location'] ?? ''}'.trim();
    if (mode == 'Online' && link.isNotEmpty && safeExternalUri(link) == null) {
      throw const FormatException('Gunakan tautan acara HTTPS yang valid.');
    }
    if (mode == 'Online' && link.isEmpty) {
      throw const FormatException('Isi tautan acara online.');
    }
    if (mode == 'Di kantor' && location.isEmpty) {
      throw const FormatException('Isi lokasi acara.');
    }
    final capacity = (data['capacity'] as num?)?.toInt() ?? 0;
    if (capacity < 0 || capacity > 10000) {
      throw const FormatException('Kapasitas tidak valid.');
    }
    final company = store.companyProfile['name']?.isNotEmpty == true
        ? store.companyProfile['name']!
        : store.name;
    final items = _list('events');
    final existingIndex = data['id'] == null
        ? -1
        : items.indexWhere(
            (e) => e['id'] == data['id'] && e['employerId'] == employer.id,
          );
    final event = <String, dynamic>{
      ...(existingIndex >= 0 ? items[existingIndex] : {}),
      'id': existingIndex >= 0 ? items[existingIndex]['id'] : _newId('event'),
      'employerId': employer.id,
      'company': company,
      'title': title,
      'type': '${data['type'] ?? 'Job Fair'}',
      'description': '${data['description'] ?? ''}'.trim(),
      'startAt': startAt.toUtc().toIso8601String(),
      'endAt':
          (data['endAt'] is DateTime
                  ? (data['endAt'] as DateTime)
                  : DateTime.tryParse('${data['endAt'] ?? ''}'))
              ?.toUtc()
              .toIso8601String(),
      'mode': mode,
      'location': location,
      'link': link,
      'capacity': capacity,
      'registrationDeadline':
          (data['registrationDeadline'] is DateTime
                  ? data['registrationDeadline'] as DateTime
                  : DateTime.tryParse('${data['registrationDeadline'] ?? ''}'))
              ?.toUtc()
              .toIso8601String(),
      'jobIds': (data['jobIds'] as List? ?? const [])
          .whereType<String>()
          .toList(),
      'status': 'published',
      'createdAt': existingIndex >= 0
          ? items[existingIndex]['createdAt']
          : _now(),
      'updatedAt': _now(),
    };
    if (existingIndex >= 0) {
      items[existingIndex] = event;
    } else {
      items.insert(0, event);
    }
    _setList('events', items);
    await _save();
    return event;
  }

  Future<void> cancelEvent(String eventId) async {
    final employer = _user;
    if (employer == null) return;
    final items = _list('events');
    final index = items.indexWhere(
      (e) => e['id'] == eventId && e['employerId'] == employer.id,
    );
    if (index < 0) return;
    items[index] = {
      ...items[index],
      'status': 'cancelled',
      'updatedAt': _now(),
    };
    _setList('events', items);
    await _save();
  }

  Future<Map<String, dynamic>> registerForEvent(String eventId) async {
    final seeker = _user;
    if (seeker == null || seeker.role != UserRole.seeker) {
      throw const FormatException('Hanya pelamar yang dapat mendaftar acara.');
    }
    final event = events.where((e) => e['id'] == eventId).firstOrNull;
    if (event == null) throw const FormatException('Acara tidak ditemukan.');
    if (registrationFor(eventId) != null) {
      throw const FormatException('Kamu sudah terdaftar di acara ini.');
    }
    final deadline = DateTime.tryParse(
      '${event['registrationDeadline'] ?? ''}',
    )?.toLocal();
    if (deadline != null && deadline.isBefore(DateTime.now())) {
      throw const FormatException('Pendaftaran acara sudah ditutup.');
    }
    final start = DateTime.tryParse('${event['startAt'] ?? ''}')?.toLocal();
    if (start != null && start.isBefore(DateTime.now())) {
      throw const FormatException('Acara ini sudah dimulai atau selesai.');
    }
    final capacity = (event['capacity'] as num?)?.toInt() ?? 0;
    final registered = eventRegisteredCount(eventId);
    final full = capacity > 0 && registered >= capacity;
    final seed = DateTime.now().microsecondsSinceEpoch
        .toRadixString(36)
        .toUpperCase();
    final tail = seed.length > 4 ? seed.substring(seed.length - 4) : seed;
    final code = 'LK$tail${_nextInt() % 90 + 10}';
    final registration = <String, dynamic>{
      'id': _newId('reg'),
      'eventId': eventId,
      'seekerId': seeker.id,
      'name': store.name.trim().isEmpty ? seeker.name : store.name.trim(),
      'email': seeker.email,
      'code': code,
      'status': full ? 'waitlisted' : 'registered',
      'registeredAt': _now(),
      'checkedInAt': null,
      'promotedAt': null,
    };
    final items = _list('eventRegistrations')..insert(0, registration);
    _setList('eventRegistrations', items);
    await _save();
    return registration;
  }

  Future<void> cancelRegistration(String eventId) async {
    final user = _user;
    if (user == null) return;
    final items = _list('eventRegistrations');
    final index = items.indexWhere(
      (r) =>
          r['eventId'] == eventId &&
          r['seekerId'] == user.id &&
          r['status'] != 'cancelled',
    );
    if (index < 0) return;
    final wasRegistered = items[index]['status'] == 'registered';
    items[index] = {...items[index], 'status': 'cancelled'};
    if (wasRegistered) {
      final sorted =
          items
              .asMap()
              .entries
              .where(
                (e) =>
                    e.value['eventId'] == eventId &&
                    e.value['status'] == 'waitlisted',
              )
              .toList()
            ..sort(
              (a, b) => '${a.value['registeredAt'] ?? ''}'.compareTo(
                '${b.value['registeredAt'] ?? ''}',
              ),
            );
      if (sorted.isNotEmpty) {
        final promoteIndex = sorted.first.key;
        items[promoteIndex] = {
          ...items[promoteIndex],
          'status': 'registered',
          'promotedAt': _now(),
        };
      }
    }
    _setList('eventRegistrations', items);
    await _save();
  }

  Future<void> checkInRegistration(String registrationId) async {
    final items = _list('eventRegistrations');
    final index = items.indexWhere((r) => r['id'] == registrationId);
    if (index < 0) return;
    if (items[index]['status'] != 'registered') {
      throw const FormatException(
        'Peserta belum terdaftar sebagai peserta aktif.',
      );
    }
    items[index] = {...items[index], 'checkedInAt': _now()};
    _setList('eventRegistrations', items);
    await _save();
  }

  // -------------------------------------------------------------------------
  // 9. Forum Karier
  // -------------------------------------------------------------------------

  List<Map<String, dynamic>> forumThreads({
    String category = '',
    String query = '',
  }) {
    final q = query.trim().toLowerCase();
    final items = _list('forumThreads').where((t) {
      if (!_visible(t)) return false;
      if (category.isNotEmpty && t['category'] != category) return false;
      if (q.isEmpty) return true;
      return '${t['title']} ${t['body']}'.toLowerCase().contains(q);
    }).toList();
    items.sort((a, b) {
      if (a['sample'] == true && b['sample'] != true) return 1;
      if (b['sample'] == true && a['sample'] != true) return -1;
      return '${b['updatedAt'] ?? ''}'.compareTo('${a['updatedAt'] ?? ''}');
    });
    return items;
  }

  List<Map<String, dynamic>> repliesFor(String threadId) {
    final items = _list(
      'forumReplies',
    ).where((r) => r['threadId'] == threadId && _visible(r)).toList();
    items.sort(
      (a, b) => '${a['createdAt'] ?? ''}'.compareTo('${b['createdAt'] ?? ''}'),
    );
    return items;
  }

  List<String> get followedThreadIds {
    final id = _user?.id;
    if (id == null) return [];
    final perUser = _map('followedThreads');
    return (perUser[id] as List? ?? const []).whereType<String>().toList();
  }

  bool isFollowingThread(String threadId) =>
      followedThreadIds.contains(threadId);

  Future<void> toggleFollowThread(String threadId) async {
    final id = _user?.id;
    if (id == null) return;
    final perUser = _map('followedThreads');
    final ids = (perUser[id] as List? ?? const []).whereType<String>().toList();
    if (!ids.remove(threadId)) ids.add(threadId);
    perUser[id] = ids;
    _data['followedThreads'] = perUser;
    await _save();
  }

  Future<Map<String, dynamic>> createThread({
    required String category,
    required String title,
    required String body,
    bool anonymous = false,
  }) async {
    final user = _user;
    if (user == null) throw const FormatException('Sesi tidak ditemukan.');
    if (title.trim().length < 8) {
      throw const FormatException('Judul minimal 8 karakter.');
    }
    if (body.trim().length < 15) {
      throw const FormatException('Isi diskusi minimal 15 karakter.');
    }
    if (title.trim().length > 140) {
      throw const FormatException('Judul maksimal 140 karakter.');
    }
    if (body.trim().length > 4000) {
      throw const FormatException('Isi diskusi maksimal 4000 karakter.');
    }
    final existing = _list(
      'forumThreads',
    ).where((t) => t['authorId'] == user.id).length;
    if (existing >= 50) {
      throw const FormatException('Batas 50 utas per akun tercapai.');
    }
    final thread = <String, dynamic>{
      'id': _newId('thread'),
      'authorId': user.id,
      'authorRole': user.role.name,
      'authorName': user.role == UserRole.employer
          ? (store.companyProfile['name']?.isNotEmpty == true
                ? store.companyProfile['name']!
                : store.name)
          : (store.name.isNotEmpty ? store.name : user.name),
      'companyName': user.role == UserRole.employer
          ? (store.companyProfile['name']?.isNotEmpty == true
                ? store.companyProfile['name']!
                : store.name)
          : '',
      'anonymous': anonymous,
      'category': forumCategories.contains(category)
          ? category
          : forumCategories.first,
      'title': title.trim(),
      'body': body.trim(),
      'createdAt': _now(),
      'updatedAt': _now(),
      'upvotes': <dynamic>[],
      'bestReplyId': null,
      'sample': false,
    };
    final items = _list('forumThreads')..insert(0, thread);
    _setList('forumThreads', items);
    await _save();
    return thread;
  }

  Future<Map<String, dynamic>> addReply({
    required String threadId,
    required String body,
    bool anonymous = false,
  }) async {
    final user = _user;
    if (user == null) throw const FormatException('Sesi tidak ditemukan.');
    if (body.trim().length < 3) {
      throw const FormatException('Balasan minimal 3 karakter.');
    }
    if (body.trim().length > 2000) {
      throw const FormatException('Balasan maksimal 2000 karakter.');
    }
    final threads = _list('forumThreads');
    final threadIndex = threads.indexWhere((t) => t['id'] == threadId);
    if (threadIndex < 0) throw const FormatException('Utas tidak ditemukan.');
    final replies = _list('forumReplies');
    if (replies
            .where((r) => r['threadId'] == threadId && r['authorId'] == user.id)
            .length >=
        30) {
      throw const FormatException('Batas balasan per utas tercapai.');
    }
    final reply = <String, dynamic>{
      'id': _newId('reply'),
      'threadId': threadId,
      'authorId': user.id,
      'authorRole': user.role.name,
      'authorName': user.role == UserRole.employer
          ? (store.companyProfile['name']?.isNotEmpty == true
                ? store.companyProfile['name']!
                : store.name)
          : (store.name.isNotEmpty ? store.name : user.name),
      'companyName': user.role == UserRole.employer
          ? (store.companyProfile['name']?.isNotEmpty == true
                ? store.companyProfile['name']!
                : store.name)
          : '',
      'anonymous': anonymous,
      'body': body.trim(),
      'createdAt': _now(),
      'upvotes': <dynamic>[],
      'sample': false,
    };
    replies.add(reply);
    _setList('forumReplies', replies);
    threads[threadIndex] = {...threads[threadIndex], 'updatedAt': _now()};
    _setList('forumThreads', threads);
    await _save();
    return reply;
  }

  Future<void> toggleThreadUpvote(String threadId) async {
    final userId = _user?.id;
    if (userId == null) return;
    final items = _list('forumThreads');
    final index = items.indexWhere((t) => t['id'] == threadId);
    if (index < 0) return;
    final votes = (items[index]['upvotes'] as List? ?? const [])
        .whereType<String>()
        .toList();
    if (!votes.remove(userId)) votes.add(userId);
    items[index] = {...items[index], 'upvotes': votes};
    _setList('forumThreads', items);
    await _save();
  }

  Future<void> toggleReplyUpvote(String replyId) async {
    final userId = _user?.id;
    if (userId == null) return;
    final items = _list('forumReplies');
    final index = items.indexWhere((r) => r['id'] == replyId);
    if (index < 0) return;
    final votes = (items[index]['upvotes'] as List? ?? const [])
        .whereType<String>()
        .toList();
    if (!votes.remove(userId)) votes.add(userId);
    items[index] = {...items[index], 'upvotes': votes};
    _setList('forumReplies', items);
    await _save();
  }

  Future<void> markBestAnswer(String threadId, String replyId) async {
    final userId = _user?.id;
    if (userId == null) return;
    final threads = _list('forumThreads');
    final index = threads.indexWhere((t) => t['id'] == threadId);
    if (index < 0) throw const FormatException('Utas tidak ditemukan.');
    if (threads[index]['authorId'] != userId) {
      throw const FormatException(
        'Hanya pembuat utas yang dapat memilih jawaban terbaik.',
      );
    }
    final replies = _list('forumReplies');
    if (!replies.any((r) => r['id'] == replyId && r['threadId'] == threadId)) {
      throw const FormatException('Balasan tidak ditemukan.');
    }
    threads[index] = {
      ...threads[index],
      'bestReplyId': threads[index]['bestReplyId'] == replyId ? null : replyId,
      'updatedAt': _now(),
    };
    _setList('forumThreads', threads);
    await _save();
  }

  Future<void> deleteThread(String threadId) async {
    final userId = _user?.id;
    if (userId == null) return;
    final threads = _list('forumThreads');
    final target = threads.where((t) => t['id'] == threadId).firstOrNull;
    if (target == null || target['authorId'] != userId) {
      throw const FormatException(
        'Hanya pembuat utas yang dapat menghapusnya.',
      );
    }
    _setList(
      'forumThreads',
      threads.where((t) => t['id'] != threadId).toList(),
    );
    _setList(
      'forumReplies',
      _list('forumReplies').where((r) => r['threadId'] != threadId).toList(),
    );
    await _save();
  }

  // -------------------------------------------------------------------------
  // Backup scoped to the signed-in account
  // -------------------------------------------------------------------------

  Map<String, dynamic> exportSnapshot() {
    final account = _user;
    if (account == null) return {};
    final uid = account.id;
    final isSeeker = account.role == UserRole.seeker;
    final privateData = <String, dynamic>{};
    for (final key in [
      'stories',
      'practiceSessions',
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
      final value = _map(key)[uid];
      privateData[key] = value is List
          ? List<dynamic>.from(value)
          : value is Map
          ? Map<String, dynamic>.from(value)
          : null;
    }
    privateData['debriefs'] = _map('debriefs')[uid] is Map
        ? Map<String, dynamic>.from(_map('debriefs')[uid] as Map)
        : <String, dynamic>{};

    List<Map<String, dynamic>> owned(List<Map<String, dynamic>> items) => items
        .where(
          (item) =>
              isSeeker ? item['seekerId'] == uid : item['employerId'] == uid,
        )
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    final threads = <String, dynamic>{};
    final applicantIds = <String>{};
    if (!isSeeker) {
      for (final applicant in store.employerApplicants) {
        applicantIds.add('${applicant['id']}');
      }
    }
    for (final entry in _map('threads').entries) {
      final key = entry.key.toString();
      final mine = isSeeker
          ? key.endsWith('-$uid')
          : applicantIds.contains(key);
      if (mine && entry.value is Map) {
        threads[key] = Map<String, dynamic>.from(entry.value as Map);
      }
    }
    final assessments = _map('assessments').entries
        .where(
          (e) =>
              !isSeeker &&
              e.value is Map &&
              (e.value as Map)['employerId'] == uid,
        )
        .map((e) => Map<String, dynamic>.from(e.value as Map))
        .toList();
    final ownedEvents = _list('events')
        .where((e) => e['employerId'] == uid)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final eventIds = ownedEvents.map((e) => '${e['id']}').toSet();
    final registrations = isSeeker
        ? _list('eventRegistrations')
              .where((r) => r['seekerId'] == uid)
              .map((r) => Map<String, dynamic>.from(r))
              .toList()
        : _list('eventRegistrations')
              .where((r) => eventIds.contains('${r['eventId']}'))
              .map((r) => Map<String, dynamic>.from(r))
              .toList();

    return {
      'version': 1,
      'role': account.role.name,
      'private': privateData,
      'assessments': assessments,
      'attempts': owned(_list('attempts')),
      'offers': owned(_list('offers')),
      'interviews': owned(_list('interviews')),
      'talentInvitations': owned(_list('talentInvitations')),
      'events': ownedEvents,
      'eventRegistrations': registrations,
      'threads': threads,
      'forumThreads': _list('forumThreads')
          .where((t) => t['authorId'] == uid)
          .map((t) => Map<String, dynamic>.from(t))
          .toList(),
      'forumReplies': _list('forumReplies')
          .where((r) => r['authorId'] == uid)
          .map((r) => Map<String, dynamic>.from(r))
          .toList(),
    };
  }

  Future<void> importSnapshot(dynamic raw) async {
    final account = _user;
    if (account == null || raw is! Map) return;
    final snapshot = Map<String, dynamic>.from(raw);
    if (snapshot['role'] != account.role.name) {
      throw const FormatException(
        'Cadangan fitur ini milik peran akun yang berbeda.',
      );
    }
    final uid = account.id;
    final isSeeker = account.role == UserRole.seeker;

    final privateData = snapshot['private'];
    if (privateData is Map) {
      for (final key in [
        'stories',
        'practiceSessions',
        'interestResults',
        'followedThreads',
        'learning',
        'learned',
        'blockedAuthors',
        'seenAlerts',
      ]) {
        final map = _map(key);
        map[uid] = (privateData[key] is List)
            ? List<dynamic>.from(privateData[key] as List)
            : <dynamic>[];
        _data[key] = map;
      }
      for (final key in ['growthGoals', 'wealthBuffers', 'growthReviews']) {
        final map = _map(key);
        if (privateData[key] is Map) {
          map[uid] = Map<String, dynamic>.from(privateData[key] as Map);
        } else if (privateData[key] is List) {
          map[uid] = List<dynamic>.from(privateData[key] as List);
        } else {
          map.remove(uid);
        }
        _data[key] = map;
      }
      final cards = _map('talentCards');
      if (privateData['talentCards'] is Map) {
        cards[uid] = Map<String, dynamic>.from(
          privateData['talentCards'] as Map,
        );
      } else {
        cards.remove(uid);
      }
      _data['talentCards'] = cards;
      final debriefs = _map('debriefs');
      debriefs[uid] = privateData['debriefs'] is Map
          ? Map<String, dynamic>.from(privateData['debriefs'] as Map)
          : <String, dynamic>{};
      _data['debriefs'] = debriefs;
    }

    Map<String, dynamic> itemMap(dynamic value) =>
        value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

    List<Map<String, dynamic>> mergeList(
      String key,
      bool Function(Map<String, dynamic>) isOwned,
      List<Map<String, dynamic>> incoming,
    ) {
      final existing = _list(key).where((item) => !isOwned(item)).toList();
      existing.addAll(incoming);
      return existing;
    }

    List<Map<String, dynamic>> readList(dynamic value) => value is List
        ? value.whereType<Map>().map(itemMap).toList()
        : <Map<String, dynamic>>[];

    bool hasOwner(Map<String, dynamic> item) =>
        isSeeker ? item['seekerId'] == uid : item['employerId'] == uid;

    for (final key in [
      'attempts',
      'offers',
      'interviews',
      'talentInvitations',
    ]) {
      _setList(
        key,
        mergeList(
          key,
          hasOwner,
          readList(snapshot[key]).map((item) {
            if (isSeeker && key == 'attempts') return item;
            return item;
          }).toList(),
        ),
      );
    }

    if (!isSeeker) {
      final assessments = _map('assessments');
      assessments.removeWhere(
        (_, value) => value is Map && value['employerId'] == uid,
      );
      for (final item in readList(snapshot['assessments'])) {
        final jobId = '${item['jobId'] ?? ''}';
        if (jobId.isNotEmpty) assessments[jobId] = item;
      }
      _data['assessments'] = assessments;
    }

    final incomingEvents = readList(snapshot['events']);
    _setList('events', mergeList('events', hasOwner, incomingEvents));
    final ownedEventIds = incomingEvents.map((e) => '${e['id']}').toSet();
    if (!isSeeker && ownedEventIds.isNotEmpty) {
      final regs =
          _list(
              'eventRegistrations',
            ).where((r) => !ownedEventIds.contains('${r['eventId']}')).toList()
            ..addAll(readList(snapshot['eventRegistrations']));
      _setList('eventRegistrations', regs);
    } else if (isSeeker && snapshot['eventRegistrations'] is List) {
      final existing =
          _list(
              'eventRegistrations',
            ).where((r) => r['seekerId'] != uid).toList()
            ..addAll(readList(snapshot['eventRegistrations']));
      _setList('eventRegistrations', existing);
    }

    if (snapshot['threads'] is Map) {
      final threads = _map('threads');
      for (final entry in (snapshot['threads'] as Map).entries) {
        if (entry.value is Map) {
          threads['${entry.key}'] = Map<String, dynamic>.from(
            entry.value as Map,
          );
        }
      }
      _data['threads'] = threads;
    }

    final incomingThreads = readList(snapshot['forumThreads']);
    final incomingReplies = readList(snapshot['forumReplies']);
    final removedThreadIds = _list(
      'forumThreads',
    ).where((t) => t['authorId'] == uid).map((t) => '${t['id']}').toSet();
    final threadsList = _list(
      'forumThreads',
    ).where((t) => t['authorId'] != uid).toList()..addAll(incomingThreads);
    _setList('forumThreads', threadsList);
    final repliesList =
        _list('forumReplies')
            .where(
              (r) =>
                  r['authorId'] != uid &&
                  !removedThreadIds.contains('${r['threadId']}'),
            )
            .toList()
          ..addAll(incomingReplies);
    _setList('forumReplies', repliesList);

    await _save();
  }

  Future<void> deleteReply(String replyId) async {
    final userId = _user?.id;
    if (userId == null) return;
    final replies = _list('forumReplies');
    final target = replies.where((r) => r['id'] == replyId).firstOrNull;
    if (target == null || target['authorId'] != userId) {
      throw const FormatException(
        'Hanya pembuat balasan yang dapat menghapusnya.',
      );
    }
    _setList('forumReplies', replies.where((r) => r['id'] != replyId).toList());
    final threads = _list('forumThreads');
    for (var i = 0; i < threads.length; i++) {
      if (threads[i]['bestReplyId'] == replyId) {
        threads[i] = {...threads[i], 'bestReplyId': null};
      }
    }
    _setList('forumThreads', threads);
    await _save();
  }
}
