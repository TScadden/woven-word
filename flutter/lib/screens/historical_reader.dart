import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/historical_scripture.dart';

class HistoricalBomShelf extends StatefulWidget {
  const HistoricalBomShelf({super.key});

  @override
  State<HistoricalBomShelf> createState() => _HistoricalBomShelfState();
}

class _HistoricalBomShelfState extends State<HistoricalBomShelf> {
  late Future<HistoricalScripture> _data = HistoricalScripture.load();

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
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('1920 edition', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text(historicalBomCredit),
            TextButton(
              onPressed: () => launchUrl(Uri.parse('https://github.com/BYU-ODH/OpenScripture'), mode: LaunchMode.externalApplication),
              child: const Text('Source & license'),
            ),
            for (final book in data.books)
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('${widget.book.name} $chapter')),
    body: SafeArea(child: Column(children: [
      const Padding(padding: EdgeInsets.all(10), child: Text('Book of Mormon · 1920 edition')),
      Expanded(child: ListView.builder(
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
      )),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        TextButton.icon(onPressed: chapter > 1 ? () => setState(() { chapter--; first = 1; }) : null,
          icon: const Icon(Icons.chevron_left), label: const Text('Previous')),
        TextButton.icon(onPressed: chapter < widget.book.chapters.length ? () => setState(() { chapter++; first = 1; }) : null,
          icon: const Icon(Icons.chevron_right), label: const Text('Next')),
      ]),
    ])),
  );
}

class HistoricalDcSource extends StatelessWidget {
  const HistoricalDcSource({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Doctrine & Covenants')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
      const Text('1921 edition', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      const Text('Read the original historical printing. This edition includes sections 1–136 and the 1890 declaration. The searchable in-app transcription is being verified before it is included.'),
      const SizedBox(height: 16),
      FilledButton.icon(
        icon: const Icon(Icons.open_in_new),
        label: const Text('Open 1921 facsimile'),
        onPressed: () async {
          final ok = await launchUrl(Uri.parse('https://archive.org/details/doctrineandcove01saingoog'), mode: LaunchMode.externalApplication);
          if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to open the source scan.')));
        },
      ),
      const SizedBox(height: 8),
      const Text('Public-domain historical edition in the United States. Abide is not an official Church publication.'),
    ])),
  );
}
