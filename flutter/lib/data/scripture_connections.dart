import 'bible_data.dart';
import 'historical_scripture.dart';
import 'library_search.dart';
import 'mastery_historical_passages.dart';
import 'scripture_text.dart';
import 'tradition.dart';

enum ConnectionVolume {
  bible('Bible', 'Bible'),
  mormon('Book of Mormon', 'Book of Mormon · 1920'),
  dc('D&C', 'Doctrine & Covenants · 1921');
  const ConnectionVolume(this.label, this.edition);
  final String label;
  final String edition;
}

/// A verified reference to scripture available in the app. Bible references
/// use the same chapter/verse indices as the existing reader.
class ConnectionNode {
  const ConnectionNode(this.reference, this.volume, this.verses, {this.bible});

  final String reference;
  final ConnectionVolume volume;
  final List<String> verses;
  final (int, int)? bible;

  String get excerpt => verses.join(' ');
}

class ScriptureConnection {
  const ScriptureConnection(this.target, this.explanation, this.source,
      {this.theme});
  final ConnectionNode target;
  final String explanation;
  final String source;
  final String? theme;
}

class _ThemeLink {
  const _ThemeLink(this.a, this.b, this.theme, this.explanation);
  final String a;
  final String b;
  final String theme;
  final String explanation;
}

// Independently written, explicitly thematic links; not official LDS cross-
// references. Each pair was checked against the bundled KJV, 1920 Book of
// Mormon, and 1921/1923 D&C passage bodies. Other Bible links come from the
// existing OpenBible.info/TSK dataset, not generated or inferred at runtime.
const _themeLinks = [
  _ThemeLink('Zephaniah 3:17', 'Luke 15:7', 'Joy',
      'Zephaniah describes God rejoicing over His people. Jesus describes heaven rejoicing over a person who repents. Both connect divine joy with salvation.'),
  _ThemeLink('Zephaniah 3:17', '3 Nephi 17:20', 'Joy',
      'Zephaniah pictures God rejoicing over His people. In 3 Nephi, Jesus blesses the people for their faith and says His joy is full.'),
  _ThemeLink('Zephaniah 3:17', 'Isaiah 62:5', 'Rejoicing',
      'Both prophetic passages describe God rejoicing over His people. Isaiah uses the image of a bridegroom rejoicing over a bride.'),
  _ThemeLink('Zephaniah 3:17', 'D&C 18:15–16', 'Joy',
      'Zephaniah describes divine joy in rescuing His people. These D&C verses promise joy in helping even one soul return to God.'),
  _ThemeLink('Luke 15:7', 'D&C 18:15–16', 'Repentance',
      'Jesus teaches that heaven rejoices when one sinner repents. D&C emphasizes the joy of bringing one soul to God.'),
  _ThemeLink('Luke 15:7', '3 Nephi 17:20', 'Joy',
      'Jesus speaks of heaven rejoicing over repentance in Luke and expresses His own joy in the people’s faith in 3 Nephi.'),
  _ThemeLink('John 3:16', '2 Nephi 26:33', 'Love',
      'John describes God’s love for the world and the gift of His Son. Nephi teaches that the Lord invites everyone to receive His goodness.'),
  _ThemeLink('John 3:16', '1 John 4:9', 'Love',
      'Both passages describe God’s love made visible in sending His Son so people can have life through Him.'),
  _ThemeLink('John 3:16', 'D&C 18:10–11', 'Salvation',
      'John explains why God gave His Son. D&C emphasizes the value of souls and the Redeemer’s suffering so people may repent and come to Him.'),
  _ThemeLink('James 1:5', 'D&C 8:2–3', 'Revelation',
      'James encourages people to ask God for wisdom. D&C describes the Holy Ghost communicating in the mind and heart.'),
];

/// Only two small, independently selected passages from the bundled 1920
/// Book of Mormon. A regression test compares these exact strings to the
/// actually bundled asset, and the reading view labels the historical edition.
const connectionBomExcerpts = <String, List<String>>{
  '3 Nephi 17:20': [
    'And they arose from the earth, and he said unto them: Blessed are ye because of your faith. And now behold, my joy is full.',
  ],
  '2 Nephi 26:33': [
    'For none of these iniquities come of the Lord; for he doeth that which is good among the children of men; and he doeth nothing save it be plain unto the children of men; and he inviteth them all to come unto him and partake of his goodness; and he denieth none that come unto him, black and white, bond and free, male and female; and he remembereth the heathen; and all are alike unto God, both Jew and Gentile.',
  ],
};

class ScriptureConnectionCatalog {
  const ScriptureConnectionCatalog(this.data, this.texts, this.translation);
  final BibleData data;
  final ScriptureText texts;
  final WwTranslation translation;

  String get historicalCredit => historicalBomCredit;

  ConnectionNode bible(int chapter, int verse) {
    final verses = texts.chapterVerses(translation, data, chapter);
    return ConnectionNode(data.refName(chapter, verse), ConnectionVolume.bible,
        verse > 0 && verse <= verses.length ? [verses[verse - 1]] : const [],
        bible: (chapter, verse));
  }

  ConnectionNode? node(String reference) {
    final bom = connectionBomExcerpts[reference];
    if (bom != null) {
      return ConnectionNode(reference, ConnectionVolume.mormon, bom);
    }
    if (reference.startsWith('D&C ')) {
      final dc = masteryHistoricalPassages[reference];
      return dc == null ? null : ConnectionNode(reference, ConnectionVolume.dc, dc);
    }
    final address = verseAddress(data, WwTradition.none, reference);
    return address == null ? null : bible(address.$1, address.$2);
  }

  List<ScriptureConnection> linksFrom(ConnectionNode center) {
    final results = <String, ScriptureConnection>{};
    for (final pair in _themeLinks) {
      final other = pair.a == center.reference
          ? pair.b
          : pair.b == center.reference
              ? pair.a
              : null;
      if (other != null) {
        final target = node(other);
        if (target != null && target.verses.isNotEmpty) {
          results[target.reference] = ScriptureConnection(
              target, pair.explanation, 'Thematic study link', theme: pair.theme);
        }
      }
    }
    final ref = center.bible;
    if (ref != null) {
      for (final row in data.verseConnections(ref.$1, ref.$2)) {
        final target = bible(row[0], row[1]);
        if (target.reference == center.reference) continue;
        results.putIfAbsent(target.reference, () => ScriptureConnection(
            target,
            'This verse is listed as a cross-reference to the central passage. Read both passages in context to explore the relationship.',
            'Recorded Bible cross-reference (OpenBible.info / TSK)'));
      }
    }
    return results.values.toList(growable: false);
  }
}
