part of 'feature_store.dart';

DateTime _jalurDateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Jalur Sejahtera: one active target job, a private savings buffer, and
/// opt-in growth reviews after starting a role.
extension JalurSejahteraStore on FeatureStore {
  String? get _seekerId => _user?.role == UserRole.seeker ? _user?.id : null;

  Map<String, dynamic>? get growthGoal {
    final id = _seekerId;
    if (id == null) return null;
    final raw = _map('growthGoals')[id];
    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }

  bool get hasStartedGoalRole => growthGoal?['hired'] == true;

  GoalFit? goalFitFor(Job job) {
    final goal = growthGoal;
    if (goal == null) return null;
    return evaluateGoalFit(goal: goal, job: job, profileSkills: store.skills);
  }

  /// A concise list of goals' income floor for display.
  int? get goalIncomeFloor => (growthGoal?['incomeFloor'] as num?)?.toInt();

  List<Map<String, dynamic>> get growthReviews {
    final id = _seekerId;
    if (id == null) return [];
    final raw = _map('growthReviews')[id];
    if (raw is! List) return [];
    final reviews = raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    reviews.sort((a, b) => '${a['dueAt']}'.compareTo('${b['dueAt']}'));
    return reviews;
  }

  Future<void> saveGrowthGoal({
    required Job targetJob,
    required int incomeFloor,
    DateTime? targetDate,
  }) async {
    final uid = _seekerId;
    if (uid == null) {
      throw const FormatException('Tujuan hanya untuk akun pencari kerja.');
    }
    if (incomeFloor < 1 || incomeFloor > 1000000000000) {
      throw const FormatException('Target penghasilan tidak valid.');
    }
    final today = _jalurDateOnly(DateTime.now());
    if (targetDate != null && _jalurDateOnly(targetDate).isBefore(today)) {
      throw const FormatException('Tanggal target tidak boleh sudah lewat.');
    }
    final goals = _map('growthGoals');
    final existing = goals[uid];
    if (existing is Map && existing['hired'] == true) {
      throw const FormatException(
        'Hentikan pemantauan kerja terlebih dahulu sebelum mengganti tujuan.',
      );
    }
    goals[uid] = {
      'targetJobId': targetJob.id,
      'job': targetJob.toJson(),
      'incomeFloor': incomeFloor,
      'targetDate': targetDate == null
          ? null
          : _jalurDateOnly(targetDate).toIso8601String().split('T').first,
      'createdAt': _now(),
      'hired': false,
    };
    _data['growthGoals'] = goals;
    if (existing is Map && existing['targetJobId'] != targetJob.id) {
      final reviews = _map('growthReviews')..remove(uid);
      _data['growthReviews'] = reviews;
    }
    await _save();
  }

  Future<void> clearGrowthGoal() async {
    final uid = _seekerId;
    if (uid == null) return;
    final goals = _map('growthGoals')..remove(uid);
    _data['growthGoals'] = goals;
    final reviews = _map('growthReviews')..remove(uid);
    _data['growthReviews'] = reviews;
    await _save();
  }

  Future<void> startGrowthTracking(DateTime roleStartDate) async {
    final uid = _seekerId;
    final goal = growthGoal;
    if (uid == null || goal == null) {
      throw const FormatException('Tetapkan tujuan terlebih dahulu.');
    }
    if (goal['hired'] == true) {
      throw const FormatException('Pemantauan kerja sudah aktif.');
    }
    final start = _jalurDateOnly(roleStartDate);
    DateTime addMonths(DateTime date, int months) {
      final targetMonth = DateTime(date.year, date.month + months);
      final lastDay = DateTime(targetMonth.year, targetMonth.month + 1, 0).day;
      return DateTime(
        targetMonth.year,
        targetMonth.month,
        date.day > lastDay ? lastDay : date.day,
      );
    }

    final goalId = 'goal-${goal['createdAt'] ?? _now()}';
    final reviews = [
      for (final months in [3, 6])
        {
          'id': _newId('review'),
          'goalId': goalId,
          'roleTitle':
              '${goal['job'] is Map ? (goal['job'] as Map)['title'] ?? '' : ''}',
          'company':
              '${goal['job'] is Map ? (goal['job'] as Map)['company_name'] ?? '' : ''}',
          'dueAt': addMonths(start, months).toIso8601String(),
          'completedAt': null,
          'wins': '',
          'skills': '',
          'nextGoal': '',
        },
    ];
    final goals = _map('growthGoals');
    goals[uid] = {
      ...goal,
      'hired': true,
      'roleStartDate': start.toIso8601String(),
    };
    _data['growthGoals'] = goals;
    final perUser = _map('growthReviews');
    perUser[uid] = reviews;
    _data['growthReviews'] = perUser;
    await _save();
  }

