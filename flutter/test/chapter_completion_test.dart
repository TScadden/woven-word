import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/chapter_completion.dart';
import 'package:woven_word/data/historical_scripture.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/daily_reader.dart';
import 'package:woven_word/screens/historical_reader.dart';
import 'package:woven_word/widgets/chapter_completion.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BibleData bible;
  late ScriptureText texts;
  late HistoricalScripture bom;

  setUpAll(() async {
    bible = await BibleData.load();
    texts = await ScriptureText.load();
    bom = await HistoricalScripture.load();
  });

  test(
    'canonical key bounds and denominators match actual bundled editions',
    () {
      expect(
        bible.books.map((b) => b.chapters),
        orderedEquals(bibleChapterCounts),
      );
      expect(
        bom.books.map((b) => b.chapters.length),
        orderedEquals(bom1920ChapterCounts),
      );
      expect(bibleChapterCounts.take(39).reduce((a, b) => a + b), 929);
      expect(bibleChapterCounts.skip(39).reduce((a, b) => a + b), 260);
      expect(bom1920ChapterCounts.reduce((a, b) => a + b), 239);
      expect(dcCompletionKeys().length, 136);
      expect(validChapterCompletion(bibleCompletionKey(5, 24)), isTrue);
      expect(validChapterCompletion(bibleCompletionKey(5, 25)), isFalse);
      expect(validChapterCompletion('bible:b05c1'), isFalse);
      expect(validChapterCompletion(bomCompletionKey(14, 11)), isFalse);
      expect(validChapterCompletion(dcCompletionKey(137)), isFalse);
      expect(const ChapterReadingProgress(0, 929).percentage, '0%');
      expect(const ChapterReadingProgress(1, 929).percentage, '0.1%');
      expect(const ChapterReadingProgress(928, 929).percentage, '99.9%');
      expect(const ChapterReadingProgress(929, 929).percentage, '100%');
    },
  );

  test('completed chapters persist and stay isolated from profiles, notes, streaks and Mastery', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final owner = store.data.activeProfileId;
    final keys = [
      bibleCompletionKey(5, 1),
      bomCompletionKey(0, 1),
      dcCompletionKey(1),
    ];
    for (final key in keys) {
      store.data.setChapterCompleted(owner, key, true);
    }
    store.data.setChapterCompleted(owner, 'bible:b5c99', true);
    store.data.setChapterCompleted(
      'unknown-owner',
      bibleCompletionKey(5, 2),
      true,
    );
    final other = store.data.createProfile('Another learner');
    expect(store.data.completedChaptersFor(other), isEmpty);
    await store.save();
    final loaded = await UserDataStore.load(prefs);
    expect(loaded.data.completedChaptersFor(owner), keys.toSet());
    expect(loaded.data.completedChaptersFor(other), isEmpty);
    expect(
      prefs.getKeys().where(
        (k) => k.startsWith('cfm.') || k.startsWith('mastery.'),
      ),
      isEmpty,
    );
    final saved = UserDataStore.validateImport(loaded.exportJson());
    expect(saved.data?.completedChaptersFor(owner), keys.toSet());
    final raw = jsonDecode(loaded.exportJson()) as Map;
    raw['profiles'][owner]['completedChapters'] = ['dc1921:s137'];
    expect(UserDataStore.validateImport(jsonEncode(raw)).data, isNull);
    loaded.data.setChapterCompleted(owner, keys.first, false);
    await loaded.save();
    expect(
      (await UserDataStore.load(prefs)).data.completedChaptersFor(owner),
      keys.skip(1).toSet(),
    );
  });

  testWidgets(
    'actual Scripture library: mark and undo at Bible, BoM and D&C end; cover percentages persist',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 892);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = await UserDataStore.load(prefs);
      final owner = store.data.activeProfileId;
      await tester.pumpWidget(
        MaterialApp(
          theme: studyTheme(dark: true),
          home: DailyHome(
            data: bible,
            texts: texts,
            store: store,
            prefs: prefs,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        expect(finder.hitTestable(), findsOneWidget);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Scriptures').last);
      expect(find.text('0% read'), findsNWidgets(4));
      await tap(find.text('Old Testament'));
      await tap(find.text('Joshua'));
      final chapterChip = find.descendant(
        of: find.ancestor(
          of: find.text('Joshua'),
          matching: find.byType(ExpansionTile),
        ),
        matching: find.widgetWithText(ActionChip, '1'),
      );
      await tap(chapterChip);
      expect(find.byType(DailyReader), findsOneWidget);
      expect(store.data.completedChaptersFor(owner), isEmpty);
      final mark = find.byKey(const ValueKey('chapter-completion-mark'));
      await tester.scrollUntilVisible(
        mark,
        500,
        scrollable: find
            .descendant(
              of: find.byType(DailyReader),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap(mark);
      expect(find.text('Marked complete'), findsOneWidget);
      expect(
        store.data.chapterCompleted(owner, bibleCompletionKey(5, 1)),
        isTrue,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1 / 24 chapters read'), findsWidgets);
      expect(
        tester
            .widget<ChapterCompletionChip>(
              find.descendant(
                of: find.ancestor(
                  of: find.text('Joshua'),
                  matching: find.byType(ExpansionTile),
                ),
                matching: find.byWidgetPredicate(
                  (w) => w is ChapterCompletionChip && w.number == 1,
                ),
              ),
            )
            .completed,
        isTrue,
      );
      await tap(chapterChip);
      final undo = find.byKey(const ValueKey('chapter-completion-undo'));
      await tester.scrollUntilVisible(
        undo,
        500,
        scrollable: find
            .descendant(
              of: find.byType(DailyReader),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap(undo);
      expect(
        store.data.chapterCompleted(owner, bibleCompletionKey(5, 1)),
        isFalse,
      );
      await tap(mark);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Back to scripture library'));
      expect(find.text('0.1% read'), findsOneWidget);
      await tester.ensureVisible(find.text('Book of Mormon'));
      await tester.tap(find.text('Book of Mormon'));
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 700));
      });
      await tester.pumpAndSettle();
      await tap(find.text('1 Nephi'));
      await tap(find.widgetWithText(ActionChip, '1').first);
      expect(find.byType(HistoricalChapterReader), findsOneWidget);
      await tester.scrollUntilVisible(
        mark,
        600,
        scrollable: find
            .descendant(
              of: find.byType(HistoricalChapterReader),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tap(mark);
      expect(
        store.data.chapterCompleted(owner, bomCompletionKey(0, 1)),
        isTrue,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1 / 22 chapters read'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('0.4% read'), findsOneWidget);
      await tap(find.text('Doctrine & Covenants'));
      await tap(find.widgetWithText(ActionChip, '4'));
      expect(find.byType(HistoricalDcPageReader), findsOneWidget);
      await tester.scrollUntilVisible(
        mark,
        450,
        scrollable: find
            .descendant(
              of: find.byType(HistoricalDcPageReader),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(store.data.chapterCompleted(owner, dcCompletionKey(4)), isFalse);
      await tap(mark);
      expect(store.data.chapterCompleted(owner, dcCompletionKey(4)), isTrue);
      await tester.tap(find.text('Original scan'));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('chapter-completion-undo')),
        findsNothing,
      );
      expect(store.data.chapterCompleted(owner, dcCompletionKey(4)), isTrue);
      await tester.tap(find.text('Text'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(HistoricalDcSource), findsOneWidget);
      final sectionsRead = find.text('1 / 136 sections read');
      await tester.scrollUntilVisible(
        sectionsRead,
        -300,
        scrollable: find
            .descendant(
              of: find.byType(HistoricalDcSource),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(sectionsRead, findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('0.7% read'), findsOneWidget);
      expect(find.text('0.1% read'), findsOneWidget);
      expect(find.text('0.4% read'), findsOneWidget);
      expect(
        (await UserDataStore.load(prefs)).data.completedChaptersFor(owner),
        {bibleCompletionKey(5, 1), bomCompletionKey(0, 1), dcCompletionKey(4)},
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'partial daily assignment does not present a chapter completion footer',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final store = await UserDataStore.load(
        await SharedPreferences.getInstance(),
      );
      final chapter = bible.books[5].start;
      await tester.pumpWidget(
        MaterialApp(
          home: DailyReader(
            data: bible,
            texts: texts,
            store: store,
            chapter: chapter,
            first: 1,
            last: 2,
            links: (_, _) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ChapterCompletionFooter), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Read full chapter'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Read full chapter'));
      expect(find.text('Read full chapter'), findsOneWidget);
      expect(
        store.data.completedChaptersFor(store.data.activeProfileId),
        isEmpty,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
