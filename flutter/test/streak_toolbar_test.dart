import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/come_follow_me.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/streak.dart';
import 'package:woven_word/screens/study_path.dart';

void main() {
  testWidgets('compact streak beside calendar opens original detail, CFM and Seminary',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);
    final input = await tester.runAsync(() async {
      final font = FontLoader('Roboto');
      for (final style in ['Regular', 'Bold']) {
        final file = File('/usr/share/fonts/truetype/liberation/LiberationSans-$style.ttf');
        final fallback = File('/usr/share/fonts/truetype/dejavu/DejaVuSans${style == 'Bold' ? '-Bold' : ''}.ttf');
        if (file.existsSync() || fallback.existsSync()) {
          font.addFont(Future.value(ByteData.sublistView((file.existsSync() ? file : fallback).readAsBytesSync())));
        }
      }
      await font.load();
      await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      return (await BibleData.load(), await ScriptureText.load());
    });
    final today = DateTime(2026, 12, 22);
    SharedPreferences.setMockInitialValues({
      'cfm.days.v2.preview': ['51/1:${studyDay(DateTime(2026, 12, 21))}',
        '51/2:${studyDay(today)}'],
    });
    final key = GlobalKey();
    Future<void> mount({double scale = 1}) async {
      await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: studyTheme(dark: true),
        builder: (context, child) => MediaQuery(
          data: MediaQueryData.fromView(tester.view).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        // This is the same StudyPath and NavigationBar used by DailyHome,
        // with an injected date so the actual Dec 22 screen is reproducible.
        home: Scaffold(
          body: StudyPath(key: UniqueKey(), data: input!.$1, texts: input.$2,
            profileId: 'preview', today: today, read: (_, _, _) async {}),
          bottomNavigationBar: NavigationBar(
            backgroundColor: const Color(0xff111d24), height: 70, selectedIndex: 0,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.route_rounded), label: 'Study'),
              NavigationDestination(icon: Icon(Icons.auto_stories_rounded), label: 'Scriptures'),
              NavigationDestination(icon: Icon(Icons.school_rounded), label: 'Mastery'),
              NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
            ],
          ),
        ),
      )));
      await tester.pumpAndSettle();
    }
    Future<void> capture(String name) async {
      if (!const bool.fromEnvironment('CAPTURE')) return;
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('captures').createSync();
        File('captures/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    await mount();
    final action = find.byKey(const ValueKey('study-streak-action'));
    expect(find.text('Christmas'), findsOneWidget);
    expect(find.byTooltip('2-day streak'), findsOneWidget);
    expect(find.descendant(of: action, matching: find.text('2')), findsOneWidget);
    expect(find.descendant(of: action, matching: find.byIcon(Icons.local_fire_department_rounded)), findsOneWidget);
    expect(find.text('2-day streak'), findsNothing);
    final calendar = find.byTooltip('This week');
    final settings = find.byTooltip('Settings');
    expect(tester.getCenter(action).dx, lessThan(tester.getCenter(calendar).dx));
    expect(tester.getCenter(calendar).dx, lessThan(tester.getCenter(settings).dx));
    expect(tester.getCenter(action).dy, closeTo(tester.getCenter(calendar).dy, 1));
    expect(tester.getSize(action).height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
    await capture('Study-Compact-Streak-Actual');
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.byType(StreakScreen), findsOneWidget);
    expect(find.text('Your streak'), findsOneWidget);
    expect(find.textContaining('freezes available'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byTooltip('2-day streak'), findsOneWidget);

    tester.view.physicalSize = const Size(320, 700);
    await mount(scale: 1.3);
    expect(action.hitTestable(), findsOneWidget);
    expect(calendar.hitTestable(), findsOneWidget);
    expect(settings.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('study.seminary', true);
    await prefs.setInt('study.year', 2027);
    await mount();
    expect(find.text('Seminary'), findsOneWidget);
    expect(action.hitTestable(), findsOneWidget);
    expect(find.byTooltip('2-day streak'), findsOneWidget);
    expect(find.text('2-day streak'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });
}
