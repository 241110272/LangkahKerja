import 'moderation.dart';
import 'package:flutter/material.dart';

import '../services/feature_store.dart';
import '../services/job_store.dart';
import '../theme.dart';
import '../widgets/feature_ui.dart';
import '../widgets/ui.dart';

String forumAuthorLabel(Map<String, dynamic> item) {
  if (item['anonymous'] == true) return 'Anonim';
  final name = '${item['authorName'] ?? 'Pengguna'}';
  if (item['authorRole'] == 'employer') {
    final company = '${item['companyName'] ?? ''}'.trim();
    return company.isEmpty ? name : company;
  }
  return name;
}

class ForumPage extends StatefulWidget {
  const ForumPage({super.key, required this.store});
  final JobStore store;

  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  final search = TextEditingController();
  String category = '';
  bool followedOnly = false;

  JobStore get store => widget.store;
  dynamic get features => store.features;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      var threads =
          features.forumThreads(category: category, query: search.text)
              as List<Map<String, dynamic>>;
      if (followedOnly) {
        final followed = (features.followedThreadIds as List<String>).toSet();
        threads = threads
            .where((t) => followed.contains('${t['id']}'))
            .toList();
      }
      return FeatureScaffold(
        title: 'Forum Karier',
        children: [
          if (store.features.moderator)
            OutlinedButton.icon(
              onPressed: () =>
                  pushFeature(context, ModerationPage(store: store)),
              icon: const Icon(Icons.shield_outlined),
              label: const Text('Moderasi forum'),
            ),
          if (store.features.blocked.isNotEmpty)
            TextButton(
              onPressed: store.features.unblockAll,
              child: Text(
                'Batalkan semua blokir (${store.features.blocked.length})',
              ),
            ),
          PageTitle(
            'Forum Karier',
            subtitle:
                'Berbagi pengalaman, bertanya, dan belajar dari pelamar maupun perusahaan.',
            trailing: FilledButton.icon(
              key: const ValueKey('forum-new'),
              onPressed: () =>
                  pushFeature(context, ForumComposePage(store: store)),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Buat'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Cari diskusi',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () => setState(() => search.clear()),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: ChoiceChip(
                    label: const Text('Semua'),
                    selected: category.isEmpty && !followedOnly,
                    onSelected: (_) => setState(() {
                      category = '';
                      followedOnly = false;
                    }),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: FilterChip(
                    label: const Text('Diikuti'),
                    selected: followedOnly,
                    onSelected: (value) => setState(() => followedOnly = value),
                  ),
                ),
                for (final c in FeatureStore.forumCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: category == c,
                      onSelected: (_) => setState(() {
                        category = c;
                        followedOnly = false;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (threads.isEmpty)
            EmptyState(
              icon: Icons.forum_outlined,
              title: 'Belum ada diskusi',
              message: followedOnly
                  ? 'Ikuti utas yang menarik agar mudah ditemukan kembali di sini.'
                  : 'Mulai diskusi pertama di kategori ini.',
              actionLabel: followedOnly ? null : 'Buat diskusi',
              onAction: followedOnly
                  ? null
                  : () => pushFeature(context, ForumComposePage(store: store)),
            )
          else
            for (final thread in threads) ...[
              _ThreadCard(store: store, thread: thread),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 4),
          const InfoNotice(
            icon: Icons.shield_outlined,
            text:
                'Jaga kesantunan dan jangan bagikan data pribadi. Laporkan pelanggaran lewat ikon bendera. Moderator lokal dapat menyembunyikan konten.',
          ),
        ],
      );
    },
  );
}

class _ThreadCard extends StatelessWidget {
  const _ThreadCard({required this.store, required this.thread});
  final JobStore store;
  final Map<String, dynamic> thread;

  @override
  Widget build(BuildContext context) {
    final replies = store.features.repliesFor('${thread['id']}');
    final upvotes = (thread['upvotes'] as List? ?? const []).length;
    final isEmployer =
        thread['authorRole'] == 'employer' && thread['anonymous'] != true;
    return AppCard(
      padding: const EdgeInsets.all(15),
      onTap: () => pushFeature(
        context,
        ForumThreadPage(store: store, threadId: '${thread['id']}'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge('${thread['category']}'),
              if (isEmployer)
                const StatusBadge('Perusahaan', tone: BadgeTone.info),
              if (thread['sample'] == true)
                const StatusBadge('Contoh', tone: BadgeTone.honey),
              if (thread['bestReplyId'] != null)
                const StatusBadge(
                  'Ada jawaban terbaik',
                  tone: BadgeTone.success,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${thread['title']}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${thread['body']}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: muted, height: 1.5),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                forumAuthorLabel(thread),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                formatIdDateFromString('${thread['updatedAt']}'),
                style: const TextStyle(fontSize: 11, color: muted),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.thumb_up_alt_outlined,
                    size: 14,
                    color: muted,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '$upvotes',
                    style: const TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 14,
                    color: muted,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '${replies.length}',
                    style: const TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ForumComposePage extends StatefulWidget {
  const ForumComposePage({super.key, required this.store});
  final JobStore store;

  @override
  State<ForumComposePage> createState() => _ForumComposePageState();
}

class _ForumComposePageState extends State<ForumComposePage> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController();
  final body = TextEditingController();
  String category = FeatureStore.forumCategories.first;
  bool anonymous = false;
  bool busy = false;
  bool dirty = false;

  @override
  void dispose() {
    title.dispose();
    body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!form.currentState!.validate() || busy) return;
    setState(() => busy = true);
    try {
      final thread = await widget.store.features.createThread(
        category: category,
        title: title.text,
        body: body.text,
        anonymous: anonymous,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) =>
              ForumThreadPage(store: widget.store, threadId: '${thread['id']}'),
        ),
      );
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, 'Diskusi belum dapat diterbitkan. Coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Buat Diskusi')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 880),
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            children: [
              AppCard(
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: category,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: [
                        for (final c in FeatureStore.forumCategories)
                          DropdownMenuItem(value: c, child: Text(c)),
                      ],
                      onChanged: (value) => setState(() {
                        category = value ?? category;
                        dirty = true;
                      }),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      key: const ValueKey('thread-title'),
                      controller: title,
                      maxLength: 140,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() => dirty = true),
                      decoration: const InputDecoration(
                        labelText: 'Judul diskusi',
                      ),
                      validator: (v) {
                        final text = v?.trim() ?? '';
                        if (text.length < 8) return 'Judul minimal 8 karakter.';
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      key: const ValueKey('thread-body'),
                      controller: body,
                      minLines: 5,
                      maxLines: 10,
                      maxLength: 4000,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) => setState(() => dirty = true),
                      decoration: const InputDecoration(
                        labelText: 'Isi diskusi',
                        alignLabelWithHint: true,
                      ),
                      validator: (v) {
                        final text = v?.trim() ?? '';
                        if (text.length < 15) {
                          return 'Isi diskusi minimal 15 karakter.';
                        }
                        return null;
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Posting sebagai anonim',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: const Text(
                        'Nama dan perusahaanmu tidak ditampilkan ke pengguna lain. Identitas tetap tersimpan untuk keperluan edit/hapus olehmu.',
                        style: TextStyle(fontSize: 11),
                      ),
                      value: anonymous,
                      onChanged: (value) => setState(() {
                        anonymous = value;
                        dirty = true;
                      }),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
        child: Align(
          alignment: Alignment.center,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: FilledButton(
              key: const ValueKey('thread-submit'),
              onPressed: busy ? null : _submit,
              child: Text(busy ? 'Menerbitkan...' : 'Terbitkan diskusi'),
            ),
          ),
        ),
      ),
    ),
  );
}

class ForumThreadPage extends StatefulWidget {
  const ForumThreadPage({
    super.key,
    required this.store,
    required this.threadId,
  });
  final JobStore store;
  final String threadId;

