import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/historical_scripture.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/strongs_lookup.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/daily_reader.dart';
import 'package:woven_word/screens/historical_reader.dart';
import 'package:woven_word/screens/notebook.dart';
import 'package:woven_word/widgets/reader_appearance.dart';
import 'package:woven_word/widgets/reader_sheet.dart';

import 'fake_canon.dart';

const captureScreens = bool.fromEnvironment('CAPTURE');

void setupPhone(WidgetTester tester) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(412, 892);
  addTearDown(tester.view.reset);
}

Future<UserDataStore> newStore() async {
  SharedPreferences.setMockInitialValues({});
  return UserDataStore.load(await SharedPreferences.getInstance());
}

Offset pointFor(WidgetTester tester, String verse, String word) {
  final editable = tester.allRenderObjects.whereType<RenderEditable>()
      .firstWhere((node) => node.text?.toPlainText().contains(verse) ?? false);
  final text = editable.text!.toPlainText();
  final index = text.indexOf(word);
  expect(index, greaterThanOrEqualTo(0));
  final rect = editable.getLocalRectForCaret(TextPosition(offset: index + word.length ~/ 2));
  return editable.localToGlobal(rect.center);
}

Future<void> loadFonts() async {
  final sans = FontLoader('Roboto');
  for (final style in ['Regular', 'Bold']) {
    final file = File('/usr/share/fonts/truetype/liberation/LiberationSans-$style.ttf');
    final fallback = File('/usr/share/fonts/truetype/dejavu/DejaVuSans${style == "Bold" ? "-Bold" : ""}.ttf');
    if (file.existsSync() || fallback.existsSync()) {
      sans.addFont(Future.value(ByteData.sublistView((file.existsSync() ? file : fallback).readAsBytesSync())));
    }
  }
  await sans.load();
  await (FontLoader('AbideLora')..addFont(rootBundle.load('assets/fonts/Lora.ttf'))).load();
  await (FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
}

Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  if (!captureScreens) return;
  await tester.pumpAndSettle();
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory('captures').createSync();
    File('captures/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('offline word index uses exact KJV tags and explicit related wording', () async {
    final lookup = StrongLookup();
    final rows = await lookup.relatedEnglish('mysteries');
    expect(rows.map((r) => r.definition.id), containsAll(['H5475', 'H7328', 'G3466']));
    expect(rows.first.definition.id, startsWith('H'));
    for (final result in rows) {
      expect(result.verse.toLowerCase(), contains(result.matchedWord));
      expect(result.reference, isNotEmpty);
      expect(result.definition.lemma, isNotEmpty);
      expect(result.definition.definition, isNotEmpty);
    }
    expect(rows.where((r) => r.definition.id.startsWith('H')).every(
      (r) => r.relatedWording && r.matchedWord == 'secret'), isTrue);
    final direct = await lookup.relatedEnglish('beginning');
    expect(direct.map((r) => r.definition.id), contains('H7225'));
    expect(direct.every((r) => !r.relatedWording), isTrue);
    expect(await lookup.relatedEnglish('mysteries of'), isEmpty);
    expect(await lookup.relatedEnglish('xyzzyzzz'), isEmpty);
  });

  testWidgets('real Book of Mormon long-press offers word study and partial highlight then tap removes',
      (tester) async {
    setupPhone(tester);
    final store = await newStore();
    await tester.runAsync(loadFonts);
    final bom = (await tester.runAsync(HistoricalScripture.load))!;
    final book = bom.books.first;
    final line = book.chapters.first.first;
    expect(line, contains('mysteries'));
    final reference = verseKey(0, 1, 1);
    final from = line.indexOf('mysteries');
    final to = from + 'mysteries'.length;
    await tester.runAsync(() => StrongLookup.shared.relatedEnglish('mysteries'));
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      debugShowCheckedModeBanner: false, theme: studyTheme(dark:true),
      home: HistoricalChapterReader(book: book, firstChapter: 1, store: store))));
    await tester.pumpAndSettle();

    await tester.longPressAt(pointFor(tester, line, 'mysteries'));
    await tester.pumpAndSettle();
    await capture(tester, key, 'Historical-Selection-110');
    expect(find.text('Word study'), findsOneWidget);
    await tester.tap(find.text('Word study'));
    await tester.pump();
    // The bundled-data isolate completes in the real async zone.
    await tester.runAsync(() async => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Original Hebrew wording unknown'), findsOneWidget);
    expect(find.textContaining('H5475'), findsOneWidget);
    expect(find.text('Job 15:8 · KJV'), findsOneWidget);
    await capture(tester, key, 'Historical-Hebrew-110');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('Original Hebrew wording unknown'), findsNothing);

    await tester.longPressAt(pointFor(tester, line, 'mysteries'));
    await tester.pumpAndSettle();
    if (find.text('Highlight').hitTestable().evaluate().isEmpty) {
      await tester.tap(find.byIcon(Icons.more_vert).hitTestable().first);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Highlight').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Highlight gold'));
    await tester.pumpAndSettle();
    final span = store.data.spansFor('default', historicalBomKey, reference).single;
    expect((span.start, span.end, span.anchor), (from, to, 'mysteries'));
    expect(store.data.spansFor('default', 'kjv', reference), isEmpty);
    await tester.tapAt(pointFor(tester, line, 'mysteries'));
    await tester.pumpAndSettle();
    expect(find.text('Remove highlight'), findsOneWidget);
    expect(find.text('Word study'), findsOneWidget);
    await capture(tester, key, 'Historical-Remove-110');
    await tester.tap(find.text('Remove highlight'));
    await tester.pumpAndSettle();
    expect((await UserDataStore.load(await SharedPreferences.getInstance())).data
        .spansFor('default', historicalBomKey, reference), isEmpty);

    // A pre-existing whole-verse highlight from the original reader remains editable.
    store.data.applySpan('default', historicalBomKey, HighlightSpan(
      verseKey: reference, start: 0, end: -1, anchor: line, color: HlColor.blue));
    await store.save();
    await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: HistoricalChapterReader(
      book: book, firstChapter: 1, store: store)));
    await tester.pumpAndSettle();
    await tester.tapAt(pointFor(tester, line, 'mysteries'));
    await tester.pumpAndSettle();
    expect(find.text('Remove highlight'), findsOneWidget);
    await tester.tap(find.text('Remove highlight'));
    await tester.pumpAndSettle();
    expect(store.data.spansFor('default', historicalBomKey, reference), isEmpty);
    expect(tester.takeException(), isNull);
  });

  for (final palette in [ReadingPalette.light, ReadingPalette.paper]) {
    testWidgets('Historical word and mark sheets follow ${palette.name} palette', (tester) async {
      setupPhone(tester);
      final store = await newStore();
      await (await SharedPreferences.getInstance()).setString(
        ReaderAppearance.paletteKey, palette.name);
      await tester.runAsync(loadFonts);
      final bom = (await tester.runAsync(HistoricalScripture.load))!;
      final book = bom.books.first;
      final line = book.chapters.first.first;
      await tester.runAsync(() => StrongLookup.shared.relatedEnglish('mysteries'));
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
        debugShowCheckedModeBanner: false, theme: studyTheme(dark: true),
        home: HistoricalChapterReader(book: book, firstChapter: 1, store: store))));
      await tester.pumpAndSettle();
      await tester.tapAt(pointFor(tester, line, 'mysteries'));
      await tester.pump();
      await tester.runAsync(() async => Future<void>.delayed(const Duration(seconds: 1)));
      await tester.pumpAndSettle();
      final heading = find.byType(ReaderSheetHeading);
      expect(heading, findsOneWidget);
      final theme = Theme.of(tester.element(heading));
      expect(theme.brightness, Brightness.light);
      expect(theme.colorScheme.surface, palette == ReadingPalette.paper
        ? const Color(0xfff6eedb) : const Color(0xfffbfcff));
      expect(find.textContaining('H5475'), findsOneWidget);
      await capture(tester, key, 'Historical-Hebrew-110-${palette.name}');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.longPressAt(pointFor(tester, line, 'mysteries'));
      await tester.pumpAndSettle();
      if (find.text('Highlight').hitTestable().evaluate().isEmpty) {
        await tester.tap(find.byIcon(Icons.more_vert).hitTestable().first);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Highlight').hitTestable());
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(heading)).colorScheme.surface,
        theme.colorScheme.surface);
      await capture(tester, key, 'Historical-Highlight-110-${palette.name}');
      await tester.tap(find.byTooltip('Highlight gold'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Bible tap partial saved highlight removes just that range, keeps notes and other marks',
      (tester) async {
    setupPhone(tester);
    final store = await newStore();
    final data = (await tester.runAsync(BibleData.load))!;
    final texts = (await tester.runAsync(ScriptureText.load))!;
    final line = texts.verseText(WwTranslation.kjv, data, 0, 1);
    final reference = verseKey(0, 1, 1);
    HighlightSpan mark(String word, HlColor color) => HighlightSpan(verseKey: reference,
      start: line.indexOf(word), end: line.indexOf(word) + word.length, anchor: word, color: color);
    final first = mark('beginning', HlColor.gold);
    final second = mark('created', HlColor.blue);
    store.data.applySpan('default', 'kjv', first, verseText: line);
    store.data.applySpan('default', 'kjv', second, verseText: line);
    final noteKey = quoteKey('kjv', first);
    store.data.profiles['default']!.quotes[noteKey] = 'Keep my note';
    await store.save();
    await tester.pumpWidget(MaterialApp(theme: studyTheme(dark: true),
      home: DailyReader(data: data, texts: texts, store: store, chapter: 0, first: 1, last: 1, links: (_, _) {})));
    await tester.pumpAndSettle();
    await tester.tapAt(pointFor(tester, line, 'beginning'));
    await tester.pumpAndSettle();
    expect(find.text('Remove highlight'), findsOneWidget);
    expect(find.text('Edit highlight note'), findsOneWidget);
    await tester.ensureVisible(find.text('Remove highlight'));
    await tester.tap(find.text('Remove highlight'));
    await tester.pumpAndSettle();
    final restored = (await UserDataStore.load(await SharedPreferences.getInstance())).data;
    expect(restored.spansFor('default', 'kjv', reference), [second]);
    expect(restored.profiles['default']!.quotes[noteKey], 'Keep my note');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Notebook confirms delete, decrements only highlight count and retains attached note after reload',
      (tester) async {
    setupPhone(tester);
    final store = await newStore();
    final reference = verseKey(3, 1, 2);
    final first = HighlightSpan(verseKey: reference, start: 0, end: 10,
      anchor: 'sum of all', color: HlColor.gold);
    final second = HighlightSpan(verseKey: reference, start: 12, end: 20,
      anchor: 'families', color: HlColor.blue);
    store.data.applySpan('default', 'kjv', first);
    store.data.applySpan('default', 'kjv', second);
    final noteKey = quoteKey('kjv', first);
    store.data.profiles['default']!.quotes[noteKey] = 'Retain this observation';
    await store.save();
    final prefs = await SharedPreferences.getInstance();
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(theme: studyTheme(dark: true),
      home: StudyNotebook(bible: fakeReaderData(), store: store, prefs: prefs))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Highlights 2'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Remove highlight').first);
    await tester.tap(find.byTooltip('Remove highlight').first);
    await tester.pumpAndSettle();
    expect(find.text('Remove highlight?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Highlights 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove highlight').first);
    await tester.pumpAndSettle();
    await capture(tester, key, 'Notebook-Remove-110');
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(find.text('Highlights 1'), findsOneWidget);
    expect(find.text('Notes 1'), findsOneWidget);
    expect(find.text('sum of all'), findsNothing);
    expect(find.text('families'), findsOneWidget);
    await tester.tap(find.text('Notes 1'));
    await tester.pumpAndSettle();
    expect(find.text('Retain this observation'), findsOneWidget);
    expect(find.text('sum of all'), findsOneWidget);
    final restored = (await UserDataStore.load(prefs)).data;
    expect(restored.spansFor('default', 'kjv', reference), [second]);
    expect(restored.profiles['default']!.quotes[noteKey], 'Retain this observation');
    expect(tester.takeException(), isNull);
  });
}
