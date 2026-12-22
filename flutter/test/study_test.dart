import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/library_search.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/tradition.dart';
import 'package:woven_word/screens/connection_explorer.dart';
import 'package:woven_word/widgets/verse_matches.dart';

void main() {
  final data = BibleData.fromJsonString('''{
    "books":[{"abbr":"John","name":"John","chapters":1,"start":0},
             {"abbr":"1John","name":"1 John","chapters":1,"start":1}],
    "chapters":[{"b":0,"c":1,"v":2},{"b":1,"c":1,"v":1}],
    "chapterArcs":[[0,1,1]],"refs":[[0,2,1,1,5]]
  }''');
  const payload = '[[["Beginning","Light"]],[["Life"]]]';
  final texts = ScriptureText.fromJsonStrings(payload, payload);

  test('references preserve verse boundaries and reject overflow', () {
    Passage? resolve(String q) => verseAddress(data, WwTradition.none, q);
    expect(resolve('1 John 1:1'), (1, 1));
    expect(resolve('JOHN1: 2'), (0, 2));
    expect(resolve('John 1:0'), isNull);
    expect(resolve('John 1:3'), isNull);
    expect(resolve('John 999999999999999999999999999999:1'), isNull);
    expect(data.verseConnections(0, 3), data.verseConnections(0, 2));
  });

  testWidgets('phrase search opens the exact match', (tester) async {
    Passage? opened;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: VerseMatches(
      data: data, texts: texts, translation: WwTranslation.kjv,
      tradition: WwTradition.none, query: 'LIGHT',
      open: (ch, v) => opened = (ch, v),
    ))));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light'));
    expect(opened, (0, 2));
  });

  testWidgets('follow a link and retrace without opening a chapter', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ConnectionExplorer(
      data: data, texts: texts, translation: WwTranslation.kjv, start: (0, 2),
    )));
    expect(tester.widget<ChoiceChip>(find.byKey(const ValueKey('connections-map-toggle'))).selected, isTrue);
    await tester.tap(find.byKey(const ValueKey('connection-node-1 John 1:1')));
    await tester.pumpAndSettle();
    expect(find.text('Life'), findsWidgets);
    expect(find.text('Why it connects'), findsOneWidget);
    await tester.tap(find.text('Explore from here'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('connection-node-John 1:2')), findsOneWidget);
    await tester.tap(find.byTooltip('Previous passage'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('connection-node-1 John 1:1')), findsOneWidget);
  });
}
