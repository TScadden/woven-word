import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/historical_scripture.dart';
import '../data/chapter_completion.dart';
import '../data/reading_place.dart';
import '../data/historical_scan_cache.dart';
import '../data/historical_dc_corpus.dart';
import '../data/historical_dc_text.dart';
import '../data/user_data.dart';
import '../widgets/historical_marks.dart';
import '../widgets/chapter_completion.dart';
import '../widgets/reading_anchor.dart';
import '../widgets/chapter_swipe.dart';
import '../widgets/reader_appearance.dart';

class HistoricalBomShelf extends StatefulWidget {
  const HistoricalBomShelf({super.key, this.store});
  final UserDataStore? store;

  @override
  State<HistoricalBomShelf> createState() => _HistoricalBomShelfState();
}

class _HistoricalBomShelfState extends State<HistoricalBomShelf> {
  late Future<HistoricalScripture> _data = HistoricalScripture.load();
  String query = '';

  Future<void> _open(HistoricalBook book, int chapter, {int first = 1}) async {
    await openHistoricalChapter(context, book, chapter, first: first, store: widget.store);
    if (mounted) setState(() {});
  }

  Widget _nextUnread(HistoricalBook book, Set<String> completed) {
    final index = historicalBomBookNames.indexOf(book.name);
    final number = nextUnread(book.chapters.length, completed, (n) => bomCompletionKey(index, n));
    return NextUnreadButton(unit: 'chapter', number: number,
      onPressed: number == null ? null : () => _open(book, number));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Book of Mormon')),
    body: SafeArea(child: FutureBuilder<HistoricalScripture>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: FilledButton(
            onPressed: () => setState(() => _data = HistoricalScripture.load()),
            child: const Text('Retry loading edition'),
          ));
        }
        final data = snapshot.data;
        if (data == null) return const Center(child: CircularProgressIndicator());
        final model = widget.store?.data;
        final completed = model?.completedChaptersFor(model.activeProfileId) ?? const <String>{};
        final progress = ChapterReadingProgress.forKeys(completed, [
          for (final book in data.books)
            ...bomCompletionKeys(historicalBomBookNames.indexOf(book.name), book.chapters.length),
        ]);
        final address = data.address(query);
        final q = query.toLowerCase().trim();
        final matching = q.isEmpty ? data.books : data.books.where((b) => b.name.toLowerCase().contains(q));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('1920 edition', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            ChapterProgressCaption(progress: progress, unit: 'chapters'),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '1 Nephi 3:7 or a phrase'),
              onChanged: (v) => setState(() => query = v),
              onSubmitted: (v) {
                final result = data.address(v);
                if (result != null) {
                  _open(result.$1, result.$2, first: result.$3);
                }
              },
            ),
            if (address != null) ListTile(title: Text('${address.$1.name} ${address.$2}:${address.$3}'), trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(address.$1, address.$2, first: address.$3)),
            if (address == null && q.length >= 3 && matching.isEmpty) ...[
              for (final hit in historicalMatches(data, q).take(30))
                ListTile(title: Text('${hit.$1.name} ${hit.$2}:${hit.$3}'),
                  subtitle: Text(hit.$1.chapters[hit.$2 - 1][hit.$3 - 1], maxLines: 2, overflow: TextOverflow.ellipsis),
                  onTap: () => _open(hit.$1, hit.$2, first: hit.$3)),
            ],
            const SizedBox(height: 8),
            const Text(historicalBomCredit),
            TextButton(
              onPressed: () => launchUrl(Uri.parse('https://github.com/BYU-ODH/OpenScripture'), mode: LaunchMode.externalApplication),
              child: const Text('Source & license'),
            ),
            for (final book in matching)
              Card(child: ExpansionTile(
                title: Text(book.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                leading: const Icon(Icons.menu_book_rounded),
                subtitle: ChapterProgressCaption(progress: ChapterReadingProgress.forKeys(completed,
                  bomCompletionKeys(historicalBomBookNames.indexOf(book.name), book.chapters.length)), unit: 'chapters'),
                children: [_nextUnread(book, completed), Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Wrap(spacing: 8, runSpacing: 4, children: [
                    for (var ch = 1; ch <= book.chapters.length; ch++)
                      ChapterCompletionChip(number: ch,
                        completed: completed.contains(bomCompletionKey(historicalBomBookNames.indexOf(book.name), ch)),
                        onPressed: () => _open(book, ch)),
                  ]),
                )],
              )),
          ],
        );
      },
    )),
  );
}

