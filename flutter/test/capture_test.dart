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
    for (final (w, lesson) in lessons.indexed) {
      final plan = dailyPlan(data, w);
      expect(plan, hasLength(7));
      expect(plan.last, isEmpty);
      final parts = plan.expand((day) => day).toList();
      expect(parts.where((p) => p.url != null).map((p) => p.url),
          orderedEquals(lesson.external.map((e) => e.$2)));
      if (!const {0, 13, 51, 64, 103}.contains(w)) {
        expect([
          for (final p in parts.where((p) => p.chapter != null))
            for (var v = p.first; v <= p.last; v++) (p.chapter!, v),
        ], orderedEquals([
          for (final (ch, _) in lesson.readings(data))
            for (var v = 1; v <= data.chapters[ch].v; v++) (ch, v),
        ]));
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
    await save('Daily-Path');
    await tester.tap(find.byKey(const ValueKey('slot-51-1')));
    await tester.pumpAndSettle();
    await save('Monday-Study');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 7'), findsWidgets);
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
    expect(find.text('1 / 7'), findsWidgets);
    await tester.tap(find.byTooltip('This week'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 7'), findsWidgets);
    await tester.tap(find.byTooltip('Next week'));
    await tester.pumpAndSettle();
    expect(find.text('Matthew 1; Luke 1'), findsWidgets);
    expect(find.text('1 / 7'), findsWidgets);
    await save('January-Days');
    await tester.scrollUntilVisible(find.text('Luke 1:37 · KJV'), 200,
        scrollable: find.byType(Scrollable).first);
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
    expect(find.text('Finish a day'), findsOneWidget);
    await checkSlot(1);
    expect(find.text('2-day streak'), findsOneWidget);
    await reopen('capture', 24);
    expect(find.text('0-day streak'), findsOneWidget);
    Future<void> showDay(int date) async {
      await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
        debugShowCheckedModeBanner: false,
        home: StudyPath(key: UniqueKey(), data: data, texts: input.$2,
            profileId: 'handoff', today: DateTime(2026, 12, date)),
      )));
      await tester.pumpAndSettle();
    }
    await showDay(26);
    final saturday = find.byKey(const ValueKey('slot-51-6'));
    await tester.scrollUntilVisible(saturday, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(saturday);
    await tester.pumpAndSettle();
    await save('Saturday-Review');
    await tester.tap(find.text('Add discussion note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'What does Isaiah 61:1 teach us about Jesus?');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await showDay(27);
    expect(find.text('What does Isaiah 61:1 teach us about Jesus?'), findsOneWidget);
    expect(find.byKey(const ValueKey('slot-52-0')).hitTestable(), findsOneWidget);
    await save('Sunday-Handoff');
    await tester.tap(find.byKey(const ValueKey('slot-52-0')));
    await tester.pumpAndSettle();
    expect(find.text('At church · Christmas'), findsOneWidget);
    await save('Sunday-Study');
  }, skip: !const bool.fromEnvironment('CAPTURE'));
}
