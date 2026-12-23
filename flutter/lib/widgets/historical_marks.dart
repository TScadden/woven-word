import 'package:flutter/material.dart';

import '../data/user_data.dart';
import '../screens/notebook.dart';

const historicalMarkColors = [Color(0xffffdf88), Color(0xffb1e8a7),
  Color(0xffa9dcff), Color(0xffffbacc), Color(0xffd4baff)];

/// Uses the existing translation-scoped highlight and note store with a
/// historical edition key. Never associates an OCR passage with modern text.
class HistoricalVerseMark extends StatelessWidget {
  const HistoricalVerseMark({super.key, required this.store, required this.edition,
    required this.reference, required this.label, required this.text,
    required this.child, required this.onChanged});
  final UserDataStore? store;
  final String edition, reference, label, text;
  final Widget child;
  final VoidCallback onChanged;

  Future<void> _edit(BuildContext context, UserDataStore store) async {
    final data = store.data;
    final id = data.activeProfileId;
    final bookmark = historicalBookmarkKey(edition, reference);
    final color = data.fullVerseColor(id, edition, reference);
    final action = await showModalBottomSheet<int>(context: context,
      useSafeArea: true, isScrollControlled: true, showDragHandle: true,
      builder: (ctx) => SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22)),
            const SizedBox(height: 8),
            Text(text, maxLines: 5, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final c in HlColor.values)
                IconButton.filled(tooltip: 'Highlight ${c.key}',
                  style: IconButton.styleFrom(backgroundColor: historicalMarkColors[c.index],
                    foregroundColor: Colors.black87),
                  icon: Icon(c == color ? Icons.check : Icons.border_color_rounded),
                  onPressed: () => Navigator.pop(ctx, c.index)),
            ]),
            if (color != null)
              ListTile(leading: const Icon(Icons.format_color_reset_rounded), title: const Text('Clear color, keep notes'),
                onTap: () => Navigator.pop(ctx, -1)),
            ListTile(leading: const Icon(Icons.edit_note_rounded), title: const Text('Verse note'),
              onTap: () => Navigator.pop(ctx, -2)),
            ListTile(leading: Icon(data.bookmarked(id, bookmark) ? Icons.bookmark_rounded : Icons.bookmark_add_outlined),
              title: Text(data.bookmarked(id, bookmark) ? 'Remove bookmark' : 'Bookmark verse'),
              onTap: () => Navigator.pop(ctx, -3)),
          ]))));
    if (!context.mounted || action == null || data.activeProfileId != id) return;
    if (action == -2) {
      final note = await editStudyNote(context, label, text, data.note(id, edition, reference) ?? '');
      if (!context.mounted || note == null || data.activeProfileId != id) return;
      data.setNote(id, edition, reference, note);
    } else if (action == -1) {
      data.clearVerseSpans(id, edition, reference);
    } else if (action == -3) {
      data.setBookmark(id, bookmark, !data.bookmarked(id, bookmark));
    } else {
      data.applySpan(id, edition, HighlightSpan(verseKey: reference, start: 0,
        end: -1, anchor: text, color: HlColor.values[action]), verseText: text);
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
    if (local == null) return child;
    final user = local.data;
    final id = user.activeProfileId;
    final color = user.fullVerseColor(id, edition, reference);
    final saved = user.bookmarked(id, historicalBookmarkKey(edition, reference));
    final note = user.note(id, edition, reference) != null;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(child: DecoratedBox(decoration: BoxDecoration(
        color: color == null ? null : historicalMarkColors[color.index].withValues(alpha: .28),
        borderRadius: BorderRadius.circular(12)),
        child: Padding(padding: const EdgeInsets.all(4), child: child))),
      IconButton(tooltip: 'Study $label', icon: Icon(saved ? Icons.bookmark_rounded :
        note ? Icons.sticky_note_2_outlined : Icons.more_horiz_rounded), onPressed: () => _edit(context, local)),
    ]);
  }
}
