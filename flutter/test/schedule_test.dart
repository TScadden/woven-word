import 'package:flutter_test/flutter_test.dart';
import 'package:woven_word/data/seminary.dart';
import 'package:woven_word/screens/streak.dart';

void main() {
  test('local year and pinned year', () {
    expect(studyYear(DateTime(2026,12,31,23,59),null),2026);
    expect(studyYear(DateTime(2027),null),2027);
    expect(studyYear(DateTime(2027),2026),2026);
    final p = meetings(2027,'13',DateTime(2027,1,4),4,true);
    expect(p.first, (DateTime.utc(2027,1,4),4));
    expect(p[1], (DateTime.utc(2027,1,6),5));
  });
  test('a freeze cannot double count or be earned by missing a day', () {
    final days = {for (var i=0; i<60; i++) i};
    expect(Streak(days,60).available,2);
    expect(Streak(days,62).length,60);
    expect(Streak(days,62).frozen,[60,61]);
    expect(Streak(days,63).length,0);
    expect(Streak({0,1,2},2).earned,0);
  });
  test('freezes protect completed days without inflating growth', () {
    final days = {for (var i=0;i<30;i++) i};
    expect(Streak(days,30).available,1);
    expect(Streak(days,31).frozen,[30]);
    expect(Streak(days,32).length,0);
    expect(Streak({...days,31},31).length,31);
    expect(Streak({...days,for(var i=31;i<=60;i++) i},60).available,1);
    expect(Streak({1,3},3,[1]).length,2);
    expect(Streak({1,3},3,[3]).length,1);
  });
}
