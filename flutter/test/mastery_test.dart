import 'dart:io';
import 'dart:math';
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

  test('session shuffle preserves all cards, prioritizes unfamiliar practice, and varies quiz order', () {
    final deck = masteryPassages.where((p) => p.course == MasteryCourse.old).toList();
    final known = deck.take(4).map((p) => p.id).toSet();
    final quizA = shuffledMasteryDeck(deck, known, MasteryMode.quiz, random: Random(1));
    final quizB = shuffledMasteryDeck(deck, known, MasteryMode.quiz, random: Random(2));
    expect(quizA.map((p) => p.id).toSet(), deck.map((p) => p.id).toSet());
    expect(quizA, isNot(orderedEquals(quizB)));
    expect(quizA, isNot(orderedEquals(deck)));
    for (final mode in [MasteryMode.memorize, MasteryMode.flashcards]) {
      final cards = shuffledMasteryDeck(deck, known, mode, random: Random(3));
      expect(cards.length, 24);
      expect(cards.map((p) => p.id).toSet().length, 24);
      expect(cards.take(20).every((p) => !known.contains(p.id)), isTrue);
      expect(cards.skip(20).every((p) => known.contains(p.id)), isTrue);
    }
  });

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
    expect(masteryPassages.where((p) => masteryReading(p, data, texts, bom) != null).length, 96);
    final moses = masteryReading(masteryPassages.singleWhere(
      (p) => p.reference == 'Moses 1:39'), data, texts, bom)!;
    expect(moses.edition, 'Pearl of Great Price · 1902 edition');
    expect(moses.verseNumber(0), 39);
    expect(moses.verses.single, contains('immortality and eternal life of man.'));
    for (final p in masteryPassages) {
      final reading = masteryReading(p, data, texts, bom)!;
      expect(reading.verses.every((v) => v.trim().isNotEmpty), isTrue,
        reason: p.reference);
      if (p.reference == 'D&C 121:36, 41–42') continue;
      final match = RegExp(r':(\d+)(?:[–-](\d+))?$').firstMatch(p.reference)!;
      final first = int.parse(match.group(1)!);
      final last = int.parse(match.group(2) ?? match.group(1)!);
      expect(reading.verseNumber(0), first);
      expect(reading.verses.length, last - first + 1, reason: p.reference);
    }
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
      await tester.pumpAndSettle();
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

    List<MasteryPassage> cards() => tester.widget<MasterySession>(
      find.byType(MasterySession)).cards;
    String verse(MasteryPassage p) {
      final reading = masteryReading(p, data, texts, bom)!;
      return '${reading.verseNumber(0)}  ${reading.verses.first}';
    }

    await tapText('Memorize');
    final firstCard = cards().first;
    final nextCard = cards()[1];
    expect(find.text(firstCard.reference), findsOneWidget);
    expect(find.text(verse(firstCard)), findsNothing);
    expect(find.text('I know it'), findsNothing);
    await capture('Mastery-Memorize-Actual');
    await tapText('Reveal answer');
    expect(find.text(verse(firstCard)), findsOneWidget);
    await capture('Mastery-Memorize-Revealed-Actual');
    await tapText('Hide answer');
    expect(find.text(verse(firstCard)), findsNothing);
    await tapText('Reveal answer');
    expect(find.text(verse(firstCard)), findsOneWidget);
    await tapText('I know it');
    expect(find.text(nextCard.reference), findsOneWidget);
    expect(find.text(verse(nextCard)), findsNothing);
    expect(find.text('Reveal answer'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('1 / 24'), findsOneWidget);
    expect(prefs.getStringList('mastery.known.${Uri.encodeComponent(store.data.activeProfileId)}'),
      contains(firstCard.id));

    await tapText('Quiz');
    final questions = cards();
    expect(find.text(questions.first.topic), findsOneWidget);
    expect(find.text(verse(questions.first)), findsNothing);
    await capture('Mastery-Quiz-Actual');
    await tapText(questions.first.reference);
    expect(find.text('Correct!'), findsOneWidget);
    expect(find.text(verse(questions.first)), findsOneWidget);
    for (var i = 1; i < 10; i++) {
      await tapText('Next question');
      final choices = tester.widgetList<OutlinedButton>(find.byType(OutlinedButton)).toList();
      final wrong = choices.firstWhere((b) => (b.child as Text).data != questions[i].reference);
      await tester.ensureVisible(find.byWidget(wrong));
      await tester.pumpAndSettle();
      await tester.tap(find.byWidget(wrong));
      await tester.pumpAndSettle();
      expect(find.text('Not quite. The answer is:'), findsOneWidget);
    }
    await tapText('See results');
    expect(find.text('1 / 10 correct'), findsOneWidget);
    await tapText('Back to Mastery');

    await tapText('Flashcards');
    final flash = cards().first;
    expect(find.text(flash.reference), findsNothing);
    await capture('Mastery-Flashcards-Actual');
    await tapText('Flip card');
    expect(find.text(flash.reference), findsOneWidget);
    expect(find.text(verse(flash)), findsOneWidget);
    await capture('Mastery-Flashcards-Back-Actual');
    await tapText('I know it');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2 / 24'), findsOneWidget);

    await tapText('Doctrine & Covenants');
    await tapText('Memorize');
    final dc = cards().first;
    expect(find.text(verse(dc)), findsNothing);
    await tapText('Reveal answer');
    expect(find.text(verse(dc)), findsOneWidget);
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

    // Reproduce the reported first Moses card directly: real verse is hidden
    // initially, then revealed offline with the historical edition label.
    final mosesCard = masteryPassages.singleWhere((p) => p.reference == 'Moses 1:39');
    final nextMoses = masteryPassages.singleWhere((p) => p.reference == 'Moses 7:18');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      theme: studyTheme(dark: true),
      home: MasterySession(mode: MasteryMode.memorize, cards: [mosesCard, nextMoses],
        data: data, texts: texts, onGrade: (_, _) async {}),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Moses 1:39'), findsOneWidget);
    expect(find.text(verse(mosesCard)), findsNothing);
    await capture('Mastery-Moses-Hidden-Actual');
    await tapText('Reveal answer');
    expect(find.text(verse(mosesCard)), findsOneWidget);
    expect(find.text('Pearl of Great Price · 1902 edition'), findsOneWidget);
    await capture('Mastery-Moses-Revealed-Actual');
    await tapText('I know it');
    expect(find.text('Moses 7:18'), findsOneWidget);
    expect(find.text(verse(nextMoses)), findsNothing);
  });

  testWidgets('Flashcards rotate real faces, gate grading, scroll long answers, and respect reduced motion',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    try {
    final input = await tester.runAsync(() async =>
      (await BibleData.load(), await ScriptureText.load()));
    final data = input!.$1;
    final texts = input.$2;
    final long = masteryPassages.singleWhere(
      (p) => p.reference == 'Joseph Smith—History 1:15–20');
    final next = masteryPassages.singleWhere((p) => p.reference == 'D&C 1:30');
    final reading = masteryReading(long, data, texts, null)!;
    final firstVerse = '${reading.verseNumber(0)}  ${reading.verses.first}';
    final grades = <(String, bool)>[];
    const rotationKey = ValueKey('mastery.flashcard.rotation');
    const tapKey = ValueKey('mastery.flashcard.tap');
    const scrollKey = ValueKey('mastery.flashcard.face-scroll');

    Future<void> mount({bool reducedMotion = false}) async {
      await tester.pumpWidget(MaterialApp(
        theme: studyTheme(dark: true),
        builder: (_, child) => MediaQuery(
          data: MediaQueryData.fromView(tester.view).copyWith(
            textScaler: const TextScaler.linear(1.3),
            disableAnimations: reducedMotion),
          child: child!),
        home: MasterySession(mode: MasteryMode.flashcards, cards: [long, next],
          data: data, texts: texts,
          onGrade: (p, known) async { grades.add((p.id, known)); }),
      ));
      await tester.pumpAndSettle();
    }
    double cosine() => tester.widget<Transform>(find.byKey(rotationKey))
      .transform.entry(0, 0);
    double perspective() => tester.widget<Transform>(find.byKey(rotationKey))
      .transform.entry(3, 2);

    await mount();
    expect(find.text(long.topic), findsOneWidget);
    expect(find.text(long.reference), findsNothing);
    expect(find.text(firstVerse), findsNothing);
    expect(find.text('I know it'), findsNothing);
    expect(tester.getSemantics(find.byKey(tapKey)).getSemanticsData()
      .hasAction(ui.SemanticsAction.tap), isTrue);
    expect(tester.widget<Semantics>(find.byKey(tapKey)).properties.label,
      'Flashcard front');
    expect(cosine(), closeTo(1, 0.001));
    expect(perspective(), greaterThan(0));
    // Walk the exported semantics tree, rather than matching a render object's
    // cached semantics annotation after ExcludeSemantics detached it.
    var semanticsRoot = tester.getSemantics(find.byKey(tapKey));
    while (semanticsRoot.parent != null) {
      semanticsRoot = semanticsRoot.parent!;
    }
    expect(semanticsRoot.toStringDeep(), contains('Flashcard front'));

    // Tap the card itself and observe two sides of the edge-on point.
    await tester.tap(find.byKey(tapKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(cosine(), allOf(greaterThan(0), lessThan(0.999)));
    expect(find.text(long.topic), findsOneWidget);
    expect(find.text(long.reference), findsNothing);
    expect(find.text('I know it'), findsNothing);
    final exclusion = tester.widget<ExcludeSemantics>(find.ancestor(
      of: find.byKey(tapKey), matching: find.byType(ExcludeSemantics)).first);
    expect(exclusion.excluding, isTrue);
    final movingFace = tester.widget<Semantics>(find.byKey(tapKey)).properties;
    expect(movingFace.label, isNull);
    expect(movingFace.onTap, isNull);
    expect(semanticsRoot.toStringDeep(), isNot(contains('Flashcard front')));
    expect(semanticsRoot.toStringDeep(), isNot(contains('Flashcard back')));
    await tester.pump(const Duration(milliseconds: 80));
    expect(cosine().abs(), lessThan(0.15));
    await tester.pump(const Duration(milliseconds: 80));
    expect(cosine(), allOf(greaterThan(0), lessThan(0.999)));
    expect(find.text(long.topic), findsNothing);
    expect(find.text(long.reference), findsOneWidget);
    expect(find.text(firstVerse), findsOneWidget);
    expect(find.text('I know it'), findsNothing);
    await tester.pumpAndSettle();
    expect(cosine(), closeTo(1, 0.001));
    expect(tester.widget<Semantics>(find.byKey(tapKey)).properties.label,
      'Flashcard back');
    expect(semanticsRoot.toStringDeep(), contains('Flashcard back'));
    expect(find.text('I know it'), findsOneWidget);
    expect(find.text('Flip back'), findsOneWidget);
    expect(grades, isEmpty);

    // Long real passage scrolls inside the stable card at a larger font.
    final scroll = find.descendant(of: find.byKey(scrollKey),
      matching: find.byType(Scrollable));
    final position = tester.state<ScrollableState>(scroll).position;
    expect(position.maxScrollExtent, greaterThan(0));
    await tester.drag(find.byKey(scrollKey), const Offset(0, -180));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    expect(tester.takeException(), isNull);

    // Flip back with the accessible button, then return to the answer.
    await tester.ensureVisible(find.text('Flip back'));
    await tester.tap(find.text('Flip back'));
    await tester.pumpAndSettle();
    expect(find.text(firstVerse), findsNothing);
    expect(find.text(long.reference), findsNothing);
    expect(find.text(long.topic), findsOneWidget);
    expect(find.text('I know it'), findsNothing);
    await tester.ensureVisible(find.text('Flip card'));
    await tester.tap(find.text('Flip card'));
    await tester.pumpAndSettle();
    expect(find.text(firstVerse), findsOneWidget);
    await tester.ensureVisible(find.text('I know it'));
    await tester.tap(find.text('I know it'));
    await tester.pumpAndSettle();
    expect(grades, [(long.id, true)]);
    expect(find.text(next.topic), findsOneWidget);
    expect(find.text(next.reference), findsNothing);
    expect(find.text('I know it'), findsNothing);
    expect(cosine(), closeTo(1, 0.001));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await mount(reducedMotion: true);
    await tester.tap(find.text('Flip card'));
    await tester.pump();
    expect(cosine(), closeTo(1, 0.001));
    expect(find.text(long.reference), findsOneWidget);
    expect(find.text('I know it'), findsOneWidget);
    await tester.tap(find.text('Flip back'));
    await tester.pump();
    expect(find.text(long.reference), findsNothing);
    expect(find.text('I know it'), findsNothing);
    expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });
}
