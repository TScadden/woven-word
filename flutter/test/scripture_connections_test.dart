import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/historical_scripture.dart';
import 'package:woven_word/data/scripture_connections.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/screens/connection_explorer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final data = BibleData.fromJsonString('''{
    "books":[{"abbr":"Zeph","name":"Zephaniah","chapters":3,"start":0}],
    "chapters":[{"b":0,"c":1,"v":1},{"b":0,"c":2,"v":1},{"b":0,"c":3,"v":17}],
    "chapterArcs":[],"refs":[]
  }''');
  // Data fixture for geometry and state tests; real passages and data are
  // verified and mounted independently below.
  final payload = '[[["a"],["b"],[${List.filled(17, '"verse"').join(',')}]]]';
  final texts = ScriptureText.fromJsonStrings(payload, payload);

  test('curated historical text exactly matches the bundled 1920 edition', () async {
    final bom = await HistoricalScripture.load();
    for (final entry in connectionBomExcerpts.entries) {
      final address = bom.address(entry.key)!;
      expect(entry.value.single, address.$1.chapters[address.$2 - 1][address.$3 - 1]);
    }
  });

  testWidgets('default map shows accurate historical nodes and source labels on a compact phone',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: ConnectionExplorer(
        data: data, texts: texts, translation: WwTranslation.kjv,
        start: (2, 17),
      ),
    )));
    expect(tester.widget<ChoiceChip>(find.byKey(const ValueKey('connections-map-toggle'))).selected, isTrue);
    expect(find.byKey(const ValueKey('connection-map-edges')), findsOneWidget);
    expect(find.byKey(const ValueKey('connection-node-3 Nephi 17:20')), findsOneWidget);
    await tester.tap(find.text('Book of Mormon').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('connection-node-D&C 18:15–16')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('connection-node-3 Nephi 17:20')));
    await tester.pumpAndSettle();
    expect(find.text('Why it connects'), findsOneWidget);
    expect(find.text('Thematic study link'), findsOneWidget);
    expect(find.textContaining('1920'), findsWidgets);
    await tester.ensureVisible(find.text('Explore from here'));
    await tester.tap(find.text('Explore from here'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('connection-node-Zephaniah 3:17')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('connection-node-D&C 18:15–16')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('connections-list-toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('connection-map-edges')), findsNothing);
    await tester.scrollUntilVisible(find.text('D&C 18:15–16'), 250);
    expect(find.text('D&C 18:15–16').hitTestable(), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      builder: (context, child) => MediaQuery(
        data: MediaQueryData.fromView(tester.view).copyWith(textScaler: TextScaler.linear(1.7)),
        child: child!,
      ),
      home: ConnectionExplorer(
        data: data, texts: texts, translation: WwTranslation.kjv, start: (2, 17),
      ),
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('real Zephaniah graph and all four thematic passages render and recenter',
      (tester) async {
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
    final real = input!.$1;
    final realTexts = input.$2;
    final ch = real.books.singleWhere((b) => b.name == 'Zephaniah').start + 2;
    final catalog = ScriptureConnectionCatalog(real, realTexts, WwTranslation.kjv);
    final links = catalog.linksFrom(catalog.bible(ch, 17));
    expect(links.take(4).map((l) => l.target.reference),
      ['Luke 15:7', '3 Nephi 17:20', 'Isaiah 62:5', 'D&C 18:15–16']);
    expect(links.map((l) => l.target.reference).toSet().length, links.length);
    expect(links.any((l) => l.source.contains('OpenBible.info')), isTrue);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: ConnectionExplorer(data: real, texts: realTexts, translation: WwTranslation.kjv, start: (ch,17)),
    )));
    await tester.pumpAndSettle();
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
    await capture('Connections-Map-Actual');
    for (final link in links.take(4)) {
      expect(find.byKey(ValueKey('connection-node-${link.target.reference}')), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('connection-node-Luke 15:7')));
    await tester.pumpAndSettle();
    expect(find.text('Why it connects'), findsOneWidget);
    await capture('Connections-Details-Actual');
    await tester.ensureVisible(find.text('Explore from here'));
    await tester.tap(find.text('Explore from here'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('connection-node-Zephaniah 3:17')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
