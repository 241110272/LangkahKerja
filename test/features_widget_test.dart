import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:langkah_kerja/main.dart';
import 'package:langkah_kerja/screens/applicant_detail.dart';
import 'package:langkah_kerja/screens/assessments.dart';
import 'package:langkah_kerja/screens/events.dart';
import 'package:langkah_kerja/screens/forum.dart';
import 'package:langkah_kerja/screens/interest_test.dart';
import 'package:langkah_kerja/screens/interview_simulation.dart';
import 'package:langkah_kerja/screens/offers.dart';
import 'package:langkah_kerja/screens/talent_search.dart';
import 'package:langkah_kerja/services/auth.dart';
import 'package:langkah_kerja/services/job_store.dart';
import 'package:langkah_kerja/services/local_database.dart';
import 'package:langkah_kerja/services/persistence.dart';

Future<({JobStore store, AuthController auth})> harness({
  bool forumHintSeen = true,
}) async {
  final prefs = await SharedPreferences.getInstance();
  if (forumHintSeen) {
    await prefs.setBool('langkahkerja.forum_hint.v1', true);
  }
  final db = await LocalDatabase.open(
    prefs,
    persistence: AppPersistence(prefs),
  );
  await db.completeOnboarding();
  final store = JobStore(prefs, db);
  final auth = AuthController(db, store);
  return (store: store, auth: auth);
}

