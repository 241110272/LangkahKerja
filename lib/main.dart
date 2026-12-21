import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/account.dart';
import 'models/reminder_target.dart';
import 'screens/app.dart';
import 'screens/auth.dart';
import 'screens/detail.dart';
import 'screens/employer.dart';
import 'screens/onboarding.dart';
import 'services/auth.dart';
import 'services/job_store.dart';
import 'services/local_database.dart';
import 'services/persistence.dart';
import 'services/reminders.dart';
import 'theme.dart';

export 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

class LangkahKerjaApp extends StatelessWidget {
  const LangkahKerjaApp({super.key, required this.store, required this.auth});
  final JobStore store;
  final AuthController auth;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'LangkahKerja',
    debugShowCheckedModeBanner: false,
    locale: const Locale('id', 'ID'),
    supportedLocales: const [Locale('id', 'ID'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: buildAppTheme(),
    home: AppRoot(store: store, auth: auth),
  );
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late Future<(JobStore, AuthController)> future = prepare();

  Future<(JobStore, AuthController)> prepare() async {
    final prefs = await SharedPreferences.getInstance();
    final persistence = await AppPersistence.open(prefs);
    final db = await LocalDatabase.open(prefs, persistence: persistence);
    final store = JobStore(prefs, db);
    final auth = AuthController(db, store);
    return (store, auth);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.hasData) {
        return LangkahKerjaApp(
          store: snapshot.data!.$1,
          auth: snapshot.data!.$2,
        );
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: snapshot.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.folder_off_outlined,
                          color: pine,
                          size: 42,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Data belum dapat dibuka. Coba lagi; data yang tersimpan tidak dihapus.',
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => setState(() => future = prepare()),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(color: pine),
            ),
          ),
        ),
      );
    },
  );
}

class AppRoot extends StatefulWidget {
  const AppRoot({super.key, required this.store, required this.auth});
  final JobStore store;
  final AuthController auth;

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> with WidgetsBindingObserver {
  String? _activeUserId;
  Timer? _midnight;
  void _scheduleRefresh() {
    _midnight?.cancel();
    final now = DateTime.now();
    _midnight = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      () {
        if (!mounted) return;
        if (auth.user != null) store.refreshJobs();
        _scheduleRefresh();
      },
    );
  }

  bool _openingReminder = false;
  late bool _onboardingSeen;

  JobStore get store => widget.store;
  AuthController get auth => widget.auth;

  @override
  void initState() {
    super.initState();
    _onboardingSeen = auth.db.hasSeenOnboarding;
    WidgetsBinding.instance.addObserver(this);
    _scheduleRefresh();
    auth.addListener(_authChanged);
    ReminderService.instance.pendingOpen.addListener(_openPendingReminder);
    WidgetsBinding.instance.addPostFrameCallback((_) => _authChanged());
  }

  @override
  void dispose() {
    _midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    auth.removeListener(_authChanged);
    ReminderService.instance.pendingOpen.removeListener(_openPendingReminder);
    super.dispose();
  }

  void _authChanged() {
    final user = auth.user;
    final changed = user?.id != _activeUserId;
    _activeUserId = user?.id;
    if (changed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      });
    }
    if (user == null) return;
    ReminderService.instance.reconcile(_reminderTargets()).catchError((_) {});
  }

  Map<String, DateTime> _reminderTargets() {
    final targets = <String, DateTime>{...store.followUps};
    final user = auth.user;
    if (user == null || user.role != UserRole.seeker) return targets;
    for (final invite in store.features.interviews) {
      if (invite['status'] != 'confirmed' || invite['seekerId'] != user.id) {
        continue;
      }
      final start = DateTime.tryParse(
        '${invite['chosenStart'] ?? ''}',
      )?.toLocal();
      if (start != null) {
        targets['interview-${invite['id']}'] = start.subtract(
          const Duration(hours: 1),
        );
      }
    }
    return targets;
  }

  void _openPendingReminder() {
    if (_openingReminder ||
        ReminderService.instance.pendingOpen.value == null) {
      return;
    }
    _openingReminder = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openingReminder = false;
      if (!mounted || auth.user?.role != UserRole.seeker) return;
      final target = ReminderService.instance.pendingOpen.value;
      ReminderService.instance.pendingOpen.value = null;
      if (target == null) return;
      if (target.jobId.startsWith('interview-')) {
        final invite = store.features.interviews
            .where((item) => 'interview-${item['id']}' == target.jobId)
            .firstOrNull;
        final start = invite == null
            ? null
            : DateTime.tryParse('${invite['chosenStart'] ?? ''}')?.toLocal();
        final expected = start?.subtract(const Duration(hours: 1));
        if (invite == null ||
            invite['status'] != 'confirmed' ||
            expected == null ||
            expected.millisecondsSinceEpoch != target.atMilliseconds) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Jadwal wawancara ini sudah diubah atau dibatalkan.',
              ),
            ),
          );
          return;
        }
        final job =
            store.applicationJobs['${invite['jobId']}'] ??
            store.jobs.where((item) => item.id == invite['jobId']).firstOrNull;
        if (job == null) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => JobDetail(job: job, store: store),
          ),
        );
        return;
      }
      final job = store.applicationJobs[target.jobId];
      if (job == null || !target.matches(store.followUps)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Agenda ini sudah diubah atau dihapus.'),
          ),
        );
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => JobDetail(job: job, store: store),
        ),
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    _scheduleRefresh();
    if (auth.user != null) store.refreshJobs();
    final user = auth.user;
    if (user == null) return;
    ReminderService.instance.reconcile(_reminderTargets()).catchError((_) {});
  }

  Future<void> _finishOnboarding() async {
    await auth.db.completeOnboarding();
    if (mounted) setState(() => _onboardingSeen = true);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([auth, store]),
    builder: (context, _) {
      final user = auth.user;
      if (user == null) {
        if (!_onboardingSeen) {
          return OnboardingScreen(onFinish: _finishOnboarding);
        }
        return LoginScreen(auth: auth);
      }
      final key = ValueKey(user.id);
      return switch (user.role) {
        UserRole.seeker => SeekerShell(key: key, store: store, auth: auth),
        UserRole.employer => EmployerShell(key: key, store: store, auth: auth),
      };
    },
  );
}

/// Kept for reminder payload parsing tests and deep-link validation.
ReminderTarget? parseReminder(String? value) => ReminderTarget.parse(value);
