import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/bible_data.dart';
import '../data/chapter_completion.dart';
import '../data/reading_place.dart';
import '../data/library_search.dart';
import '../data/scripture_text.dart';
import '../data/strongs_lookup.dart';
import '../data/study_reflections.dart';
import '../data/tradition.dart';
import '../data/user_data.dart';
import '../widgets/verse_matches.dart';
import '../widgets/chapter_completion.dart';
import '../widgets/reading_anchor.dart';
import '../widgets/study_bubble.dart';
import '../widgets/chapter_swipe.dart';
import '../widgets/reader_appearance.dart';
import '../widgets/word_tap_text.dart';
import '../widgets/reader_sheet.dart';
import 'notebook.dart';
import 'historical_reader.dart';

const _tints = [Color(0xffffdf88), Color(0xffb1e8a7), Color(0xffa9dcff),
    Color(0xffffbacc), Color(0xffd4baff)];

class ScriptureShelf extends StatefulWidget {
  const ScriptureShelf({super.key, required this.data, required this.texts,
    required this.read, this.explore, this.store, this.resumeRead});
  final BibleData data;
  final ScriptureText texts;
  final Future<void> Function(int, int, int?) read;
  final Future<void> Function(int, int, double)? resumeRead;
  final void Function(int, int)? explore;
  final UserDataStore? store;
  @override
  State<ScriptureShelf> createState() => ScriptureShelfState();
}

class ScriptureShelfState extends State<ScriptureShelf> {
  String query = '';
  bool? old;
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _open(int ch, int v) async {
    FocusScope.of(context).unfocus();
    await widget.read(ch, v, null);
    if (mounted) setState(() {});
  }

  Set<String> get _completed {
    final data = widget.store?.data;
    return data?.completedChaptersFor(data.activeProfileId) ?? const {};
  }

  Future<void> _openHistorical(Widget page) async {
    await Navigator.push<void>(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() {});
  }

  void _volume(bool isOld) => setState(() => old = isOld);

  /// The root tab hosts both the shelf and its in-place search/volume views.
  /// Consume back here before the shell returns to the previous tab.
  bool handleInlineBack() {
    if (query.isNotEmpty) {
      FocusScope.of(context).unfocus();
      search.clear();
      setState(() => query = '');
      return true;
    }
    if (old != null) {
      FocusScope.of(context).unfocus();
      setState(() => old = null);
      return true;
    }
    return false;
  }

