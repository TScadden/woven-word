import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'bundled_gzip.dart';
import 'historical_dc_text.dart';

/// Offline historical scan transcription. The machine-read sections are
/// deliberately separate from the individually proofread Mastery readings.
class HistoricalDcReading {
  const HistoricalDcReading(this.paragraphs, this.review, {required this.proofread, this.numbered = true});
  final List<String> paragraphs;
  final Set<int> review;
  final bool proofread;
  final bool numbered;
}

class HistoricalDcCorpus {
  const HistoricalDcCorpus(this.sections, this.declaration);
  final Map<int, HistoricalDcReading> sections;
  final HistoricalDcReading declaration;

  static Future<HistoricalDcCorpus>? _cached;
  static Future<HistoricalDcCorpus> load() => _cached ??= _load();
  static Future<HistoricalDcCorpus> retry() {
    _cached = null;
    return load();
  }
  static Future<HistoricalDcCorpus> _load() async {
    try {
      return await compute(_parse, await loadBundledBytes('assets/dc1921/readable.json.gz'));
    } catch (_) {
      _cached = null;
      rethrow;
    }
  }

  HistoricalDcReading? reading(int section) => section == 137 ? declaration : sections[section];

  static HistoricalDcCorpus parse(String source) {
    final root = jsonDecode(source) as Map<String, dynamic>;
    if (root['edition'] != '1921 edition, 1923 printing') {
      throw const FormatException('Unexpected historical edition');
    }
    final sections = <int, HistoricalDcReading>{};
    final raw = root['sections'] as Map<String, dynamic>;
    for (var i = 1; i <= 136; i++) {
      final row = raw['$i'] as Map<String, dynamic>;
      final verses = List<String>.unmodifiable(List<String>.from(row['verses'] as List));
      final review = Set<int>.unmodifiable(List<int>.from(row['review'] as List));
      if (verses.isEmpty || verses.any((v) => v.trim().isEmpty) ||
          review.any((v) => v < 1 || v > verses.length)) {
        throw const FormatException('Invalid historical verse data');
      }
      final verified = historicalDcText[i];
      if (verified != null && verified.length != verses.length) {
        throw const FormatException('Historical verse count mismatch');
      }
      sections[i] = HistoricalDcReading(verified ?? verses,
        verified == null ? review : const {},
        proofread: verified != null);
    }
    if (raw.length != 136 || sections.values.fold<int>(0, (n, r) => n + r.paragraphs.length) != 3584) {
      throw const FormatException('Incomplete historical edition');
    }
    final decl = List<String>.unmodifiable(List<String>.from(root['declaration'] as List));
    if (decl.length != 11 || decl.any((v) => v.trim().isEmpty)) {
      throw const FormatException('Incomplete historical declaration');
    }
    return HistoricalDcCorpus(Map.unmodifiable(sections),
      HistoricalDcReading(decl, const {}, proofread: true, numbered: false));
  }
}

HistoricalDcCorpus _parse(Uint8List bytes) => HistoricalDcCorpus.parse(inflateBundledJson(bytes));
