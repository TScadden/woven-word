import 'bible_data.dart';
import 'historical_scripture.dart';
import 'historical_dc_text.dart';
import 'mastery_historical_passages.dart';
import 'scripture_text.dart';

enum MasteryCourse {
  old('Old Testament'),
  newTestament('New Testament'),
  mormon('Book of Mormon'),
  covenants('Doctrine & Covenants');

  const MasteryCourse(this.label);
  final String label;
}

class MasteryPassage {
  const MasteryPassage(this.course, this.reference, this.topic);
  final MasteryCourse course;
  final String reference;
  final String topic;
  String get id => '${course.name}:$reference';
}

// References checked against the 2023 Doctrinal Mastery Core Document,
// 2026 Old Testament and 2027 New Testament seminary charts. The topics
// below are independently written learning cues, not official key phrases.
const masterySource = 'https://www.churchofjesuschrist.org/study/manual/doctrinal-mastery-core-document-2023/doctrinal-mastery-passages-and-key-phrases?lang=eng';
const masteryPassages = [
  MasteryPassage(MasteryCourse.old, "Moses 1:39", "God's purpose for humanity"),
  MasteryPassage(MasteryCourse.old, "Moses 7:18", "A united and righteous Zion"),
  MasteryPassage(MasteryCourse.old, "Abraham 2:9–11", "The blessings of Abraham's covenant"),
  MasteryPassage(MasteryCourse.old, "Abraham 3:22–23", "Spirits and foreordination"),
  MasteryPassage(MasteryCourse.old, "Genesis 1:26–27", "Humanity created in God's image"),
  MasteryPassage(MasteryCourse.old, "Genesis 2:24", "Marriage and unity"),
  MasteryPassage(MasteryCourse.old, "Genesis 39:9", "Joseph refuses temptation"),
  MasteryPassage(MasteryCourse.old, "Exodus 20:3–17", "The commandments at Sinai"),
  MasteryPassage(MasteryCourse.old, "Joshua 24:15", "Choosing whom to serve"),
  MasteryPassage(MasteryCourse.old, "Psalm 24:3–4", "Worthy worship"),
  MasteryPassage(MasteryCourse.old, "Proverbs 3:5–6", "Trusting divine guidance"),
  MasteryPassage(MasteryCourse.old, "Isaiah 1:18", "Forgiveness and cleansing"),
  MasteryPassage(MasteryCourse.old, "Isaiah 5:20", "Confusing right and wrong"),
  MasteryPassage(MasteryCourse.old, "Isaiah 29:13–14", "Sincere worship and God's surprising work"),
  MasteryPassage(MasteryCourse.old, "Isaiah 53:3–5", "The suffering servant"),
  MasteryPassage(MasteryCourse.old, "Isaiah 58:6–7", "Fasting with compassion"),
  MasteryPassage(MasteryCourse.old, "Isaiah 58:13–14", "Honoring the Sabbath"),
  MasteryPassage(MasteryCourse.old, "Jeremiah 1:4–5", "Jeremiah's calling before birth"),
  MasteryPassage(MasteryCourse.old, "Ezekiel 3:16–17", "Responsibility of a watchman"),
  MasteryPassage(MasteryCourse.old, "Ezekiel 37:15–17", "Two sticks united"),
  MasteryPassage(MasteryCourse.old, "Daniel 2:44–45", "God's enduring kingdom"),
  MasteryPassage(MasteryCourse.old, "Amos 3:7", "Revelation through prophets"),
  MasteryPassage(MasteryCourse.old, "Malachi 3:8–10", "Tithes and divine blessings"),
  MasteryPassage(MasteryCourse.old, "Malachi 4:5–6", "Elijah and family reconciliation"),
  MasteryPassage(MasteryCourse.newTestament, "Matthew 5:14–16", "Letting good deeds shine"),
  MasteryPassage(MasteryCourse.newTestament, "Matthew 11:28–30", "Finding rest with Christ"),
  MasteryPassage(MasteryCourse.newTestament, "Matthew 16:15–19", "Peter's witness and authority"),
  MasteryPassage(MasteryCourse.newTestament, "Matthew 22:36–39", "Love for God and neighbor"),
  MasteryPassage(MasteryCourse.newTestament, "Luke 2:10–12", "The angel announces Jesus's birth"),
  MasteryPassage(MasteryCourse.newTestament, "Luke 22:19–20", "Remembering Christ through the sacrament"),
  MasteryPassage(MasteryCourse.newTestament, "Luke 24:36–39", "The risen Christ's physical body"),
  MasteryPassage(MasteryCourse.newTestament, "John 3:5", "Spiritual rebirth through water and Spirit"),
  MasteryPassage(MasteryCourse.newTestament, "John 3:16", "God's love in giving His Son"),
  MasteryPassage(MasteryCourse.newTestament, "John 7:17", "Learning by doing God's will"),
  MasteryPassage(MasteryCourse.newTestament, "John 17:3", "Knowing God and Jesus Christ"),
  MasteryPassage(MasteryCourse.newTestament, "1 Corinthians 6:19–20", "Respecting the body"),
  MasteryPassage(MasteryCourse.newTestament, "1 Corinthians 11:11", "Mutual dependence in the Lord"),
  MasteryPassage(MasteryCourse.newTestament, "1 Corinthians 15:20–22", "Christ's resurrection and ours"),
  MasteryPassage(MasteryCourse.newTestament, "1 Corinthians 15:40–42", "Different glories in resurrection"),
  MasteryPassage(MasteryCourse.newTestament, "Ephesians 1:10", "Uniting all things in Christ"),
  MasteryPassage(MasteryCourse.newTestament, "Ephesians 2:19–20", "A foundation of apostles and prophets"),
  MasteryPassage(MasteryCourse.newTestament, "2 Thessalonians 2:1–3", "A falling away before the Lord's return"),
  MasteryPassage(MasteryCourse.newTestament, "2 Timothy 3:15–17", "Scripture's power to teach"),
  MasteryPassage(MasteryCourse.newTestament, "Hebrews 12:9", "God as Father of spirits"),
  MasteryPassage(MasteryCourse.newTestament, "James 1:5–6", "Asking God for wisdom"),
  MasteryPassage(MasteryCourse.newTestament, "James 2:17–18", "Showing faith through action"),
  MasteryPassage(MasteryCourse.newTestament, "1 Peter 4:6", "The gospel preached to the dead"),
  MasteryPassage(MasteryCourse.newTestament, "Revelation 20:12", "Judgment according to works"),
  MasteryPassage(MasteryCourse.mormon, "1 Nephi 3:7", "Faithful obedience and God's provision"),
  MasteryPassage(MasteryCourse.mormon, "2 Nephi 2:25", "The Fall and human joy"),
  MasteryPassage(MasteryCourse.mormon, "2 Nephi 2:27", "Agency and eternal consequences"),
  MasteryPassage(MasteryCourse.mormon, "2 Nephi 26:33", "Christ invites everyone"),
  MasteryPassage(MasteryCourse.mormon, "2 Nephi 28:30", "Receiving knowledge gradually"),
  MasteryPassage(MasteryCourse.mormon, "2 Nephi 32:3", "Guidance from Christ's teachings"),
  MasteryPassage(MasteryCourse.mormon, "2 Nephi 32:8–9", "Prayer and spiritual direction"),
  MasteryPassage(MasteryCourse.mormon, "Mosiah 2:17", "Serving God through serving others"),
  MasteryPassage(MasteryCourse.mormon, "Mosiah 2:41", "The blessings of obedience"),
  MasteryPassage(MasteryCourse.mormon, "Mosiah 3:19", "Overcoming selfishness through Christ"),
  MasteryPassage(MasteryCourse.mormon, "Mosiah 4:9", "Trust in God's wisdom"),
  MasteryPassage(MasteryCourse.mormon, "Mosiah 18:8–10", "Baptism and caring for others"),
  MasteryPassage(MasteryCourse.mormon, "Alma 7:11–13", "Christ understands human suffering"),
  MasteryPassage(MasteryCourse.mormon, "Alma 34:9–10", "The infinite sacrifice"),
  MasteryPassage(MasteryCourse.mormon, "Alma 39:9", "Turning away from sexual sin"),
  MasteryPassage(MasteryCourse.mormon, "Alma 41:10", "Wrongdoing cannot bring true happiness"),
  MasteryPassage(MasteryCourse.mormon, "Helaman 5:12", "Building on Christ as a foundation"),
  MasteryPassage(MasteryCourse.mormon, "3 Nephi 11:10–11", "The Savior introduces Himself"),
  MasteryPassage(MasteryCourse.mormon, "3 Nephi 12:48", "Becoming perfect like God"),
  MasteryPassage(MasteryCourse.mormon, "3 Nephi 27:20", "Repentance, baptism and sanctification"),
  MasteryPassage(MasteryCourse.mormon, "Ether 12:6", "Faith before a spiritual witness"),
  MasteryPassage(MasteryCourse.mormon, "Ether 12:27", "Weakness transformed through grace"),
  MasteryPassage(MasteryCourse.mormon, "Moroni 7:45–48", "Developing Christlike charity"),
  MasteryPassage(MasteryCourse.mormon, "Moroni 10:4–5", "Seeking a witness through prayer"),
  MasteryPassage(MasteryCourse.covenants, "Joseph Smith—History 1:15–20", "Joseph's prayer and First Vision"),
  MasteryPassage(MasteryCourse.covenants, "D&C 1:30", "The restored Church's mission"),
  MasteryPassage(MasteryCourse.covenants, "D&C 1:37–38", "God's words through His servants"),
  MasteryPassage(MasteryCourse.covenants, "D&C 6:36", "Trusting Christ instead of fear"),
  MasteryPassage(MasteryCourse.covenants, "D&C 8:2–3", "Revelation in mind and heart"),
  MasteryPassage(MasteryCourse.covenants, "D&C 13:1", "Restoration of the Aaronic Priesthood"),
  MasteryPassage(MasteryCourse.covenants, "D&C 18:10–11", "The value of every soul"),
  MasteryPassage(MasteryCourse.covenants, "D&C 18:15–16", "Joy in helping others repent"),
  MasteryPassage(MasteryCourse.covenants, "D&C 19:16–19", "Christ's suffering for repentant people"),
  MasteryPassage(MasteryCourse.covenants, "D&C 21:4–6", "Following prophetic counsel"),
  MasteryPassage(MasteryCourse.covenants, "D&C 29:10–11", "Christ's eventual return"),
  MasteryPassage(MasteryCourse.covenants, "D&C 49:15–17", "Marriage in God's plan"),
  MasteryPassage(MasteryCourse.covenants, "D&C 58:42–43", "Repentance and forgiveness"),
  MasteryPassage(MasteryCourse.covenants, "D&C 64:9–11", "Forgiving others"),
  MasteryPassage(MasteryCourse.covenants, "D&C 76:22–24", "Witness of the living Christ"),
  MasteryPassage(MasteryCourse.covenants, "D&C 82:10", "God's promises and obedience"),
  MasteryPassage(MasteryCourse.covenants, "D&C 84:20–22", "Ordinances and divine power"),
  MasteryPassage(MasteryCourse.covenants, "D&C 88:118", "Learning through study and faith"),
  MasteryPassage(MasteryCourse.covenants, "D&C 89:18–21", "Blessings of the Word of Wisdom"),
  MasteryPassage(MasteryCourse.covenants, "D&C 107:8", "Melchizedek Priesthood authority"),
  MasteryPassage(MasteryCourse.covenants, "D&C 121:36, 41–42", "Righteous exercise of priesthood authority"),
  MasteryPassage(MasteryCourse.covenants, "D&C 130:22–23", "The nature of the Godhead"),
  MasteryPassage(MasteryCourse.covenants, "D&C 131:1–4", "Celestial glory and eternal marriage"),
  MasteryPassage(MasteryCourse.covenants, "D&C 135:3", "Joseph Smith's contributions to the Restoration"),
];

