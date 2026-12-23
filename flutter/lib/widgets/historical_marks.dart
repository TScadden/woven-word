import 'package:flutter/material.dart';

import '../data/strongs_lookup.dart';
import '../data/user_data.dart';
import '../screens/notebook.dart';
import 'historical_word_study.dart';
import 'word_tap_text.dart';
import 'reader_sheet.dart';

const historicalMarkColors = [Color(0xffffdf88), Color(0xffb1e8a7),
  Color(0xffa9dcff), Color(0xffffbacc), Color(0xffd4baff)];

/// Uses the existing translation-scoped highlight and note store with a
/// historical edition key. Never associates an OCR passage with modern text.
class HistoricalVerseMark extends StatelessWidget {
  const HistoricalVerseMark({super.key, required this.store, required this.edition,
    required this.reference, required this.label, required this.text,
    required this.style, this.prefix = '', this.suffix,
    required this.onChanged});
  final UserDataStore? store;
  final String edition, reference, label, text, prefix;
  final TextStyle style;
  final Widget? suffix;
  final VoidCallback onChanged;

  void _word(BuildContext context, int i) {
    final word = strongWordLabel(text, i);
    if (word != null) {
      showHistoricalWordStudy(context, word, label, edition);
    }
  }

  Future<void> _edit(BuildContext context, UserDataStore store, int a, int b,
      {int? wordIndex}) async {
    if (a < 0 || a >= b || b > text.length) return;
    final data = store.data;
    final id = data.activeProfileId;
    final bookmark = historicalBookmarkKey(edition, reference);
    final spans = data.spansFor(id, edition, reference);
    final quote = text.substring(a, b);
    final existing = spans.where((s) => s.start == a && (s.end == b ||
      (s.end == -1 && b == text.length))).firstOrNull;
    final whole = a == 0 && b == text.length;
    HighlightSpan span(HlColor color) => HighlightSpan(verseKey: reference, start: a,
      end: existing?.end ?? (b == text.length ? -1 : b),
      anchor: existing?.anchor ?? quote, color: color);
    final q = quoteKey(edition, existing ?? span(HlColor.gold));
    final note = data.profiles[id]?.quotes[q] ?? '';
    final action = await showModalBottomSheet<int>(context: context,
      useSafeArea: true, isScrollControlled: true, showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (ctx) => SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ReaderSheetHeading(title: label, subtitle: 'Highlight & notes',
              icon: Icons.border_color_rounded),
            const SizedBox(height: 12),
            ReaderMarkQuote(quote: quote),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final c in HlColor.values)
                IconButton.filled(tooltip: 'Highlight ${c.key}',
                  style: IconButton.styleFrom(backgroundColor: historicalMarkColors[c.index],
                    foregroundColor: Colors.black87),
                  icon: Icon(c == existing?.color ? Icons.check : Icons.border_color_rounded),
                  onPressed: () => Navigator.pop(ctx, c.index)),
            ]),
            if (spans.any((s) => s.start < b && (s.end == -1 || s.end > a)))
              ReaderMarkAction(icon: Icons.delete_outline_rounded, title: 'Remove highlight',
                subtitle: 'Keeps any notes', destructive: true, onTap: () => Navigator.pop(ctx, -1)),
            if (wordIndex != null)
              ReaderMarkAction(icon: Icons.translate_rounded, title: 'Word study',
                onTap: () => Navigator.pop(ctx, -5)),
            if (!whole || note.isNotEmpty)
              ReaderMarkAction(icon: Icons.edit_note_rounded,
                title: note.isEmpty ? 'Highlight and add note' : 'Edit highlight note',
                onTap: () => Navigator.pop(ctx, -4)),
            ReaderMarkAction(icon: Icons.notes_rounded, title: 'Verse note',
              onTap: () => Navigator.pop(ctx, -2)),
            ReaderMarkAction(icon: data.bookmarked(id, bookmark) ? Icons.bookmark_rounded : Icons.bookmark_add_outlined,
              title: data.bookmarked(id, bookmark) ? 'Remove bookmark' : 'Bookmark verse',
              onTap: () => Navigator.pop(ctx, -3)),
          ]))));
    bool current() => context.mounted && identical(store.data, data) && data.activeProfileId == id;
    if (!context.mounted || !current() || action == null) return;
    if (action == -5 && wordIndex != null) {
      _word(context, wordIndex);
      return;
    }
    if (action == -2 || action == -4) {
      final verseNote = action == -2;
      final value = await editStudyNote(context, label, verseNote ? text : quote,
        verseNote ? data.note(id, edition, reference) ?? '' : note);
      if (!current() || value == null) return;
      if (verseNote) {
        data.setNote(id, edition, reference, value);
      } else if (value.isEmpty) {
        data.profiles[id]?.quotes.remove(q);
      } else {
        if (existing == null) {
          data.applySpan(id, edition, span(HlColor.gold), verseText: text);
        }
        data.profiles[id]!.quotes[q] = value;
      }
    } else if (action == -1) {
      data.clearSpanRange(id, edition, reference, a, b == text.length ? -1 : b, verseText: text);
    } else if (action == -3) {
      data.setBookmark(id, bookmark, !data.bookmarked(id, bookmark));
    } else if (action >= 0) {
      data.applySpan(id, edition, span(HlColor.values[action]), verseText: text);
    }
    onChanged();
    try {
      await store.save();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not save to this device.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final local = store;
    final user = local?.data;
    final id = user?.activeProfileId;
    final spans = user == null || id == null
      ? const <HighlightSpan>[] : user.spansFor(id, edition, reference);
    final saved = user != null && id != null && user.bookmarked(id, historicalBookmarkKey(edition, reference));
    final note = user != null && id != null && (user.note(id, edition, reference) != null ||
      (user.profiles[id]?.quotes.keys.any((q) => q.$1 == edition && q.$2 == reference) ?? false));
    final children = <TextSpan>[
      if (prefix.isNotEmpty)
        TextSpan(text: prefix, style: TextStyle(fontWeight: FontWeight.w800,
          color: Theme.of(context).colorScheme.primary)),
    ];
    var at = 0;
    for (final span in spans) {
      final a = span.start.clamp(at, text.length);
      final b = span.end == -1 ? text.length : span.end.clamp(a, text.length);
      if (a > at) children.add(TextSpan(text: text.substring(at, a)));
      if (b > a) {
        children.add(TextSpan(text: text.substring(a, b),
          style: TextStyle(color: Colors.black87, backgroundColor: historicalMarkColors[span.color.index])));
      }
      at = b;
    }
    children.add(TextSpan(text: text.substring(at)));
    final markSignature = Object.hashAll(spans.map((s) => Object.hash(s.start, s.end, s.color)));
    final reader = WordTapText(
      key: ValueKey((edition, reference, id, markSignature)),
      text: TextSpan(children: children), style: style,
      onWordOffset: (absolute) {
        final offset = absolute - prefix.length;
        if (offset < 0) {
          if (local != null) _edit(context, local, 0, text.length);
          return;
        }
        final hit = spans.where((s) => s.start <= offset &&
          offset < (s.end == -1 ? text.length : s.end)).firstOrNull;
        final word = strongWordAt(text, offset);
        if (hit != null && local != null) {
          _edit(context, local, hit.start.clamp(0, text.length),
            (hit.end == -1 ? text.length : hit.end).clamp(0, text.length), wordIndex: word);
        } else if (word != null) {
          _word(context, word);
        }
      },
      contextMenuBuilder: (menuContext, state) {
        final sel = state.currentTextEditingValue.selection;
        final start = (sel.start - prefix.length).clamp(0, text.length);
        final end = (sel.end - prefix.length).clamp(0, text.length);
        final word = strongWordAt(text, start);
        void dismiss() {
          state.hideToolbar();
          FocusManager.instance.primaryFocus?.unfocus();
        }
        return readerSelectionToolbar(menuContext,
          anchors: state.contextMenuAnchors,
          buttonItems: [
            if (sel.isValid && start < end && word != null && word == strongWordAt(text, end - 1))
              ContextMenuButtonItem(label: 'Word study', onPressed: () {
                dismiss();
                _word(context, word);
              }),
            if (local != null && sel.isValid && start < end)
              ContextMenuButtonItem(label: 'Highlight', onPressed: () {
                dismiss();
                _edit(context, local, start, end, wordIndex: word == strongWordAt(text, end - 1) ? word : null);
              }),
            ...state.contextMenuButtonItems,
          ]);
      },
    );
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.all(4), child: reader),
        ?suffix,
      ])),
      if (local != null)
        IconButton(tooltip: 'Study $label', icon: Icon(saved ? Icons.bookmark_rounded :
          note ? Icons.sticky_note_2_outlined : Icons.more_horiz_rounded),
          onPressed: () => _edit(context, local, 0, text.length)),
    ]);
  }
}
