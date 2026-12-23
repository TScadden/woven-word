/// Stable chapter identities for the actual scripture corpora shipped by Abide.
/// Bible keys describe canonical KJV chapters, independent of translation.
/// Historical data uses edition-specific numbering: an edition with different
/// chapter boundaries must not reuse either historical namespace.
const bibleChapterCounts = <int>[
  50,
  40,
  27,
  36,
  34,
  24,
  21,
  4,
  31,
  24,
  22,
  25,
  29,
  36,
  10,
  13,
  10,
  42,
  150,
  31,
  12,
  8,
  66,
  52,
  5,
  48,
  12,
  14,
  3,
  9,
  1,
  4,
  7,
  3,
  3,
  3,
  2,
  14,
  4,
  28,
  16,
  24,
  21,
  28,
  16,
  16,
  13,
  6,
  6,
  4,
  4,
  5,
  3,
  6,
  4,
  3,
  1,
  13,
  5,
  5,
  3,
  5,
  1,
  1,
  1,
  22,
];
const bom1920ChapterCounts = <int>[
  22,
  33,
  7,
  1,
  1,
  1,
  1,
  29,
  63,
  16,
  30,
  1,
  9,
  15,
  10,
];
const dc1921SectionCount = 136;

String bibleCompletionKey(int book, int chapter) => 'bible:b${book}c$chapter';
String bomCompletionKey(int book, int chapter) => 'bom1920:b${book}c$chapter';
String dcCompletionKey(int section) => 'dc1921:s$section';

bool validChapterCompletion(String key) {
  final chapter = RegExp(r'^(bible|bom1920):b(\d+)c(\d+)$').firstMatch(key);
  if (chapter != null) {
    final book = int.tryParse(chapter.group(2)!) ?? -1;
    final number = int.tryParse(chapter.group(3)!) ?? 0;
    final bible = chapter.group(1) == 'bible';
    final counts = bible ? bibleChapterCounts : bom1920ChapterCounts;
    return book >= 0 &&
        book < counts.length &&
        number >= 1 &&
        number <= counts[book] &&
        key ==
            (bible
                ? bibleCompletionKey(book, number)
                : bomCompletionKey(book, number));
  }
  final section = RegExp(r'^dc1921:s(\d+)$').firstMatch(key);
  final number = int.tryParse(section?.group(1) ?? '') ?? 0;
  return number >= 1 &&
      number <= dc1921SectionCount &&
      key == dcCompletionKey(number);
}

Iterable<String> bibleCompletionKeys(int book, int chapters) sync* {
  for (var i = 1; i <= chapters; i++) {
    yield bibleCompletionKey(book, i);
  }
}

Iterable<String> bomCompletionKeys(int book, int chapters) sync* {
  for (var i = 1; i <= chapters; i++) {
    yield bomCompletionKey(book, i);
  }
}

Iterable<String> dcCompletionKeys() sync* {
  for (var i = 1; i <= dc1921SectionCount; i++) {
    yield dcCompletionKey(i);
  }
}

class ChapterReadingProgress {
  const ChapterReadingProgress(this.completed, this.total);
  final int completed, total;

  factory ChapterReadingProgress.forKeys(
    Set<String> completions,
    Iterable<String> keys,
  ) {
    final valid = keys.where(validChapterCompletion).toSet();
    return ChapterReadingProgress(
      valid.where(completions.contains).length,
      valid.length,
    );
  }

  double get fraction => total <= 0 ? 0 : (completed / total).clamp(0.0, 1.0);

  /// One completed chapter of a large book must never look like zero, and
  /// rounding must never suggest that an unfinished volume is 100% complete.
  String get percentage {
    if (total <= 0 || completed == 0) return '0%';
    if (completed >= total) return '100%';
    final rounded = (fraction * 100).clamp(0.1, 99.9).toStringAsFixed(1);
    return '${rounded.endsWith('.0') ? rounded.substring(0, rounded.length - 2) : rounded}%';
  }
}
