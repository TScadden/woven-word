import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/historical_scripture.dart';
import 'package:woven_word/data/historical_dc_text.dart';
import 'package:woven_word/data/mastery_data.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/mastery_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('actual Mastery navigation, modes, progress, profile isolation and captures', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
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
      return (await BibleData.load(), await ScriptureText.load(), await HistoricalScripture.load());
    });
    final data = input!.$1;
    final texts = input.$2;
    final bom = input.$3;
    expect(masteryPassages.length, 96);
    expect(masteryPassages.map((p) => p.id).toSet().length, 96);
    for (final c in MasteryCourse.values) {
      expect(masteryPassages.where((p) => p.course == c).length, 24);
    }
    expect(masteryPassages.where((p) => masteryReading(p, data, texts, bom) != null).length, 72);
    for (final ref in ['D&C 1:30', 'D&C 1:37–38', 'D&C 89:18–21', 'D&C 121:36, 41–42']) {
      final p = masteryPassages.singleWhere((p) => p.reference == ref);
      final reading = masteryReading(p, data, texts, bom)!;
      expect(reading.edition, 'Doctrine & Covenants · 1921 edition');
      if (ref == 'D&C 121:36, 41–42') {
        expect(List.generate(reading.verses.length, reading.verseNumber), [36, 41, 42]);
        expect(reading.verses, [historicalDcText[121]![35], historicalDcText[121]![40], historicalDcText[121]![41]]);
      }
    }
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final key = GlobalKey();
    Future<void> mount({bool dark = true, double scale = 1}) async {
      await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
        debugShowCheckedModeBanner: false, theme: studyTheme(dark: dark),
        builder: (_, child) => MediaQuery(
          data: MediaQueryData.fromView(tester.view).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
        home: DailyHome(data: data, texts: texts, store: store, prefs: prefs),
      )));
      await tester.pumpAndSettle();
    }
    Future<void> tapText(String label) async {
      final finder = find.text(label).last;
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }
    Future<void> capture(String label) async {
      if (!const bool.fromEnvironment('CAPTURE')) return;
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('captures').createSync();
        File('captures/$label.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    await mount();
    await tapText('Mastery');
    expect(find.text('Doctrinal mastery'), findsOneWidget);
    await tapText('New Testament');
    expect(find.text('0 / 24'), findsOneWidget);
    await capture('Mastery-Hub-Actual');

    await tapText('Memorize');
    expect(find.text('Matthew 5:14–16'), findsOneWidget);
    expect(find.textContaining('Ye are the light'), findsOneWidget);
    await capture('Mastery-Memorize-Actual');
    await tapText('Hide answer');
    expect(find.textContaining('Ye are the light'), findsNothing);
    await tapText('Reveal answer');
    expect(find.textContaining('Ye are the light'), findsOneWidget);
    await tapText('I know it');
    expect(find.text('Matthew 11:28–30'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 / 24'), findsOneWidget);
    expect(prefs.getStringList('mastery.known.${Uri.encodeComponent(store.data.activeProfileId)}'),
      contains('newTestament:Matthew 5:14–16'));

    await tapText('Quiz');
    expect(find.text('Finding rest with Christ'), findsOneWidget);
    await capture('Mastery-Quiz-Actual');
    await tapText('Matthew 11:28–30');
    expect(find.text('Correct!'), findsOneWidget);
    for (var i = 1; i < 10; i++) {
      await tapText('Next question');
      final choices = tester.widgetList<OutlinedButton>(find.byType(OutlinedButton)).toList();
      final expected = masteryPassages.where((p) => p.course == MasteryCourse.newTestament).toList()[i + 1];
      // Deliberately answer the remaining questions incorrectly.
      final wrong = choices.firstWhere((b) => (b.child as Text).data != expected.reference);
      await tester.tap(find.byWidget(wrong));
      await tester.pumpAndSettle();
      expect(find.text('Not quite. The answer is:'), findsOneWidget);
    }
    await tapText('See results');
    expect(find.text('1 / 10 correct'), findsOneWidget);
    await tapText('Back to Mastery');

    await tapText('Flashcards');
    expect(find.text('Matthew 11:28–30'), findsNothing);
    await capture('Mastery-Flashcards-Actual');
    await tapText('Flip card');
    expect(find.text('Matthew 11:28–30'), findsOneWidget);
    await tapText('I know it');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2 / 24'), findsOneWidget);

    await tapText('Doctrine & Covenants');
    await tapText('Memorize');
    expect(find.text('Reference practice · passage text not bundled'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Recreate the real Home and prove persistence then owner isolation.
    await tester.pumpWidget(const SizedBox());
    await mount();
    await tapText('Mastery');
    await tapText('New Testament');
    expect(find.text('2 / 24'), findsOneWidget);
    store.data.createProfile('Second learner');
    await tester.pumpWidget(const SizedBox());
    await mount();
    await tapText('Mastery');
    await tapText('New Testament');
    expect(find.text('0 / 24'), findsOneWidget);

    tester.view.physicalSize = const Size(360, 720);
    await mount(dark: false, scale: 1.3);
    await tester.scrollUntilVisible(find.text('Flashcards'), 160,
      scrollable: find.descendant(of: find.byType(MasteryScreen), matching: find.byType(Scrollable)));
    expect(tester.takeException(), isNull);
    await tapText('Flashcards');
    await tapText('Flip card');
    expect(tester.takeException(), isNull);
  });
}
