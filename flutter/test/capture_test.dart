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
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/notebook.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/study_settings.dart';
import 'package:woven_word/screens/daily_reader.dart';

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
      final serif = FontLoader('Georgia')
        ..addFont(Future.value(ByteData.sublistView(
            File('/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf').readAsBytesSync())));
      await serif.load();
      await (FontLoader('AbideLora')..addFont(rootBundle.load('assets/fonts/Lora.ttf'))).load();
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
    expect(find.byTooltip('0-day streak'), findsOneWidget);
    Future<void> checkSlot(int i) async {
      await tester.tap(find.byKey(ValueKey('slot-51-$i')));
      await tester.pumpAndSettle();
      final mark = find.text('MARK COMPLETE');
      await tester.tap(mark.evaluate().isEmpty ? find.text('UNDO COMPLETION') : mark);
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('slot-51-0')), findsNothing);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('slot-51-0')), findsNothing);
    await tester.tap(find.byTooltip('Previous day'));
    await tester.pumpAndSettle();
    await checkSlot(0);
    expect(find.byTooltip('1-day streak'), findsOneWidget);
    await checkSlot(1);
    expect(find.byTooltip('1-day streak'), findsOneWidget);
    await checkSlot(0);
    expect(tester.widgetList<Semantics>(find.byType(Semantics)).any((s) =>
      s.properties.label == '1-day streak, Today complete'), isTrue);
    await checkSlot(1);
    expect(find.byTooltip('0-day streak'), findsOneWidget);
    await checkSlot(0);
    await tester.tap(find.byTooltip('Next day'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('slot-51-0')), findsNothing);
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
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byTooltip('Next day'));
      await tester.pumpAndSettle();
    }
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
    expect(find.byTooltip('0-day streak'), findsOneWidget);
    await reopen('capture', 22);
    expect(find.byTooltip('1-day streak'), findsOneWidget);
    expect(tester.widgetList<Semantics>(find.byType(Semantics)).any((s) =>
      s.properties.label == '1-day streak, Finish a day'), isTrue);
    await checkSlot(2);
    expect(find.byTooltip('2-day streak'), findsOneWidget);
    await reopen('capture', 24);
    expect(find.byTooltip('0-day streak'), findsOneWidget);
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
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final user = store.data;
    final id = user.activeProfileId;
    user.renameProfile(id, 'Tyson');
    void mark(int book, int chapter, int verse, String text, HlColor color, String note) {
      final span = HighlightSpan(verseKey: verseKey(book, chapter, verse), start: 0,
          end: text.length, anchor: text, color: color);
      user.applySpan(id, 'kjv', span);
      if (note.isNotEmpty) user.profiles[id]!.quotes[quoteKey('kjv', span)] = note;
    }
    mark(41, 1, 37, 'For with God nothing shall be impossible.', HlColor.gold,
        'What helped Mary trust God before she knew how it would happen?');
    mark(18, 23, 1, 'The LORD is my shepherd', HlColor.green, '');
    user.setNote(id, 'kjv', verseKey(42, 3, 16), 'Compare this with 1 John 4:9 on Sunday.');
    await store.save();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      key: UniqueKey(), debugShowCheckedModeBanner: false, theme: studyTheme(),
      home: StudyNotebook(bible: data, store: store, prefs: prefs),
    )));
    await tester.pumpAndSettle();
    await save('Study-Notebook');
    await tester.tap(find.text('+ Add note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Compare the shepherd imagery in John 10.');
    await save('Highlight-Note');
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect((await UserDataStore.load(prefs)).data.profiles[id]!.quotes, hasLength(2));
    await tester.enterText(find.byType(TextField), 'shepherd');
    await tester.pumpAndSettle();
    expect(find.text('The LORD is my shepherd'), findsOneWidget);
    expect(find.text('For with God nothing shall be impossible.'), findsNothing);
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      key: UniqueKey(), debugShowCheckedModeBanner: false, theme: studyTheme(),
      home: const StudySplash(),
    )));
    await save('Study-Splash');
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      key: UniqueKey(), debugShowCheckedModeBanner: false, theme: studyTheme(),
      home: DailyReader(data: data, texts: input.$2, store: store,
          chapter: data.books[41].start, first: 35, last: 39, links: (_, _) {}),
    )));
    await save('Daily-Reader');
    await tester.tap(find.byTooltip('Verse 37 notes'));
    await tester.pumpAndSettle();
    expect(find.text('What helped Mary trust God before she knew how it would happen?'), findsOneWidget);
    await tester.tapAt(const Offset(24, 25));
    await tester.pumpAndSettle();
    await tester.tap(find.text('36'));
    await tester.pumpAndSettle();
    await save('Mark-Passage');
    await tester.tap(find.text('Highlight and add note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Look up Elisabeth next Sunday.');
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect((await UserDataStore.load(prefs)).data.profiles[id]!.quotes, hasLength(3));
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      key: UniqueKey(), debugShowCheckedModeBanner: false, theme: studyTheme(),
      home: DailyHome(data: data, texts: input.$2, store: store, prefs: prefs),
    )));
    await tester.pumpAndSettle();
    expect(find.text('Come, Follow Me'), findsOneWidget);
    await save('Study-Home');
    await tester.tap(find.text('Scriptures'));
    await tester.pumpAndSettle();
    await save('Scripture-Shelf');
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Study notebook'), findsOneWidget);
    await save('My-Profile');
    await tester.pumpWidget(RepaintBoundary(key: key, child: ValueListenableBuilder<bool>(
      valueListenable: darkStudy, builder: (_, dark, child) => MaterialApp(
        debugShowCheckedModeBanner: false, theme: studyTheme(dark: dark),
        home: DailyHome(data: data, texts: input.$2, store: store, prefs: prefs),
      ))));
    await tester.pumpAndSettle();
    await save('Dark-Study');
    await tester.tap(find.byIcon(Icons.ac_unit).first);
    await tester.pumpAndSettle();
    await save('Freezes');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await save('Bubbles-Dark');
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('study.dark'), false);
    await save('Bubbles-Light');
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('study.dark'), true);
    await tester.tap(find.text('2027'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seminary mode'));
    await tester.pumpAndSettle();
    await save('Settings');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Seminary'), findsOneWidget);
    await save('Seminary');
    await tester.tap(find.byKey(const ValueKey('slot-2027-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MARK COMPLETE'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 159 lessons'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: !const bool.fromEnvironment('CAPTURE'));
}
