import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/historical_scripture.dart';
import '../data/historical_scan_cache.dart';
import '../data/historical_dc_corpus.dart';
import '../data/historical_dc_text.dart';
import '../widgets/chapter_swipe.dart';

class HistoricalBomShelf extends StatefulWidget {
  const HistoricalBomShelf({super.key});

  @override
  State<HistoricalBomShelf> createState() => _HistoricalBomShelfState();
}

class _HistoricalBomShelfState extends State<HistoricalBomShelf> {
  late Future<HistoricalScripture> _data = HistoricalScripture.load();
  String query = '';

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
        final address = data.address(query);
        final q = query.toLowerCase().trim();
        final matching = q.isEmpty ? data.books : data.books.where((b) => b.name.toLowerCase().contains(q));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('1920 edition', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: '1 Nephi 3:7 or a phrase'),
              onChanged: (v) => setState(() => query = v),
              onSubmitted: (v) {
                final result = data.address(v);
                if (result != null) {
                  openHistoricalChapter(context, result.$1, result.$2, first: result.$3);
                }
              },
            ),
            if (address != null) ListTile(title: Text('${address.$1.name} ${address.$2}:${address.$3}'), trailing: const Icon(Icons.chevron_right),
              onTap: () => openHistoricalChapter(context, address.$1, address.$2, first: address.$3)),
            if (address == null && q.length >= 3 && matching.isEmpty) ...[
              for (final hit in historicalMatches(data, q).take(30))
                ListTile(title: Text('${hit.$1.name} ${hit.$2}:${hit.$3}'),
                  subtitle: Text(hit.$1.chapters[hit.$2 - 1][hit.$3 - 1], maxLines: 2, overflow: TextOverflow.ellipsis),
                  onTap: () => openHistoricalChapter(context, hit.$1, hit.$2, first: hit.$3)),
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
                children: [Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Wrap(spacing: 8, runSpacing: 4, children: [
                    for (var ch = 1; ch <= book.chapters.length; ch++)
                      ActionChip(label: Text('$ch'), onPressed: () => openHistoricalChapter(context, book, ch)),
                  ]),
                )],
              )),
          ],
        );
      },
    )),
  );
}

void openHistoricalChapter(BuildContext context, HistoricalBook book, int chapter, {int first = 1}) {
  Navigator.push<void>(context, MaterialPageRoute(builder: (_) =>
      HistoricalChapterReader(book: book, firstChapter: chapter, firstVerse: first)));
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
  const HistoricalChapterReader({super.key, required this.book, required this.firstChapter, this.firstVerse = 1});
  final HistoricalBook book;
  final int firstChapter;
  final int firstVerse;

  @override
  State<HistoricalChapterReader> createState() => _HistoricalChapterReaderState();
}

class _HistoricalChapterReaderState extends State<HistoricalChapterReader> {
  late int chapter = widget.firstChapter;
  late int first = widget.firstVerse;

  void _change(int target) => setState(() { chapter = target; first = 1; });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.book.name} $chapter')),
    body: SafeArea(child: Column(children: [
      const Padding(padding: EdgeInsets.all(10), child: Text('Book of Mormon · 1920 edition')),
      Expanded(child: ChapterSwipe(
        onPrevious: chapter > 1 ? () => _change(chapter - 1) : null,
        onNext: chapter < widget.book.chapters.length ? () => _change(chapter + 1) : null,
        child: ListView.builder(
        key: ValueKey((chapter, first)),
        padding: const EdgeInsets.all(20),
        itemCount: widget.book.chapters[chapter - 1].length - first + 1,
        itemBuilder: (context, i) {
          final v = i + first;
          return Padding(padding: const EdgeInsets.only(bottom: 18), child: SelectableText(
            '$v  ${widget.book.chapters[chapter - 1][v - 1]}',
            style: const TextStyle(fontFamily: 'Georgia', fontSize: 20, height: 1.5),
          ));
        },
      ))),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        TextButton.icon(onPressed: chapter > 1 ? () => _change(chapter - 1) : null,
          icon: const Icon(Icons.chevron_left), label: const Text('Previous')),
        TextButton.icon(onPressed: chapter < widget.book.chapters.length ? () => _change(chapter + 1) : null,
          icon: const Icon(Icons.chevron_right), label: const Text('Next')),
      ]),
    ])),
  );
}

