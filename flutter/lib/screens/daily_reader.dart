import 'package:flutter/material.dart';

import '../data/bible_data.dart';
import '../data/library_search.dart';
import '../data/scripture_text.dart';
import '../data/tradition.dart';
import '../data/user_data.dart';
import '../widgets/verse_matches.dart';
import 'notebook.dart';
import 'historical_reader.dart';

const _tints = [Color(0xffffdf88), Color(0xffb1e8a7), Color(0xffa9dcff),
    Color(0xffffbacc), Color(0xffd4baff)];

class ScriptureShelf extends StatefulWidget {
  const ScriptureShelf({super.key, required this.data, required this.texts,
    required this.read, this.explore, this.preview});
  final BibleData data;
  final ScriptureText texts;
  final Future<void> Function(int, int, int?) read;
  final void Function(int, int)? explore;
  final String? preview;
  @override
  State<ScriptureShelf> createState() => _ScriptureShelfState();
}

class _ScriptureShelfState extends State<ScriptureShelf> {
  String query = '';
  bool? old;
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void _open(int ch, int v) {
    FocusScope.of(context).unfocus();
    widget.read(ch, v, null);
  }

  void _volume(bool isOld) => setState(() => old = isOld);

  Widget _cover(String title, String caption, IconData icon,
      Color top, Color bottom, VoidCallback tap) => Semantics(
    button: true,
    child: Material(
      color: bottom,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 15),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [top, bottom]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white24),
            boxShadow: const [BoxShadow(color: Color(0x44000000), offset: Offset(0, 4))],
          ),
          child: Stack(children: [
            Positioned(left: 0, top: 0, bottom: 0, width: 4,
              child: DecoratedBox(decoration: BoxDecoration(color: Colors.white12,
                borderRadius: BorderRadius.circular(5)))),
            Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, color: const Color(0xffffdf88), size: 38),
              const SizedBox(height: 8),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, height: 1.08)),
              const SizedBox(height: 6),
              Text(caption, textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xffd9eaff), fontSize: 12, fontWeight: FontWeight.w600)),
            ])),
            Positioned(left: 5, right: 0, bottom: 0, height: 3,
              child: DecoratedBox(decoration: BoxDecoration(color: const Color(0xffe0d4ac),
                borderRadius: BorderRadius.circular(4)))),
          ]),
        ),
      ),
    ),
  );

  Widget _designPreview(BuildContext context, String design) {
    final volumes = <(String, String, String, IconData, Color, Color, VoidCallback)>[
      ('Old Testament', '39 books', 'KJV', Icons.history_edu_rounded,
        const Color(0xff4969c7), const Color(0xff253879), () => _volume(true)),
      ('New Testament', '27 books', 'KJV', Icons.auto_stories_rounded,
        const Color(0xff388cdb), const Color(0xff164b86), () => _volume(false)),
      ('Book of Mormon', '15 books', '1920 edition', Icons.menu_book_rounded,
        const Color(0xff269fba), const Color(0xff126079), () => Navigator.push<void>(context,
          MaterialPageRoute(builder: (_) => const HistoricalBomShelf()))),
      ('Doctrine & Covenants', '136 sections', '1921 facsimile', Icons.description_rounded,
        const Color(0xff5973c4), const Color(0xff37477e), () => Navigator.push<void>(context,
          MaterialPageRoute(builder: (_) => const HistoricalDcSource()))),
    ];
    final dark = Theme.of(context).brightness == Brightness.dark;
    final panel = dark ? const Color(0xff1b2f3e) : const Color(0xffe1efff);
    const cream = Color(0xffffdf88);
    Widget section(String title) => Padding(padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)));
    Widget spinedBook((String, String, String, IconData, Color, Color, VoidCallback) v, {bool compact = false}) {
      final radius = BorderRadius.circular(compact ? 15 : 21);
      return Semantics(button: true, label: v.$1, child: Material(
        color: v.$6, borderRadius: radius, clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: v.$7, child: Container(
          decoration: BoxDecoration(borderRadius: radius, gradient: LinearGradient(
            colors: [v.$5, v.$6], begin: Alignment.topLeft, end: Alignment.bottomRight)),
          padding: EdgeInsets.fromLTRB(compact ? 10 : 16, 13, compact ? 8 : 12, 13),
          child: Stack(children: [
            Positioned(left: 0, top: 1, bottom: 5, width: 5,
              child: DecoratedBox(decoration: BoxDecoration(color: Colors.black26,
                borderRadius: BorderRadius.circular(4)))),
            Positioned(left: 8, right: 0, bottom: 1, height: 5,
              child: DecoratedBox(decoration: BoxDecoration(color: cream,
                borderRadius: BorderRadius.circular(3)))),
            Positioned(left: 9, right: 0, top: 1, bottom: 14,
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(v.$4, color: cream, size: compact ? 30 : 43),
                const SizedBox(height: 10),
                Container(width: compact ? 26 : 48, height: 2, color: cream.withValues(alpha: .7)),
                const SizedBox(height: 9),
                Text(v.$1, textAlign: TextAlign.center, style: TextStyle(color: Colors.white,
                  fontSize: compact ? 13 : 19, height: 1.13, fontWeight: FontWeight.w900)),
                if (!compact) ...[const SizedBox(height: 7), Text(v.$3,
                  textAlign: TextAlign.center, style: const TextStyle(color: Color(0xffe2ebff),
                    fontSize: 12, fontWeight: FontWeight.w600))],
              ])),
          ]),
        )),
      ));
    }
    Widget gallery({required bool compact}) => LayoutBuilder(builder: (context, box) {
      final columns = compact && box.maxWidth > 340 ? 3 : 2;
      return GridView.count(crossAxisCount: columns, mainAxisSpacing: 14,
        crossAxisSpacing: 12, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisExtent: compact ? 186 : 222,
        children: [for (final v in volumes) Column(crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [Expanded(child: spinedBook(v, compact: compact)), const SizedBox(height: 7),
            Text(compact ? v.$3 : v.$2, textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: dark ? const Color(0xffb9cad7) : const Color(0xff416078),
                fontWeight: FontWeight.w700))])]);
    });
    Widget row((String, String, String, IconData, Color, Color, VoidCallback) v) => Padding(
      padding: const EdgeInsets.only(bottom: 12), child: Material(color: panel,
        borderRadius: BorderRadius.circular(23), child: InkWell(borderRadius: BorderRadius.circular(23),
          onTap: v.$7, child: Padding(padding: const EdgeInsets.all(11), child: Row(children: [
            Container(width: 59, height: 67, decoration: BoxDecoration(
              gradient: LinearGradient(colors: [v.$5, v.$6], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white24),
              boxShadow: const [BoxShadow(color: Color(0x44000000), offset: Offset(0, 3))]),
              child: Icon(v.$4, color: cream, size: 32)),
            const SizedBox(width: 14), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
              children: [Text(v.$1, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 5), Text('${v.$2}  ·  ${v.$3}', style: TextStyle(fontSize: 12,
                    color: dark ? const Color(0xffbdcbd8) : const Color(0xff416078), fontWeight: FontWeight.w600))])),
            const Icon(Icons.chevron_right_rounded, color: Color(0xff69b7f4)),
          ])))));
    Widget connections() => Material(color: panel, borderRadius: BorderRadius.circular(23),
      child: InkWell(borderRadius: BorderRadius.circular(23), onTap: () {
        final ch = widget.data.parseSearch('John 3');
        if (ch != null) widget.explore?.call(ch, 16);
      }, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14), child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xff267abc),
          borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.hub_rounded, color: Colors.white, size: 27)),
        const SizedBox(width: 12), const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text('Explore connections', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            SizedBox(height: 3), Text('Discover how verses connect', style: TextStyle(fontSize: 12))])),
        const Icon(Icons.chevron_right_rounded, color: Color(0xff69b7f4)),
      ]))));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      section('Scripture library'),
      if (design == 'bookshelf') gallery(compact: false)
      else if (design == 'compact') gallery(compact: true)
      else ...[for (final v in volumes) row(v)],
      const SizedBox(height: 18), section('Study tools'), connections(),
    ]);
  }

  Widget _shelf(BuildContext context) {
    final data = widget.data;
    final ot = data.books.take(39).length;
    final nt = data.books.skip(39).length;
    final theme = Theme.of(context);
    if (widget.preview != null) return _designPreview(context, widget.preview!);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Scripture library', style: theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w900)),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, constraints) {
        final scaler = MediaQuery.textScalerOf(context);
        final columns = constraints.maxWidth < 316 || scaler.scale(1) > 1.5 ? 1 : 2;
        final cardWidth = (constraints.maxWidth - (columns - 1) * 12) / columns;
        // The cover's icon, gaps, borders, and padding take 91 logical
        // pixels. Measure the full title/caption in the actual font,
        // including accessibility text scaling, rather than clipping.
        double textHeight(String value, TextStyle style) {
          final painter = TextPainter(
            text: TextSpan(text: value, style: DefaultTextStyle.of(context).style.merge(style)),
            textDirection: Directionality.of(context),
            textScaler: scaler,
          )..layout(maxWidth: cardWidth - 32);
          final result = painter.height;
          painter.dispose();
          return result;
        }
        const titleStyle = TextStyle(fontWeight: FontWeight.w900, fontSize: 18, height: 1.08);
        const captionStyle = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);
        final labels = [
          ('Old Testament', '$ot books'),
          ('New Testament', '$nt books'),
          ('Book of Mormon', '1920 edition'),
          ('Doctrine & Covenants', '1921 edition · facsimile'),
        ];
        final height = labels.fold<double>(165, (largest, pair) {
          final needed = 91 + textHeight(pair.$1, titleStyle) + textHeight(pair.$2, captionStyle);
          return needed > largest ? needed : largest;
        });
        return GridView.count(
          crossAxisCount: columns,
          mainAxisExtent: height,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _cover('Old Testament', '$ot books', Icons.history_edu_rounded,
                const Color(0xff2855a5), const Color(0xff142c63), () => _volume(true)),
            _cover('New Testament', '$nt books', Icons.auto_stories_rounded,
                const Color(0xff166bb0), const Color(0xff103e72), () => _volume(false)),
            _cover('Book of Mormon', '1920 edition', Icons.menu_book_rounded,
                const Color(0xff12789b), const Color(0xff10445d), () =>
                  Navigator.push<void>(context, MaterialPageRoute(builder: (_) => const HistoricalBomShelf()))),
            _cover('Doctrine & Covenants', '1921 edition · facsimile', Icons.description_rounded,
                const Color(0xff3159a9), const Color(0xff202f64), () =>
                  Navigator.push<void>(context, MaterialPageRoute(builder: (_) => const HistoricalDcSource()))),
          ],
        );
      }),
      if (widget.explore != null) ...[
        const SizedBox(height: 16),
        Card(
          color: theme.brightness == Brightness.dark ? const Color(0xff183950) : const Color(0xffe1efff),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            leading: const Icon(Icons.hub_rounded, size: 33, color: Color(0xff279ae5)),
            title: const Text('Explore connections', style: TextStyle(fontWeight: FontWeight.w900)),
            subtitle: const Text('Discover how verses connect'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              final ch = data.parseSearch('John 3');
              if (ch != null) widget.explore!(ch, data.chapters[ch].v >= 16 ? 16 : 1);
            },
          ),
        ),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(old == null ? 'Scriptures' : old! ? 'Old Testament' : 'New Testament',
            style: const TextStyle(fontWeight: FontWeight.w900)),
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
                      trailing: const Icon(Icons.arrow_forward), onTap: () => _open(address.$1, address.$2)),
                for (final ch in results.chapters)
                  ListTile(title: Text(data.chapterName(ch)), onTap: () => _open(ch, 1)),
                for (final i in books)
                  Card(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    child: ExpansionTile(
                      title: Text(data.books[i].name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      leading: const Icon(Icons.menu_book_rounded, color: Color(0xff279ae5)),
                      children: [Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: Wrap(spacing: 6, children: [
                        for (var n = 1; n <= data.books[i].chapters; n++)
                          ActionChip(label: Text('$n'), onPressed: () => _open(data.books[i].start + n - 1, 1)),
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
      required this.chapter, required this.first, this.last, required this.links});
  final BibleData data;
  final ScriptureText texts;
  final UserDataStore store;
  final int chapter;
  final int first;
  final int? last;
  final void Function(int, int) links;

  @override
  State<DailyReader> createState() => _DailyReaderState();
}

class _DailyReaderState extends State<DailyReader> {
  late int ch = widget.chapter;
  late int start = widget.first;
  late int? end = widget.last;
  double font = 20;
  Color get _green => Theme.of(context).colorScheme.primary;
  Color get _ink => Theme.of(context).colorScheme.onSurface;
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

  Future<void> _mark(int v, String line, int a, int b) async {
    if (a < 0 || a >= b || b > line.length) return;
    final key = keyFor(v);
    final quote = line.substring(a, b);
    final spans = data.spansFor(id, 'kjv', key);
    final existing = spans.where((s) => s.start == a && (s.end == b ||
        (s.end == -1 && b == line.length))).firstOrNull;
    HighlightSpan span(HlColor color) => HighlightSpan(verseKey: key, start: a,
        end: existing?.end ?? b, color: color, anchor: quote);
    final q = quoteKey('kjv', span(HlColor.gold));
    final note = data.profiles[id]?.quotes[q] ?? '';
    final title = widget.data.refName(ch, v);
    final action = await showModalBottomSheet<int>(
      context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheet) => SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: TextStyle(color: _green, fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Text(quote, maxLines: 5, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'Georgia', fontSize: 19, height: 1.45)),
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
          if (note.isNotEmpty) Text(note),
          ListTile(leading: const Icon(Icons.edit_note_rounded),
              title: Text(note.isEmpty ? 'Highlight and add note' : 'Edit highlight note'),
              onTap: () => Navigator.pop(sheet, -1)),
          ListTile(leading: const Icon(Icons.notes_rounded), title: const Text('Verse note'),
              onTap: () => Navigator.pop(sheet, -2)),
          if (spans.any((s) => s.start < b && (s.end == -1 || s.end > a)))
            ListTile(leading: const Icon(Icons.format_color_reset_rounded),
                title: const Text('Clear color, keep notes'), onTap: () => Navigator.pop(sheet, -3)),
        ]),
      )),
    );
    if (action == null || !mounted) return;
    if (action == -3) {
      data.clearSpanRange(id, 'kjv', key, a, b, verseText: line);
    } else if (action >= 0) {
      data.applySpan(id, 'kjv', span(HlColor.values[action]), verseText: line);
    } else {
      final whole = action == -2;
      final value = await editStudyNote(context, title, whole ? line : quote,
          whole ? data.note(id, 'kjv', key) ?? '' : note);
      if (!mounted || value == null) return;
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
          child: Text('$v', style: const TextStyle(fontWeight: FontWeight.w900)))),
        Expanded(child: Padding(padding: const EdgeInsets.only(top: 6),
          child: SelectableText.rich(
            TextSpan(children: children),
            key: ValueKey((ch, v, revision)),
            style: TextStyle(fontFamily: 'Georgia', fontFamilyFallback: const ['serif'],
                fontSize: font, height: 1.55, color: _ink),
            contextMenuBuilder: (context, state) {
              final sel = state.currentTextEditingValue.selection;
              return AdaptiveTextSelectionToolbar.buttonItems(
                anchors: state.contextMenuAnchors,
                buttonItems: [
                  if (sel.isValid && !sel.isCollapsed)
                    ContextMenuButtonItem(label: 'Highlight / Note', onPressed: () {
                      state.hideToolbar();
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

  void _change(int target) => setState(() { ch = target; start = 1; end = null; });

  @override
  Widget build(BuildContext context) {
    final bible = widget.data;
    final lines = widget.texts.chapterVerses(WwTranslation.kjv, bible, ch);
    final last = (end ?? lines.length).clamp(1, lines.length);
    final first = start.clamp(1, last);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(bible.chapterName(ch)),
        actions: [
          IconButton(tooltip: 'Text size', icon: const Icon(Icons.text_fields),
              onPressed: () => setState(() => font = font == 20 ? 24 : font == 24 ? 17 : 20)),
        ],
      ),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: ValueKey((ch, first, last)),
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
                const Text('Hold words to highlight or add a note. Tap a verse number for the whole verse.'),
              ]),
            ),
            for (var v = first; v <= last; v++) _verse(v, lines[v - 1]),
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
        ),
      ))),
    );
  }
}
