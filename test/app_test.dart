import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:langkah_kerja/main.dart';
import 'package:langkah_kerja/models/account.dart';
import 'package:langkah_kerja/models/job.dart';
import 'package:langkah_kerja/models/reminder_target.dart';
import 'package:langkah_kerja/screens/auth.dart';
import 'package:langkah_kerja/screens/detail.dart';
import 'package:langkah_kerja/screens/job_form.dart';
import 'package:langkah_kerja/services/auth.dart';
import 'package:langkah_kerja/services/job_store.dart';
import 'package:langkah_kerja/services/local_database.dart';
import 'package:langkah_kerja/services/persistence.dart';
import 'package:langkah_kerja/services/reminders.dart';

Future<({JobStore store, AuthController auth, LocalDatabase db})> _harness({
  bool onboardingSeen = true,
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
  if (onboardingSeen) await db.completeOnboarding();
  final store = JobStore(prefs, db);
  final auth = AuthController(db, store);
  return (store: store, auth: auth, db: db);
}

Future<void> _tapNav(WidgetTester tester, String label) async {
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

Future<void> _loginDemo(WidgetTester tester, Key cardKey) async {
  await tester.tap(find.byKey(cardKey));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
  await tester.tap(find.byKey(const ValueKey('login-submit')));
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

  testWidgets('onboarding tampil pertama kali dan dapat diselesaikan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = await _harness(onboardingSeen: false);
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();
    expect(find.text('Langkah kecil,\nmasa depan besar.'), findsOneWidget);
    expect(h.db.hasSeenOnboarding, isFalse);
    for (final expected in [
      'Mau cari kerja\natau cari tim?',
      'Lamar langsung,\npantau progresnya.',
    ]) {
      await tester.ensureVisible(find.byKey(const ValueKey('onboarding-next')));
      await tester.tap(find.byKey(const ValueKey('onboarding-next')));
      await tester.pumpAndSettle();
      expect(find.text(expected), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('onboarding-next')));
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang kembali.'), findsOneWidget);
    expect(h.db.hasSeenOnboarding, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'login memvalidasi input dan akun demo membuka ruang pencari kerja',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = await _harness();
      await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
      await tester.pumpAndSettle();
      expect(find.text('Selamat datang kembali.'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Isi email.'), findsOneWidget);
      expect(find.text('Isi kata sandi.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('login-email')),
        'salah@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('login-password')),
        'salahbanget',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Email atau kata sandi salah.'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const ValueKey('demo-seeker')));
      await _loginDemo(tester, const ValueKey('demo-seeker'));
      expect(find.text('Hai, Alya.'), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
      for (final label in [
        'Beranda',
        'Lowongan',
        'Lamaran',
        'Karier',
        'Profil',
      ]) {
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
      }
      expect(find.text('Admin'), findsNothing);
      expect(find.text('Switch Mode'), findsNothing);
      expect(find.byType(Drawer), findsNothing);
      expect(h.auth.user?.role, UserRole.seeker);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('registrasi akun perusahaan membuka ruang kerja perusahaan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = await _harness();
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('open-register')));
    await tester.tap(find.byKey(const ValueKey('open-register')));
    await tester.pumpAndSettle();
    expect(find.text('Buat akun baru.'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('role-employer')));
    await tester.tap(find.byKey(const ValueKey('role-employer')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('register-name')),
      'PT Maju Bersama',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-email')),
      'rekrutmen@majubersama.id',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-password')),
      'rahasia123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-confirm')),
      'rahasia123',
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('register-submit')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('register-submit')));
    await tester.pumpAndSettle();

    expect(h.auth.user?.role, UserRole.employer);
    expect(find.text('Belum ada lowongan'), findsOneWidget);
    expect(find.text('Pasang lowongan'), findsWidgets);
    for (final label in ['Lowongan', 'Pelamar', 'Profil']) {
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
    expect(h.store.employerJobs, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pencari kerja mencari lowongan, menyimpan, dan mencatat status',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = await _harness();
      await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
      await tester.pumpAndSettle();
      await _loginDemo(tester, const ValueKey('demo-seeker'));

      await _tapNav(tester, 'Lowongan');
      expect(find.byKey(const ValueKey('explore-search')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('explore-search')),
        'Backend',
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Backend Engineer (Go)'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Backend Engineer (Go)'), findsOneWidget);
      expect(find.text('UI/UX Designer'), findsNothing);

      await tester.tap(find.text('Backend Engineer (Go)'));
      await tester.pumpAndSettle();
      expect(find.byType(JobDetail), findsOneWidget);
      await tester.tap(find.byTooltip('Simpan lowongan'));
      await tester.pumpAndSettle();
      expect(h.store.saved.length, 1);
      expect(find.text('Lamar lewat LangkahKerja'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('detail-apply')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('apply-phone')),
        '081211112222',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('apply-submit')));
      await tester.tap(find.byKey(const ValueKey('apply-submit')));
      await tester.pumpAndSettle();
      expect(
        h.store.applications['ruangdigital-backend'],
        ApplicationStatus.applied,
      );
      expect(find.text('Lamaran sudah terkirim'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await _tapNav(tester, 'Lamaran');
      await tester.scrollUntilVisible(
        find.text('2 lamaran tercatat'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('2 lamaran tercatat'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('lamaran manual tersimpan dari tab Lamaran', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = await _harness();
    await h.auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();

    await _tapNav(tester, 'Lamaran');
    await tester.tap(find.text('Catat lamaran'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('manual-title')),
      'Flutter Engineer',
    );
    await tester.enterText(
      find.byKey(const ValueKey('manual-company')),
      'Perusahaan Contoh',
    );
    await tester.scrollUntilVisible(
      find.text('Simpan lamaran'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan lamaran'));
    await tester.pumpAndSettle();
    expect(h.store.applications.length, 2);
    expect(
      h.store.applicationJobs.values.any(
        (job) => job.title == 'Flutter Engineer',
      ),
      isTrue,
    );
    expect(find.text('2 lamaran tercatat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('perusahaan memasang lowongan dan menambah pelamar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = await _harness();
    await h.auth.signIn(
      LocalDatabase.demoEmployerEmail,
      LocalDatabase.demoPassword,
    );
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();
    expect(h.store.employerJobs.length, 10);
    expect(find.text('Pasang lowongan'), findsWidgets);

    await tester.tap(find.text('Pasang lowongan'));
    await tester.pumpAndSettle();
    expect(find.byType(JobFormPage), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('job-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Isi judul posisi.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('job-title')),
      'Backend Engineer',
    );
    await tester.enterText(
      find.byKey(const ValueKey('job-location')),
      'Jakarta Selatan',
    );
    await tester.enterText(
      find.byKey(const ValueKey('job-description')),
      'Membangun layanan backend.',
    );
    await tester.enterText(
      find.byKey(const ValueKey('job-requirements')),
      'Menguasai Dart dan SQL.',
    );
    await tester.ensureVisible(find.text('Tautan lowongan'));
    await tester.tap(find.text('Tautan lowongan'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('job-apply')),
      'https://majubersama.id/karier',
    );
    await tester.tap(find.byKey(const ValueKey('job-submit')));
    await tester.pumpAndSettle();
    expect(h.store.employerJobs.length, 11);
    expect(
      h.store.employerJobs.values.any((job) => job.title == 'Backend Engineer'),
      isTrue,
    );

    await _tapNav(tester, 'Pelamar');
    await tester.tap(find.text('Tambah'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('applicant-name')),
      'Rina Kusuma',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email (opsional)'),
      'rina@example.com',
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('applicant-submit')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('applicant-submit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('applicant-submit')));
    await tester.pumpAndSettle();
    expect(h.store.employerApplicants.length, 2);
    expect(find.text('Rina Kusuma'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'pencari kerja baru dapat mendaftar dan melamar lowongan perusahaan',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = await _harness();
      await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('open-register')));
      await tester.tap(find.byKey(const ValueKey('open-register')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('register-name')),
        'Sari Pelamar',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-email')),
        'sari@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-password')),
        'rahasia123',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-confirm')),
        'rahasia123',
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('register-submit')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('register-submit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('register-submit')));
      await tester.pumpAndSettle();
      expect(h.auth.user?.name, 'Sari Pelamar');
      expect(find.text('Hai, Sari.'), findsOneWidget);

      await _tapNav(tester, 'Lowongan');
      await tester.enterText(
        find.byKey(const ValueKey('explore-search')),
        'Senior Mobile',
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Senior Mobile Engineer (Flutter)'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Senior Mobile Engineer (Flutter)'));
      await tester.pumpAndSettle();
      expect(find.text('Lamar lewat LangkahKerja'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('detail-apply')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('apply-phone')),
        '081298765432',
      );
      await tester.enterText(
        find.byKey(const ValueKey('apply-message')),
        'Saya siap berkontribusi.',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('apply-submit')));
      await tester.tap(find.byKey(const ValueKey('apply-submit')));
      await tester.pumpAndSettle();
      expect(
        h.store.applications['sample-employer-mobile'],
        ApplicationStatus.applied,
      );
      expect(find.text('Lamaran sudah terkirim'), findsOneWidget);

      await h.auth.signOut();
      await h.auth.signIn(
        LocalDatabase.demoEmployerEmail,
        LocalDatabase.demoPassword,
      );
      await tester.pumpAndSettle();
      await _tapNav(tester, 'Pelamar');
      expect(find.text('Sari Pelamar'), findsOneWidget);
      final applicant = h.store.employerApplicants.firstWhere(
        (item) => item['candidateEmail'] == 'sari@example.com',
      );
      expect(applicant['candidatePhone'], '081298765432');
      expect(
        applicant['applicantUserId'],
        h.db.users.firstWhere((user) => user.email == 'sari@example.com').id,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ketukan pengingat membuka lamaran dan menolak agenda lama', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = await _harness();
    await h.auth.signIn(
      LocalDatabase.demoSeekerEmail,
      LocalDatabase.demoPassword,
    );
    final job = h.store.applicationJobs['sample-employer-mobile']!;
    final at = DateTime.now().add(const Duration(days: 1));
    await h.store.setFollowUp(job.id, at);
    final pending = ReminderService.instance.pendingOpen;
    addTearDown(() => pending.value = null);
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();
    pending.value = ReminderTarget(job.id, at.millisecondsSinceEpoch);
    await tester.pumpAndSettle();
    expect(find.text('Detail lowongan'), findsOneWidget);
    expect(find.text(job.title), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await h.store.setFollowUp(job.id, at.add(const Duration(hours: 1)));
    pending.value = ReminderTarget(job.id, at.millisecondsSinceEpoch);
    await tester.pumpAndSettle();
    expect(find.text('Detail lowongan'), findsNothing);
    expect(find.text('Agenda ini sudah diubah atau dihapus.'), findsOneWidget);
    expect(pending.value, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keluar dan masuk akun lain menampilkan ruang kerja berbeda', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final h = await _harness();
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();
    await _loginDemo(tester, const ValueKey('demo-seeker'));
    expect(find.text('Hai, Alya.'), findsOneWidget);

    await _tapNav(tester, 'Profil');
    final scrollable = find
        .descendant(
          of: find.byKey(const PageStorageKey('profil-tab')),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.widgetWithText(OutlinedButton, 'Keluar'),
      250,
      scrollable: scrollable,
    );
    await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, 'Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(h.auth.user, isNull);

    await _loginDemo(tester, const ValueKey('demo-employer'));
    expect(find.text('Pasang lowongan'), findsWidgets);
    expect(h.auth.user?.role, UserRole.employer);
    expect(h.store.employerJobs.length, 10);
    expect(tester.takeException(), isNull);
  });

  testWidgets('teks besar dan layar 320 piksel tetap dapat digunakan', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await _harness();
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const ValueKey('demo-seeker')));
    await _loginDemo(tester, const ValueKey('demo-seeker'));
    expect(tester.takeException(), isNull, reason: 'Beranda');
    for (final label in ['Lowongan', 'Lamaran', 'Karier', 'Profil']) {
      await _tapNav(tester, label);
      expect(tester.takeException(), isNull, reason: label);
    }
  });

  testWidgets(
    'layar lebar memakai navigation rail yang sama untuk kedua peran',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final h = await _harness();
      await h.auth.signIn(
        LocalDatabase.demoSeekerEmail,
        LocalDatabase.demoPassword,
      );
      await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Hai, Alya.'), findsOneWidget);

      await h.auth.signOut();
      await h.auth.signIn(
        LocalDatabase.demoEmployerEmail,
        LocalDatabase.demoPassword,
      );
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(h.store.employerJobs.length, 10);
      expect(tester.takeException(), isNull);
    },
  );
}
