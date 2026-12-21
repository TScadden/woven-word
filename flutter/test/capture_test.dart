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
import 'package:woven_word/screens/study_path.dart';

void main() {
  testWidgets('Capture study path and actual links', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
    final input = await tester.runAsync(() async {
      final font = FontLoader('Roboto');
      for (final style in ['Regular', 'Bold']) {
        final bytes = File('/usr/share/fonts/truetype/liberation/LiberationSans-$style.ttf');
        final fallback = File('/usr/share/fonts/truetype/dejavu/DejaVuSans${style == 'Bold' ? '-Bold' : ''}.ttf');
        font.addFont(Future.value(ByteData.sublistView(
            (bytes.existsSync() ? bytes : fallback).readAsBytesSync())));
      }
      await font.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
      final data = await BibleData.load();
      final texts = await ScriptureText.load();
      return (data, texts);
    });
    SharedPreferences.setMockInitialValues({});
    final data = input!.$1;
    expect(lessons, hasLength(104));
    for (final lesson in lessons) {
      final entries = lesson.readings(data).toList();
      expect(entries.isNotEmpty || lesson.external.isNotEmpty, isTrue);
      for (final (book, first, last, _) in lesson.ranges) {
        if (book < 66) {
          expect(first, inInclusiveRange(1, data.books[book].chapters));
          expect(last, lessThanOrEqualTo(data.books[book].chapters));
        }
      }
      for (final (ch, verse) in entries) {
        expect(verse, inInclusiveRange(1, data.chapters[ch].v));
      }
    }
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      debugShowCheckedModeBanner: false,
      home: StudyPath(data: data, texts: input.$2, profileId: 'capture', today: DateTime(2026, 12, 21)),
    )));
    Future<void> save(String name) async {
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
    await tester.pumpAndSettle();
    expect(find.text('0-day streak'), findsOneWidget);
    Future<void> checkSlot(int i) async {
      await tester.tap(find.byKey(ValueKey('slot-51-$i')));
      await tester.pumpAndSettle();
      final mark = find.text('MARK COMPLETE');
      await tester.tap(mark.evaluate().isEmpty ? find.text('UNDO COMPLETION') : mark);
      await tester.pumpAndSettle();
    }
    await checkSlot(0);
    expect(find.text('1-day streak'), findsOneWidget);
    await checkSlot(1);
    expect(find.text('1-day streak'), findsOneWidget);
    await checkSlot(0);
    expect(find.text('Today complete'), findsOneWidget);
    await checkSlot(1);
    expect(find.text('0-day streak'), findsOneWidget);
    await checkSlot(0);
    await save('Reading-Path');
    await tester.tap(find.byKey(const ValueKey('slot-51-1')));
    await tester.pumpAndSettle();
    await save('Reading-Stop');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 6'), findsOneWidget);
    final firstNew = find.byKey(const ValueKey('slot-52-0'));
    await tester.scrollUntilVisible(firstNew, 280,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 300));
    await tester.pumpAndSettle();
    await save('Cross-Year-Path');
    await tester.ensureVisible(firstNew);
    await tester.pumpAndSettle();
    await tester.tap(firstNew);
    await tester.pumpAndSettle();
    await tester.tap(find.text('MARK COMPLETE'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsWidgets);
    await tester.tap(find.byTooltip('This week'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 6'), findsOneWidget);
    await tester.tap(find.byTooltip('Next week'));
    await tester.pumpAndSettle();
    expect(find.text('Matthew 1; Luke 1'), findsWidgets);
    expect(find.text('1 / 2'), findsWidgets);
    await save('New-Testament-Path');
    await tester.ensureVisible(find.text('Luke 1:37 · KJV'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luke 1:37 · KJV'));
    await tester.pumpAndSettle();
    expect(find.text('Connections'), findsOneWidget);
    await save('Weekly-Connections');
    Future<void> reopen(String profile, int day) async {
      await tester.pumpWidget(MaterialApp(
        home: StudyPath(key: UniqueKey(), data: data, texts: input.$2,
            profileId: profile, today: DateTime(2026, 12, day)),
      ));
      await tester.pumpAndSettle();
    }
    await reopen('other', 21);
    expect(find.text('0-day streak'), findsOneWidget);
    await reopen('capture', 22);
    expect(find.text('1-day streak'), findsOneWidget);
    expect(find.text('Check a reading'), findsOneWidget);
    await checkSlot(1);
    expect(find.text('2-day streak'), findsOneWidget);
    await reopen('capture', 24);
    expect(find.text('0-day streak'), findsOneWidget);
  }, skip: !const bool.fromEnvironment('CAPTURE'));
}
