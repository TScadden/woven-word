import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/seminary.dart';
import 'package:woven_word/screens/study_path.dart';

import 'fake_canon.dart';

void main() {
  test('every numbered course lesson has an official student URL', () {
    for (final year in [2026, 2027]) {
      final lessons = curriculum[year]!;
      final urls = <String>{};
      for (var n = 1; n <= lessons.length; n++) {
        final link = studentLessonUrl(year, n);
        expect(link, startsWith('${studentManual(year).split('?').first}/'));
        expect(Uri.parse(link).queryParameters['lang'], 'eng');
        expect(link, isNot(contains('teacher')));
        expect(urls.add(link), isTrue);
      }
      expect(urls.length, lessons.length);
      expect(() => studentLessonUrl(year, 0), throwsRangeError);
      expect(() => studentLessonUrl(year, lessons.length + 1), throwsRangeError);
    }
    expect(studentLessonUrl(2026, 7), 'https://www.churchofjesuschrist.org/study/manual/old-testament-seminary-student-manual-2026/03-genesis-1-2-moses-2-3-abraham-4-5/031-genesis-1-1-25?lang=eng');
    expect(studentLessonUrl(2027, 16), 'https://www.churchofjesuschrist.org/study/manual/new-testament-seminary-student-manual-2027/06-john-2-4/062-john-3?lang=eng');
    expect(studentLessonUrl(2026, 160), contains('503-assess-your-learning-10'));
    expect(studentLessonUrl(2027, 159), contains('503-assess-your-learning-10'));
  });

  for (final (year, n, day) in [(2026, 7, 5), (2027, 16, 4)]) {
    testWidgets('Seminary opens year $year lesson $n student resource', (tester) async {
      final today = DateTime(year, 1, day);
      SharedPreferences.setMockInitialValues({
        'study.year': year,
        'study.seminary': true,
        'class.days': '1234',
        'class.date.$year': today.toIso8601String(),
        'class.lesson.$year': n,
        'class.summer': false,
      });
      final data = fakeReaderData();
      final opened = <Uri>[];
      await tester.pumpWidget(MaterialApp(home: StudyPath(
        data: data, texts: fakeReaderTexts(data), profileId: 'student-$year', today: today,
        launchExternal: (uri) async { opened.add(uri); return false; },
      )));
      await tester.pumpAndSettle();
      expect(find.text('Seminary'), findsOneWidget);
      final slot = find.byKey(ValueKey('slot-$year-$n'));
      await tester.ensureVisible(slot);
      await tester.tap(slot);
      await tester.pumpAndSettle();
      expect(find.text('Student manual · Lesson $n'), findsOneWidget);
      expect(find.text('Seminary manual · Lesson $n'), findsNothing);
      await tester.tap(find.text('Student manual · Lesson $n'));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse(studentLessonUrl(year, n))]);
      expect(find.text('Open this address in your browser'), findsOneWidget);
      expect(find.text(studentLessonUrl(year, n)), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MARK COMPLETE'));
      await tester.pumpAndSettle();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('cfm.days.v2.student-$year'), hasLength(1));
      expect(prefs.getStringList('cfm.days.v2.student-$year')!.single,
          startsWith('$year/$n:'));
      await tester.ensureVisible(slot);
      await tester.tap(slot);
      await tester.pumpAndSettle();
      expect(find.text('UNDO COMPLETION'), findsOneWidget);
    });
  }
}