Future<void> openHistoricalChapter(BuildContext context, HistoricalBook book, int chapter, {int first = 1, UserDataStore? store, double? resumeFraction}) async {
  await Navigator.push<void>(context, MaterialPageRoute(builder: (_) =>
      HistoricalChapterReader(book: book, firstChapter: chapter, firstVerse: first, store: store, resumeFraction: resumeFraction)));
}

Iterable<(HistoricalBook, int, int)> historicalMatches(HistoricalScripture data, String q) sync* {
  for (final book in data.books) {
    for (var c = 0; c < book.chapters.length; c++) {
      for (var v = 0; v < book.chapters[c].length; v++) {
        if (book.chapters[c][v].toLowerCase().contains(q)) {
          yield (book, c + 1, v + 1);
        }
      }
    }
  }
}

class HistoricalChapterReader extends StatefulWidget {
  const HistoricalChapterReader({super.key, required this.book, required this.firstChapter, this.firstVerse = 1, this.store, this.resumeFraction});
  final UserDataStore? store;
  final HistoricalBook book;
  final int firstChapter;
  final int firstVerse;
  final double? resumeFraction;

  @override
  State<HistoricalChapterReader> createState() => _HistoricalChapterReaderState();
}

class _HistoricalChapterReaderState extends State<HistoricalChapterReader> with ReaderAppearanceState<HistoricalChapterReader> {
  late int chapter = widget.firstChapter;
  late int first = widget.firstVerse;
  late double? _resumeFraction = widget.resumeFraction;
  final _readingAnchor = ReadingAnchor();

  @override
  void dispose() {
    _readingAnchor.dispose();
    super.dispose();
  }

  void _change(int target) {
    if (_readingAnchor.controller.hasClients) _readingAnchor.controller.jumpTo(0);
    setState(() { chapter = target; first = 1; _resumeFraction = null; });
  }
  bool get _canComplete => widget.store != null &&
    validChapterCompletion(bomCompletionKey(historicalBomBookNames.indexOf(widget.book.name), chapter));

