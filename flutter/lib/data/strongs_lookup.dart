import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'bundled_gzip.dart';

final _words = RegExp(r"[A-Za-z]+(?:['’][A-Za-z]+)*");
String _token(String value) => value.toLowerCase().replaceAll('’', "'");

/// Token index, rather than a search for the same English spelling, distinguishes
/// repeated occurrences. Punctuation and whitespace aren't selectable words.
int? strongWordAt(String line, int offset) {
  if (offset < 0 || offset >= line.length) return null;
  for (final (index, match) in _words.allMatches(line).indexed) {
    if (match.start <= offset && offset < match.end) return index;
  }
  return null;
}

String? strongWordLabel(String line, int index) =>
    _words.allMatches(line).elementAtOrNull(index)?.group(0);

int strongVerseFingerprint(String verse) {
  final normalized = _words.allMatches(verse).map((m) => _token(m.group(0)!)).join(' ');
  var hash = 2166136261;
  for (final c in normalized.codeUnits) {
    hash = ((hash ^ c) * 16777619) & 0xffffffff;
  }
  return hash;
}

class StrongDefinition {
  const StrongDefinition(this.id, this.lemma, this.transliteration, this.definition);
  final String id, lemma, transliteration, definition;
  String get language => id.startsWith('H') ? 'Hebrew / Aramaic' : 'Greek';
}

class StrongParallel {
  const StrongParallel(this.matchedWord, this.definition, this.reference,
    this.verse, {required this.relatedWording});
  final String matchedWord, reference, verse;
  final StrongDefinition definition;
  final bool relatedWording;
}

Map<String, dynamic> _decodeAsset(Uint8List bytes) =>
    (jsonDecode(inflateBundledJson(bytes)) as Map).cast<String, dynamic>();

/// Lazily decode one book at a time and keep at most two book indexes.
class StrongLookup {
  StrongLookup({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;
  static final shared = StrongLookup();
  final AssetBundle _bundle;
  Future<Map<String, dynamic>>? _definitions;
  final _englishShards = <int, Future<Map<String, dynamic>>>{};
  final _books = <int, Future<Map<String, dynamic>>>{};

  Future<Map<String, dynamic>> _asset(String path) async {
    final bytes = await _bundle.load(path);
    return compute(_decodeAsset, bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
  }

  /// Related biblical equivalents for a historical English text. A matched
  /// Strong's ID applies to the displayed KJV example, never to the historical
  /// text. Do not stem, guess IDs, or silently substitute another word.
  Future<List<StrongParallel>> relatedEnglish(String value) async {
    final word = _token(value.trim());
    final matches = _words.allMatches(word).toList();
    if (matches.length != 1 || matches.first.group(0) != word) return const [];
    try {
      Future<Map<String, dynamic>> shard(String spelling) async {
        final bucket = strongVerseFingerprint(spelling) & 127;
        final cached = _englishShards.remove(bucket) ??
          _asset('assets/strongs/english-${bucket.toString().padLeft(3, '0')}.json.gz');
        _englishShards[bucket] = cached;
        while (_englishShards.length > 4) {
          _englishShards.remove(_englishShards.keys.first);
        }
        return cached;
      }
      final english = await shard(word);
      final dictionary = await (_definitions ??= _asset('assets/strongs/lexicon.json.gz'));
      final results = <StrongParallel>[];
      final seen = <String>{};
      void collect(Map<String, dynamic> source, String spelling, String language, int max, {Set<String>? only}) {
        final rows = source[spelling];
        if (rows is! List) return;
        var count = 0;
        for (final row in rows) {
          if (row case [String ident, String reference, String verse, int _]) {
            if (!ident.startsWith(language) || seen.contains(ident) ||
                (only != null && !only.contains(ident))) { continue; }
            if (dictionary[ident] case [String lemma, String transliteration, String definition]) {
              results.add(StrongParallel(spelling,
                StrongDefinition(ident, lemma, transliteration, definition),
                reference, verse, relatedWording: spelling != word));
              seen.add(ident);
              if (++count == max) break;
            }
          }
        }
      }
      collect(english, word, 'H', 4);
      // This specific synonym is curated for the documented “mysteries of
      // God” use, with IDs actually tagged on “secret” in the KJV (Job 15:8
      // and Daniel 2:19). It is not an asserted source-language alignment.
      if (results.isEmpty && (word == 'mystery' || word == 'mysteries')) {
        collect(await shard('secret'), 'secret', 'H', 2, only: {'H5475', 'H7328'});
      }
      collect(english, word, 'G', 2);
      return results;
    } catch (_) {
      _englishShards.clear();
      _definitions = null;
      rethrow;
    }
  }

  Future<List<StrongDefinition>> word(int book, int chapter, int verse, String text, int index) async {
    if (book < 0 || book > 65 || index < 0 || strongWordLabel(text, index) == null) return const [];
    final pending = _books.remove(book) ?? _asset('assets/strongs/book-$book.json.gz');
    _books[book] = pending;
    while (_books.length > 2) {
      _books.remove(_books.keys.first);
    }
    try {
      final rows = await pending;
      final row = rows['$chapter:$verse'];
      if (row is! List || row.length != 2 || row[0] != strongVerseFingerprint(text) || row[1] is! Map) {
        return const [];
      }
      final ids = (row[1] as Map)['$index'];
      if (ids is! List || ids.isEmpty) return const [];
      final dictionary = await (_definitions ??= _asset('assets/strongs/lexicon.json.gz'));
      final results = <StrongDefinition>[];
      for (final id in ids.whereType<String>()) {
        if (dictionary[id] case [String lemma, String transliteration, String definition]) {
          results.add(StrongDefinition(id, lemma, transliteration, definition));
        }
      }
      return results;
    } catch (_) {
      if (identical(_books[book], pending)) _books.remove(book);
      _definitions = null;
      rethrow;
    }
  }
}
