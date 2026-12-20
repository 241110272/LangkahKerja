import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:langkah_kerja/main.dart';
import 'package:langkah_kerja/models/job.dart';
import 'package:langkah_kerja/models/skill_match.dart';
import 'package:langkah_kerja/services/feature_store.dart';
import 'package:langkah_kerja/services/local_database.dart';
import 'package:langkah_kerja/screens/notifications.dart';
import 'package:langkah_kerja/screens/statistics.dart';
import 'package:langkah_kerja/screens/skills.dart';
import 'package:langkah_kerja/screens/compare_jobs.dart';
import 'package:langkah_kerja/screens/help.dart';
import 'package:langkah_kerja/screens/moderation.dart';
import 'features_widget_test.dart' show harness;

Job sample(String id, {DateTime? deadline}) => Job(
  id: id,
  title: 'Flutter Developer $id',
  company: 'Studio $id',
  location: 'Medan',
  url: '',
  description: 'Pengembang aplikasi',
  tags: const ['Flutter', 'flutter', 'Dart', 'Firebase'],
  deadline: deadline,
  applyInApp: true,
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/fonts/Manrope.ttf'))).load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('Skor unik, tanpa kecocokan parsial dan tanpa pembagian nol', () {
    final m = SkillMatch(sample('A'), 'flutter, DartPad, Firebase');
    expect(m.score, 67);
    expect(m.missing, ['Dart']);
    expect(
      SkillMatch(
        Job.fromJson({...sample('A').toJson(), 'tags': []}),
        'Flutter',
      ).score,
      isNull,
    );
  });
  test(
    'Tanggal inklusif, lowongan tertutup tidak bisa dilamar lewat salinan lama',
    () async {
      final h = await harness(), s = h.store;
      final j = sample('X', deadline: DateTime(2025, 1, 31));
      expect(
        Job.fromJson(j.toJson()).daysLeft(DateTime(2025, 1, 31, 23, 59)),
        0,
      );
      expect(j.daysLeft(DateTime(2025, 2, 1)), -1);
      await h.auth.signIn(
        LocalDatabase.demoEmployerEmail,
        LocalDatabase.demoPassword,
      );
      await s.postEmployerJob(j);
      await h.auth.signOut();
      await h.auth.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      expect(s.jobs.any((v) => v.id == 'X'), isFalse);
      expect(await s.applyToEmployerJob(sample('X')), isFalse);
      expect(s.storageError, contains('ditutup'));
    },
  );
  test(
    'Laporan anonim, blokir, moderasi, notifikasi dan belajar terpisah per akun',
    () async {
      final h = await harness(), s = h.store, f = s.features;
      await h.auth.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      await f.toggleGoal('Dart');
      await f.toggleGoal('Dart', done: true);
      final thread = f.forumThreads().firstWhere(
        (p) => p['authorId'] == LocalDatabase.demoEmployerId,
      );
      final id = thread['id'] as String;
      await f.reportPost(id, 'Spam');
      await f.reportPost(id, 'Spam');
      await f.blockAuthor(thread['authorId']);
      expect(f.forumThreads().any((p) => p['id'] == id), isFalse);
      await f.unblockAll();
      expect(f.reviewQueue, isEmpty);
      await expectLater(f.moderate(id, hide: true), throwsStateError);
      final j = sample('D', deadline: DateTime.now());
      s.saved[j.id] = j;
      final alert = activityAlerts(
        s,
      ).firstWhere((a) => a.category == 'Tenggat');
      await f.readAlerts([alert.key]);
      await h.auth.signOut();
      await h.auth.signIn(
        LocalDatabase.demoEmployerEmail,
        LocalDatabase.demoPassword,
      );
      expect(f.learning, isEmpty);
      expect(f.seenAlerts, isEmpty);
      expect(f.reviewQueue.length, 1);
      await f.moderate(id, hide: true);
      expect(f.forumThreads().any((p) => p['id'] == id), isFalse);
      await f.moderate(id, hide: false);
      expect(f.forumThreads().any((p) => p['id'] == id), isTrue);
      await h.auth.signOut();
      await h.auth.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      expect(f.learned, contains('Dart'));
      expect(f.seenAlerts, contains(alert.key));
    },
  );
  test(
    'Pesan masuk tetap belum dibaca saat lonceng dibersihkan, balasan anonim bisa dipulihkan',
    () async {
      final h = await harness(), s = h.store, f = s.features;
      await h.auth.signIn(
        LocalDatabase.demoEmployerEmail,
        LocalDatabase.demoPassword,
      );
      final threadId = f.forumThreads().first['id'] as String;
      final reply = await f.addReply(
        threadId: threadId,
        body: 'Balasan untuk uji moderasi',
        anonymous: true,
      );
      final applicantId =
          s.employerApplicants.firstWhere(
                (a) => a['applicantUserId'] == LocalDatabase.demoSeekerId,
              )['id']
              as String;
      await f.sendMessage(applicantId, text: 'Apakah besok bisa wawancara?');
      await h.auth.signOut();
      await h.auth.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      final alert = activityAlerts(s).singleWhere((a) => a.category == 'Pesan');
      await f.readAlerts([alert.key]);
      expect(f.unreadMessages(applicantId), 1);
      await f.reportPost(reply['id'], 'Spam');
      await h.auth.signOut();
      await h.auth.signIn(
        LocalDatabase.demoEmployerEmail,
        LocalDatabase.demoPassword,
      );
      expect(f.reviewQueue.single.containsKey('authorName'), isFalse);
      await f.moderate(reply['id'], hide: true);
      expect(
        f.repliesFor(threadId).any((r) => r['id'] == reply['id']),
        isFalse,
      );
      await f.moderate(reply['id'], hide: false);
      expect(f.repliesFor(threadId).any((r) => r['id'] == reply['id']), isTrue);
    },
  );
  testWidgets('Alur fitur pada layar kecil', (t) async {
    t.view.physicalSize = const Size(320, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final h = await harness(), s = h.store;
    await h.auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    s.saved.clear();
    for (final id in ['A', 'B', 'C', 'D']) {
      s.saved[id] = sample(id);
    }
    Future<void> open(Widget page) async {
      await t.pumpWidget(MaterialApp(theme: buildAppTheme(), home: page));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }

    await open(CompareJobs(store: s));
    for (final id in ['A', 'B', 'C']) {
      await t.tap(find.text('Flutter Developer $id').first);
      await t.pumpAndSettle();
    }
    expect(
      t.widget<CheckboxListTile>(find.byType(CheckboxListTile).last).onChanged,
      isNull,
    );
    await t.drag(find.byType(ListView), const Offset(0, -420));
    await t.pumpAndSettle();
    expect(find.byType(Table), findsOneWidget);
    await open(StatisticsPage(store: s));
    await t.tap(find.text('30 hari'));
    await t.pumpAndSettle();
    await open(AlertsPage(store: s));
    await t.tap(find.text('Tandai semua dibaca'));
    await t.pumpAndSettle();
    expect(find.text('0 belum dibaca'), findsOneWidget);
    await open(
      Scaffold(
        body: ListView(
          children: [SkillPanel(store: s, job: sample('A'))],
        ),
      ),
    );
    await t.tap(find.byTooltip('Tambah ke rencana belajar').first);
    await t.pumpAndSettle();
    await open(LearningPage(store: s));
    expect(find.byType(CheckboxListTile), findsOneWidget);
    await open(const HelpPage());
    await t.enterText(find.byType(TextField), 'spam');
    await t.pumpAndSettle();
    expect(find.byType(ExpansionTile), findsOneWidget);
    await open(ModerationPage(store: s));
  });
}
