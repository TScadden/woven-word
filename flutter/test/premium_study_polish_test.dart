import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/mastery_screen.dart';
import 'package:woven_word/screens/study_settings.dart';
import 'package:woven_word/widgets/study_bubble.dart';

import 'fake_canon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferences> mount(
    WidgetTester tester, {
    bool reduced = false,
    double scale = 1,
    double width = 412,
    Map<String, Object> prefsData = const {},
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, 892);
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(prefsData);
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final data = fakeReaderData();
    await tester.pumpWidget(
      MaterialApp(
        theme: studyTheme(dark: true),
        builder: (context, child) => MediaQuery(
          data: MediaQueryData.fromView(tester.view).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: reduced,
          ),
          child: child!,
        ),
        home: DailyHome(
          data: data,
          texts: fakeReaderTexts(data),
          store: store,
          prefs: prefs,
          studyToday: DateTime(2026, 12, 21),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return prefs;
  }

  List<String> haptics() {
    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        calls.add(call.arguments as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    return calls;
  }

  test('accent ink meets normal-text contrast on Abide bubbles', () {
    for (final face in const [
      Color(0xff119ce5),
      Color(0xff55b91c),
      Color(0xff8861df),
      Color(0xff238349),
      Color(0xff233643),
      Colors.white,
    ]) {
      final l = face.computeLuminance();
      final i = studyInkOn(face).computeLuminance();
      final contrast = l > i ? (l + .05) / (i + .05) : (i + .05) / (l + .05);
      expect(contrast, greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets(
    'home lazily mounts tabs, keeps visited state and honors reduced motion',
    (tester) async {
      final calls = haptics();
      await mount(tester, reduced: true);
      expect(find.byType(MasteryScreen, skipOffstage: false), findsNothing);
      final bar = find.byType(NavigationBar);
      expect(
        tester.widget<NavigationBar>(bar).animationDuration,
        Duration.zero,
      );
      await tester.tap(
        find.descendant(of: bar, matching: find.text('Mastery')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MasteryScreen), findsOneWidget);
      expect(
        calls.where((call) => call.endsWith('selectionClick')),
        hasLength(1),
      );
      await tester.tap(find.descendant(of: bar, matching: find.text('Study')));
      await tester.pumpAndSettle();
      expect(find.byType(MasteryScreen, skipOffstage: false), findsOneWidget);
      expect(find.byType(MasteryScreen), findsNothing);
      expect(find.text('Come, Follow Me'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'completion only vibrates and changes progress after durable save',
    (tester) async {
      final calls = haptics();
      final prefs = await mount(tester, reduced: true);
      final node = find.byKey(const ValueKey('slot-51-1'));
      await tester.ensureVisible(node);
      await tester.tap(node);
      await tester.pumpAndSettle();
      expect(find.text('MARK COMPLETE'), findsOneWidget);
      expect(calls.where((call) => call.endsWith('lightImpact')), isEmpty);
      expect(prefs.getStringList('cfm.days.v2.default'), isNull);
      final button = find.ancestor(
        of: find.text('MARK COMPLETE'),
        matching: find.byType(StudyBubble),
      );
      final motion = find.descendant(
        of: button,
        matching: find.byType(AnimatedContainer),
      );
      expect(tester.widget<AnimatedContainer>(motion).duration, Duration.zero);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        prefs.getStringList('cfm.days.v2.default')!.single,
        startsWith('51/1:'),
      );
      expect(calls.where((call) => call.endsWith('lightImpact')), hasLength(1));
      expect(
        find.byKey(const ValueKey('symbol-51-1-true-false')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'small screen, large text: settings remain usable and feedback may be disabled',
    (tester) async {
      final calls = haptics();
      final prefs = await mount(
        tester,
        width: 320,
        scale: 1.8,
        prefsData: {'study.seminary': true},
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      final scrollable = find
          .descendant(
            of: find.byType(StudySettings),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Touch feedback on'),
        150,
        scrollable: scrollable,
      );
      await tester.ensureVisible(find.text('Touch feedback on'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Touch feedback on'));
      await tester.pumpAndSettle();
      expect(prefs.getBool(StudyFeedback.preferenceKey), isFalse);
      expect(find.text('Touch feedback off'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Class schedule'),
        160,
        scrollable: scrollable,
      );
      await tester.scrollUntilVisible(
        find.text('M'),
        100,
        scrollable: scrollable,
      );
      final monday = find.ancestor(
        of: find.text('M'),
        matching: find.byType(StudyBubble),
      );
      expect(tester.getSize(monday).width, greaterThanOrEqualTo(48));
      calls.clear();
      await tester.tap(find.text('M'));
      await tester.pumpAndSettle();
      expect(calls, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
