import 'bible_data.dart';

// Week order and assignments from the Church's English manuals.
// https://www.churchofjesuschrist.org/study/manual/come-follow-me-for-home-and-church-old-testament-2026?lang=eng
// https://www.churchofjesuschrist.org/study/manual/come-follow-me-for-home-and-church-new-testament-2027?lang=eng
// A range is (canonical book index, first chapter, last or 0 for whole
// book, starting verse). Indices 66–68 are external Pearl of Great Price texts.
// Intro and holiday entries are selected starting points from those lessons.
class Lesson {
  const Lesson(this.title, this.ranges);
  final String title;
  final List<(int, int, int, int)> ranges;

  Iterable<(int, int)> readings(BibleData data) sync* {
    for (final (book, first, last, verse) in ranges) {
      if (book >= 66) continue;
      final b = data.books[book];
      final end = last == 0 ? b.chapters : last;
      for (var n = first; n <= end; n++) {
        yield (b.start + n - 1, verse);
      }
    }
  }

  Iterable<(String, String)> get external sync* {
    const sources = [('Moses', 'moses'), ('Abraham', 'abr'), ('Joseph Smith—Matthew', 'js-m')];
    for (final (book, first, last, _) in ranges) {
      if (book < 66) continue;
      final (name, slug) = sources[book - 66];
      for (var n = first; n <= last; n++) {
        yield ('$name $n', 'https://www.churchofjesuschrist.org/study/scriptures/pgp/$slug/$n?lang=eng');
      }
    }
  }
}

final _first = DateTime.utc(2025, 12, 28);

// Compare local calendar dates as UTC midnights so DST cannot shift a week.
int weekAt(DateTime day) {
  final days = DateTime.utc(day.year, day.month, day.day).difference(_first).inDays;
  return days < 0 || days >= lessons.length * 7 ? -1 : days ~/ 7;
}

String weekLabel(int index) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final a = _first.add(Duration(days: index * 7));
  final b = a.add(const Duration(days: 6));
  final end = a.month == b.month ? '' : '${months[b.month - 1]} ';
  return '${months[a.month - 1]} ${a.day}–$end${b.day}';
}

String manualUrl(int index) {
  final book = index < 52 ? 'old-testament-2026' : 'new-testament-2027';
  final number = (index % 52 + 1).toString().padLeft(2, '0');
  return 'https://www.churchofjesuschrist.org/study/manual/come-follow-me-for-home-and-church-$book/$number?lang=eng';
}

