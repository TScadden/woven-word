import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:woven_word/data/historical_dc_corpus.dart';
import 'package:woven_word/screens/historical_reader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('historical corpus has all original 136 sections and OD1 offline', () async {
    final corpus = await HistoricalDcCorpus.load();
    expect(corpus.sections.length, 136);
    expect(corpus.sections.values.fold<int>(0, (sum, r) => sum + r.paragraphs.length), 3584);
    expect(corpus.sections[1]!.proofread, isTrue);
    expect(corpus.sections[2]!.proofread, isFalse);
    expect(corpus.sections[2]!.paragraphs.length, 3);
    expect(corpus.sections[88]!.paragraphs.length, 141);
    expect(corpus.sections[88]!.paragraphs[117], contains('seek learning'));
    expect(corpus.sections[107]!.paragraphs.first, contains('Melchizedek'));
    expect(corpus.sections[136]!.proofread, isTrue);
    expect(corpus.declaration.numbered, isFalse);
    expect(corpus.declaration.proofread, isTrue);
    expect(corpus.declaration.paragraphs.last, 'Salt Lake City, Utah, October 6, 1890.');
    expect(corpus.sections.values.every((r) => r.paragraphs.every((v) => v.trim().isNotEmpty)), isTrue);
  });

  testWidgets('long D&C section scrolls rapidly, swipes chapters, and keeps text toggle', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 820);
    addTearDown(tester.view.reset);
    final values = await tester.runAsync(() async {
      final data = await HistoricalDcCorpus.load();
      final index = jsonDecode(await rootBundle.loadString('assets/dc1921/index.json')) as Map;
      return (data, List<int>.from(index['sections'] as List));
    });
    final corpus = values!.$1;
    final pages = values.$2;
    await tester.pumpWidget(MaterialApp(home: HistoricalDcPageReader(
      startPage: pages[87], section: 88, label: 'Section 88',
      sectionPages: pages, corpus: Future.value(corpus),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Section 88'), findsOneWidget);
    expect(find.byKey(const ValueKey('dc-88-1')), findsOneWidget);
    final list = find.byKey(const ValueKey('historical-dc-text-88'));
    for (var i = 0; i < 6; i++) {
      await tester.fling(list, const Offset(0, -700), 3500);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    expect(find.byKey(const ValueKey('dc-88-1')), findsNothing);
    await tester.fling(list, const Offset(-260, 0), 900);
    await tester.pumpAndSettle();
    expect(find.text('Section 89'), findsOneWidget);
    expect(find.byKey(const ValueKey('dc-89-1')), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Original scan'), findsOneWidget);
    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();
    expect(find.text('Section 88'), findsOneWidget);
    expect(find.byKey(const ValueKey('dc-88-1')), findsOneWidget);
  });

  testWidgets('official declaration opens numbered-free readable text', (tester) async {
    final corpus = await tester.runAsync(HistoricalDcCorpus.load);
    await tester.pumpWidget(MaterialApp(home: HistoricalDcPageReader(
      startPage: 272, label: 'Official Declaration 1', section: 137,
      corpus: Future.value(corpus!),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Official Declaration 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('dc-137-1')), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Text'), findsOneWidget);
  });
}
