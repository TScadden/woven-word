import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/come_follow_me.dart';
import 'package:woven_word/data/mastery_data.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/study_progress.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/study_recap_screen.dart';
import 'package:woven_word/screens/mastery_screen.dart';

void main() {
  testWidgets('premium progress actual screen captures (synthetic demo records)', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
    final data = await tester.runAsync(() async {
      final font = FontLoader('Roboto');
      for (final style in ['Regular','Bold']) {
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
    final now = DateTime(2026, 12, 22);
    final deck = masteryPassages.where((p) => p.course == MasteryCourse.old).toList();
    SharedPreferences.setMockInitialValues({
      'cfm.days.v2.demo': ['51/1:${studyDay(now)-1}', '51/2:${studyDay(now)}'],
      studyReflectionKey('demo', 51, 2): 'I want to remember the Savior’s compassion and share it this week.',
      'mastery.known.demo': deck.take(7).map((p) => p.id).toList(),
    });
    final prefs = await SharedPreferences.getInstance();
    await MasteryReview(prefs,'demo').record(deck.first, false, DateTime.now());
    final store = await UserDataStore.load(prefs);
    expect(store.data.activeProfileId, isNotEmpty);
    final key = GlobalKey();
    // Widget tests use Ahem by default. Apply the loaded platform-like
    // substitute to Material typography as well as explicitly styled text.
    // This is capture-only: Android continues to supply its real Roboto.
    final baseTheme = studyTheme(dark: true);
    final captureTheme = baseTheme.copyWith(
      textTheme: baseTheme.textTheme.apply(fontFamily: 'Roboto'),
      primaryTextTheme: baseTheme.primaryTextTheme.apply(fontFamily: 'Roboto'),
      appBarTheme: baseTheme.appBarTheme.copyWith(
        titleTextStyle: baseTheme.appBarTheme.titleTextStyle?.copyWith(fontFamily: 'Roboto'),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: baseTheme.filledButtonTheme.style?.copyWith(
          textStyle: const WidgetStatePropertyAll(TextStyle(
            fontFamily: 'Roboto', fontWeight: FontWeight.w800)),
        ),
      ),
    );
    Future<void> mount(Widget screen) async {
      await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
        debugShowCheckedModeBanner:false, theme:captureTheme,home:screen,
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
    await mount(StudyRecapScreen(bible:data!.$1,prefs:prefs,profileId:'demo',today:now));
    expect(find.text('2 / 7 active days'), findsOneWidget);
    await capture('Premium-Weekly-Recap-Actual');
    await mount(Scaffold(body: MasteryScreen(data:data.$1,texts:data.$2,prefs:prefs,profileId:'demo')));
    await tester.tap(find.text('Old Testament'));
    await tester.pumpAndSettle();
    expect(find.text('Start recommended review'), findsOneWidget);
    await capture('Premium-Mastery-Hub-Actual');
    await tester.ensureVisible(find.text('Start recommended review'));
    await tester.pumpAndSettle();
    await capture('Premium-Mastery-Review-Actual');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
