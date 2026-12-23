import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:woven_word/data/historical_scripture.dart';
import 'package:woven_word/screens/historical_reader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/strongs_lookup.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/daily_reader.dart';
import 'package:woven_word/widgets/reader_appearance.dart';

import 'fake_canon.dart';

Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
  if (!const bool.fromEnvironment('CAPTURE')) return;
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

Future<void> loadCaptureFonts() async {
  if (!const bool.fromEnvironment('CAPTURE')) return;
  final sans = FontLoader('Roboto');
  for (final weight in ['Regular', 'Bold']) {
    final file = File('/usr/share/fonts/truetype/liberation/LiberationSans-$weight.ttf');
    final fallback = File('/usr/share/fonts/truetype/dejavu/DejaVuSans${weight == "Bold" ? "-Bold" : ""}.ttf');
    sans.addFont(Future.value(ByteData.sublistView((file.existsSync() ? file : fallback).readAsBytesSync())));
  }
  await sans.load();
  final reader = FontLoader('AbideLora')..addFont(rootBundle.load('assets/fonts/Lora.ttf'));
  await reader.load();
  final icons = FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('offline lexicon maps exact occurrences to Hebrew and Greek, not altered verses', () async {
    final lookup = StrongLookup();
    const genesis = 'In the beginning God created the heaven and the earth.';
    final hebrew = await lookup.word(0, 1, 1, genesis, strongWordAt(genesis, 8)!);
    expect(hebrew.map((e) => e.id), contains('H7225'));
    expect(hebrew.first.lemma, isNotEmpty);
    expect(hebrew.first.definition, isNotEmpty);
    const john = 'For God so loved the world, that he gave his only begotten Son, that whosoever believeth in him should not perish, but have everlasting life.';
    final greek = await lookup.word(42, 3, 16, john, strongWordAt(john, 13)!);
    expect(greek.map((e) => e.id), contains('G25'));
    expect(greek.first.lemma, isNotEmpty);
    expect(await lookup.word(0, 1, 1, 'Wrong verse beginning text', 2), isEmpty);
    expect(await lookup.word(0, 1, 1, genesis, 0), isEmpty);
    expect(strongWordAt(genesis, 2), isNull);
  });

  test('bookmarks remain profile-local and persist through export/import', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final key = verseKey(0, 1, 1);
    store.data.setBookmark('default', key, true);
    final newProfile = store.data.createProfile('Other');
    expect(store.data.bookmarksFor(newProfile), isEmpty);
    await store.save();
    final reloaded = (await UserDataStore.load(prefs)).data;
    expect(reloaded.bookmarksFor('default'), {key});
    expect(reloaded.bookmarksFor(newProfile), isEmpty);
    reloaded.setBookmark('default', key, false);
    expect(reloaded.bookmarksFor('default'), isEmpty);
  });

  testWidgets('actual reader entry point saves and reopens bookmark and reading appearance', (tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final data = fakeReaderData();
    final texts = fakeReaderTexts(data);
    await tester.pumpWidget(MaterialApp(theme: studyTheme(dark: true),
      home: DailyHome(data: data, texts: texts, store: store, prefs: prefs)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scriptures').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'John 3:1');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'John 3:1'));
    await tester.pumpAndSettle();
    expect(find.byType(DailyReader), findsOneWidget);
    await tester.tap(find.text('1').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bookmark verse'));
    await tester.tap(find.text('Bookmark verse'));
    await tester.pumpAndSettle();
    expect(store.data.bookmarksFor('default'), {verseKey(42, 3, 1)});
    await tester.tap(find.byTooltip('Text size'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect((await ReaderAppearance.load()).palette, ReadingPalette.paper);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bookmarks'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'John 3:1').last);
    await tester.pumpAndSettle();
    expect(find.byType(DailyReader), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap a real Bible word opens exact concordance; compare labels and no fallback', (tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    await tester.runAsync(loadCaptureFonts);
    final data = (await tester.runAsync(BibleData.load))!;
    final texts = (await tester.runAsync(ScriptureText.load))!;
    final chapter = 0;
    final line = texts.verseText(WwTranslation.kjv, data, chapter, 1);
    await tester.runAsync(() => StrongLookup.shared.word(0, 1, 1, line, 2));
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      debugShowCheckedModeBanner: false, theme: studyTheme(dark:true),
      home: DailyHome(data: data, texts: texts, store: store, prefs: prefs))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scriptures').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Genesis 1:1');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Genesis 1:1'));
    await tester.pumpAndSettle();
    expect(find.byType(DailyReader), findsOneWidget);
    // Tap the caret box around the actual chosen word on the live text widget.
    final editable = tester.allRenderObjects.whereType<RenderEditable>().firstWhere((node) =>
      node.text?.toPlainText() == line);
    final rect = editable.getLocalRectForCaret(const TextPosition(offset: 10));
    await tester.tapAt(editable.localToGlobal(rect.center));
    await tester.pump();
    await tester.runAsync(() async => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pumpAndSettle();
    expect(find.textContaining('H7225'), findsWidgets);
    await capture(tester, key, 'Premium-Strongs-Actual');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('H7225'), findsNothing);
    expect(find.byType(DailyReader), findsOneWidget);
    await tester.tap(find.text('1').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compare translations'));
    await tester.tap(find.text('Compare translations'));
    await tester.pumpAndSettle();
    expect(find.text('KJV'), findsOneWidget);
    expect(find.text('WEB'), findsOneWidget);
    await capture(tester, key, 'Premium-Compare-Actual');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Compare translations'), findsNothing);
    expect(find.byType(DailyReader), findsOneWidget);
    await tester.tap(find.byTooltip('Text size'));
    await tester.pumpAndSettle();
    await capture(tester, key, 'Premium-Appearance-Actual');
    await tester.tap(find.text('Paper'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await capture(tester, key, 'Premium-Paper-Actual');
    await tester.tap(find.text('1').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bookmark verse'));
    await tester.tap(find.text('Bookmark verse'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Bookmarks'));
    await tester.pumpAndSettle();
    await capture(tester, key, 'Premium-Bookmarks-Actual');
    expect(tester.takeException(), isNull);
  });

  testWidgets('historical scripture bookmark and highlight remain edition scoped', (tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final historical = (await tester.runAsync(HistoricalScripture.load))!;
    await tester.pumpWidget(MaterialApp(home: HistoricalChapterReader(
      book: historical.books.first, firstChapter: 1, store: store)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Study 1 Nephi 1:1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Highlight gold'));
    await tester.pumpAndSettle();
    final reference = verseKey(0, 1, 1);
    expect(store.data.fullVerseColor('default', historicalBomKey, reference), HlColor.gold);
    expect(store.data.fullVerseColor('default', 'kjv', reference), isNull);
    await tester.tap(find.byTooltip('Study 1 Nephi 1:1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bookmark verse'));
    await tester.pumpAndSettle();
    expect(store.data.bookmarksFor('default'), {historicalBookmarkKey(historicalBomKey, reference)});
    expect(tester.takeException(), isNull);
  });

  testWidgets('historical D&C verse notes and bookmarks persist separately from the Bible and BOM', (tester) async {
    tester.view.physicalSize = const Size(412, 892);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    await tester.pumpWidget(MaterialApp(home: HistoricalDcPageReader(
      startPage: 17, label: 'Section 1', section: 1, store: store)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Study D&C 1:1'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Verse note'));
    await tester.tap(find.text('Verse note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Historical study note');
    await tester.ensureVisible(find.text('Save note'));
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Study D&C 1:1'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bookmark verse'));
    await tester.tap(find.text('Bookmark verse'));
    await tester.pumpAndSettle();
    final reference = verseKey(0, 1, 1);
    final restored = (await UserDataStore.load(prefs)).data;
    expect(restored.note('default', historicalDcKey, reference), 'Historical study note');
    expect(restored.note('default', historicalBomKey, reference), isNull);
    expect(restored.note('default', 'kjv', reference), isNull);
    expect(restored.bookmarksFor('default'), {historicalBookmarkKey(historicalDcKey, reference)});
    expect(tester.takeException(), isNull);
  });

}