/// Original facsimile plus a complete, clearly labeled historical text transcription.
class HistoricalDcSource extends StatefulWidget {
  const HistoricalDcSource({super.key});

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
        void open(int index) => Navigator.push<void>(context, MaterialPageRoute(
          builder: (_) => HistoricalDcPageReader(startPage: pages[index],
            label: index == 136 ? 'Official Declaration 1' : 'Section ${index + 1}',
            section: index + 1, sectionPages: pages, corpus: _corpus)));
        return ListView(padding: const EdgeInsets.all(20), children: [
          const Text('1921 edition', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('1923 printing · offline readable text and original scans for all 136 historical sections and the 1890 declaration. Text transcribed from the original printing; OCR may contain errors. Modern additions are linked below.'),
          const SizedBox(height: 16),
          const Text('Sections', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var i = 0; i < 136; i++)
              Semantics(button: true, label: 'Section ${i + 1}',
                child: ActionChip(label: Text('${i + 1}'), onPressed: () => open(i))),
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
    this.section, this.sectionPages, this.corpus, this.scanCache});
  final int startPage;
  final String label;
  final int? section;
  final List<int>? sectionPages;
  final Future<HistoricalDcCorpus>? corpus;
  final HistoricalScanCache? scanCache;

  @override
  State<HistoricalDcPageReader> createState() => _HistoricalDcPageReaderState();
}

class _HistoricalDcPageReaderState extends State<HistoricalDcPageReader> {
  late int page = widget.startPage;
  late final HistoricalScanCache _scanCache = widget.scanCache ?? HistoricalScanCache();
  Future<Uint8List?>? _image;
  late int? section = widget.section;
  late bool _showText = section != null;
  late Future<HistoricalDcCorpus> _corpus = widget.corpus ?? HistoricalDcCorpus.load();
  final _textScroll = ScrollController(keepScrollOffset: false);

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
      page = pages[next - 1];
      _image = null;
    });
  }

  @override
  void dispose() {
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

  Widget _reading(HistoricalDcReading reading) => ChapterSwipe(
    onPrevious: _canPrevious ? () => _sectionMove(-1) : null,
    onNext: _canNext ? () => _sectionMove(1) : null,
    child: SelectionArea(child: ListView.builder(
      key: ValueKey('historical-dc-text-$section'),
      controller: _textScroll,
      scrollCacheExtent: const ScrollCacheExtent.pixels(700),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      itemCount: reading.paragraphs.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Text(reading.proofread
                ? '1921 edition · 1923 printing\nProofread historical text. Original headings and footnotes are in the scan.'
                : '1921 edition · 1923 printing\nReadable scan transcription; OCR may contain errors. Marked verses need additional review. Original scan is authoritative.'),
          );
        }
        final v = index - 1;
        return Padding(
          key: ValueKey('dc-$section-$index'),
          padding: const EdgeInsets.only(bottom: 16),
          child: Text.rich(TextSpan(
            style: const TextStyle(fontSize: 18, height: 1.55, fontFamily: 'Georgia'),
            children: [
              if (reading.numbered)
                TextSpan(text: '$index  ', style: TextStyle(fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.primary)),
              TextSpan(text: reading.paragraphs[v]),
              if (reading.review.contains(index))
                TextSpan(text: '  [Check scan]', style: TextStyle(fontSize: 12,
                    fontWeight: FontWeight.w600, color: Theme.of(context).colorScheme.secondary)),
            ],
          )),
        );
      },
    )),
  );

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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_label)),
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
  );
}
