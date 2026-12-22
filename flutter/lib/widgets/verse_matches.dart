import 'dart:async';

import 'package:flutter/material.dart';

import '../data/bible_data.dart';
import '../data/scripture_text.dart';
import '../data/tradition.dart';
import '../theme/ww_theme.dart';

class VerseMatches extends StatefulWidget {
  const VerseMatches({
    super.key,
    required this.data,
    required this.texts,
    required this.translation,
    required this.tradition,
    required this.query,
    required this.open,
  });

  final BibleData data;
  final ScriptureText texts;
  final WwTranslation translation;
  final WwTradition tradition;
  final String query;
  final void Function(int, int) open;

  @override
  State<VerseMatches> createState() => _VerseMatchesState();
}

class _VerseMatchesState extends State<VerseMatches> {
  Timer? _delay;
  final _hits = <(int, int, String)>[];
  bool _busy = true;
  int _limit = 10;

  @override
  void initState() {
    super.initState();
    _delay = Timer(const Duration(milliseconds: 240), _scan);
  }

  @override
  void dispose() {
    _delay?.cancel();
    super.dispose();
  }

  // The parent keys this widget by the full search request. Yield between
  // batches so changing the query can cancel a scan even on Flutter web.
  Future<void> _scan() async {
    final data = widget.data;
    final needle = widget.query.trim().toLowerCase();
    final books = CanonView.forTradition(widget.tradition, data).bookOrder;
    for (final i in books) {
      final book = data.books[i];
      for (var ch = book.start; ch < book.start + book.chapters; ch++) {
        if (ch % 48 == 0) {
          await Future<void>.delayed(Duration.zero);
          if (!mounted) return;
        }
        final verses = widget.texts.chapterVerses(widget.translation, data, ch);
        for (var j = 0; j < verses.length; j++) {
          if (verses[j].toLowerCase().contains(needle)) {
            _hits.add((ch, j + 1, verses[j]));
          }
        }
      }
    }
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_busy) return const LinearProgressIndicator();
    final count = _hits.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(count == 0 ? 'No matching verses. Try a shorter phrase.'
            : 'Bible verses · $count · ${widget.translation.label}',
            style: WwType.controlLabel.copyWith(color: Theme.of(context).colorScheme.onSurface)),
        for (final (ch, v, line) in _hits.take(_limit)) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(widget.data.refName(ch, v),
                style: TextStyle(color: Theme.of(context).colorScheme.primary)),
            subtitle: Text(line, maxLines: 4, overflow: TextOverflow.ellipsis,
                textDirection: widget.translation.isRtl ? TextDirection.rtl : null,
                style: WwType.readerBody.copyWith(color: Theme.of(context).colorScheme.onSurface, fontSize: 16)),
            onTap: () => widget.open(ch, v),
          ),
          const Divider(),
        ],
        if (_limit < count)
          TextButton(onPressed: () => setState(() => _limit += 10),
              child: const Text('Show more verses')),
      ],
    );
  }
}
