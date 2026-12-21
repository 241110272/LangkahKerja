part of 'feature_store.dart';

extension Community on FeatureStore {
  Set<String> _mine(String key) =>
      ((_map(key)[user?.id] as List?) ?? []).whereType<String>().toSet();
  Future<void> _writeMine(String key, Set<String> values) async {
    final id = user?.id;
    if (id == null) return;
    _data[key] = _map(key)..[id] = values.toList();
    await _save();
  }

  Set<String> get learning => _mine('learning');
  Set<String> get learned => _mine('learned');
  Future<void> toggleGoal(String skill, {bool done = false}) async {
    final key = done ? 'learned' : 'learning';
    final values = _mine(key);
    if (!values.remove(skill)) {
      values.add(skill);
    } else if (!done) {
      _data['learned'] = _map('learned')
        ..[user!.id] = (_mine('learned')..remove(skill)).toList();
    }
    await _writeMine(key, values);
  }

  Set<String> get seenAlerts => _mine('seenAlerts');
  Future<void> readAlerts(Iterable<String> ids) =>
      _writeMine('seenAlerts', {...seenAlerts, ...ids});
  bool get moderator => isEmployer && user?.id == LocalDatabase.demoEmployerId;
  Set<String> get blocked => _mine('blockedAuthors');
  Future<void> blockAuthor(String id) async {
    if (id.isEmpty || id == user?.id) return;
    await _writeMine('blockedAuthors', blocked..add(id));
  }

  Future<void> unblockAll() => _writeMine('blockedAuthors', {});
  bool _visible(Map item) =>
      !blocked.contains(item['authorId']) &&
      !_map('hiddenPosts').containsKey(item['id']);
  bool jobHidden(String id) => _map('hiddenPosts')['job:$id'] == true;
  String? jobReportStatus(String id) =>
      _list('reports')
              .where((r) => r['by'] == user?.id && r['post'] == 'job:$id')
              .firstOrNull?['state']
          as String?;
  Map<String, dynamic>? _post(String id) {
    if (id.startsWith('job:')) {
      final jobId = id.substring(4);
      for (final entry in database.allEmployerJobEntries()) {
        final data = entry['job'];
        if (data is Map && data['slug'] == jobId) {
          final j = Job.fromJson(Map<String, dynamic>.from(data));
          return {
            'authorId': entry['employerId'],
            'title': j.title,
            'body':
                '${j.company} · ${j.displayLocation}\n${j.plainDescription}\n${j.validApplyEmail ?? j.applicationUri?.toString() ?? "Lamaran internal"}',
          };
        }
      }
      return null;
    }
    return [
      ..._list('forumThreads'),
      ..._list('forumReplies'),
    ].where((p) => p['id'] == id).firstOrNull;
  }

  Future<void> reportPost(String id, String reason) async {
    if (id.startsWith('job:') && !isSeeker) return;
    final post = _post(id);
    if (user == null ||
        post == null ||
        post['authorId'] == user!.id ||
        reason.trim().isEmpty) {
      return;
    }
    final reports = _list('reports');
    if (reports.any(
      (r) => r['post'] == id && r['by'] == user!.id && r['state'] == 'pending',
    )) {
      return;
    }
    reports.insert(0, {
      'post': id,
      'reason': reason,
      'by': user!.id,
      'state': 'pending',
      'at': _now(),
    });
    _setList('reports', reports);
    await _save();
  }

  List<Map<String, dynamic>> get reviewQueue {
    if (!moderator) return [];
    final seen = <String>{};
    final result = <Map<String, dynamic>>[];
    for (final r in _list('reports')) {
      final id = r['post'];
      if (id is! String || !seen.add(id)) continue;
      final post = _post(id);
      if (post == null) continue;
      result.add({
        'id': id,
        'reason': r['reason'],
        'at': r['at'],
        'body': post['body'],
        'title': post['title'] ?? 'Balasan',
        'state': r['state'],
        'kind': id.startsWith('job:') ? 'Lowongan' : 'Forum',
      });
    }
    return result;
  }

  Future<void> moderate(String id, {required bool hide}) async {
    if (!moderator) throw StateError('Khusus moderator');
    final reports = _list('reports');
    if (!reports.any((r) => r['post'] == id)) return;
    final hidden = _map('hiddenPosts');
    if (hide) {
      hidden[id] = true;
    } else {
      hidden.remove(id);
    }
    _data['hiddenPosts'] = hidden;
    for (final r in reports.where((r) => r['post'] == id)) {
      r['state'] = hide ? 'hidden' : 'approved';
    }
    _setList('reports', reports);
    await _save();
    if (id.startsWith('job:')) store.refreshJobs();
  }
}
