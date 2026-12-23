import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/bible_data.dart';
import '../data/come_follow_me.dart';
import '../data/study_progress.dart';
import '../data/user_data.dart';
import '../data/historical_scripture.dart';
import '../theme/ww_theme.dart';
import 'study_recap_screen.dart';

Future<String?> editStudyNote(BuildContext context, String title, String quote, String initial) {
  var draft = initial;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
    showDragHandle: true,
    builder: (sheet) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(sheet).bottom),
      child: SafeArea(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: TextStyle(color: Theme.of(context).colorScheme.primary,
            fontSize: 18, fontWeight: FontWeight.bold)),
        if (quote.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('“$quote”', maxLines: 6, overflow: TextOverflow.ellipsis,
              style: WwType.readerBody.copyWith(color: Theme.of(sheet).colorScheme.onSurface)),
        ],
        const SizedBox(height: 16),
        TextFormField(
          autofocus: true, initialValue: initial, minLines: 3, maxLines: 8,
          decoration: const InputDecoration(hintText: 'What stands out to you?'),
          onChanged: (value) => draft = value,
        ),
        const SizedBox(height: 14),
        Row(children: [
          TextButton(onPressed: () => Navigator.pop(sheet), child: const Text('Cancel')),
          const Spacer(),
          FilledButton.icon(
            onPressed: () async {
              if (draft.trim().isEmpty && initial.isNotEmpty) {
                final ok = await showDialog<bool>(context: sheet, builder: (ctx) => AlertDialog(
                  title: const Text('Delete this note?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep')),
                    TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                  ],
                ));
                if (!sheet.mounted || ok != true) return;
              }
              Navigator.pop(sheet, draft.trim());
            },
            icon: const Icon(Icons.check_rounded), label: const Text('Save note'),
          ),
        ]),
      ])),
    ),
  );
}

class StudyNotebook extends StatefulWidget {
  const StudyNotebook({super.key, required this.bible, required this.store,
      required this.prefs, this.extraName, this.onProfiles});
  final VoidCallback? onProfiles;
  final BibleData bible;
  final UserDataStore store;
  final SharedPreferences prefs;
  final String? Function(int)? extraName;

  @override
  State<StudyNotebook> createState() => _StudyNotebookState();
}

class _Entry {
  const _Entry(this.title, this.text, this.note, this.save, {this.color, this.removeHighlight});
  final String title;
  final String text;
  final String note;
  final Future<void> Function(String) save;
  final Color? color;
  final Future<void> Function()? removeHighlight;
}

class _StudyNotebookState extends State<StudyNotebook> {
  String _query = '';
  int _filter = 0;
  UserData get data => widget.store.data;
  String get id => data.activeProfileId;

  String _title(String t, String key) {
    final pos = parseVerseKey(key);
    if (pos == null) return key;
    final (b, ch, v) = pos;
    if (t == historicalBomKey && b >= 0 && b < historicalBomBookNames.length) {
      return '${historicalBomBookNames[b]} $ch:$v · 1920 edition';
    }
    if (t == historicalDcKey && b == 0) {
      return ch == 137 ? 'Official Declaration 1 · paragraph $v · 1921 edition'
          : 'D&C $ch:$v · 1921 edition';
    }
    final name = b >= 0 && b < widget.bible.books.length
        ? widget.bible.books[b].name : widget.extraName?.call(b) ?? 'Book $b';
    return '$name $ch:$v · ${t.toUpperCase()}';
  }

  Iterable<_Entry> _entries() sync* {
    final owner = id;
    final snapshot = data;
    final profile = snapshot.profiles[owner];
    const colors = [Color(0xffffdf88), Color(0xffb1e8a7), Color(0xffa9dcff),
      Color(0xffffbacc), Color(0xffd4baff)];
    if (profile != null) {
      final attached = <QuoteKey>{};
      Future<void> saveQuote(QuoteKey key, String note) async {
        final old = profile.quotes[key];
        if (note.isEmpty) {
          profile.quotes.remove(key);
        } else {
          profile.quotes[key] = note;
        }
        try {
          await widget.store.save();
        } catch (_) {
          if (old == null) {
            profile.quotes.remove(key);
          } else {
            profile.quotes[key] = old;
          }
          rethrow;
        }
      }

      for (final group in profile.spans.entries) {
        for (final span in group.value) {
          final key = quoteKey(group.key, span);
          attached.add(key);
          yield _Entry(_title(group.key, span.verseKey), span.anchor,
              profile.quotes[key] ?? '', (v) => saveQuote(key, v),
              color: colors[span.color.index], removeHighlight: () async {
                if (!identical(data, snapshot) || id != owner) return;
                final previous = profile.spans[group.key];
                if (previous == null || !previous.contains(span)) return;
                // Remove only the selected span, leaving all quote notes and
                // other marks untouched (including other editions/profiles).
                final remaining = previous.where((mark) => !identical(mark, span)).toList();
                if (remaining.isEmpty) {
                  profile.spans.remove(group.key);
                } else {
                  profile.spans[group.key] = remaining;
                }
                try {
                  await widget.store.save();
                } catch (_) {
                  profile.spans[group.key] = previous;
                  rethrow;
                }
              });
        }
      }
      for (final item in profile.quotes.entries) {
        if (attached.contains(item.key)) continue;
        final key = item.key;
        yield _Entry(_title(key.$1, key.$2), key.$5, item.value, (v) => saveQuote(key, v));
      }
      for (final group in profile.notes.entries) {
        for (final entry in group.value.entries) {
          yield _Entry(_title(group.key, entry.key), '', entry.value, (v) async {
            data.setNote(id, group.key, entry.key, v);
            try {
              await widget.store.save();
            } catch (_) {
              data.setNote(id, group.key, entry.key, entry.value);
              rethrow;
            }
          });
        }
      }
    }
    for (var i = 0; i < lessons.length; i++) {
      final key = 'cfm.discussion.$i.$id';
      final note = widget.prefs.getString(key) ?? '';
      for (var day = 0; day < 7; day++) {
        final refKey = studyReflectionKey(id, i, day);
        final reflection = widget.prefs.getString(refKey) ?? '';
        if (reflection.isEmpty) continue;
        yield _Entry('${dayNames[day]} · ${dayLabel(i, day)} · Reflection', lessons[i].title, reflection,
          (v) async {
            final saved = v.isEmpty ? await widget.prefs.remove(refKey) : await widget.prefs.setString(refKey, v);
            if (!saved) throw StateError('Save failed');
          });
      }
      if (note.isEmpty) continue;
      yield _Entry('Sunday · ${dayLabel(i, 7)} · ${2026 + i ~/ 52}', lessons[i].title, note,
          (v) async {
            if (!await widget.prefs.setString(key, v)) throw StateError('Save failed');
          });
    }
  }

