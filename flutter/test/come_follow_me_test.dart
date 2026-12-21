import 'package:flutter_test/flutter_test.dart';
import 'package:woven_word/data/come_follow_me.dart';

void main() {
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