  @override
  Widget build(BuildContext context) {
    final book = historicalBomBookNames.indexOf(widget.book.name);
    final current = chapter;
    _readingAnchor.configure(token: (chapter, first, widget.store?.data.activeProfileId),
      store: book < 0 ? null : widget.store, first: first, last: widget.book.chapters[chapter - 1].length,
      place: (v, fraction) => ReadingPlace('bom1920', book, current, v, fraction), resumeFraction: _resumeFraction);
    return Theme(data: appearance.theme(Theme.of(context)),
    child: Builder(builder: (context) => Scaffold(
    appBar: AppBar(title: Text('${widget.book.name} $chapter'), actions: [
      IconButton(tooltip: 'Text size', onPressed: readingAppearance, icon: const Icon(Icons.text_fields))
    ]),
    body: SafeArea(child: Column(children: [
      const Padding(padding: EdgeInsets.all(10), child: Text('Book of Mormon · 1920 edition')),
      if (first > 1) TextButton(onPressed: () => _change(chapter), child: const Text('Show chapter from beginning')),
      Expanded(child: ChapterSwipe(
        onPrevious: chapter > 1 ? () => _change(chapter - 1) : null,
        onNext: chapter < widget.book.chapters.length ? () => _change(chapter + 1) : null,
        child: NotificationListener<ScrollEndNotification>(
        onNotification: _readingAnchor.onScroll, child: ListView.builder(
        key: ValueKey((chapter, first)), controller: _readingAnchor.controller,
        padding: const EdgeInsets.all(20),
        itemCount: widget.book.chapters[chapter - 1].length - first + 1 + (_canComplete ? 1 : 0),
        itemBuilder: (context, i) {
          if (i == widget.book.chapters[chapter - 1].length - first + 1) {
            final completionKey = bomCompletionKey(historicalBomBookNames.indexOf(widget.book.name), chapter);
            return ChapterCompletionFooter(key: ValueKey(completionKey), store: widget.store!,
              completionKey: completionKey, label: '${widget.book.name} $chapter');
          }
          final v = i + first;
          final line = widget.book.chapters[chapter - 1][v - 1];
          final bookIndex = historicalBomBookNames.indexOf(widget.book.name);
          final child = SelectableText('$v  $line', style: appearance.textStyle(context));
          return Padding(key: _readingAnchor.keyFor(v), padding: const EdgeInsets.only(bottom: 18), child: bookIndex < 0 ? child : HistoricalVerseMark(
            store: widget.store, edition: historicalBomKey, reference: verseKey(bookIndex, chapter, v),
            label: '${widget.book.name} $chapter:$v', text: line, onChanged: () => setState(() {}),
            prefix: '$v  ', style: appearance.textStyle(context),
          ));
        },
      )))),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        TextButton.icon(onPressed: chapter > 1 ? () => _change(chapter - 1) : null,
          icon: const Icon(Icons.chevron_left), label: const Text('Previous')),
        TextButton.icon(onPressed: chapter < widget.book.chapters.length ? () => _change(chapter + 1) : null,
          icon: const Icon(Icons.chevron_right), label: const Text('Next')),
      ]),
    ])),
  )));
  }
}

/// Original facsimile plus a complete, clearly labeled historical text transcription.
class HistoricalDcSource extends StatefulWidget {
  const HistoricalDcSource({super.key, this.store});
  final UserDataStore? store;

  @override
  State<HistoricalDcSource> createState() => _HistoricalDcSourceState();
}

class _HistoricalDcSourceState extends State<HistoricalDcSource> {
  late Future<List<int>> _index = _loadDcIndex();
  late final Future<HistoricalDcCorpus> _corpus = HistoricalDcCorpus.load();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Doctrine & Covenants')),
    body: SafeArea(child: FutureBuilder<List<int>>(
      future: _index,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: FilledButton(
            onPressed: () => setState(() => _index = _loadDcIndex()),
            child: const Text('Retry loading edition')));
        }
        final pages = snap.data;
        if (pages == null) return const Center(child: CircularProgressIndicator());
        final model = widget.store?.data;
        final completed = model?.completedChaptersFor(model.activeProfileId) ?? const <String>{};
        Future<void> open(int index) async {
          await Navigator.push<void>(context, MaterialPageRoute(
            builder: (_) => HistoricalDcPageReader(startPage: pages[index],
              label: index == 136 ? 'Official Declaration 1' : 'Section ${index + 1}',
              section: index + 1, sectionPages: pages, corpus: _corpus, store: widget.store)));
          if (mounted) setState(() {});
        }
        return ListView(padding: const EdgeInsets.all(20), children: [
          const Text('1921 edition', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('1923 printing · offline readable text and original scans for all 136 historical sections and the 1890 declaration. Text transcribed from the original printing; OCR may contain errors. Modern additions are linked below.'),
          const SizedBox(height: 16),
          const Text('Sections', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          ChapterProgressCaption(progress: ChapterReadingProgress.forKeys(completed, dcCompletionKeys()), unit: 'sections'),
          const SizedBox(height: 10),
          Builder(builder: (_) {
            final number = nextUnread(dc1921SectionCount, completed, dcCompletionKey);
            return NextUnreadButton(unit: 'section', number: number,
              onPressed: number == null ? null : () => open(number - 1));
          }),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < 136; i++)
              ChapterCompletionChip(number: i + 1, unit: 'Section',
                completed: completed.contains(dcCompletionKey(i + 1)), onPressed: () => open(i)),
          ]),
          const SizedBox(height: 12),
          FilledButton(onPressed: () => open(136), child: const Text('Official Declaration 1')),
          const SizedBox(height: 12),
          const Text('Later additions · online official edition'),
          for (final entry in const [('Section 137', 'dc-testament/dc/137'),
              ('Section 138', 'dc-testament/dc/138'), ('Official Declaration 2', 'dc-testament/od/2')])
            ListTile(title: Text(entry.$1), trailing: const Icon(Icons.open_in_new),
              onTap: () => launchUrl(Uri.parse('https://www.churchofjesuschrist.org/study/scriptures/${entry.$2}?lang=eng'),
                mode: LaunchMode.externalApplication)),
          const SizedBox(height: 12),
          TextButton.icon(icon: const Icon(Icons.open_in_new),
            label: const Text('Open original scan'),
            onPressed: () => launchUrl(Uri.parse('https://archive.org/details/doctrinecovenant0000jose_n3n7'), mode: LaunchMode.externalApplication)),
          const Text('Historical printing; public domain in the United States. Abide is not an official Church publication.'),
        ]);
      },
    )),
  );
}