  Widget _cover(String title, String edition, String count, IconData icon,
      Color top, Color bottom, VoidCallback tap, Color countColor,
      ChapterReadingProgress progress, String unit) {
    final radius = BorderRadius.circular(21);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(child: Semantics(button: true, child: Material(
        color: bottom, borderRadius: radius, clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: tap, child: Container(
          decoration: BoxDecoration(borderRadius: radius, gradient: LinearGradient(
            colors: [top, bottom], begin: Alignment.topLeft, end: Alignment.bottomRight)),
          padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
          child: Stack(children: [
            Positioned(left: 0, top: 1, bottom: 1, width: 5,
              child: DecoratedBox(decoration: BoxDecoration(color: Colors.black26,
                borderRadius: BorderRadius.circular(4)))),
            Positioned(left: 9, right: 0, top: 1, bottom: 1,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, color: const Color(0xffffdf88), size: 43),
                const SizedBox(height: 16),
                Text(title, textAlign: TextAlign.center, style: const TextStyle(
                  color: Colors.white, fontSize: 19, height: 1.13, fontWeight: FontWeight.w900)),
                const SizedBox(height: 7),
                Text(edition, textAlign: TextAlign.center, style: const TextStyle(
                  color: Color(0xffe2ebff), fontSize: 12, fontWeight: FontWeight.w600)),
              ])),
          ]),
        )),
      ))),
      const SizedBox(height: 7),
      Text(count, textAlign: TextAlign.center, style: TextStyle(fontSize: 12,
        color: countColor, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      ChapterProgressCaption(progress: progress, unit: unit, compact: true, color: countColor),
    ]);
  }

  Future<void> _bookmarks() async {
    final store = widget.store;
    if (store == null) return;
    final user = store.data;
    final refs = <(int, int)>[];
    final historical = <(String, int, int, int)>[];
    for (final key in user.bookmarksFor(user.activeProfileId)) {
      final h = parseHistoricalBookmark(key);
      if (h != null) { historical.add(h); continue; }
      final ref = parseVerseKey(key);
      if (ref == null || ref.$1 >= widget.data.books.length || ref.$2 < 1) continue;
      final book = widget.data.books[ref.$1];
      if (ref.$2 > book.chapters) continue;
      final ch = book.start + ref.$2 - 1;
      if (ref.$3 < 1 || ref.$3 > widget.data.chapters[ch].v) continue;
      refs.add((ch, ref.$3));
    }
    refs.sort((a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1));
    final selected = await showModalBottomSheet<Object>(context: context,
      useSafeArea: true, showDragHandle: true, isScrollControlled: true,
      builder: (ctx) => SafeArea(child: ListView(shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
          const Text('Bookmarks', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          if (refs.isEmpty && historical.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('No saved verses yet. Open the verse actions in a scripture reader to bookmark it.')),
          for (final ref in refs) ListTile(leading: const Icon(Icons.bookmark_rounded),
            title: Text(widget.data.refName(ref.$1, ref.$2)),
            subtitle: Text(widget.texts.verseText(WwTranslation.kjv, widget.data, ref.$1, ref.$2),
              maxLines: 2, overflow: TextOverflow.ellipsis),
            onTap: () => Navigator.pop(ctx, ref)),
          for (final ref in historical) ListTile(leading: const Icon(Icons.bookmark_rounded),
            title: Text(historicalBookmarkLabel(ref)), onTap: () => Navigator.pop(ctx, ref)),
        ])));
    if (!mounted || selected == null) return;
    if (selected is (int, int)) { _open(selected.$1, selected.$2); }
    if (selected is (String, int, int, int)) {
      await openHistoricalBookmark(context, selected, store);
      if (mounted) setState(() {});
    }
  }

  String? _resumeLabel(ReadingPlace place) {
    if (!place.valid) return null;
    if (place.edition == 'bible') {
      if (place.book >= widget.data.books.length) return null;
      final book = widget.data.books[place.book];
      if (place.chapter > book.chapters) return null;
      final chapter = book.start + place.chapter - 1;
      if (place.verse > widget.data.chapters[chapter].v) return null;
      return widget.data.refName(chapter, place.verse);
    }
    return historicalBookmarkLabel((place.edition, place.book, place.chapter, place.verse));
  }

  Future<void> _resume(ReadingPlace place) async {
    final store = widget.store;
    if (store == null || _resumeLabel(place) == null) return;
    if (place.edition == 'bible') {
      final chapter = widget.data.books[place.book].start + place.chapter - 1;
      if (widget.resumeRead != null) {
        await widget.resumeRead!(chapter, place.verse, place.fraction);
      } else {
        await widget.read(chapter, place.verse, null);
      }
    } else {
      await openHistoricalBookmark(context, (place.edition, place.book, place.chapter, place.verse), store,
        resumeFraction: place.fraction);
    }
    if (mounted) setState(() {});
  }

  Widget _nextUnread(int book, Set<String> completed) {
    final number = nextUnread(widget.data.books[book].chapters, completed,
      (n) => bibleCompletionKey(book, n));
    return NextUnreadButton(unit: 'chapter', number: number,
      onPressed: number == null ? null : () => _open(widget.data.books[book].start + number - 1, 1));
  }

  Widget _shelf(BuildContext context) {
    final data = widget.data;
    final ot = data.books.take(39).length;
    final nt = data.books.skip(39).length;
    final completed = _completed;
    ChapterReadingProgress bibleProgress(bool old) => ChapterReadingProgress.forKeys(completed,
      [for (var i = 0; i < data.books.length; i++)
        if ((i < 39) == old) ...bibleCompletionKeys(i, data.books[i].chapters)]);
    final otProgress = bibleProgress(true);
    final ntProgress = bibleProgress(false);
    final bomProgress = ChapterReadingProgress.forKeys(completed,
      [for (var i = 0; i < bom1920ChapterCounts.length; i++) ...bomCompletionKeys(i, bom1920ChapterCounts[i])]);
    final dcProgress = ChapterReadingProgress.forKeys(completed, dcCompletionKeys());
    final model = widget.store?.data;
    final place = model?.readingPlaceFor(model.activeProfileId);
    final resumeLabel = place == null ? null : _resumeLabel(place);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final panel = dark ? const Color(0xff1b2f3e) : const Color(0xffe1efff);
    final countColor = dark ? const Color(0xffb9cad7) : const Color(0xff416078);
    Widget section(String title) => Padding(padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      section('Scripture library'),
      if (place != null && resumeLabel != null) ...[
        StudyBubble(key: const ValueKey('continue-reading'), face: panel,
          edge: Color.lerp(panel, theme.colorScheme.onSurface, .2)!,
          radius: 20, haptics: false, onPressed: () => _resume(place),
          child: Row(children: [
            Icon(Icons.auto_stories_rounded, color: studyInkOn(panel)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Continue reading', style: TextStyle(fontWeight: FontWeight.w900, color: studyInkOn(panel))),
              Text(resumeLabel, style: TextStyle(color: studyInkOn(panel))),
            ])),
            Icon(Icons.chevron_right_rounded, color: studyInkOn(panel)),
          ])),
        const SizedBox(height: 12),
      ],
      LayoutBuilder(builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final columns = constraints.maxWidth < 316 || scaler.scale(1) > 1.5 ? 1 : 2;
        final cardWidth = (constraints.maxWidth - (columns - 1) * 12) / columns;
        double textHeight(String value, TextStyle style, double width) {
          final painter = TextPainter(
            text: TextSpan(text: value, style: DefaultTextStyle.of(context).style.merge(style)),
            textDirection: Directionality.of(context), textScaler: scaler,
          )..layout(maxWidth: width);
          final result = painter.height;
          painter.dispose();
          return result;
        }
        const titleStyle = TextStyle(fontWeight: FontWeight.w900, fontSize: 19, height: 1.13);
        const editionStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);
        const countStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w700);
        final labels = [
          ('Old Testament', 'KJV', '$ot books'),
          ('New Testament', 'KJV', '$nt books'),
          ('Book of Mormon', '1920 edition', '15 books'),
          ('Doctrine & Covenants', '1921 edition', '136 sections'),
        ];
        // Preserve the chosen tall cards at normal size while accommodating
        // long labels, narrow screens and accessibility font scaling.
        final height = labels.fold<double>(250, (largest, pair) {
          final needed = 105 + textHeight(pair.$1, titleStyle, cardWidth - 37)
            + textHeight(pair.$2, editionStyle, cardWidth - 37)
            + textHeight(pair.$3, countStyle, cardWidth)
            + textHeight('100% read', countStyle, cardWidth) + 16;
          return needed > largest ? needed : largest;
        });
        return GridView.count(crossAxisCount: columns, mainAxisExtent: height,
          mainAxisSpacing: 14, crossAxisSpacing: 12, shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(), children: [
            _cover('Old Testament', 'KJV', '$ot books', Icons.history_edu_rounded,
              const Color(0xff4969c7), const Color(0xff253879), () => _volume(true), countColor, otProgress, 'chapters'),
            _cover('New Testament', 'KJV', '$nt books', Icons.auto_stories_rounded,
              const Color(0xff388cdb), const Color(0xff164b86), () => _volume(false), countColor, ntProgress, 'chapters'),
            _cover('Book of Mormon', '1920 edition', '15 books', Icons.menu_book_rounded,
              const Color(0xff269fba), const Color(0xff126079), () =>
                _openHistorical(HistoricalBomShelf(store: widget.store)), countColor, bomProgress, 'chapters'),
            _cover('Doctrine & Covenants', '1921 edition', '136 sections', Icons.description_rounded,
              const Color(0xff5973c4), const Color(0xff37477e), () =>
                _openHistorical(HistoricalDcSource(store: widget.store)), countColor, dcProgress, 'sections'),
          ]);
      }),
      if (widget.explore != null) ...[
        const SizedBox(height: 18), section('Study tools'),
        Material(color: panel, borderRadius: BorderRadius.circular(23),
          child: InkWell(borderRadius: BorderRadius.circular(23), onTap: () {
            final ch = data.parseSearch('John 3');
            if (ch != null) widget.explore!(ch, data.chapters[ch].v >= 16 ? 16 : 1);
          }, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xff267abc),
                borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.hub_rounded, color: Colors.white, size: 27)),
              const SizedBox(width: 12), const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text('Explore connections', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  SizedBox(height: 3), Text('Discover how verses connect', style: TextStyle(fontSize: 12))])),
              const Icon(Icons.chevron_right_rounded, color: Color(0xff69b7f4)),
            ])))),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final address = verseAddress(data, WwTradition.none, query);
    final results = searchLibrary(data: data, tradition: WwTradition.none, query: query);
    final books = query.isEmpty
        ? [for (var i = 0; i < data.books.length; i++) if ((i < 39) == old) i]
        : results.books;
    final shelf = query.isEmpty && old == null;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final completed = _completed;
    return Scaffold(
      appBar: AppBar(
        title: Text(old == null ? 'Scriptures' : old! ? 'Old Testament' : 'New Testament',
            style: const TextStyle(fontWeight: FontWeight.w900)),
        actions: [if (widget.store != null) IconButton(tooltip: 'Bookmarks',
          icon: const Icon(Icons.bookmarks_outlined), onPressed: _bookmarks)],
        leading: old != null ? IconButton(
          tooltip: 'Back to scripture library', icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() { old = null; query = ''; search.clear(); }),
        ) : null,
      ),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                filled: true, fillColor: dark ? const Color(0xff183950) : const Color(0xffe1efff),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: 'John 3:16 or a phrase',
                suffixIcon: query.isEmpty ? null : IconButton(
                  tooltip: 'Clear', icon: const Icon(Icons.close),
                  onPressed: () { search.clear(); setState(() => query = ''); },
                ),
              ),
              onChanged: (value) => setState(() => query = value.trim()),
              onSubmitted: (_) {
                if (address != null) {
                  _open(address.$1, address.$2);
                } else if (results.chapters.isNotEmpty) {
                  _open(results.chapters.first, 1);
                }
              },
            ),
          ),
          Expanded(child: ListView(
            key: ValueKey((query, old)),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            children: [
              if (shelf) _shelf(context) else ...[
                if (address != null)
                  ListTile(title: Text(data.refName(address.$1, address.$2)),
                      trailing: Icon(completed.contains(bibleCompletionKey(data.chapters[address.$1].b, data.chapters[address.$1].c))
                        ? Icons.check_circle_rounded : Icons.arrow_forward),
                      onTap: () => _open(address.$1, address.$2)),
                for (final ch in results.chapters)
                  ListTile(title: Text(data.chapterName(ch)),
                    trailing: completed.contains(bibleCompletionKey(data.chapters[ch].b, data.chapters[ch].c))
                      ? const Icon(Icons.check_circle_rounded, semanticLabel: 'Chapter complete') : null,
                    onTap: () => _open(ch, 1)),
                for (final i in books)
                  Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: ExpansionTile(
                      title: Text(data.books[i].name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      leading: const Icon(Icons.menu_book_rounded, color: Color(0xff279ae5)),
                      subtitle: ChapterProgressCaption(progress: ChapterReadingProgress.forKeys(
                        completed, bibleCompletionKeys(i, data.books[i].chapters)), unit: 'chapters'),
                      children: [_nextUnread(i, completed),
                        Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: Wrap(spacing: 6, children: [
                        for (var n = 1; n <= data.books[i].chapters; n++)
                          ChapterCompletionChip(number: n, completed: completed.contains(bibleCompletionKey(i, n)),
                            onPressed: () => _open(data.books[i].start + n - 1, 1)),
                      ]))],
                    )),
                if (query.length >= 3 && !RegExp(r'[0-9:]').hasMatch(query))
                  VerseMatches(key: ValueKey(query), data: data, texts: widget.texts,
                      translation: WwTranslation.kjv, tradition: WwTradition.none, query: query, open: _open)
                else if (books.isEmpty && results.chapters.isEmpty && address == null)
                  const Text('Try a book, a valid reference or a longer phrase.'),
              ],
            ],
          )),
        ]),
      ))),
    );
  }
}