Future<void> tapNav(WidgetTester tester, String label) async {
  final nav = find.byType(NavigationBar);
  if (nav.evaluate().isNotEmpty) {
    await tester.tap(find.descendant(of: nav, matching: find.text(label)));
  } else {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text(label),
      ),
    );
  }
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/fonts/Manrope.ttf'));
    await font.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('pelamar baru mendapat pemberitahuan Forum Karier satu kali', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = await harness(forumHintSeen: false);
    await h.auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('forum-hint-dialog')), findsOneWidget);
    expect(find.text('Forum Karier ada di pojok kanan atas'), findsOneWidget);
    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('forum-hint-dialog')), findsNothing);

    await h.auth.signOut();
    await tester.pumpAndSettle();
    await h.auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('forum-hint-dialog')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fitur pelamar dapat dibuka dari navigasi yang ada', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = await harness();
    await h.auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Forum Karier'));
    await tester.pumpAndSettle();
    expect(find.byType(ForumPage), findsOneWidget);
    expect(find.textContaining('portofolio fresh graduate'), findsWidgets);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tapNav(tester, 'Lowongan');
    await tester.tap(find.text('Acara'));
    await tester.pumpAndSettle();
    expect(find.text('Acara mendatang'), findsOneWidget);
    await tester.tap(find.text('Lowongan').last);
    await tester.pumpAndSettle();

    await tapNav(tester, 'Lamaran');
    await tester.tap(find.byKey(const ValueKey('open-offers')));
    await tester.pumpAndSettle();
    expect(find.byType(OffersPage), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tapNav(tester, 'Karier');
    final careerScroll = find
        .descendant(
          of: find.byKey(const PageStorageKey('karier-tab')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Simulasi Wawancara'),
      150,
      scrollable: careerScroll,
    );
    await tester.ensureVisible(find.text('Simulasi Wawancara'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simulasi Wawancara'));
    await tester.pumpAndSettle();
    expect(find.byType(InterviewSimulationPage), findsOneWidget);
    await tester.tap(find.text('Pilih'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Senior Mobile Engineer (Flutter)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Latihan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('interview-start')));
    await tester.pump();
    expect(find.textContaining('Pertanyaan 1/5'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(InterviewSimulationPage), findsNothing);

    await tester.ensureVisible(find.text('Tes Minat Karier'));
    await tester.tap(find.text('Tes Minat Karier'));
    await tester.pumpAndSettle();
    expect(find.byType(InterestTestPage), findsOneWidget);
    await tester.ensureVisible(find.byKey(const ValueKey('interest-start')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('interest-start')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Dijawab 0 dari 36'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Kartu Kandidat'),
      150,
      scrollable: careerScroll,
    );
    await tester.ensureVisible(find.text('Kartu Kandidat'));
    await tester.tap(find.text('Kartu Kandidat'));
    await tester.pumpAndSettle();
    expect(find.byType(TalentCardPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('halaman fitur baru aman pada lebar 320 px dan teks 2x', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await harness();
    await h.auth.signIn(
      LocalDatabase.demoEmployerEmail,
      LocalDatabase.demoPassword,
    );
    await h.store.features.saveEvent({
      'title': 'Webinar Persiapan Karier untuk Fresh Graduate',
      'type': 'Webinar',
      'description':
          'Berbagi tips menyusun lamaran dan menghadapi wawancara pertama.',
      'startAt': DateTime.now().add(const Duration(days: 3)),
      'mode': 'Online',
      'link': 'https://meet.example.com/webinar',
      'capacity': 50,
      'jobIds': <String>[],
    });
    await h.auth.signOut();
    await h.auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    await h.store.features.saveStory({
      'title': 'Menyelesaikan fitur tepat waktu',
      'situation': 'Tenggat ketat',
      'task': 'Menyelesaikan fitur utama',
      'action': 'Membagi pekerjaan',
      'result': 'Rilis tepat waktu',
      'tags': ['Flutter'],
    });
    await h.store.features.addExternalOffer(
      position: 'Mobile Developer',
      company: 'PT Contoh',
      baseSalary: 8000000,
      workMode: 'Remote',
      startDate: DateTime.now().add(const Duration(days: 14)),
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );

    Future<void> pumpPage(Widget page, String reason) async {
      await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: page));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: reason);
    }

    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'Shell utama');

    await pumpPage(ForumPage(store: h.store), 'Forum');
    await pumpPage(OffersPage(store: h.store), 'Penawaran Kerja');
    await pumpPage(
      Scaffold(body: SeekerEventsView(store: h.store)),
      'Acara Rekrutmen',
    );
    await pumpPage(
      InterviewSimulationPage(store: h.store, job: h.store.jobs.first),
      'Simulasi Wawancara',
    );
    await pumpPage(TalentCardPage(store: h.store), 'Kartu Kandidat');
    await pumpPage(InterestTestPage(store: h.store), 'Tes Minat Karier');
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('interest-start')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('interest-start')));
    await tester.pumpAndSettle();
    expect(
      tester.takeException(),
      isNull,
      reason: 'Tes Minat Karier - pengerjaan',
    );

    await h.auth.signOut();
    await h.auth.signIn(
      LocalDatabase.demoEmployerEmail,
      LocalDatabase.demoPassword,
    );
    await pumpPage(
      Scaffold(
        appBar: AppBar(title: const Text('Acara Rekrutmen')),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: EmployerEventsView(store: h.store),
        ),
      ),
      'Acara Perusahaan',
    );
    await pumpPage(EventFormPage(store: h.store), 'Form Acara');
    await pumpPage(TalentSearchPage(store: h.store), 'Pencarian Kandidat');
    await pumpPage(
      ApplicantDetailPage(
        store: h.store,
        applicantId: '${h.store.employerApplicants.first['id']}',
      ),
      'Detail Pelamar',
    );
  });

  testWidgets(
    'perusahaan dapat membuka pencarian kandidat dan detail pelamar',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = await harness();
      await h.auth.signIn(
        LocalDatabase.demoEmployerEmail,
        LocalDatabase.demoPassword,
      );
      await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
      await tester.pumpAndSettle();

      await tapNav(tester, 'Pelamar');
      await tester.tap(find.byKey(const ValueKey('open-talent-search')));
      await tester.pumpAndSettle();
      expect(find.byType(TalentSearchPage), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Alya Putri'));
      await tester.pumpAndSettle();
      expect(find.byType(ApplicantDetailPage), findsOneWidget);
      expect(find.text('Wawancara'), findsWidgets);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('manage-assessment')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const ValueKey('manage-assessment')));
      await tester.pumpAndSettle();
      expect(find.byType(AssessmentBuilderPage), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(ApplicantDetailPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