  Future<void> _edit(_Entry item) async {
    final text = await editStudyNote(context, item.title, item.text, item.note);
    if (text == null || !mounted || text == item.note) return;
    try {
      await item.save(text);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not save note.')));
      }
    }
  }

  Future<void> _removeHighlight(_Entry item) async {
    final confirmed = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
      title: const Text('Remove highlight?'),
      content: const Text('Only the highlight color will be removed. Any note will be kept.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Remove')),
      ],
    ));
    if (confirmed != true || !mounted) return;
    try {
      await item.removeHighlight?.call();
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not remove highlight.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _entries().toList();
    final visible = all.where((item) =>
        (_filter != 1 || item.note.isNotEmpty) &&
        (_filter != 2 || item.color != null) &&
        '${item.title} ${item.text} ${item.note}'.toLowerCase().contains(_query)).toList();
    final labels = ['All', 'Notes ${all.where((i) => i.note.isNotEmpty).length}',
        'Highlights ${all.where((i) => i.color != null).length}'];
    return Scaffold(
      appBar: AppBar(title: const Text('Study notebook'), actions: [
        if (widget.onProfiles != null)
          IconButton(tooltip: 'Manage profiles', icon: const Icon(Icons.manage_accounts_rounded),
              onPressed: widget.onProfiles),
      ]),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 700),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: visible.length + 1,
          itemBuilder: (context, index) {
            if (index == 0) {
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const CircleAvatar(child: Icon(Icons.person_outline_rounded)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(data.profileName(id), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    const Text('Saved on this device'),
                  ])),
                ]),
                const SizedBox(height: 18),
                Material(
                  color: const Color(0xff205d91),
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(borderRadius: BorderRadius.circular(24),
                    onTap: () => Navigator.push<void>(context, MaterialPageRoute(builder: (_) =>
                      StudyRecapScreen(bible: widget.bible, prefs: widget.prefs, profileId: id))),
                    child: const Padding(padding: EdgeInsets.all(16), child: Row(children: [
                      Icon(Icons.insights_rounded, size: 30, color: Colors.white),
                      SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Weekly recap', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 18)),
                        Text('Revisit what you studied and learned', style: TextStyle(color: Colors.white70)),
                      ])),
                      Icon(Icons.chevron_right_rounded, color: Colors.white),
                    ]))),
                ),
                const SizedBox(height: 18),
                TextField(
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search),
                      hintText: 'Search passages and notes'),
                  onChanged: (s) => setState(() => _query = s.trim().toLowerCase()),
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, children: [
                  for (var i = 0; i < labels.length; i++)
                    ChoiceChip(label: Text(labels[i]), selected: _filter == i,
                        showCheckmark: false, onSelected: (_) => setState(() => _filter = i)),
                ]),
                const SizedBox(height: 12),
                if (visible.isEmpty)
                  Text(all.isEmpty ? 'Hold a verse and select words to highlight or add a note.'
                      : 'No matching entries.'),
              ]);
            }
            final item = visible[index - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Material(
                color: Theme.of(context).colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(18),
                clipBehavior: Clip.antiAlias,
                child: InkWell(onTap: () => _edit(item), child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(child: Text(item.title, style: TextStyle(
                          fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary))),
                      if (item.removeHighlight != null)
                        IconButton(tooltip: 'Remove highlight',
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () => _removeHighlight(item)),
                      const Icon(Icons.edit_note_rounded, color: Color(0xff476b58)),
                    ]),
                    if (item.text.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(item.text, style: WwType.readerBody.copyWith(
                          backgroundColor: item.color, color: item.color == null ? Theme.of(context).colorScheme.onSurface : WwColors.ink)),
                    ],
                    const SizedBox(height: 10),
                    Text(item.note.isEmpty ? '+ Add note' : item.note,
                        style: TextStyle(height: 1.4, fontSize: 16,
                            color: item.note.isEmpty ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface)),
                  ]),
                )),
              ),
            );
          },
        ),
      ))),
    );
  }
}