const lessons = [
  Lesson('Introduction to the Old Testament', [(42, 6, 6, 35), (42, 1, 1, 29), (39, 12, 12, 38)]),
  Lesson('Moses 1; Abraham 3', [(66, 1, 1, 1), (67, 3, 3, 1)]),
  Lesson('Genesis 1–2; Moses 2–3; Abraham 4–5', [(0, 1, 2, 1), (66, 2, 3, 1), (67, 4, 5, 1)]),
  Lesson('Genesis 3–4; Moses 4–5', [(0, 3, 4, 1), (66, 4, 5, 1)]),
  Lesson('Genesis 5; Moses 6', [(0, 5, 5, 1), (66, 6, 6, 1)]),
  Lesson('Moses 7', [(66, 7, 7, 1)]),
  Lesson('Genesis 6–11; Moses 8', [(0, 6, 11, 1), (66, 8, 8, 1)]),
  Lesson('Genesis 12–17; Abraham 1–2', [(0, 12, 17, 1), (67, 1, 2, 1)]),
  Lesson('Genesis 18–23', [(0, 18, 23, 1)]),
  Lesson('Genesis 24–33', [(0, 24, 33, 1)]),
  Lesson('Genesis 37–41', [(0, 37, 41, 1)]),
  Lesson('Genesis 42–50', [(0, 42, 50, 1)]),
  Lesson('Exodus 1–6', [(1, 1, 6, 1)]),
  Lesson('Easter', [(22, 53, 53, 6), (39, 21, 21, 1), (42, 19, 19, 17)]),
  Lesson('Exodus 7–13', [(1, 7, 13, 1)]),
  Lesson('Exodus 14–18', [(1, 14, 18, 1)]),
  Lesson('Exodus 19–20; 24; 31–34', [(1, 19, 20, 1), (1, 24, 24, 1), (1, 31, 34, 1)]),
  Lesson('Exodus 35–40; Leviticus 1; 4; 16; 19', [(1, 35, 40, 1), (2, 1, 1, 1), (2, 4, 4, 1), (2, 16, 16, 1), (2, 19, 19, 1)]),
  Lesson('Numbers 11–14; 20–24; 27', [(3, 11, 14, 1), (3, 20, 24, 1), (3, 27, 27, 1)]),
  Lesson('Deuteronomy 6–8; 15; 18; 29–30; 34', [(4, 6, 8, 1), (4, 15, 15, 1), (4, 18, 18, 1), (4, 29, 30, 1), (4, 34, 34, 1)]),
  Lesson('Joshua 1–8; 23–24', [(5, 1, 8, 1), (5, 23, 24, 1)]),
  Lesson('Judges 2–4; 6–8; 13–16', [(6, 2, 4, 1), (6, 6, 8, 1), (6, 13, 16, 1)]),
  Lesson('Ruth; 1 Samuel 1–7', [(7, 1, 0, 1), (8, 1, 7, 1)]),
  Lesson('1 Samuel 8–10; 13; 15–16', [(8, 8, 10, 1), (8, 13, 13, 1), (8, 15, 16, 1)]),
  Lesson('1 Samuel 17–18; 24–26; 2 Samuel 5–7', [(8, 17, 18, 1), (8, 24, 26, 1), (9, 5, 7, 1)]),
  Lesson('2 Samuel 11–12; 1 Kings 3; 6–9; 11', [(9, 11, 12, 1), (10, 3, 3, 1), (10, 6, 9, 1), (10, 11, 11, 1)]),
  Lesson('1 Kings 12–13; 17–22', [(10, 12, 13, 1), (10, 17, 22, 1)]),
  Lesson('2 Kings 2–7', [(11, 2, 7, 1)]),
  Lesson('2 Kings 16–25', [(11, 16, 25, 1)]),
  Lesson('2 Chronicles 14–20; 26; 30', [(13, 14, 20, 1), (13, 26, 26, 1), (13, 30, 30, 1)]),
  Lesson('Ezra 1; 3–7; Nehemiah 2; 4–6; 8', [(14, 1, 1, 1), (14, 3, 7, 1), (15, 2, 2, 1), (15, 4, 6, 1), (15, 8, 8, 1)]),
  Lesson('Esther', [(16, 1, 0, 1)]),
  Lesson('Job 1–3; 12–14; 19; 21–24; 38–40; 42', [(17, 1, 3, 1), (17, 12, 14, 1), (17, 19, 19, 1), (17, 21, 24, 1), (17, 38, 40, 1), (17, 42, 42, 1)]),
  Lesson('Psalms 1–2; 8; 19–33; 40; 46', [(18, 1, 2, 1), (18, 8, 8, 1), (18, 19, 33, 1), (18, 40, 40, 1), (18, 46, 46, 1)]),
  Lesson('Psalms 49–51; 61–66; 69–72; 77–78; 85–86', [(18, 49, 51, 1), (18, 61, 66, 1), (18, 69, 72, 1), (18, 77, 78, 1), (18, 85, 86, 1)]),
  Lesson('Psalms 102–103; 110; 116–119; 127–128; 135–139; 146–150', [(18, 102, 103, 1), (18, 110, 110, 1), (18, 116, 119, 1), (18, 127, 128, 1), (18, 135, 139, 1), (18, 146, 150, 1)]),
  Lesson('Proverbs 1–4; 15–16; 22; 31; Ecclesiastes 1–3; 11–12', [(19, 1, 4, 1), (19, 15, 16, 1), (19, 22, 22, 1), (19, 31, 31, 1), (20, 1, 3, 1), (20, 11, 12, 1)]),
  Lesson('Isaiah 1–12', [(22, 1, 12, 1)]),
  Lesson('Isaiah 13–14; 22; 24–30; 35', [(22, 13, 14, 1), (22, 22, 22, 1), (22, 24, 30, 1), (22, 35, 35, 1)]),
  Lesson('Isaiah 40–49', [(22, 40, 49, 1)]),
  Lesson('Isaiah 50–57', [(22, 50, 57, 1)]),
  Lesson('Isaiah 58–66', [(22, 58, 66, 1)]),
  Lesson('Jeremiah 1–3; 7; 16–18; 20', [(23, 1, 3, 1), (23, 7, 7, 1), (23, 16, 18, 1), (23, 20, 20, 1)]),
  Lesson('Jeremiah 31–33; 36–39; Lamentations 1; 3', [(23, 31, 33, 1), (23, 36, 39, 1), (24, 1, 1, 1), (24, 3, 3, 1)]),
  Lesson('Ezekiel 1–3; 33–34; 36–37; 47', [(25, 1, 3, 1), (25, 33, 34, 1), (25, 36, 37, 1), (25, 47, 47, 1)]),
  Lesson('Daniel 1–7', [(26, 1, 7, 1)]),
  Lesson('Hosea 1–6; 10–14; Joel', [(27, 1, 6, 1), (27, 10, 14, 1), (28, 1, 0, 1)]),
  Lesson('Amos; Obadiah; Jonah', [(29, 1, 0, 1), (30, 1, 0, 1), (31, 1, 0, 1)]),
  Lesson('Micah; Nahum; Habakkuk; Zephaniah', [(32, 1, 0, 1), (33, 1, 0, 1), (34, 1, 0, 1), (35, 1, 0, 1)]),
  Lesson('Haggai 1–2; Zechariah 1–4; 7–14', [(36, 1, 2, 1), (37, 1, 4, 1), (37, 7, 14, 1)]),
  Lesson('Malachi', [(38, 1, 0, 1)]),
  Lesson('Christmas', [(22, 61, 61, 1), (41, 2, 2, 7), (22, 53, 53, 4), (18, 35, 35, 9), (22, 25, 25, 8), (35, 3, 3, 14)]),
  Lesson('Matthew 1; Luke 1', [(39, 1, 1, 1), (41, 1, 1, 1)]),
  Lesson('Matthew 2; Luke 2', [(39, 2, 2, 1), (41, 2, 2, 1)]),
  Lesson('John 1', [(42, 1, 1, 1)]),
  Lesson('Matthew 3; Mark 1; Luke 3', [(39, 3, 3, 1), (40, 1, 1, 1), (41, 3, 3, 1)]),
  Lesson('Matthew 4; Luke 4–5', [(39, 4, 4, 1), (41, 4, 5, 1)]),
  Lesson('John 2–4', [(42, 2, 4, 1)]),
  Lesson('Matthew 5; Luke 6', [(39, 5, 5, 1), (41, 6, 6, 1)]),
  Lesson('Matthew 6–7', [(39, 6, 7, 1)]),
  Lesson('Matthew 8; Mark 2–4; Luke 7', [(39, 8, 8, 1), (40, 2, 4, 1), (41, 7, 7, 1)]),
  Lesson('Matthew 9–10; Mark 5; Luke 9', [(39, 9, 10, 1), (40, 5, 5, 1), (41, 9, 9, 1)]),
  Lesson('Matthew 11–12; Luke 11', [(39, 11, 12, 1), (41, 11, 11, 1)]),
  Lesson('Matthew 13; Luke 8; 13', [(39, 13, 13, 1), (41, 8, 8, 1), (41, 13, 13, 1)]),
  Lesson('Easter', [(39, 21, 21, 1), (40, 11, 11, 1), (41, 19, 19, 28), (42, 12, 12, 12), (39, 28, 28, 6)]),
  Lesson('Matthew 14; Mark 6; John 5–6', [(39, 14, 14, 1), (40, 6, 6, 1), (42, 5, 6, 1)]),
  Lesson('Matthew 15–17; Mark 7–9', [(39, 15, 17, 1), (40, 7, 9, 1)]),
  Lesson('Matthew 18; Luke 10', [(39, 18, 18, 1), (41, 10, 10, 1)]),
  Lesson('John 7–10', [(42, 7, 10, 1)]),
  Lesson('Luke 12–17; John 11', [(41, 12, 17, 1), (42, 11, 11, 1)]),
  Lesson('Matthew 19–20; Mark 10; Luke 18', [(39, 19, 20, 1), (40, 10, 10, 1), (41, 18, 18, 1)]),
  Lesson('Matthew 21–23; Mark 11; Luke 19–20; John 12', [(39, 21, 23, 1), (40, 11, 11, 1), (41, 19, 20, 1), (42, 12, 12, 1)]),
  Lesson('Joseph Smith—Matthew 1; Matthew 24–25; Mark 12–13; Luke 21', [(68, 1, 1, 1), (39, 24, 25, 1), (40, 12, 13, 1), (41, 21, 21, 1)]),
  Lesson('Matthew 26; Mark 14; John 13', [(39, 26, 26, 1), (40, 14, 14, 1), (42, 13, 13, 1)]),
  Lesson('John 14–17', [(42, 14, 17, 1)]),
  Lesson('Luke 22; John 18', [(41, 22, 22, 1), (42, 18, 18, 1)]),
  Lesson('Matthew 27; Mark 15; Luke 23; John 19', [(39, 27, 27, 1), (40, 15, 15, 1), (41, 23, 23, 1), (42, 19, 19, 1)]),
  Lesson('Matthew 28; Mark 16; Luke 24; John 20–21', [(39, 28, 28, 1), (40, 16, 16, 1), (41, 24, 24, 1), (42, 20, 21, 1)]),
  Lesson('Acts 1–5', [(43, 1, 5, 1)]),
  Lesson('Acts 6–9', [(43, 6, 9, 1)]),
  Lesson('Acts 10–15', [(43, 10, 15, 1)]),
  Lesson('Acts 16–21', [(43, 16, 21, 1)]),
  Lesson('Acts 22–28', [(43, 22, 28, 1)]),
  Lesson('Romans 1–6', [(44, 1, 6, 1)]),
  Lesson('Romans 7–16', [(44, 7, 16, 1)]),
  Lesson('1 Corinthians 1–7', [(45, 1, 7, 1)]),
  Lesson('1 Corinthians 8–13', [(45, 8, 13, 1)]),
  Lesson('1 Corinthians 14–16', [(45, 14, 16, 1)]),
  Lesson('2 Corinthians 1–7', [(46, 1, 7, 1)]),
  Lesson('2 Corinthians 8–13', [(46, 8, 13, 1)]),
  Lesson('Galatians', [(47, 1, 0, 1)]),
  Lesson('Ephesians', [(48, 1, 0, 1)]),
  Lesson('Philippians; Colossians', [(49, 1, 0, 1), (50, 1, 0, 1)]),
  Lesson('1 Thessalonians; 2 Thessalonians', [(51, 1, 0, 1), (52, 1, 0, 1)]),
  Lesson('1 Timothy; 2 Timothy; Titus; Philemon', [(53, 1, 0, 1), (54, 1, 0, 1), (55, 1, 0, 1), (56, 1, 0, 1)]),
  Lesson('Hebrews 1–6', [(57, 1, 6, 1)]),
  Lesson('Hebrews 7–13', [(57, 7, 13, 1)]),
  Lesson('James', [(58, 1, 0, 1)]),
  Lesson('1 Peter; 2 Peter', [(59, 1, 0, 1), (60, 1, 0, 1)]),
  Lesson('1 John; 2 John; 3 John; Jude', [(61, 1, 0, 1), (62, 1, 0, 1), (63, 1, 0, 1), (64, 1, 0, 1)]),
  Lesson('Revelation 1–5', [(65, 1, 5, 1)]),
  Lesson('Revelation 6–14', [(65, 6, 14, 1)]),
  Lesson('Revelation 15–22', [(65, 15, 22, 1)]),
  Lesson('Christmas', [(41, 2, 2, 19), (22, 7, 7, 14), (39, 1, 1, 20), (41, 1, 1, 46), (41, 2, 2, 1)]),
];

