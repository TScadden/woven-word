import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/come_follow_me.dart';
import 'package:woven_word/data/mastery_data.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/study_progress.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/mastery_screen.dart';
import 'package:woven_word/screens/study_path.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BibleData bible;
  late ScriptureText texts;
  setUpAll(() async {
    bible = await BibleData.load();
    texts = await ScriptureText.load();
  });
  final now = DateTime(2026, 12, 22);
  final start = recapWeekStart(now);
  test('recap counts actual local completion days, references and notes only for selected profile', () async {
    SharedPreferences.setMockInitialValues({
      'cfm.days.v2.a': [
        '51/1:${start + 1}',
        '51/2:${start + 2}',
        '2026/1:${start + 2}',
        '50/2:${start - 2}',
        '51/6:${start + 6}',
        '2000/7:${start + 1}',
        'broken',
      ],
      'cfm.slots.v1.a': ['legacy:$start', 'legacy:${start + 2}'],
      'cfm.discussion.51.a': 'My own thought.',
      studyReflectionKey('a', 51, 1): 'My own reflection.',
      'cfm.discussion.51.b': 'Other profile.',
      'cfm.days.v2.b': ['51/3:$start'],
    });
    final prefs = await SharedPreferences.getInstance();
    final recap = StudyRecap.load(prefs, 'a', bible, start, now);
    expect(recap.days, {start, start + 1, start + 2});
    expect(recap.readings.length, 3);
    expect(recap.readings.first.detail, 'Luke 2:7');
    expect(recap.readings.any((r) => r.title.startsWith('Seminary')), isTrue);
    expect(recap.unknownDays, {start});
    expect(recap.notes.map((n) => n.text), [
      'My own thought.',
      'My own reflection.',
    ]);
    expect(
      StudyRecap.load(prefs, 'b', bible, start, now).notes.single.text,
      'Other profile.',
    );
    final empty = StudyRecap.load(prefs, 'c', bible, start, now);
    expect(empty.days, isEmpty);
    expect(empty.notes, isEmpty);
  });

  test(
    'review prioritizes missed and unfamiliar, never mutates explicit mastery',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final deck = masteryPassages
          .where((p) => p.course == MasteryCourse.old)
          .toList();
      final review = MasteryReview(prefs, 'a');
      final known = {deck.first.id, deck[1].id};
      await review.record(deck.first, false, now);
      await review.record(deck[1], true, now);
      final recommended = review.recommended(deck, known, now);
      expect(recommended.first.id, deck.first.id);
      expect(recommended.map((p) => p.id), isNot(contains(deck[1].id)));
      expect(MasteryReview(prefs, 'b').load(), isEmpty);
      expect(known, {deck.first.id, deck[1].id});
      await review.record(deck.first, true, now);
      expect(
        review.recommended(deck, known, now).map((p) => p.id),
        isNot(contains(deck.first.id)),
      );
      expect(
        review
            .recommended(
              deck,
              known,
              now.add(const Duration(days: 8)),
              limit: 24,
            )
            .map((p) => p.id),
        containsAll(known),
      );
    },
  );

  testWidgets(
    'daily reflection is saved locally and visible in Profile weekly recap',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = await UserDataStore.load(prefs);
      final id = store.data.activeProfileId;
      final today = DateTime.now();
      // Test the actual StudyPath entry using a fixed date, then open the recap
      // via Profile using a note and completed record for the current date.
      await tester.pumpWidget(
        MaterialApp(
          theme: studyTheme(dark: true),
          home: StudyPath(data: bible, texts: texts, profileId: id, today: now),
        ),
      );
      await tester.pumpAndSettle();
      final tile = find.byKey(const ValueKey('slot-51-2'));
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      final write = find.text('Write a reflection');
      await tester.ensureVisible(write);
      await tester.tap(write);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField),
        'This is my takeaway.',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        prefs.getString(studyReflectionKey(id, 51, 2)),
        'This is my takeaway.',
      );
      final complete = find.text('MARK COMPLETE');
      await tester.ensureVisible(complete);
      await tester.tap(complete);
      await tester.pumpAndSettle();
      expect(
        prefs.getStringList('cfm.days.v2.$id'),
        contains('51/2:${studyDay(now)}'),
      );
      // Seed the same completion with today's civil date to assert catch-up
      // readings show in the actual Profile screen regardless of device date.
      await prefs.setStringList('cfm.days.v2.$id', ['51/2:${studyDay(today)}']);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        MaterialApp(
          theme: studyTheme(dark: true),
          home: DailyHome(
            data: bible,
            texts: texts,
            store: store,
            prefs: prefs,
            studyToday: today,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekly recap'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 7 active days'), findsOneWidget);
      expect(find.text('Isaiah 53:4–5'), findsOneWidget);
      expect(find.text('This is my takeaway.'), findsOneWidget);
      await tester.tap(find.byTooltip('Previous week'));
      await tester.pumpAndSettle();
      expect(find.text('0 / 7 active days'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'recommended review opens targeted flashcards and updates from grades',
    (tester) async {
      tester.view.physicalSize = const Size(412, 892);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final deck = masteryPassages
          .where((p) => p.course == MasteryCourse.old)
          .toList();
      final reviewDay = DateTime.now();
      SharedPreferences.setMockInitialValues({
        'mastery.known.a': [deck.first.id],
      });
      final prefs = await SharedPreferences.getInstance();
      final review = MasteryReview(prefs, 'a');
      await review.record(deck.first, false, reviewDay);
      await tester.pumpWidget(
        MaterialApp(
          theme: studyTheme(dark: true),
          home: Scaffold(
            body: MasteryScreen(
              data: bible,
              texts: texts,
              prefs: prefs,
              profileId: 'a',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Old Testament'));
      await tester.pumpAndSettle();
      final button = find.text('Start recommended review');
      await tester.scrollUntilVisible(button, 160);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      final session = tester.widget<MasterySession>(
        find.byType(MasterySession),
      );
      expect(session.mode, MasteryMode.flashcards);
      expect(session.cards, hasLength(8));
      expect(session.cards.map((p) => p.id), contains(deck.first.id));
      final first = session.cards.first;
      final reveal = find.text('Flip card');
      await tester.ensureVisible(reveal);
      await tester.tap(reveal);
      await tester.pumpAndSettle();
      final grade = find.text('I know it');
      await tester.ensureVisible(grade);
      await tester.tap(grade);
      await tester.pumpAndSettle();
      expect(prefs.getStringList('mastery.known.a'), contains(first.id));
      expect(review.load()[first.id]?.$2, true);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