class DailyReader extends StatefulWidget {
  const DailyReader({super.key, required this.data, required this.texts, required this.store,
      required this.chapter, required this.first, this.last, required this.links, this.resumeFraction});
  final BibleData data;
  final ScriptureText texts;
  final UserDataStore store;
  final int chapter;
  final int first;
  final int? last;
  final double? resumeFraction;
  final void Function(int, int) links;

  @override
  State<DailyReader> createState() => _DailyReaderState();
}

class _DailyReaderState extends State<DailyReader> with ReaderAppearanceState<DailyReader> {
  late int ch = widget.chapter;
  late int start = widget.first;
  late int? end = widget.last;
  late double? _resumeFraction = widget.resumeFraction;
  final _readingAnchor = ReadingAnchor();
  @override
  void dispose() {
    _readingAnchor.dispose();
    super.dispose();
  }
  ThemeData get _readerTheme => appearance.theme(Theme.of(context));
  Color get _green => _readerTheme.colorScheme.primary;
  Color get _ink => _readerTheme.colorScheme.onSurface;
  int revision = 0;
  UserData get data => widget.store.data;
  String get id => data.activeProfileId;
  String keyFor(int v) {
    final c = widget.data.chapters[ch];
    return verseKey(c.b, c.c, v);
  }

  Future<void> _save() async {
    setState(() => revision++);
    try {
      await widget.store.save();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save to this device.')));
      }
    }
  }

  Future<void> _wordStudy(int v, String line, int wordIndex) async {
    final word = strongWordLabel(line, wordIndex);
    if (word == null || !mounted) return;
    final chapter = widget.data.chapters[ch];
    final currentChapter = ch;
    final result = StrongLookup.shared.word(chapter.b, chapter.c, v, line, wordIndex);
    await showModalBottomSheet<void>(context: context, useSafeArea: true,
      isScrollControlled: true, showDragHandle: true,
      backgroundColor: _readerTheme.colorScheme.surface,
      builder: (ctx) => Theme(data: _readerTheme, child: Builder(builder: (ctx) =>
        Material(color: Theme.of(ctx).colorScheme.surface, child: SafeArea(
          child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ReaderSheetHeading(title: word, subtitle: '${widget.data.refName(currentChapter, v)} • KJV word study',
                icon: Icons.translate_rounded),
              const SizedBox(height: 16),
              FutureBuilder<List<StrongDefinition>>(future: result, builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) return const Text('Word study could not load. Close and tap the word again to retry.');
                final definitions = snapshot.data ?? const [];
                if (definitions.isEmpty) return const Text('No verified Strong’s entry is available for this word in the KJV edition.');
                final insight = readerWordContext(widget.data, widget.texts,
                  currentChapter, v, definitions.map((d) => d.id).toSet());
                final tradition = readerVerseTradition(widget.data, currentChapter, v);
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  for (final entry in definitions) ReaderDefinitionCard(
                    label: 'Strong’s ${entry.id} • ${entry.language}',
                    lemma: entry.lemma, transliteration: entry.transliteration,
                    definition: entry.definition),
                  if (insight != null) ...[
                    const SizedBox(height: 12),
                    const Text('In this verse', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                    Text(insight.body), Text(insight.sourceLabel),
                  ],
                  if (tradition != null) ...[
                    const SizedBox(height: 12),
                    Text(tradition.title, style: const TextStyle(fontWeight: FontWeight.w900)),
                    Text(tradition.body), Text(tradition.sourceLabel),
                  ],
                  const SizedBox(height: 16),
                  const Text('Historical concordance definitions are word meanings, not a complete interpretation of the verse. Tagged KJV: CrossWire / eBible.org. Hebrew dictionary: Open Scriptures (CC BY 4.0); Greek dictionary: Ulrik Sandborg-Petersen (CC0).'),
                  Wrap(children: [
                    TextButton(onPressed: () => launchUrl(Uri.parse('https://ebible.org/eng-kjv2006/'), mode: LaunchMode.externalApplication), child: const Text('Tagged KJV source')),
                    TextButton(onPressed: () => launchUrl(Uri.parse('https://github.com/openscriptures/HebrewLexicon'), mode: LaunchMode.externalApplication), child: const Text('Hebrew source')),
                    TextButton(onPressed: () => launchUrl(Uri.parse('https://creativecommons.org/licenses/by/4.0/'), mode: LaunchMode.externalApplication), child: const Text('CC BY 4.0')),
                    TextButton(onPressed: () => launchUrl(Uri.parse('https://github.com/morphgnt/strongs-dictionary-xml'), mode: LaunchMode.externalApplication), child: const Text('Greek source')),
                    TextButton(onPressed: () => launchUrl(Uri.parse('https://creativecommons.org/publicdomain/zero/1.0/'), mode: LaunchMode.externalApplication), child: const Text('CC0')),
                  ]),
                ]);
              }),
            ])))))));
  }

  Future<void> _compareVerse(int v, String line) async {
    final chapter = ch;
    final other = widget.texts.exactChapterVerses(WwTranslation.web, widget.data, chapter);
    final original = widget.texts.exactChapterVerses(WwTranslation.kjv, widget.data, chapter);
    await showModalBottomSheet<void>(context: context, useSafeArea: true,
      isScrollControlled: true, showDragHandle: true, builder: (ctx) =>
        Theme(data: _readerTheme, child: Builder(builder: (ctx) => Material(
          color: Theme.of(ctx).colorScheme.surface, child: SafeArea(child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(widget.data.refName(chapter, v), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              const Text('Compare translations'),
              if (other.length != original.length && other.isNotEmpty)
                const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('These editions number this chapter differently; compare the same numbered verses with care.')),
              const SizedBox(height: 12),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: _comparisonCard(ctx, 'KJV', line)),
                const SizedBox(width: 8),
                Expanded(child: _comparisonCard(ctx, 'WEB', v <= other.length ? other[v - 1] : 'This verse number is unavailable in the World English Bible.')),
              ]),
            ])))))));
  }

  Widget _comparisonCard(BuildContext context, String label, String line) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: BorderRadius.circular(18)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
      const SizedBox(height: 8),
      SelectableText(line, style: appearance.textStyle(context).copyWith(fontSize: (appearance.size - 2).clamp(16, 28))),
    ]));

  Future<void> _mark(int v, String line, int a, int b, {int? wordIndex}) async {
    if (a < 0 || a >= b || b > line.length) return;
    final key = keyFor(v);
    final owner = id;
    final snapshot = data;
    final quote = line.substring(a, b);
    final spans = snapshot.spansFor(owner, 'kjv', key);
    final existing = spans.where((s) => s.start == a && (s.end == b ||
        (s.end == -1 && b == line.length))).firstOrNull;
    HighlightSpan span(HlColor color) => HighlightSpan(verseKey: key, start: a,
        end: existing?.end ?? (b == line.length ? -1 : b), color: color, anchor: existing?.anchor ?? quote);
    final q = quoteKey('kjv', existing ?? span(HlColor.gold));
    final note = data.profiles[id]?.quotes[q] ?? '';
    final title = widget.data.refName(ch, v);
    final action = await showModalBottomSheet<int>(
      context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
      backgroundColor: _readerTheme.colorScheme.surface,
      builder: (sheet) => Theme(data: _readerTheme, child: Builder(builder: (sheet) =>
        Material(color: Theme.of(sheet).colorScheme.surface, child: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ReaderSheetHeading(title: title, subtitle: 'Highlight & notes',
            icon: Icons.border_color_rounded),
          const SizedBox(height: 12),
          ReaderMarkQuote(quote: quote),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (final color in HlColor.values)
              IconButton.filled(
                tooltip: 'Highlight ${color.key}',
                style: IconButton.styleFrom(backgroundColor: _tints[color.index], foregroundColor: Colors.black87),
                icon: Icon(existing?.color == color ? Icons.check : Icons.border_color_rounded),
                onPressed: () => Navigator.pop(sheet, color.index),
              ),
          ]),
          ReaderMarkAction(icon: data.bookmarked(id, key) ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
            title: data.bookmarked(id, key) ? 'Remove bookmark' : 'Bookmark verse',
            onTap: () => Navigator.pop(sheet, -4)),
          ReaderMarkAction(icon: Icons.compare_arrows_rounded, title: 'Compare translations',
            onTap: () => Navigator.pop(sheet, -5)),
          if (wordIndex != null)
            ReaderMarkAction(icon: Icons.translate_rounded, title: 'Word study',
              onTap: () => Navigator.pop(sheet, -6)),
          if (note.isNotEmpty) Text(note),
          ReaderMarkAction(icon: Icons.edit_note_rounded,
              title: note.isEmpty ? 'Highlight and add note' : 'Edit highlight note',
              onTap: () => Navigator.pop(sheet, -1)),
          ReaderMarkAction(icon: Icons.notes_rounded, title: 'Verse note',
              onTap: () => Navigator.pop(sheet, -2)),
          if (spans.any((s) => s.start < b && (s.end == -1 || s.end > a)))
            ReaderMarkAction(icon: Icons.delete_outline_rounded,
                title: 'Remove highlight', subtitle: 'Keeps any notes', destructive: true,
                onTap: () => Navigator.pop(sheet, -3)),
        ]),
      ))))),
    );
    bool current() => mounted && identical(data, snapshot) && id == owner;
    if (!mounted || action == null || !current()) return;
    if (action == -6 && wordIndex != null) {
      await _wordStudy(v, line, wordIndex);
      return;
    }
    if (action == -5) {
      await _compareVerse(v, line);
      return;
    }
    if (action == -4) {
      data.setBookmark(id, key, !data.bookmarked(id, key));
    } else if (action == -3) {
      data.clearSpanRange(id, 'kjv', key, a, b == line.length ? -1 : b, verseText: line);
    } else if (action >= 0) {
      data.applySpan(id, 'kjv', span(HlColor.values[action]), verseText: line);
    } else {
      final whole = action == -2;
      final value = await editStudyNote(context, title, whole ? line : quote,
          whole ? data.note(id, 'kjv', key) ?? '' : note);
      if (!current() || value == null) return;
      if (whole) {
        data.setNote(id, 'kjv', key, value);
      } else if (value.isEmpty) {
        data.profiles[id]?.quotes.remove(q);
      } else {
        if (existing == null) data.applySpan(id, 'kjv', span(HlColor.gold), verseText: line);
        data.profiles[id]!.quotes[q] = value;
      }
    }
    await _save();
  }

  Future<void> _notes(int v, String line) async {
    final key = keyFor(v);
    final entries = data.profiles[id]?.quotes.entries
        .where((e) => e.key.$1 == 'kjv' && e.key.$2 == key).toList() ?? [];
    final verseNote = data.note(id, 'kjv', key);
    final index = await showModalBottomSheet<int>(
      context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
      builder: (sheet) => SafeArea(child: SingleChildScrollView(child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(widget.data.refName(ch, v), style: TextStyle(
                  color: _green, fontSize: 20, fontWeight: FontWeight.w900))),
          if (verseNote != null)
            ListTile(title: const Text('Verse note'), subtitle: Text(verseNote),
                trailing: const Icon(Icons.edit_note_rounded),
                onTap: () => Navigator.pop(sheet, -1)),
          for (final (i, e) in entries.indexed)
            ListTile(title: Text(e.key.$5), subtitle: Text(e.value),
                trailing: const Icon(Icons.edit_note_rounded),
                onTap: () => Navigator.pop(sheet, i)),
        ],
      ))),
    );
    if (!mounted || index == null) return;
    final item = index < 0 ? null : entries[index];
    final text = await editStudyNote(context, widget.data.refName(ch, v),
        item?.key.$5 ?? line, item?.value ?? verseNote ?? '');
    if (!mounted || text == null) return;
    if (item == null) {
      data.setNote(id, 'kjv', key, text);
    } else if (text.isEmpty) {
      data.profiles[id]!.quotes.remove(item.key);
    } else {
      data.profiles[id]!.quotes[item.key] = text;
    }
    await _save();
  }

  Widget _verse(int v, String line) {
    final key = keyFor(v);
    final children = <TextSpan>[];
    var at = 0;
    for (final s in data.spansFor(id, 'kjv', key)) {
      final a = s.start.clamp(at, line.length);
      final b = s.end == -1 ? line.length : s.end.clamp(a, line.length);
      if (a > at) children.add(TextSpan(text: line.substring(at, a)));
      children.add(TextSpan(text: line.substring(a, b),
          style: TextStyle(color: Colors.black87, backgroundColor: _tints[s.color.index])));
      at = b;
    }
    children.add(TextSpan(text: line.substring(at)));
    final hasNote = data.note(id, 'kjv', key) != null ||
        (data.profiles[id]?.quotes.keys.any((q) => q.$1 == 'kjv' && q.$2 == key) ?? false);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 42, child: TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: () => _mark(v, line, 0, line.length),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('$v', style: const TextStyle(fontWeight: FontWeight.w900)),
            if (data.bookmarked(id, key)) const Icon(Icons.bookmark_rounded, size: 14),
          ]))),
        Expanded(child: Padding(padding: const EdgeInsets.only(top: 6),
          child: WordTapText(
            text: TextSpan(children: children),
            key: ValueKey((ch, v, revision)),
            style: appearance.textStyle(context).copyWith(color: _ink),
            onWordOffset: (offset) {
              final word = strongWordAt(line, offset);
              final hit = data.spansFor(id, 'kjv', key).where((span) =>
                span.start <= offset && offset <
                  (span.end == -1 ? line.length : span.end)).firstOrNull;
              if (hit != null) {
                _mark(v, line, hit.start.clamp(0, line.length),
                  (hit.end == -1 ? line.length : hit.end).clamp(0, line.length),
                  wordIndex: word);
              } else if (word != null) {
                _wordStudy(v, line, word);
              }
            },
            contextMenuBuilder: (context, state) {
              final sel = state.currentTextEditingValue.selection;
              return readerSelectionToolbar(context,
                anchors: state.contextMenuAnchors,
                buttonItems: [
                  if (sel.isValid && !sel.isCollapsed &&
                      strongWordAt(line, sel.start) != null &&
                      strongWordAt(line, sel.start) == strongWordAt(line, sel.end - 1))
                    ContextMenuButtonItem(label: 'Study word', onPressed: () {
                      state.hideToolbar();
                      FocusManager.instance.primaryFocus?.unfocus();
                      _wordStudy(v, line, strongWordAt(line, sel.start)!);
                    }),
                  if (sel.isValid && !sel.isCollapsed)
                    ContextMenuButtonItem(label: 'Highlight / Note', onPressed: () {
                      state.hideToolbar();
                      FocusManager.instance.primaryFocus?.unfocus();
                      _mark(v, line, sel.start, sel.end);
                    }),
                  ...state.contextMenuButtonItems,
                ],
              );
            },
          ),
        )),
        Column(children: [
          IconButton(tooltip: 'Verse $v connections', icon: Icon(Icons.link_rounded, color: _green),
              onPressed: () => widget.links(ch, v)),
          if (hasNote)
            IconButton(tooltip: 'Verse $v notes', icon: Icon(Icons.sticky_note_2_outlined, color: _green),
                onPressed: () => _notes(v, line)),
        ]),
      ]),
    );
  }

  void _change(int target) {
    if (_readingAnchor.controller.hasClients) _readingAnchor.controller.jumpTo(0);
    setState(() { ch = target; start = 1; end = null; _resumeFraction = null; });
  }

  @override
  Widget build(BuildContext context) {
    final bible = widget.data;
    final lines = widget.texts.chapterVerses(WwTranslation.kjv, bible, ch);
    if (lines.isEmpty) {
      return Scaffold(appBar: AppBar(title: Text(bible.chapterName(ch))),
        body: const Center(child: Text('Scripture text unavailable.')));
    }
    final last = (end ?? lines.length).clamp(1, lines.length);
    final first = start.clamp(1, last);
    final chapter = bible.chapters[ch];
    _readingAnchor.configure(token: (ch, first, last, id),
      store: widget.last == null ? widget.store : null, first: first, last: last,
      place: (v, fraction) => ReadingPlace('bible', chapter.b, chapter.c, v, fraction),
      resumeFraction: _resumeFraction);
    return Theme(data: _readerTheme, child: Builder(builder: (context) => Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(bible.chapterName(ch)),
        actions: [
          IconButton(tooltip: 'Text size', icon: const Icon(Icons.text_fields),
              onPressed: readingAppearance),
        ],
      ),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ChapterSwipe(
          onPrevious: ch == 0 ? null : () => _change(ch - 1),
          onNext: ch + 1 >= bible.chapters.length ? null : () => _change(ch + 1),
          child: NotificationListener<ScrollEndNotification>(
          onNotification: _readingAnchor.onScroll, child: ListView(
          key: ValueKey((ch, first, last)), controller: _readingAnchor.controller,
          children: [
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(end != null ? 'DAILY READING  ·  KJV' : 'SCRIPTURES  ·  KJV',
                    style: TextStyle(color: _green, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                const SizedBox(height: 6),
                Text('${bible.refName(ch, first)}${last == first ? '' : '–$last'}',
                    style: TextStyle(fontSize: 22, color: _ink, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                const Text('Tap a word to study its meaning. Hold words to highlight or add a note. Tap a verse number to bookmark or compare translations.'),
                if (first > 1) TextButton(onPressed: () => _change(ch), child: const Text('Show chapter from beginning')),
              ]),
            ),
            for (var v = first; v <= last; v++)
              KeyedSubtree(key: _readingAnchor.keyFor(v), child: _verse(v, lines[v - 1])),
            if (last == lines.length && (end == null || first == 1))
              ChapterCompletionFooter(
                key: ValueKey(bibleCompletionKey(bible.chapters[ch].b, bible.chapters[ch].c)),
                store: widget.store,
                completionKey: bibleCompletionKey(bible.chapters[ch].b, bible.chapters[ch].c),
                label: bible.chapterName(ch)),
            if (first != 1 || last != lines.length)
              TextButton(onPressed: () => _change(ch), child: const Text('Read full chapter')),
            if (widget.last != null)
              Padding(padding: const EdgeInsets.all(16), child: FilledButton(
                  onPressed: () => Navigator.pop(context), child: const Text('Back to daily study'))),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              IconButton(tooltip: 'Previous chapter', onPressed: ch == 0 ? null : () => _change(ch - 1),
                  icon: const Icon(Icons.chevron_left)),
              Flexible(
                child: Text(bible.chapterName(ch), textAlign: TextAlign.center),
              ),
              IconButton(tooltip: 'Next chapter', onPressed: ch + 1 >= bible.chapters.length ? null : () => _change(ch + 1),
                  icon: const Icon(Icons.chevron_right)),
            ]),
            const SizedBox(height: 24),
          ],
        ))),
      ))),
    )));
  }
}
