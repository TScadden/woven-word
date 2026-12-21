import 'package:flutter_test/flutter_test.dart';
import 'package:woven_word/data/come_follow_me.dart';

void main() {
  test('streak counts local days once, keeps yesterday and breaks on a gap', () {
    final now = DateTime(2027, 1, 1, 0, 5);
    final day = studyDay(now);
    expect(dailyStreak([], now), 0);
    expect(dailyStreak([day, day, day - 1, day - 2], now), 3);
    expect(dailyStreak([day - 1, day - 2], now), 2);
    expect(dailyStreak([day - 2], now), 0);
    expect(dailyStreak([day - 2, day], now), 1);
    expect(studyDay(DateTime(2026, 12, 31, 23, 59)), day - 1);
  });

  test('manual boundaries use local dates, including December starts', () {
    expect(weekAt(DateTime(2025, 12, 28)), -1);
    expect(weekAt(DateTime(2025, 12, 29)), 0);
    expect(weekAt(DateTime(2026, 12, 27, 23, 59)), 51);
    expect(weekAt(DateTime(2026, 12, 28)), 52);
    expect(weekAt(DateTime(2027, 1, 3)), 52);
    expect(weekAt(DateTime(2027, 12, 26)), 103);
    expect(weekAt(DateTime(2027, 12, 27)), -1);
    expect(manualUrl(52), endsWith('new-testament-2027/01?lang=eng'));
    expect(lessons[5].external.single.$1, 'Moses 7');
    expect(lessons[72].external.single.$1, 'Joseph Smith—Matthew 1');
  });
}