  Future<void> completeGrowthReview(
    String reviewId, {
    required String wins,
    required String skills,
    required String nextGoal,
  }) async {
    final uid = _seekerId;
    if (uid == null) return;
    final cleanWins = wins.trim();
    final cleanSkills = skills.trim();
    final cleanNext = nextGoal.trim();
    if (cleanWins.isEmpty) {
      throw const FormatException('Tuliskan minimal satu pencapaian.');
    }
    if ([cleanWins, cleanSkills, cleanNext].any((v) => v.length > 1000)) {
      throw const FormatException('Catatan tinjauan terlalu panjang.');
    }
    final perUser = _map('growthReviews');
    final reviews = (perUser[uid] as List? ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    final index = reviews.indexWhere((item) => item['id'] == reviewId);
    if (index < 0) throw const FormatException('Tinjauan tidak ditemukan.');
    final due = DateTime.tryParse('${reviews[index]['dueAt']}');
    if (due == null || DateTime.now().isBefore(due)) {
      throw const FormatException('Tinjauan ini belum jatuh tempo.');
    }
    reviews[index] = {
      ...reviews[index],
      'completedAt': _now(),
      'wins': cleanWins,
      'skills': cleanSkills,
      'nextGoal': cleanNext,
    };
    perUser[uid] = reviews;
    _data['growthReviews'] = perUser;
    await _save();
  }

  Future<void> stopGrowthTracking() async {
    final uid = _seekerId;
    final goal = growthGoal;
    if (uid == null || goal == null) return;
    final goals = _map('growthGoals');
    goals[uid] = {...goal, 'hired': false, 'roleStartDate': null};
    _data['growthGoals'] = goals;
    final perUser = _map('growthReviews')..remove(uid);
    _data['growthReviews'] = perUser;
    await _save();
  }

  /// Private savings buffer. Null means the user has not set a target yet.
  Map<String, dynamic>? get wealthBuffer {
    final id = _seekerId;
    if (id == null) return null;
    final raw = _map('wealthBuffers')[id];
    if (raw is! Map) return null;
    final buffer = Map<String, dynamic>.from(raw);
    buffer['entries'] = (buffer['entries'] as List? ?? const [])
        .whereType<Map>()
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList();
    return buffer;
  }

  int get wealthBalance {
    final buffer = wealthBuffer;
    if (buffer == null) return 0;
    return (buffer['entries'] as List? ?? const []).fold<int>(
      0,
      (sum, entry) =>
          sum + ((entry is Map ? entry['amount'] : 0) as num).toInt(),
    );
  }

  Future<void> saveWealthTarget(
    int targetAmount, {
    DateTime? targetDate,
  }) async {
    final uid = _seekerId;
    if (uid == null) {
      throw const FormatException(
        'Dana Tenang hanya untuk akun pencari kerja.',
      );
    }
    if (targetAmount < 1 || targetAmount > 1000000000000) {
      throw const FormatException('Target dana tidak valid.');
    }
    final today = _jalurDateOnly(DateTime.now());
    if (targetDate != null && _jalurDateOnly(targetDate).isBefore(today)) {
      throw const FormatException('Tanggal target tidak boleh sudah lewat.');
    }
    final buffers = _map('wealthBuffers');
    final existing = buffers[uid];
    buffers[uid] = {
      if (existing is Map) 'entries': existing['entries'] ?? <dynamic>[],
      if (existing is! Map) 'entries': <dynamic>[],
      'targetAmount': targetAmount,
      'targetDate': targetDate == null
          ? null
          : _jalurDateOnly(targetDate).toIso8601String().split('T').first,
      'updatedAt': _now(),
    };
    _data['wealthBuffers'] = buffers;
    await _save();
  }

  Future<void> addWealthEntry(int amount, {String note = ''}) async {
    final uid = _seekerId;
    final buffer = wealthBuffer;
    if (uid == null || buffer == null) {
      throw const FormatException(
        'Tetapkan target Dana Tenang terlebih dahulu.',
      );
    }
    if (amount == 0 || amount.abs() > 1000000000000) {
      throw const FormatException('Nominal tidak valid.');
    }
    final cleanNote = note.trim();
    if (cleanNote.length > 120) {
      throw const FormatException('Catatan maksimal 120 karakter.');
    }
    final balance = wealthBalance;
    if (amount < 0 && balance + amount < 0) {
      throw const FormatException('Penarikan melebihi saldo Dana Tenang.');
    }
    final buffers = _map('wealthBuffers');
    final current = Map<String, dynamic>.from(buffer);
    final entries = List<dynamic>.from(current['entries'] as List? ?? const []);
    entries.insert(0, {
      'id': _newId('fund'),
      'amount': amount,
      'note': cleanNote,
      'at': _now(),
    });
    current['entries'] = entries.take(500).toList();
    current['updatedAt'] = _now();
    buffers[uid] = current;
    _data['wealthBuffers'] = buffers;
    await _save();
  }

  Future<void> deleteWealthEntry(String entryId) async {
    final uid = _seekerId;
    final buffer = wealthBuffer;
    if (uid == null || buffer == null) return;
    final target = (buffer['entries'] as List? ?? const [])
        .whereType<Map>()
        .where((entry) => entry['id'] == entryId)
        .firstOrNull;
    if (target == null) return;
    final remaining =
        wealthBalance - ((target['amount'] as num?)?.toInt() ?? 0);
    if (remaining < 0) {
      throw const FormatException(
        'Transaksi ini tidak dapat dihapus karena saldo akan menjadi negatif.',
      );
    }
    final entries = (buffer['entries'] as List? ?? const [])
        .whereType<Map>()
        .where((entry) => entry['id'] != entryId)
        .map((entry) => Map<String, dynamic>.from(entry))
        .toList();
    final buffers = _map('wealthBuffers');
    buffers[uid] = {...buffer, 'entries': entries, 'updatedAt': _now()};
    _data['wealthBuffers'] = buffers;
    await _save();
  }

  Future<void> clearWealthBuffer() async {
    final uid = _seekerId;
    if (uid == null) return;
    final buffers = _map('wealthBuffers')..remove(uid);
    _data['wealthBuffers'] = buffers;
    await _save();
  }
}