class MasteryReading {
  const MasteryReading(this.verses, this.first, this.edition, {this.verseNumbers});
  final List<String> verses;
  final int first;
  final String edition;
  final List<int>? verseNumbers;
  int verseNumber(int index) => verseNumbers?[index] ?? first + index;
}

MasteryReading? masteryReading(MasteryPassage passage, BibleData data,
    ScriptureText texts, HistoricalScripture? bom) {
  // Prefer individually verified historical passage bodies. These do not
  // imply that the rest of their chapters have been transcribed.
  final historical = masteryHistoricalPassages[passage.reference];
  if (historical != null) {
    final range = RegExp(r':(\d+)(?:[–-](\d+))?$').firstMatch(passage.reference)!;
    final first = int.parse(range.group(1)!);
    final last = int.parse(range.group(2) ?? range.group(1)!);
    if (historical.length != last - first + 1) return null;
    final edition = passage.reference.startsWith('D&C ')
        ? 'Doctrine & Covenants · 1921 edition'
        : 'Pearl of Great Price · 1902 edition';
    return MasteryReading(historical, first, edition);
  }
  // Remaining D&C references use verified complete historical sections.
  // Never synthesize missing verses or silently load the modern edition.
  if (passage.course == MasteryCourse.covenants) {
    if (passage.reference == 'D&C 121:36, 41–42') {
      final section = historicalDcText[121];
      const numbers = [36, 41, 42];
      if (section == null || section.length < numbers.last) return null;
      return MasteryReading([for (final n in numbers) section[n - 1]], 36,
        'Doctrine & Covenants · 1921 edition', verseNumbers: numbers);
    }
    final dc = RegExp(r'^D&C (\d+):(\d+)(?:[–-](\d+))?$').firstMatch(passage.reference);
    if (dc == null) return null;
    final chapter = int.parse(dc.group(1)!);
    final first = int.parse(dc.group(2)!);
    final last = int.parse(dc.group(3) ?? dc.group(2)!);
    final section = historicalDcText[chapter];
    if (section == null || first < 1 || last < first || last > section.length) return null;
    return MasteryReading(section.sublist(first - 1, last), first,
      'Doctrine & Covenants · 1921 edition');
  }
  final match = RegExp(r'^(.+?)\s+(\d+):(\d+)(?:[–-](\d+))?$')
      .firstMatch(passage.reference);
  if (match == null) return null;
  final name = match.group(1)!;
  final chapter = int.parse(match.group(2)!);
  final first = int.parse(match.group(3)!);
  final last = int.parse(match.group(4) ?? match.group(3)!);
  List<String>? verses;
  var edition = 'King James Version';
  if (passage.course == MasteryCourse.mormon) {
    edition = 'Book of Mormon · 1920 edition';
    if (bom == null) return null;
    for (final book in bom.books) {
      if (book.name == name && chapter <= book.chapters.length) {
        verses = book.chapters[chapter - 1];
        break;
      }
    }
  } else if (passage.course == MasteryCourse.old ||
      passage.course == MasteryCourse.newTestament) {
    for (final book in data.books) {
      if ((book.name == name || (name == 'Psalm' && book.name == 'Psalms'))
          && chapter <= book.chapters) {
        verses = texts.chapterVerses(WwTranslation.kjv, data, book.start + chapter - 1);
        break;
      }
    }
  }
  if (verses == null || first < 1 || last > verses.length || last < first) return null;
  return MasteryReading(verses.sublist(first - 1, last), first, edition);
}
