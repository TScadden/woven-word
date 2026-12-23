import 'chapter_completion.dart';

/// A reader position uses a numbered verse/paragraph in a specific, known
/// edition, plus a relative position inside that verse. Never use a chapter
/// completion record to infer an actual reading position.
class ReadingPlace {
  const ReadingPlace(
    this.edition,
    this.book,
    this.chapter,
    this.verse, [
    this.fraction = 0,
  ]);
  final String edition;
  final int book, chapter, verse;
  final double fraction;

  bool get valid =>
      verse > 0 &&
      verse <= 1000 &&
      fraction.isFinite &&
      fraction >= 0 &&
      fraction < 1 &&
      switch (edition) {
        'bible' => validChapterCompletion(bibleCompletionKey(book, chapter)),
        'bom1920' => validChapterCompletion(bomCompletionKey(book, chapter)),
        'dc1921' =>
          book == 0 && chapter >= 1 && chapter <= dc1921SectionCount + 1,
        _ => false,
      };

  List<Object> toJson() => [edition, book, chapter, verse, fraction];

  static ReadingPlace? fromJson(Object? value) {
    if (value case [
      String edition,
      int book,
      int chapter,
      int verse,
      num fraction,
    ]) {
      final result = ReadingPlace(
        edition,
        book,
        chapter,
        verse,
        fraction.toDouble(),
      );
      return result.valid ? result : null;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is ReadingPlace &&
      other.edition == edition &&
      other.book == book &&
      other.chapter == chapter &&
      other.verse == verse &&
      other.fraction == fraction;
  @override
  int get hashCode => Object.hash(edition, book, chapter, verse, fraction);
}

/// First unfinished item in canonical order, independent of visit history.
int? nextUnread(int count, Set<String> completed, String Function(int) keyFor) {
  for (var i = 1; i <= count; i++) {
    if (!completed.contains(keyFor(i))) return i;
  }
  return null;
}