  @override
  State<ForumThreadPage> createState() => _ForumThreadPageState();
}

class _ForumThreadPageState extends State<ForumThreadPage> {
  final reply = TextEditingController();
  bool anonymous = false;
  bool busy = false;

  JobStore get store => widget.store;
  dynamic get features => store.features;

  @override
  void dispose() {
    reply.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await features.addReply(
        threadId: widget.threadId,
        body: reply.text,
        anonymous: anonymous,
      );
      reply.clear();
      if (mounted) {
        setState(() => busy = false);
        showSnack(context, 'Balasan dikirim.');
      }
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => busy = false);
      showSnack(context, 'Balasan belum dapat dikirim. Coba lagi.');
    }
  }

  Future<void> _deleteThread() async {
    final ok = await confirmAction(
      context,
      title: 'Hapus diskusi?',
      message: 'Utas beserta seluruh balasannya akan dihapus.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (ok != true || !mounted) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await features.deleteThread(widget.threadId);
      if (mounted) {
        navigator.pop();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Diskusi dihapus.')));
      }
    } on FormatException catch (e) {
      if (mounted) showSnack(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: features,
    builder: (context, _) {
      final threads = features.forumThreads() as List<Map<String, dynamic>>;
      final thread = threads
          .where((t) => t['id'] == widget.threadId)
          .firstOrNull;
      if (thread == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('Diskusi')),
          body: const EmptyState(
            icon: Icons.forum_outlined,
            title: 'Diskusi tidak ditemukan',
            message: 'Utas ini mungkin sudah dihapus.',
          ),
        );
      }
      final replies =
          features.repliesFor(widget.threadId) as List<Map<String, dynamic>>;
      final mine = thread['authorId'] == store.currentUser?.id;
      final upvoted = (thread['upvotes'] as List? ?? const []).contains(
        store.currentUser?.id,
      );
      final followed = features.isFollowingThread(widget.threadId) as bool;
      final bestId = thread['bestReplyId'];
      return Scaffold(
        appBar: AppBar(
          title: const Text('Diskusi'),
          actions: [
            if (!mine) ReportButton(store: store, item: thread),
            IconButton(
              tooltip: followed ? 'Berhenti mengikuti' : 'Ikuti diskusi',
              onPressed: () => features.toggleFollowThread(widget.threadId),
              icon: Icon(
                followed
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
              ),
            ),
            if (mine)
              IconButton(
                tooltip: 'Hapus diskusi',
                onPressed: _deleteThread,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: dangerColor,
                ),
              ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge('${thread['category']}'),
                          if (thread['anonymous'] == true)
                            const StatusBadge('Anonim'),
                          if (thread['authorRole'] == 'employer' &&
                              thread['anonymous'] != true)
                            const StatusBadge(
                              'Perusahaan',
                              tone: BadgeTone.info,
                            ),
                          if (thread['sample'] == true)
                            const StatusBadge('Contoh', tone: BadgeTone.honey),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${thread['title']}',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${forumAuthorLabel(thread)} · ${formatIdDateFromString('${thread['createdAt']}')}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${thread['body']}',
                        style: const TextStyle(fontSize: 13.5, height: 1.6),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () =>
                                features.toggleThreadUpvote(widget.threadId),
                            icon: Icon(
                              upvoted
                                  ? Icons.thumb_up_alt_rounded
                                  : Icons.thumb_up_alt_outlined,
                              size: 17,
                            ),
                            label: Text(
                              'Dukung (${(thread['upvotes'] as List? ?? const []).length})',
                            ),
                          ),
                          if (!followed)
                            OutlinedButton.icon(
                              onPressed: () =>
                                  features.toggleFollowThread(widget.threadId),
                              icon: const Icon(
                                Icons.bookmark_add_outlined,
                                size: 17,
                              ),
                              label: const Text('Ikuti'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SectionHeader('Balasan (${replies.length})'),
                      const SizedBox(height: 8),
                      if (replies.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'Belum ada balasan. Jadilah yang pertama membantu.',
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                        )
                      else
                        for (final r in replies)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _ReplyCard(
                              store: store,
                              thread: thread,
                              reply: r,
                              isBest: bestId == r['id'],
                              canMarkBest: mine,
                            ),
                          ),
                    ],
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: line)),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    16,
                    MediaQuery.viewInsetsOf(context).bottom + 10,
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: TextField(
                                key: const ValueKey('reply-input'),
                                controller: reply,
                                minLines: 1,
                                maxLines: 4,
                                maxLength: 2000,
                                decoration: const InputDecoration(
                                  hintText: 'Tulis balasan...',
                                  counterText: '',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 52,
                              height: 52,
                              child: IconButton.filled(
                                key: const ValueKey('reply-send'),
                                tooltip: 'Kirim balasan',
                                onPressed: busy ? null : _sendReply,
                                icon: const Icon(Icons.send_rounded, size: 20),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Switch(
                              value: anonymous,
                              onChanged: (value) =>
                                  setState(() => anonymous = value),
                            ),
                            const Expanded(
                              child: Text(
                                'Balas sebagai anonim',
                                style: TextStyle(fontSize: 12, color: muted),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ReplyCard extends StatelessWidget {
  const _ReplyCard({
    required this.store,
    required this.thread,
    required this.reply,
    required this.isBest,
    required this.canMarkBest,
  });
  final JobStore store;
  final Map<String, dynamic> thread;
  final Map<String, dynamic> reply;
  final bool isBest;
  final bool canMarkBest;

  @override
  Widget build(BuildContext context) {
    final mine = reply['authorId'] == store.currentUser?.id;
    final upvoted = (reply['upvotes'] as List? ?? const []).contains(
      store.currentUser?.id,
    );
    final isEmployer =
        reply['authorRole'] == 'employer' && reply['anonymous'] != true;
    return AppCard(
      padding: const EdgeInsets.all(13),
      color: isBest ? successSoft.withValues(alpha: .55) : Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                forumAuthorLabel(reply),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (isEmployer)
                const StatusBadge('Perusahaan', tone: BadgeTone.info),
              if (isBest)
                const StatusBadge('Jawaban terbaik', tone: BadgeTone.success),
              Text(
                formatIdDateFromString('${reply['createdAt']}'),
                style: const TextStyle(fontSize: 10, color: muted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${reply['body']}',
            style: const TextStyle(fontSize: 13, height: 1.55),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () =>
                    store.features.toggleReplyUpvote('${reply['id']}'),
                icon: Icon(
                  upvoted
                      ? Icons.thumb_up_alt_rounded
                      : Icons.thumb_up_alt_outlined,
                  size: 15,
                ),
                label: Text(
                  '${(reply['upvotes'] as List? ?? const []).length}',
                ),
              ),
              if (!mine) ReportButton(store: store, item: reply),
              if (canMarkBest)
                TextButton(
                  onPressed: () async {
                    try {
                      await store.features.markBestAnswer(
                        '${thread['id']}',
                        '${reply['id']}',
                      );
                    } on FormatException catch (e) {
                      if (context.mounted) showSnack(context, e.message);
                    }
                  },
                  child: Text(isBest ? 'Batalkan terbaik' : 'Tandai terbaik'),
                ),
              if (mine)
                TextButton(
                  onPressed: () async {
                    final ok = await confirmAction(
                      context,
                      title: 'Hapus balasan?',
                      message: 'Balasan ini akan dihapus dari diskusi.',
                      confirmLabel: 'Hapus',
                      destructive: true,
                    );
                    if (ok) {
                      try {
                        await store.features.deleteReply('${reply['id']}');
                      } on FormatException catch (e) {
                        if (context.mounted) showSnack(context, e.message);
                      }
                    }
                  },
                  style: TextButton.styleFrom(foregroundColor: dangerColor),
                  child: const Text('Hapus'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
