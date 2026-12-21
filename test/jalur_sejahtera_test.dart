import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:langkah_kerja/main.dart';
import 'package:langkah_kerja/models/account.dart';
import 'package:langkah_kerja/models/jalur_sejahtera.dart';
import 'package:langkah_kerja/models/job.dart';
import 'package:langkah_kerja/screens/job_form.dart';
import 'package:langkah_kerja/services/auth.dart';
import 'package:langkah_kerja/services/feature_store.dart';
import 'package:langkah_kerja/services/job_insight.dart';
import 'package:langkah_kerja/services/job_store.dart';
import 'package:langkah_kerja/services/local_database.dart';
import 'package:langkah_kerja/services/persistence.dart';
import 'features_widget_test.dart' show harness, tapNav;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/fonts/Manrope.ttf'))).load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('lowongan baru menyimpan gaji terstruktur dan fakta kerja layak', () {
    final job = Job(
      id: 'j1',
      title: 'Flutter Developer',
      company: 'Tumbuh',
      location: 'Bandung',
      description: 'Membangun aplikasi',
      url: '',
      tags: const ['Flutter', 'Dart'],
      salaryMin: 8000000,
      salaryMax: 12000000,
      benefits: const ['BPJS Kesehatan', 'Cuti berbayar', 'Tidak dikenal'],
      weeklyHours: 40,
      growthNote: 'Mentoring rutin',
    );
    final parsed = Job.fromJson(job.toJson());
    expect(parsed.salaryMin, 8000000);
    expect(parsed.salaryMax, 12000000);
    expect(parsed.benefits, ['BPJS Kesehatan', 'Cuti berbayar']);
    expect(parsed.weeklyHours, 40);
    expect(parsed.growthNote, 'Mentoring rutin');
    expect(salaryForJob(parsed)!.low, 8000000);
    expect(jobSalaryLabel(parsed), contains('Rp 8.000.000'));

    final bad = Job.fromJson({
      ...job.toJson(),
      'salary_min': 12000000,
      'salary_max': 1000,
      'weekly_hours': 999,
    });
    expect(bad.salaryMin, 12000000);
    expect(bad.salaryMax, 12000000);
    expect(bad.weeklyHours, isNull);
  });

  test(
    'kecocokan tujuan tidak pernah menganggap gaji kosong memenuhi target',
    () {
      const target = Job(
        id: 'target',
        title: 'Flutter Developer',
        company: 'A',
        location: 'Bandung',
        description: '',
        url: '',
        tags: ['Flutter', 'Dart'],
        salaryMin: 10000000,
        salaryMax: 15000000,
      );
      final goal = {
        'targetJobId': target.id,
        'job': target.toJson(),
        'incomeFloor': 9000000,
      };
      final unknown = Job.fromJson({
        ...target.toJson(),
        'slug': 'unknown',
        'salary_min': null,
        'salary_max': null,
        'salary': null,
      });
      final noPay = evaluateGoalFit(
        goal: goal,
        job: unknown,
        profileSkills: 'Flutter, Dart',
      );
      expect(noPay.relatedToTarget, isTrue);
      expect(noPay.salaryKnown, isFalse);
      expect(noPay.qualifies, isFalse);
      expect(noPay.incomeLabel, 'Gaji belum dicantumkan');

      final low = Job.fromJson({
        ...target.toJson(),
        'slug': 'low',
        'salary_min': 5000000,
        'salary_max': 7000000,
      });
      final under = evaluateGoalFit(
        goal: goal,
        job: low,
        profileSkills: 'Flutter',
      );
      expect(under.qualifies, isFalse);
      expect(under.missingSkills, ['Dart']);

      final related = Job.fromJson({
        ...target.toJson(),
        'slug': 'other',
        'salary_min': 11000000,
        'salary_max': 13000000,
      });
      final good = evaluateGoalFit(
        goal: goal,
        job: related,
        profileSkills: 'Flutter, Dart',
      );
      expect(good.qualifies, isTrue);
      expect(good.matchedSkills, ['Flutter', 'Dart']);
    },
  );

  test('tujuan, tinjauan tumbuh, dan Dana Tenang terpisah per akun', () async {
    final h = await harness();
    final store = h.store;
    final f = store.features;
    await h.auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    final target = store.jobs.firstWhere(
      (j) => j.id == 'sample-employer-mobile',
    );
    expect(target.salaryMin, 14000000);
    expect(target.benefits, isNotEmpty);

    await expectLater(
      f.saveGrowthGoal(targetJob: target, incomeFloor: 0),
      throwsFormatException,
    );
    await expectLater(
      f.saveGrowthGoal(
        targetJob: target,
        incomeFloor: 9000000,
        targetDate: DateTime.now().subtract(const Duration(days: 2)),
      ),
      throwsFormatException,
    );
    await f.saveGrowthGoal(
      targetJob: target,
      incomeFloor: 10000000,
      targetDate: DateTime.now().add(const Duration(days: 30)),
    );
    expect(f.goalFitFor(target)!.qualifies, isTrue);
    final lowJob = store.jobs.firstWhere((j) => j.id == 'ruangdigital-writer');
    expect(f.goalFitFor(lowJob)!.qualifies, isFalse);

    // Mulai bekerja 4 bulan lalu: tinjauan 3 bulan sudah jatuh tempo.
    final fourMonthsAgo = DateTime.now().subtract(const Duration(days: 125));
    await f.startGrowthTracking(fourMonthsAgo);
    expect(f.hasStartedGoalRole, isTrue);
    await expectLater(
      f.saveGrowthGoal(targetJob: target, incomeFloor: 12000000),
      throwsFormatException,
    );
    final reviews = f.growthReviews;
    expect(reviews.length, 2);
    final first = reviews.first;
    final second = reviews.last;
    await expectLater(
      f.completeGrowthReview(
        '${second['id']}',
        wins: 'Terlalu awal',
        skills: '',
        nextGoal: '',
      ),
      throwsFormatException,
    );
    await expectLater(
      f.completeGrowthReview(
        '${first['id']}',
        wins: '  ',
        skills: '',
        nextGoal: '',
      ),
      throwsFormatException,
    );
    await f.completeGrowthReview(
      '${first['id']}',
      wins: 'Menyelesaikan proyek pertama',
      skills: 'Komunikasi',
      nextGoal: 'Memimpin proyek',
    );
    expect(f.growthReviews.first['completedAt'], isNotNull);

    // Dana Tenang: setoran, penarikan, validasi saldo, dan riwayat.
    await expectLater(f.addWealthEntry(100), throwsFormatException);
    await f.saveWealthTarget(5000000);
    await f.addWealthEntry(1000000, note: 'Gaji');
    expect(f.wealthBalance, 1000000);
    await expectLater(f.addWealthEntry(-2000000), throwsFormatException);
    await f.addWealthEntry(-200000, note: 'Kebutuhan');
    expect(f.wealthBalance, 800000);
    final entries = f.wealthBuffer!['entries'] as List;
    final deposit = entries.firstWhere((e) => e['amount'] == 1000000);
    await expectLater(
      f.deleteWealthEntry('${deposit['id']}'),
      throwsFormatException,
    );

    // Cadangan memulihkan data pribadi Jalur Sejahtera.
    final backup = store.exportBackup();
    await store.clearPersonal();
    expect(f.growthGoal, isNull);
    expect(f.wealthBuffer, isNull);
    await store.importBackup(backup);
    expect(f.growthGoal!['targetJobId'], target.id);
    expect(f.hasStartedGoalRole, isTrue);
    expect(f.wealthBalance, 800000);

    // Akun lain tidak melihat tujuan atau saldo ini.
    await h.auth.signIn(
      LocalDatabase.demoEmployerEmail,
      LocalDatabase.demoPassword,
    );
    expect(f.growthGoal, isNull);
    expect(f.wealthBuffer, isNull);
    await h.auth.register(
      name: 'Pengguna Lain',
      email: 'lain@langkahkerja.id',
      password: 'password123',
      role: UserRole.seeker,
    );
    expect(f.growthGoal, isNull);
    expect(f.wealthBuffer, isNull);
  });

  test(
    'migrasi v6 mengisi gaji demo tanpa mengarang klaim lowongan nyata',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final db = await LocalDatabase.open(
        prefs,
        persistence: AppPersistence(prefs),
      );
      await db.writeFeatures(db.readFeatures());
      final raw =
          jsonDecode(prefs.getString(AppPersistence.stateKey)!)
              as Map<String, dynamic>;
      raw['schema'] = 6;
      for (final entry in raw['employerJobs'] as List) {
        final job = (entry as Map)['job'] as Map<String, dynamic>;
        job.remove('salary_min');
        job.remove('salary_max');
        job.remove('benefits');
        job.remove('weekly_hours');
        job.remove('growth_note');
      }
      // Tambahkan lowongan nyata dengan gaji tidak dapat dibaca.
      (raw['employerJobs'] as List).add({
        'employerId': 'employer-lain',
        'job': {
          'slug': 'nyata-1',
          'title': 'Staf Administrasi',
          'company_name': 'Kantor Nyata',
          'location': 'Medan',
          'description': 'Pekerjaan nyata',
          'url': '',
          'salary': 'Kompetitif',
        },
      });
      await prefs.setString(AppPersistence.stateKey, jsonEncode(raw));

      final upgraded = await LocalDatabase.open(
        prefs,
        persistence: AppPersistence(prefs),
      );
      final store = JobStore(prefs, upgraded);
      final auth = AuthController(upgraded, store);
      await auth.signIn(
        LocalDatabase.demoEmployerEmail,
        LocalDatabase.demoPassword,
      );
      final demo = store.employerJobs['sample-employer-mobile']!;
      expect(demo.salaryMin, 14000000);
      expect(demo.benefits, isNotEmpty);
      expect(demo.weeklyHours, 40);
      final real = store.employerJobs['nyata-1'];
      if (real != null) {
        expect(real.salaryMin, isNull);
        expect(real.benefits, isEmpty);
      }
    },
  );

  testWidgets('pelamar mengatur tujuan, rencana, dan Dana Tenang', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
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

    await tapNav(tester, 'Karier');
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('open-jalur-sejahtera')),
      100,
    );
    await tester.tap(find.byKey(const ValueKey('open-jalur-sejahtera')));
    await tester.pumpAndSettle();
    expect(find.text('Jalur Sejahtera'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('set-goal')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('goal-income-field')),
      '10000000',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('save-goal')));
    await tester.tap(find.byKey(const ValueKey('save-goal')));
    await tester.pumpAndSettle();
    expect(find.text('Tujuan aktif'), findsOneWidget);
    expect(find.textContaining('Rp 10.000.000'), findsWidgets);
    expect(find.text('Rencana tumbuh'), findsOneWidget);

    await tester.dragUntilVisible(
      find.byKey(const ValueKey('set-wealth-target')),
      find.byType(ListView).last,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('set-wealth-target')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('wealth-target-field')),
      '5000000',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('save-wealth-target')),
    );
    await tester.tap(find.byKey(const ValueKey('save-wealth-target')));
    await tester.pumpAndSettle();
    expect(find.text('Rp 0 dari Rp 5.000.000'), findsOneWidget);

    await tester.dragUntilVisible(
      find.byKey(const ValueKey('add-wealth-entry')),
      find.byType(ListView).last,
      const Offset(0, -160),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-wealth-entry')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('wealth-entry-amount')),
      '1000000',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('save-wealth-entry')));
    await tester.tap(find.byKey(const ValueKey('save-wealth-entry')));
    await tester.pumpAndSettle();
    expect(find.text('Rp 1.000.000 dari Rp 5.000.000'), findsOneWidget);

    // Bertahan setelah keluar-masuk akun.
    await h.auth.signOut();
    await h.auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    expect(h.store.features.growthGoal, isNotNull);
    expect(h.store.features.wealthBalance, 1000000);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'perusahaan mengisi gaji dan informasi kerja layak dengan validasi',
    (tester) async {
      tester.view.physicalSize = const Size(390, 900);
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
      await tester.tap(find.text('Pasang lowongan').first);
      await tester.pumpAndSettle();
      expect(find.byType(JobFormPage), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('job-title')),
        'Mobile Engineer Baru',
      );
      await tester.enterText(
        find.byKey(const ValueKey('job-location')),
        'Bandung',
      );
      await tester.enterText(
        find.byKey(const ValueKey('job-description')),
        'Membangun aplikasi mobile.',
      );
      await tester.enterText(
        find.byKey(const ValueKey('job-requirements')),
        'Menguasai Flutter.',
      );
      await tester.dragUntilVisible(
        find.byKey(const ValueKey('job-salary-min')),
        find.byType(SingleChildScrollView).first,
        const Offset(0, -220),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('job-salary-min')),
        '8000000',
      );
      await tester.enterText(
        find.byKey(const ValueKey('job-salary-max')),
        '5000000',
      );
      await tester.tap(find.byKey(const ValueKey('job-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Maksimum lebih kecil dari minimum.'), findsOneWidget);
      expect(h.store.employerJobs.length, 10);

      await tester.enterText(
        find.byKey(const ValueKey('job-salary-max')),
        '12000000',
      );
      await tester.dragUntilVisible(
        find.byKey(const ValueKey('job-growth-note')),
        find.byType(SingleChildScrollView).first,
        const Offset(0, -160),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('BPJS Kesehatan'));
      await tester.enterText(
        find.byKey(const ValueKey('job-weekly-hours')),
        '40',
      );
      await tester.enterText(
        find.byKey(const ValueKey('job-growth-note')),
        'Mentoring dan anggaran belajar.',
      );
      await tester.tap(find.byKey(const ValueKey('job-submit')));
      await tester.pumpAndSettle();
      expect(h.store.employerJobs.length, 11);
      final saved = h.store.employerJobs.values.firstWhere(
        (job) => job.title == 'Mobile Engineer Baru',
      );
      expect(saved.salaryMin, 8000000);
      expect(saved.salaryMax, 12000000);
      expect(saved.benefits, ['BPJS Kesehatan']);
      expect(saved.weeklyHours, 40);
      expect(saved.growthNote, 'Mentoring dan anggaran belajar.');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Jalur Sejahtera aman pada 320 px dengan teks 2x', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await harness();
    await h.auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    final target = h.store.jobs.firstWhere(
      (j) => j.id == 'sample-employer-mobile',
    );
    await h.store.features.saveGrowthGoal(
      targetJob: target,
      incomeFloor: 10000000,
    );
    await h.store.features.saveWealthTarget(5000000);
    await h.store.features.addWealthEntry(500000);
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();
    await tapNav(tester, 'Karier');
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('open-jalur-sejahtera')),
      100,
    );
    await tester.tap(find.byKey(const ValueKey('open-jalur-sejahtera')));
    await tester.pumpAndSettle();
    expect(find.text('Jalur Sejahtera'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
