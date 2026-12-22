import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/come_follow_me.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/study_reflections.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/study_path.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BibleData data;
  late ScriptureText texts;
  setUpAll(() async {
    data = await BibleData.load();
    texts = await ScriptureText.load();
  });

  test('Christmas day uses Zephaniah 3:14–20 and Strong’s H7442', () {
    final parts = dailyPlan(data, 51)[5];
    final reflection = studyReflection(data, texts, 51, 5, parts);
    expect(reflection.reference, 'Zephaniah 3:14–20');
    expect(reflection.question, contains('Lord rejoicing'));
    expect(reflection.curated, isTrue);
    final insight = reflection.insight!;
    expect(insight.reference, 'Zephaniah 3:14');
    expect(insight.title, contains('רָנִּי'));
    expect(insight.sourceLabel, 'Strong’s H7442');
  });

  test('a narrow slice never gets a question outside its verses', () {
    final ch = data.books[35].start + 2;
    final part = ReadingPart('Zephaniah 3:14', ch, 14, 14);
    final reflection = studyReflection(data, texts, 51, 5, [part]);
    expect(reflection.reference, 'Zephaniah 3:14');
    expect(reflection.question, contains('KJV'));
    expect(reflection.question, isNot(contains('Lord rejoicing')));
    expect(reflection.insight?.sourceLabel, 'Strong’s H7442');
  });

  test('Jewish tradition is separate from Strong’s and anchored to the passage', () {
    final ch = data.books[1].start + 12;
    final reflection = studyReflection(data, texts, 10, 3,
        [ReadingPart('Exodus 13:8', ch, 8, 8)]);
    final insight = reflection.insight!;
    expect(insight.kind, 'Jewish tradition');
    expect(insight.reference, 'Exodus 13:8');
    expect(insight.sourceLabel, 'Mishnah Pesachim 10:5');
    expect(insight.sourceUrl, contains('sefaria.org'));
  });

  test('all 104 weeks have grounded daily questions, no unmatched references', () {
    var curated = 0;
    var insights = 0;
    for (var week = 0; week < lessons.length; week++) {
      final plan = dailyPlan(data, week);
      final all = plan.expand((p) => p).toList();
      for (var day = 0; day < 7; day++) {
        final p = plan[day];
        final reflection = studyReflection(data, texts, week, day, p);
        expect(reflection.question.trim().isNotEmpty, isTrue, reason: '$week/$day');
        expect(reflection.question, isNot('What could you do differently because of this lesson?'));
        if (reflection.curated) curated++;
        if (reflection.insight != null) insights++;
        if (day == 6) {
          expect(reflection.reference, 'Weekly review');
          continue;
        }
        final eligible = p.isEmpty ? all : p;
        bool within(ReadingPart part, String ref) {
          if (part.chapter == null) return part.label == ref;
          final prefix = '${data.chapterName(part.chapter!)}:';
          if (!ref.startsWith(prefix)) return false;
          final range = ref.substring(prefix.length).split('–').map(int.tryParse).toList();
          return range.every((v) => v != null && v >= part.first && v <= part.last);
        }
        expect(eligible.any((part) => within(part, reflection.reference)), isTrue,
            reason: '$week/$day: ${reflection.reference}');
        if (reflection.insight != null) {
          expect(eligible.any((part) => within(part, reflection.insight!.reference)), isTrue);
        }
      }
    }
    expect(curated, greaterThan(100));
    expect(insights, greaterThan(10));
  });

  testWidgets('real Friday daily sheet renders passage and citation, completion remains reachable',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(
      theme: studyTheme(dark: true),
      home: StudyPath(data: data, texts: texts, profileId: 'reflection-test',
          today: DateTime(2026, 12, 25), read: (_, _, _) async {}),
    ));
    await tester.pumpAndSettle();
    final friday = find.byKey(const ValueKey('slot-51-5'));
    await tester.ensureVisible(friday);
    await tester.tap(friday);
    await tester.pumpAndSettle();
    expect(find.text('Reflect · Zephaniah 3:14–20'), findsOneWidget);
    expect(find.textContaining('Lord rejoicing'), findsOneWidget);
    final source = find.text('Strong’s H7442');
    await tester.ensureVisible(source);
    expect(source.hitTestable(), findsOneWidget);
    final complete = find.text('MARK COMPLETE');
    await tester.ensureVisible(complete);
    expect(complete.hitTestable(), findsOneWidget);
    await tester.tap(complete);
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('cfm.days.v2.reflection-test')?.single,
        startsWith('51/5:'));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
