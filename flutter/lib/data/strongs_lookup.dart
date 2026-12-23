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

Map<String, dynamic> _decodeAsset(Uint8List bytes) =>
    (jsonDecode(inflateBundledJson(bytes)) as Map).cast<String, dynamic>();

/// Lazily decode one book at a time and keep at most two book indexes.
class StrongLookup {
  StrongLookup({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;
  static final shared = StrongLookup();
  final AssetBundle _bundle;
  Future<Map<String, dynamic>>? _definitions;
  final _books = <int, Future<Map<String, dynamic>>>{};

  Future<Map<String, dynamic>> _asset(String path) async {
    final bytes = await _bundle.load(path);
    return compute(_decodeAsset, bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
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