Future<List<int>> _loadDcIndex() async {
  final raw = jsonDecode(await rootBundle.loadString('assets/dc1921/index.json')) as Map;
  final pages = List<int>.from(raw['sections'] as List);
  if (pages.length != 137 || pages.any((p) => p < 17 || p > 273)) {
    throw const FormatException('Invalid historical section index');
  }
  return pages;
}

class HistoricalDcPageReader extends StatefulWidget {
  const HistoricalDcPageReader({super.key, required this.startPage, required this.label,
    this.section, this.sectionPages, this.corpus, this.scanCache, this.store, this.firstParagraph = 1, this.resumeFraction});
  final UserDataStore? store;
  final int firstParagraph;
  final double? resumeFraction;
  final int startPage;
  final String label;
  final int? section;
  final List<int>? sectionPages;
  final Future<HistoricalDcCorpus>? corpus;
  final HistoricalScanCache? scanCache;

  @override
  State<HistoricalDcPageReader> createState() => _HistoricalDcPageReaderState();
}

class _HistoricalDcPageReaderState extends State<HistoricalDcPageReader> with ReaderAppearanceState<HistoricalDcPageReader> {
  late int page = widget.startPage;
  late final HistoricalScanCache _scanCache = widget.scanCache ?? HistoricalScanCache();
  Future<Uint8List?>? _image;
  late int? section = widget.section;
  late int _firstParagraph = widget.firstParagraph;
  late bool _showText = section != null;
  late Future<HistoricalDcCorpus> _corpus = widget.corpus ?? HistoricalDcCorpus.load();
  final _textScroll = ScrollController(keepScrollOffset: false);
  late final _readingAnchor = ReadingAnchor(controller: _textScroll);
  late double? _resumeFraction = widget.resumeFraction;

  String get _label => section == 137 ? 'Official Declaration 1'
      : section == null ? widget.label : 'Section $section';
  bool get _canPrevious => widget.sectionPages != null && section != null && section! > 1;
  bool get _canNext => widget.sectionPages != null && section != null && section! < 137;
  void _sectionMove(int step) {
    final pages = widget.sectionPages;
    if (pages == null || section == null) return;
    final next = section! + step;
    if (next < 1 || next > pages.length) return;
    if (_textScroll.hasClients) _textScroll.jumpTo(0);
    setState(() {
      section = next;
      _firstParagraph = 1;
      _resumeFraction = null;
      page = pages[next - 1];
      _image = null;
    });
  }

  @override
  void dispose() {
    _readingAnchor.dispose();
    _textScroll.dispose();
    _scanCache.dispose();
    super.dispose();
  }
  void _move(int next) => setState(() {
    final direction = next < page ? -1 : 1;
    page = next.clamp(HistoricalScanCache.firstPage, HistoricalScanCache.lastPage);
    _image = _scanCache.page(page, direction: direction);
  });

