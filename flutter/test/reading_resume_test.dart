import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/chapter_completion.dart';
import 'package:woven_word/data/reading_place.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/daily_reader.dart';
import 'package:woven_word/screens/historical_reader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BibleData bible;
  late ScriptureText texts;
  setUpAll(() async {
    bible = await BibleData.load();
    texts = await ScriptureText.load();
  });

  test(
    'reading location is validated, roundtrips and isolates profiles',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = await UserDataStore.load(prefs);
      final owner = store.data.activeProfileId;
      const place = ReadingPlace('bible', 5, 1, 7, .4);
      await store.saveReadingPlace(owner, place);
      final other = store.data.createProfile('Other');
      await store.saveReadingPlace(
        other,
        const ReadingPlace('bom1920', 0, 2, 3, .1),
      );
      final reloaded = await UserDataStore.load(prefs);
      expect(reloaded.data.readingPlaceFor(owner), place);
      expect(reloaded.data.readingPlaceFor(other)?.edition, 'bom1920');
      expect(ReadingPlace.fromJson(['bible', 5, 99, 1, 0]), isNull);
      expect(ReadingPlace.fromJson(['dc1921', 0, 137, 1, 0]), isNotNull);
      expect(ReadingPlace.fromJson(['bom1830', 0, 1, 1, 0]), isNull);
      expect(
        nextUnread(3, {
          'bible:b5c1',
          'bible:b5c3',
        }, (n) => bibleCompletionKey(5, n)),
        2,
      );
      expect(
        nextUnread(1, {'bible:b5c1'}, (n) => bibleCompletionKey(5, n)),
        isNull,
      );
      expect(prefs.getKeys().where((k) => k.startsWith('cfm.')), isEmpty);
    },
  );

  testWidgets(
    'actual Bible and historical library reopen the last visible verse and next unread chapter',
    (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = await UserDataStore.load(prefs);
      final owner = store.data.activeProfileId;
      store.data.setChapterCompleted(owner, bibleCompletionKey(5, 1), true);
      store.data.setChapterCompleted(owner, bomCompletionKey(0, 1), true);
      await store.save();
      await tester.pumpWidget(
        MaterialApp(
          theme: studyTheme(dark: false),
          builder: (_, child) => MediaQuery(
            data: MediaQueryData.fromView(tester.view)
                .copyWith(textScaler: const TextScaler.linear(1.2)),
            child: child!,
          ),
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
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Scriptures').last);
      expect(find.text('Continue reading'), findsNothing);
      await tap(find.text('Old Testament'));
      await tap(find.text('Joshua'));
      await tap(find.text('Next unread chapter · 2'));
      expect(
        tester.widget<DailyReader>(find.byType(DailyReader)).chapter,
        bible.books[5].start + 1,
      );
      final list = find
          .descendant(
            of: find.byType(DailyReader),
            matching: find.byType(ListView),
          )
          .first;
      for (var i = 0; i < 4; i++) {
        await tester.drag(list, const Offset(0, -600));
        await tester.pumpAndSettle();
      }
      expect(tester.widget<ListView>(list).controller!.offset, greaterThan(0));
      final saved = store.data.readingPlaceFor(owner)!;
      expect(saved.chapter, 2);
      expect(saved.verse, greaterThan(1));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Back to scripture library'));
      expect(find.text('Continue reading'), findsOneWidget);
      await tap(find.text('Continue reading'));
      expect(
        tester.widget<DailyReader>(find.byType(DailyReader)).first,
        saved.verse,
      );
      expect(
        tester.widget<DailyReader>(find.byType(DailyReader)).resumeFraction,
        saved.fraction,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Book of Mormon'));
      await tester.tap(find.text('Book of Mormon'));
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 700));
      });
      await tester.pumpAndSettle();
      await tap(find.text('1 Nephi'));
      await tap(find.text('Next unread chapter · 2'));
      expect(
        tester
            .widget<HistoricalChapterReader>(
              find.byType(HistoricalChapterReader),
            )
            .firstChapter,
        2,
      );
      final historicalList = find
          .descendant(
            of: find.byType(HistoricalChapterReader),
            matching: find.byType(ListView),
          )
          .first;
      for (var i = 0; i < 4; i++) {
        await tester.drag(historicalList, const Offset(0, -600));
        await tester.pumpAndSettle();
      }
      expect(
        tester.widget<ListView>(historicalList).controller!.offset,
        greaterThan(0),
      );
      final historical = store.data.readingPlaceFor(owner)!;
      expect(historical.edition, 'bom1920');
      expect(historical.verse, greaterThan(1));
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Continue reading'));
      await tester.pumpAndSettle();
      expect(find.text('Continue reading').hitTestable(), findsOneWidget);
      await tester.tap(find.text('Continue reading'));
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 700));
      });
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<HistoricalChapterReader>(
              find.byType(HistoricalChapterReader),
            )
            .firstVerse,
        historical.verse,
      );
      expect(
        tester
            .widget<HistoricalChapterReader>(
              find.byType(HistoricalChapterReader),
            )
            .resumeFraction,
        historical.fraction,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