// Local civil dates expressed as day numbers keep streaks stable across DST.
int studyDay(DateTime date) => DateTime.utc(date.year, date.month, date.day)
    .difference(DateTime.utc(1970)).inDays;

int dailyStreak(Iterable<int> completions, DateTime now) {
  final days = completions.toSet();
  final today = studyDay(now);
  var day = days.contains(today) ? today : today - 1;
  var count = 0;
  while (days.contains(day)) {
    count++;
    day--;
  }
  return count;
}

const dayNames = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
DateTime studyDate(int week, int day) => _first.add(Duration(days: week * 7 + day));

String dayLabel(int week, int day) {
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final d = studyDate(week, day);
  return '${months[d.month - 1]} ${d.day}';
}

class ReadingPart {
  const ReadingPart(this.label, this.chapter, this.first, this.last, [this.url]);
  final String label;
  final int? chapter;
  final int first;
  final int last;
  final String? url;
  int get weight => chapter == null ? 30 : last - first + 1;
}

// The manual supplies weekly references. This daily pacing is local to Woven Word.
// Keep chapters intact for longer weeks. For short weeks divide the heaviest
// remaining Bible reading, keeping selected holiday passages together.
List<List<ReadingPart>> dailyPlan(BibleData data, int week) {
  final lesson = lessons[week];
  const selections = <int, List<int>>{
    0: [35, 29, 41],
    13: [6, 11, 18],
    51: [1, 7, 5, 9, 9, 20],
    64: [11, 11, 40, 15, 6],
    103: [19, 14, 25, 55, 20],
  };
  final ends = selections[week];
  final parts = <ReadingPart>[];
  final external = lesson.external.iterator;
  for (final (book, first, last, verse) in lesson.ranges) {
    if (book >= 66) {
      for (var i = first; i <= last; i++) {
        external.moveNext();
        final (name, url) = external.current;
        parts.add(ReadingPart(name, null, 1, 1, url));
      }
      continue;
    }
    final b = data.books[book];
    for (var i = first; i <= (last == 0 ? b.chapters : last); i++) {
      final ch = b.start + i - 1;
      final end = ends == null ? data.chapters[ch].v : ends[parts.length];
      final name = ends == null ? data.chapterName(ch)
          : '${data.refName(ch, verse)}${end > verse ? '–$end' : ''}';
      parts.add(ReadingPart(name, ch, verse, end));
    }
  }
  final days = List.generate(7, (_) => <ReadingPart>[]);
  if (parts.length <= 6) {
    final slices = List.filled(parts.length, 1);
    for (var n = parts.length; n < 6 && ends == null; n++) {
      var best = -1;
      for (var i = 0; i < parts.length; i++) {
        if (parts[i].chapter == null || parts[i].weight <= slices[i]) continue;
        if (best < 0 || parts[i].weight / slices[i] > parts[best].weight / slices[best]) {
          best = i;
        }
      }
      if (best < 0) break;
      slices[best]++;
    }
    var day = 0;
    for (final (i, p) in parts.indexed) {
      if (slices[i] == 1) {
        days[day++].add(p);
        continue;
      }
      for (var j = 0; j < slices[i]; j++) {
        final a = p.first + j * p.weight ~/ slices[i];
        final b = p.first + (j + 1) * p.weight ~/ slices[i] - 1;
        final name = '${data.refName(p.chapter!, a)}${b == a ? '' : '–$b'}';
        days[day++].add(ReadingPart(name, p.chapter, a, b));
      }
    }
  } else {
    var remaining = parts.fold<int>(0, (sum, p) => sum + p.weight);
    var cursor = 0;
    for (var day = 0; day < 6; day++) {
      final target = remaining / (6 - day);
      var used = 0;
      while (cursor < parts.length - (5 - day)) {
        final part = parts[cursor];
        if (day < 5 && used > 0 && used + part.weight / 2 > target) break;
        days[day].add(part);
        used += part.weight;
        cursor++;
      }
      remaining -= used;
    }
  }
  return days;
}
