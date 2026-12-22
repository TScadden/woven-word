import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/daily_reader.dart';
import 'package:woven_word/screens/mastery_screen.dart';

import 'fake_canon.dart';

/// Exercise the platform back route, not an on-screen arrow. The same
/// Navigator dispatch is used by the Android edge-swipe and back button.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final data = fakeReaderData();
    await tester.pumpWidget(MaterialApp(
      theme: studyTheme(dark: true),
      home: DailyHome(data: data, texts: fakeReaderTexts(data),
        store: store, prefs: prefs, studyToday: DateTime(2026, 12, 21)),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tab(WidgetTester tester, String label) async {
    final target = find.descendant(of: find.byType(NavigationBar),
      matching: find.text(label));
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  int selected(WidgetTester tester) =>
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;

  Future<void> back(WidgetTester tester) async {
    // A false return means the event bubbled out to SystemNavigator.pop().
    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets('root edge back retraces actual tab visits and never exits', (tester) async {
    await mount(tester);
    var osExitRequests = 0;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') osExitRequests++;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    expect(selected(tester), 0);
    await back(tester); // nothing before Study
    expect(selected(tester), 0);
    await tab(tester, 'Scriptures');
    await tab(tester, 'Mastery');
    await tab(tester, 'Profile');
    await tab(tester, 'Profile'); // reselecting is not a new screen
    expect(selected(tester), 3);
    await back(tester);
    expect(selected(tester), 2);
    await back(tester);
    expect(selected(tester), 1);
    await back(tester);
    expect(selected(tester), 0);
    await back(tester);
    await back(tester);
    expect(selected(tester), 0);
    expect(osExitRequests, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('back dismisses pushed study sessions and sheets before tab history', (tester) async {
    await mount(tester);
    await tab(tester, 'Scriptures');
    await tab(tester, 'Mastery');
    await tester.ensureVisible(find.text('Memorize'));
    await tester.tap(find.text('Memorize'));
    await tester.pumpAndSettle();
    expect(find.byType(MasterySession), findsOneWidget);

    await back(tester);
    expect(find.byType(MasterySession), findsNothing);
    expect(selected(tester), 2);
    await back(tester);
    expect(selected(tester), 1);

    await tab(tester, 'Profile');
    await tester.tap(find.byTooltip('Manage profiles'));
    await tester.pumpAndSettle();
    expect(find.text('Create profile'), findsOneWidget);
    // Dismiss a sheet without changing the active tab.
    await back(tester);
    expect(find.text('Create profile'), findsNothing);
    expect(selected(tester), 3);
    await back(tester);
    expect(selected(tester), 1);
    await back(tester);
    expect(selected(tester), 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('parked Study trail is preserved and active trail consumes one back', (tester) async {
    await mount(tester);
    await tab(tester, 'Mastery');
    await tab(tester, 'Study');
    final day = find.byKey(const ValueKey('slot-51-1'));
    await tester.ensureVisible(day);
    await tester.tap(day);
    await tester.pumpAndSettle();
    final connection = find.widgetWithText(TextButton, 'Explore connections');
    await tester.ensureVisible(connection);
    await tester.tap(connection);
    await tester.pumpAndSettle();
    expect(find.text('Connections'), findsOneWidget);

    await tab(tester, 'Profile');
    await back(tester);
    expect(selected(tester), 0);
    expect(find.text('Connections'), findsOneWidget);
    await back(tester);
    expect(selected(tester), 0);
    expect(find.text('Connections'), findsNothing);
    expect(find.text('Come, Follow Me'), findsOneWidget);
    await back(tester);
    expect(selected(tester), 2);
    await back(tester);
    expect(selected(tester), 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('scripture back steps reader, search, volume, then previous tab', (tester) async {
    await mount(tester);
    await tab(tester, 'Scriptures');
    await tester.tap(find.text('New Testament').first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Back to scripture library'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'John 3:1');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'John 3:1'));
    await tester.pumpAndSettle();
    expect(find.byType(DailyReader), findsOneWidget);
    await back(tester);
    expect(find.byType(DailyReader), findsNothing);
    expect(find.widgetWithText(ListTile, 'John 3:1'), findsOneWidget);
    expect(selected(tester), 1);

    // A hidden shelf cannot steal back from Mastery. Its query is retained
    // when returning to Scriptures, then cleared by the next system back.
    await tab(tester, 'Mastery');
    await back(tester);
    expect(selected(tester), 1);
    expect(find.widgetWithText(ListTile, 'John 3:1'), findsOneWidget);
    await back(tester);
    expect(selected(tester), 1);
    expect(find.widgetWithText(ListTile, 'John 3:1'), findsNothing);
    expect(find.byTooltip('Back to scripture library'), findsOneWidget);
    await back(tester);
    expect(selected(tester), 1);
    expect(find.text('Scripture library'), findsOneWidget);
    await back(tester);
    expect(selected(tester), 0);
    await back(tester);
    expect(selected(tester), 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
