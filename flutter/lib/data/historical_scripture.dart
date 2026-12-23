import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'bundled_gzip.dart';

const historicalBomBookNames = <String>['1 Nephi', '2 Nephi', 'Jacob', 'Enos',
  'Jarom', 'Omni', 'Words of Mormon', 'Mosiah', 'Alma', 'Helaman',
  '3 Nephi', '4 Nephi', 'Mormon', 'Ether', 'Moroni'];

const historicalBomCredit =
    '1920 English edition · public domain in the United States. Digital transcription: WordCruncher and BYU Office of Digital Humanities (OpenScripture, CC BY 4.0). Extracted 1920 text only; formatted for Abide. Independent study companion, not an official Church publication.';

class HistoricalBook {
  const HistoricalBook(this.name, this.chapters);

  final String name;
  final List<List<String>> chapters;
}

class HistoricalScripture {
  const HistoricalScripture(this.books);

  final List<HistoricalBook> books;

  static HistoricalScripture fromJson(String json) {
    final books = (jsonDecode(json) as List).map((row) {
      final book = row as Map<String, dynamic>;
      return HistoricalBook(
        book['name'] as String,
        (book['chapters'] as List)
            .map((chapter) => List<String>.from(chapter as List))
            .toList(growable: false),
      );
    }).toList(growable: false);
    return HistoricalScripture(books);
  }

  static Future<HistoricalScripture> load() async => compute(
      _parseHistorical,
      await loadBundledBytes('assets/bom1920.json.gz'));

  (HistoricalBook, int, int)? address(String query) {
    final m = RegExp(r'^(.+?)\s+(\d+)(?::(\d+))?$', caseSensitive: false)
        .firstMatch(query.trim());
    if (m == null) return null;
    final name = m.group(1)!.toLowerCase();
    final ch = int.tryParse(m.group(2)!) ?? 0;
    final verse = int.tryParse(m.group(3) ?? '1') ?? 0;
    for (final book in books) {
      if (book.name.toLowerCase() != name) continue;
      if (ch < 1 || ch > book.chapters.length ||
          verse < 1 || verse > book.chapters[ch - 1].length) {
        return null;
      }
      return (book, ch, verse);
    }
    return null;
  }
}

HistoricalScripture _parseHistorical(Uint8List bytes) =>
    HistoricalScripture.fromJson(inflateBundledJson(bytes));
