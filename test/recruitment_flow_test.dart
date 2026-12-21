import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:langkah_kerja/main.dart';
import 'package:langkah_kerja/models/user_data.dart';
import 'package:langkah_kerja/services/feature_store.dart';
import 'package:langkah_kerja/services/local_database.dart';
import 'package:langkah_kerja/screens/inbox.dart';
import 'features_widget_test.dart' show harness, tapNav;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  const seeker = LocalDatabase.demoSeekerEmail;
  const company = LocalDatabase.demoEmployerEmail;
  const pass = LocalDatabase.demoPassword;
  test(
    'Laporan lowongan, blokir dari salinan tersimpan, dan pemulihan',
    () async {
      final h = await harness(), s = h.store, f = s.features;
      await h.auth.signIn(seeker, pass);
      final j = s.jobs.firstWhere((j) => !s.applications.containsKey(j.id));
      final id = 'job:${j.id}';
      await s.toggleSave(j);
      await f.reportPost(id, 'Meminta biaya');
      await expectLater(f.moderate(id, hide: true), throwsStateError);
      await h.auth.signOut();
      await h.auth.signIn(company, pass);
      expect(f.reviewQueue.single['title'], j.title);
      await f.moderate(id, hide: true);
      await h.auth.signOut();
      await h.auth.signIn(seeker, pass);
      expect(s.jobs.any((a) => a.id == j.id), false);
      expect(await s.applyToEmployerJob(s.saved[j.id]!), false);
      expect(s.applicantRecordFor(j.id), isNull);
      await h.auth.signOut();
      await h.auth.signIn(company, pass);
      await f.moderate(id, hide: false);
      await h.auth.signOut();
      await h.auth.signIn(seeker, pass);
      expect(s.jobs.any((a) => a.id == j.id), true);
    },
  );
  test(
    'Pencarian lama dan baru, lokasi remote dan chat yang sudah dibaca',
    () async {
      final h = await harness(), s = h.store;
      await h.auth.signIn(company, pass);
      final id =
          s.employerApplicants.firstWhere(
                (a) => a['applicantUserId'] == LocalDatabase.demoSeekerId,
              )['id']
              as String;
      await s.features.sendMessage(id, text: 'Konfirmasi jadwal');
      await h.auth.signOut();
      await h.auth.signIn(seeker, pass);
      expect(conversations(s).single.unread, 1);
      await s.features.markThreadRead(id);
      expect(conversations(s).single.preview, 'Konfirmasi jadwal');
      expect(conversations(s).single.unread, 0);
      expect(
        s.jobs.firstWhere((j) => j.location == 'Remote').displayLocation,
        'Remote',
      );
      await s.saveSearch(
        const SavedSearch(name: 'Tes', query: '', soon: true, sort: 'Tenggat'),
      );
      await h.auth.signOut();
      await h.auth.signIn(seeker, pass);
      expect(s.savedSearches.single.soon, isTrue);
      expect(s.savedSearches.single.sort, 'Tenggat');
      expect(SavedSearch.fromJson({}).sort, 'Terbaru');
    },
  );
  testWidgets(
    'Pencarian dari beranda keluar dari Acara dan membuka hasil yang benar',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final h = await harness();
      await h.auth.signIn(seeker, pass);
      await t.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
      await t.pumpAndSettle();
      await tapNav(t, 'Lowongan');
      await t.tap(find.text('Acara'));
      await t.pumpAndSettle();
      await tapNav(t, 'Beranda');
      await t.enterText(find.byKey(const ValueKey('home-search')), 'Backend');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pumpAndSettle();
      expect(find.text('Backend Engineer (Go)'), findsOneWidget);
      await t.tap(find.byTooltip('Kotak masuk'));
      await t.pumpAndSettle();
      expect(find.byType(InboxPage), findsOneWidget);
    },
  );
}
