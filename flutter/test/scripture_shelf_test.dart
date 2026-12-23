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
import 'package:woven_word/data/historical_dc_corpus.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/daily_reader.dart';
import 'package:woven_word/screens/historical_reader.dart';
import 'fake_canon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('real scripture library, historical reader and navigation', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
    final input = await tester.runAsync(() async {
      final font = FontLoader('Roboto');
      for (final style in ['Regular', 'Bold']) {
        final bytes = File('/usr/share/fonts/truetype/liberation/LiberationSans-$style.ttf');
        final fallback = File('/usr/share/fonts/truetype/dejavu/DejaVuSans${style == 'Bold' ? '-Bold' : ''}.ttf');
        if (bytes.existsSync() || fallback.existsSync()) {
          font.addFont(Future.value(ByteData.sublistView((bytes.existsSync() ? bytes : fallback).readAsBytesSync())));
        }
      }
      await font.load();
      final serif = File('/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf');
      if (serif.existsSync()) {
        final loader = FontLoader('Georgia')
          ..addFont(Future.value(ByteData.sublistView(serif.readAsBytesSync())));
        await loader.load();
      }
      await (FontLoader('AbideLora')..addFont(rootBundle.load('assets/fonts/Lora.ttf'))).load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
      final data = await BibleData.load();
      final texts = await ScriptureText.load();
      final bom = await HistoricalScripture.load();
      return (data, texts, bom);
    });
    final data = input!.$1;
    final texts = input.$2;
    final bom = input.$3;
    expect(bom.books, hasLength(15));
    expect(bom.books.fold<int>(0, (n, b) => n + b.chapters.length), 239);
    expect(bom.books.expand((b) => b.chapters).fold<int>(0, (n, c) => n + c.length), 6604);
    expect(bom.address('1 Nephi 1:1')!.$1.name, '1 Nephi');
    expect(bom.address('3 Nephi 17:20')!.$3, 20);
    expect(bom.address('1 Nephi 1:999'), isNull);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: studyTheme(dark: true),
      home: DailyHome(data: data, texts: texts, store: store, prefs: prefs),
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scriptures').last);
    await tester.pumpAndSettle();
    expect(find.text('Scripture library'), findsOneWidget);
    expect(find.text('Book of Mormon'), findsOneWidget);
    expect(find.text('Doctrine & Covenants'), findsOneWidget);
    Future<void> capture(String name) async {
      if (!const bool.fromEnvironment('CAPTURE')) return;
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('captures').createSync();
        File('captures/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        image.dispose();
      });
    }
    await capture('Scripture-Library-Actual');
    expect(find.text('39 books'), findsOneWidget);
    expect(find.text('27 books'), findsOneWidget);
    expect(find.text('15 books'), findsOneWidget);
    expect(find.text('136 sections'), findsOneWidget);
    expect(find.text('Study tools'), findsOneWidget);
    await tester.tap(find.text('New Testament').first);
    await tester.pumpAndSettle();
    expect(find.text('Matthew'), findsOneWidget);
    await capture('Scripture-Book-Browse-Actual');
    await tester.tap(find.byTooltip('Back to scripture library'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Book of Mormon'));
    await tester.tap(find.text('Book of Mormon'));
    await tester.pump();
    // The asset parser runs in a compute isolate. Wait for it without
    // inventing a fake corpus for the screenshot.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    expect(find.byType(HistoricalBomShelf), findsOneWidget);
    expect(find.text('1 Nephi'), findsOneWidget);
    await tester.tap(find.text('1 Nephi'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ActionChip, '1').first);
    await tester.pumpAndSettle();
    expect(find.byType(HistoricalChapterReader), findsOneWidget);
    expect(find.textContaining('goodly parents'), findsWidgets);
    await capture('Book-of-Mormon-Reader-Actual');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Doctrine & Covenants'));
    await tester.tap(find.text('Doctrine & Covenants'));
    await tester.pumpAndSettle();
    expect(find.text('Sections'), findsOneWidget);
    Future<void> waitForPrintedPage() async {
      // A platform image codec runs outside the fake test clock. Pump
      // real time until the actual decoded RawImage is present instead
      // of spinning pumpAndSettle against an indeterminate animation.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (tester.widgetList<RawImage>(find.byType(RawImage)).any((raw) => raw.image != null)) {
          await tester.pumpAndSettle();
          return;
        }
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
      }
      fail('Historical facsimile page did not decode');
    }
    await tester.tap(find.widgetWithText(ActionChip, '1').first);
    await tester.pumpAndSettle();
    expect(find.byType(HistoricalDcPageReader), findsOneWidget);
    expect(tester.widgetList<Text>(find.byType(Text)).any((w) => w.textSpan?.toPlainText().contains('Hearken, O ye people of my church') ?? false), isTrue);
    expect(historicalDcText.map((k,v) => MapEntry(k,v.length)), {1:39, 4:7, 89:21, 121:46, 136:42});
    await capture('Doctrine-and-Covenants-Text-Actual');
    await tester.tap(find.text('Original scan'));
    await waitForPrintedPage();
    await capture('Doctrine-and-Covenants-Actual');
    await tester.tap(find.text('Next'));
    await waitForPrintedPage();
    expect(find.text('1921 edition · printed page 2'), findsOneWidget);
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    expect(tester.widgetList<Text>(find.byType(Text)).any((w) => w.textSpan?.toPlainText().contains('Hearken, O ye people of my church') ?? false), isTrue);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.runAsync(() async { await HistoricalDcCorpus.load(); });
    await tester.tap(find.widgetWithText(ActionChip, '2').first);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Text'), findsOneWidget);
    expect(find.textContaining('Readable scan transcription'), findsOneWidget);
    expect(find.byKey(const ValueKey('dc-2-1')), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Section 3'), findsOneWidget);
    expect(find.byKey(const ValueKey('dc-3-1')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'John 3:16');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'John 3:16'));
    await tester.pumpAndSettle();
    expect(find.byType(DailyReader), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('tall scripture covers remain scrollable at compact and large-text sizes', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final data = fakeReaderData();
    final texts = fakeReaderTexts(data);
    for (final config in [(const Size(320, 640), 1.0, true),
                         (const Size(390, 844), 2.0, true),
                         (const Size(412, 892), 1.0, false)]) {
      tester.view.physicalSize = config.$1;
      await tester.pumpWidget(MaterialApp(key: UniqueKey(), theme: studyTheme(dark: config.$3),
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(config.$2)), child: child!),
        home: ScriptureShelf(data: data, texts: texts, read: (_, _, _) async {}, explore: (_, _) {}),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Doctrine & Covenants'));
      await tester.pumpAndSettle();
      expect(find.text('Doctrine & Covenants').hitTestable(), findsOneWidget);
      await tester.ensureVisible(find.text('Explore connections'));
      await tester.pumpAndSettle();
      expect(find.text('Explore connections').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

}