  void _retryPage() {
    _scanCache.invalidate(page);
    _move(page);
  }

  bool get _canCompleteSection => widget.store != null && section != null &&
    validChapterCompletion(dcCompletionKey(section!));

  Widget _reading(HistoricalDcReading reading) {
    final current = section!;
    _readingAnchor.configure(token: (section, _firstParagraph, widget.store?.data.activeProfileId),
      store: widget.store, first: _firstParagraph.clamp(1, reading.paragraphs.length), last: reading.paragraphs.length,
      place: (v, fraction) => ReadingPlace('dc1921', 0, current, v, fraction), resumeFraction: _resumeFraction);
    return ChapterSwipe(
    onPrevious: _canPrevious ? () => _sectionMove(-1) : null,
    onNext: _canNext ? () => _sectionMove(1) : null,
    child: NotificationListener<ScrollEndNotification>(
      onNotification: _readingAnchor.onScroll, child: ListView.builder(
      key: ValueKey(_firstParagraph == 1 ? 'historical-dc-text-$section' : 'historical-dc-text-$section-$_firstParagraph'),
      controller: _textScroll,
      scrollCacheExtent: const ScrollCacheExtent.pixels(700),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      itemCount: reading.paragraphs.length - _firstParagraph.clamp(1, reading.paragraphs.length) + 2 + (_canCompleteSection ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == reading.paragraphs.length - _firstParagraph.clamp(1, reading.paragraphs.length) + 2) {
          final completionKey = dcCompletionKey(section!);
          return ChapterCompletionFooter(key: ValueKey(completionKey), store: widget.store!,
            completionKey: completionKey, label: _label, unit: 'section');
        }
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(reading.proofread
                ? '1921 edition · 1923 printing\nProofread historical text. Original headings and footnotes are in the scan.'
                : '1921 edition · 1923 printing\nReadable scan transcription; OCR may contain errors. Marked verses need additional review. Original scan is authoritative.'),
              if (_firstParagraph > 1) TextButton(onPressed: () => setState(() { _firstParagraph = 1; _resumeFraction = null; }),
                child: const Text('Read full section')),
            ]),
          );
        }
        final number = index + _firstParagraph.clamp(1, reading.paragraphs.length) - 1;
        final v = number - 1;
        return KeyedSubtree(key: _readingAnchor.keyFor(number), child: Padding(
          key: ValueKey('dc-$section-$number'),
          padding: const EdgeInsets.only(bottom: 16),
          child: HistoricalVerseMark(store: widget.store, edition: historicalDcKey,
            reference: verseKey(0, section!, number),
            label: reading.numbered ? 'D&C $section:$number' : 'Official Declaration 1 · paragraph $number',
            text: reading.paragraphs[v], onChanged: () => setState(() {}),
            style: appearance.textStyle(context), prefix: reading.numbered ? '$number  ' : '',
            suffix: reading.review.contains(number) ? Text('[Check scan]',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.secondary)) : null),
        ));
      },
    )),
  );
  }

  Widget _textBody() {
    final proofread = historicalDcText[section];
    if (proofread != null) {
      return _reading(HistoricalDcReading(proofread, const {}, proofread: true));
    }
    return FutureBuilder<HistoricalDcCorpus>(
      future: _corpus,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: FilledButton(onPressed: () => setState(() {
              _corpus = HistoricalDcCorpus.retry();
            }), child: const Text('Retry readable text')));
        }
        final reading = section == null ? null : snapshot.data?.reading(section!);
        if (reading == null) return const Center(child: CircularProgressIndicator());
        return _reading(reading);
      },
    );
  }

  @override
  Widget build(BuildContext context) => Theme(data: appearance.theme(Theme.of(context)),
    child: Builder(builder: (context) => Scaffold(
    appBar: AppBar(title: Text(_label), actions: [
      IconButton(tooltip: 'Text size', onPressed: readingAppearance, icon: const Icon(Icons.text_fields))
    ]),
    body: SafeArea(child: Column(children: [
      if (section != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
            ChoiceChip(label: const Text('Text'), selected: _showText,
              onSelected: (_) => setState(() => _showText = true)),
            ChoiceChip(label: const Text('Original scan'), selected: !_showText,
              onSelected: (_) => setState(() => _showText = false)),
          ]),
        ),
      if (_showText && section != null) ...[
        Expanded(child: _textBody()),
        if (widget.sectionPages != null)
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton.icon(onPressed: _canPrevious ? () => _sectionMove(-1) : null,
              icon: const Icon(Icons.chevron_left), label: const Text('Previous')),
            TextButton.icon(onPressed: _canNext ? () => _sectionMove(1) : null,
              icon: const Icon(Icons.chevron_right), label: const Text('Next')),
          ]),
      ]
      else ...[
      Padding(padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text('1921 edition · printed page ${page - 16}')),
      Expanded(child: FutureBuilder<Uint8List?>(
        key: ValueKey(page),
        future: _image ??= _scanCache.page(page),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || snap.data == null) {
            return Center(child: FilledButton(onPressed: _retryPage,
              child: const Text('Retry loading page')));
          }
          return InteractiveViewer(
            key: ValueKey(page), maxScale: 5,
            child: Center(child: Image.memory(snap.data!, key: ValueKey(page), fit: BoxFit.contain,
              semanticLabel: 'Historical printed page ${page - 16}',
              frameBuilder: (context, child, frame, synchronous) =>
                  synchronous || frame != null ? child : const Center(child: CircularProgressIndicator()),
              errorBuilder: (context, error, stack) => Center(child: FilledButton(
                onPressed: _retryPage, child: const Text('Retry loading page'))))),
          );
        },
      )),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        TextButton.icon(onPressed: page > 17 ? () => _move(page - 1) : null,
            icon: const Icon(Icons.chevron_left), label: const Text('Previous')),
        TextButton.icon(onPressed: page < 273 ? () => _move(page + 1) : null,
            icon: const Icon(Icons.chevron_right), label: const Text('Next')),
      ]),
      ],
    ])),
  )));
}

