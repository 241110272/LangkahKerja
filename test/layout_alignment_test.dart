import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:langkah_kerja/main.dart';
import 'package:langkah_kerja/services/local_database.dart';
import 'features_widget_test.dart' show harness, tapNav;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('switch Lowongan dan Acara tetap selebar dan sejajar', (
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

    await tapNav(tester, 'Lowongan');
    final switchFinder = find.byKey(const ValueKey('lowongan-events-switch'));
    expect(switchFinder, findsOneWidget);
    final before = tester.getRect(switchFinder);
    expect(before.left, 20);
    expect(before.right, 370);
    expect(
      tester.getRect(find.byKey(const ValueKey('explore-search'))).left,
      20,
    );

    await tester.tap(
      find.descendant(of: switchFinder, matching: find.text('Acara')),
    );
    await tester.pumpAndSettle();
    final after = tester.getRect(switchFinder);
    expect(after.width, moreOrLessEquals(before.width));
    expect(after.height, moreOrLessEquals(before.height));
    expect(after.left, before.left);
    expect(after.right, before.right);
    expect(tester.getRect(find.text('Acara rekrutmen')).left, 20);
    final eventsList = tester.widget<ListView>(
      find.byKey(const PageStorageKey('events-tab')),
    );
    expect(eventsList.padding, const EdgeInsets.fromLTRB(20, 12, 20, 28));

    await tester.tap(
      find.descendant(of: switchFinder, matching: find.text('Lowongan')),
    );
    await tester.pumpAndSettle();
    final back = tester.getRect(switchFinder);
    expect(back.width, moreOrLessEquals(before.width));
    expect(back.height, moreOrLessEquals(before.height));
    expect(back.left, 20);
    expect(
      tester.getRect(find.byKey(const ValueKey('explore-search'))).left,
      20,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('halaman Acara perusahaan hanya memakai satu gutter 20 px', (
    tester,
  ) async {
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
    await tester.ensureVisible(find.byKey(const ValueKey('employer-events')));
    await tester.tap(find.byKey(const ValueKey('employer-events')));
    await tester.pumpAndSettle();

    final list = tester.widget<ListView>(
      find.byKey(const PageStorageKey('employer-events-tab')),
    );
    expect(list.padding, const EdgeInsets.fromLTRB(20, 12, 20, 28));
    final title = find.descendant(
      of: find.byKey(const PageStorageKey('employer-events-tab')),
      matching: find.text('Acara rekrutmen'),
    );
    expect(tester.getRect(title).left, 20);
    expect(tester.takeException(), isNull);
  });

  testWidgets('switch tab lain tidak berubah ukuran saat segmen dipilih', (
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
    await tapNav(tester, 'Lamaran');
    final finder = find.byKey(const ValueKey('applications-saved-switch'));
    final before = tester.getRect(finder);
    await tester.tap(
      find.descendant(of: finder, matching: find.text('Tersimpan')),
    );
    await tester.pumpAndSettle();
    final after = tester.getRect(finder);
    expect(after.width, moreOrLessEquals(before.width));
    expect(after.height, moreOrLessEquals(before.height));
    expect(tester.takeException(), isNull);
  });

  testWidgets('switch Lowongan dan Acara aman pada 320 px teks 2x', (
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
    await tester.pumpWidget(LangkahKerjaApp(store: h.store, auth: h.auth));
    await tester.pumpAndSettle();
    await tapNav(tester, 'Lowongan');
    final finder = find.byKey(const ValueKey('lowongan-events-switch'));
    final before = tester.getRect(finder);
    await tester.tap(find.descendant(of: finder, matching: find.text('Acara')));
    await tester.pumpAndSettle();
    final after = tester.getRect(finder);
    expect(after.width, moreOrLessEquals(before.width));
    expect(after.left, 20);
    expect(after.right, 300);
    expect(tester.takeException(), isNull);
  });
}
