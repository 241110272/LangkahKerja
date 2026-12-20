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
  Map<String, dynamic>? _post(String id) => [
    ..._list('forumThreads'),
    ..._list('forumReplies'),
  ].where((p) => p['id'] == id).firstOrNull;
  Future<void> reportPost(String id, String reason) async {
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
    return [
      for (final r in _list('reports'))
        if (seen.add(r['post']) && _post(r['post']) != null)
          {
            'id': r['post'],
            'reason': r['reason'],
            'at': r['at'],
            'body': _post(r['post'])!['body'],
            'title': _post(r['post'])!['title'] ?? 'Balasan',
            'state': r['state'],
          },
    ];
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
  }
}