String historicalBookmarkLabel((String, int, int, int) ref) {
  final (edition, book, chapter, verse) = ref;
  return edition == historicalBomKey ? '${historicalBomBookNames[book]} $chapter:$verse · 1920 edition'
      : chapter == 137 ? 'Official Declaration 1 · paragraph $verse · 1921 edition'
      : 'D&C $chapter:$verse · 1921 edition';
}

Future<void> openHistoricalBookmark(BuildContext context, (String, int, int, int) ref,
    UserDataStore store, {double? resumeFraction}) async {
  final (edition, book, chapter, verse) = ref;
  try {
    if (edition == historicalBomKey) {
      final data = await HistoricalScripture.load();
      if (!context.mounted) return;
      final selected = data.books[book];
      if (selected.name != historicalBomBookNames[book] || chapter < 1 ||
          chapter > selected.chapters.length || verse < 1 || verse > selected.chapters[chapter - 1].length) {
        throw StateError('Saved verse not available');
      }
      await openHistoricalChapter(context, selected, chapter, first: verse, store: store, resumeFraction: resumeFraction);
    } else {
      final pages = await _loadDcIndex();
      final corpus = await HistoricalDcCorpus.load();
      if (!context.mounted) return;
      final reading = corpus.reading(chapter);
      if (reading == null || verse < 1 || verse > reading.paragraphs.length) {
        throw StateError('Saved section not available');
      }
      await Navigator.push<void>(context, MaterialPageRoute(builder: (_) => HistoricalDcPageReader(
        startPage: pages[chapter - 1], label: historicalBookmarkLabel(ref),
        section: chapter, sectionPages: pages, firstParagraph: verse,
        corpus: Future.value(corpus), store: store, resumeFraction: resumeFraction)));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved historical verse unavailable.')));
    }
  }
}
