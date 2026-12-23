import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/screens/streak.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/data/come_follow_me.dart';

import 'fake_canon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'a new and a legacy profile each receive exactly one dated starter',
    () async {
      SharedPreferences.setMockInitialValues({
        'freeze.order.old': 'default|100',
        'freeze.order.other': 'other|99',
      });
      final prefs = await SharedPreferences.getInstance();
      final first = await FreezeStore.load(prefs, 'default', today: 120);
      final fresh = await FreezeStore.load(prefs, 'p1', today: 120);
      addTearDown(first.dispose);
      addTearDown(fresh.dispose);
      expect(first.starterDay, 120);
      expect(first.credits, unorderedEquals([100, 120]));
      expect(fresh.credits, [120]);
      expect(prefs.getInt(FreezeStore.starterKey('default')), 120);
      expect(prefs.getInt(FreezeStore.starterKey('p1')), 120);
      expect(prefs.get(FreezeStore.starterKey('other')), isNull);
      expect(prefs.getString('freeze.order.old'), 'default|100');
      expect(prefs.getString('freeze.order.other'), 'other|99');
      await prefs.reload(); // Native preference store read, not just its cache.
      final reopened = await FreezeStore.load(prefs, 'default', today: 140);
      addTearDown(reopened.dispose);
      expect(reopened.starterDay, 120);
      expect(reopened.credits, unorderedEquals([100, 120]));
      expect(prefs.getInt(FreezeStore.starterKey('default')), 120);
    },
  );

  test(
    'concurrent opening and reopening after a used freeze never refill it',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final opened = await Future.wait([
        FreezeStore.load(prefs, 'default', today: 100),
        FreezeStore.load(prefs, 'default', today: 101),
      ]);
      for (final store in opened) {
        addTearDown(store.dispose);
        expect(store.credits, [100]);
        expect(Streak({}, 100, store.credits).available, 1);
        final used = Streak({100, 102}, 102, store.credits);
        expect(used.length, 2);
        expect(used.available, 0);
        expect(used.frozen, [101]);
      }
      await prefs.reload();
      final reopened = await FreezeStore.load(prefs, 'default', today: 104);
      addTearDown(reopened.dispose);
      final later = Streak({100, 102, 104}, 104, reopened.credits);
      expect(reopened.credits, [100]);
      expect(later.available, 0);
      expect(later.frozen, [101]);
      expect(later.length, 1);
      expect(prefs.getKeys().where((k) => k.startsWith('freeze.starter.')), [
        FreezeStore.starterKey('default'),
      ]);
    },
  );

  test(
    'legacy grant preserves historical freezes, count and missed-day history',
    () async {
      SharedPreferences.setMockInitialValues({
        'freeze.order.old': 'default|128',
      });
      final prefs = await SharedPreferences.getInstance();
      final days = {...List.generate(30, (i) => 100 + i), 132};
      final oldHistory = Streak(days, 135, [128]);
      final store = await FreezeStore.load(prefs, 'default', today: 135);
      addTearDown(store.dispose);
      final migrated = Streak(days, 135, store.credits);
      // The earned and purchased credits already covered days 130 and 131.
      // The historical gap at 133 is still a gap: today's migration is not
      // backdated to restore a streak that had already ended.
      expect(oldHistory.frozen, [130, 131]);
      expect(migrated.frozen, oldHistory.frozen);
      expect(migrated.length, oldHistory.length);
      expect(migrated.earned, oldHistory.earned);
      expect(migrated.available, oldHistory.available + 1);
    },
  );

  test(
    'failed native marker save does not grant from optimistic preference cache',
    () async {
      SharedPreferences.setMockInitialValues({});
      final native = await SharedPreferences.getInstance();
      final prefs = _OneFailurePrefs(native);
      final failed = await FreezeStore.load(prefs, 'default', today: 100);
      addTearDown(failed.dispose);
      expect(failed.credits, isEmpty);
      expect(prefs.get(FreezeStore.starterKey('default')), 100);
      expect(native.get(FreezeStore.starterKey('default')), isNull);
      final retry = await FreezeStore.load(prefs, 'default', today: 101);
      addTearDown(retry.dispose);
      expect(retry.credits, [
        100,
      ]); // Retried same event, not a newly dated grant.
      expect(failed.credits, [100]); // An open store sees a confirmed retry.
      expect(prefs.writes, 2);
      await native.reload();
      expect(native.getInt(FreezeStore.starterKey('default')), 100);
    },
  );

  test(
    'corrupt existing grant marker is not replaced or credited again',
    () async {
      final marker = FreezeStore.starterKey('default');
      SharedPreferences.setMockInitialValues({
        marker: 'invalid-existing-grant',
      });
      final prefs = await SharedPreferences.getInstance();
      final store = await FreezeStore.load(prefs, 'default', today: 135);
      addTearDown(store.dispose);
      expect(store.credits, isEmpty);
      expect(prefs.get(marker), 'invalid-existing-grant');
    },
  );

  testWidgets(
    'real profile creation grants its own starter and shows the balance',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 892);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = await UserDataStore.load(prefs);
      final data = fakeReaderData();
      final today = DateTime(2026, 12, 21);
      await tester.pumpWidget(
        MaterialApp(
          theme: studyTheme(dark: true),
          home: DailyHome(
            data: data,
            texts: fakeReaderTexts(data),
            store: store,
            prefs: prefs,
            studyToday: today,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final marker = FreezeStore.starterKey('default');
      expect(prefs.getInt(marker), studyDay(today));
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Profile'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Manage profiles'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create profile'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Fresh profile');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(store.data.activeProfileId, isNot('default'));
      final fresh = FreezeStore.starterKey(store.data.activeProfileId);
      expect(prefs.getInt(fresh), studyDay(today));
      expect(prefs.getInt(marker), studyDay(today));
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Study'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('study-streak-action')));
      await tester.pumpAndSettle();
      expect(find.text('1 freeze available'), findsOneWidget);
      expect(find.text('1 starter · 0 earned · 0 used'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

/// SharedPreferences optimistically updates its cache before native I/O.
/// Simulate a failed native write with the same observable behavior.
class _OneFailurePrefs implements SharedPreferences {
  _OneFailurePrefs(this.native);
  final SharedPreferences native;
  final _optimistic = <String, int>{};
  int writes = 0;

  @override
  Object? get(String key) => _optimistic[key] ?? native.get(key);
  @override
  Set<String> getKeys() => {...native.getKeys(), ..._optimistic.keys};
  @override
  Future<bool> setInt(String key, int value) async {
    writes++;
    _optimistic[key] = value;
    if (writes == 1) return false;
    return native.setInt(key, value);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
