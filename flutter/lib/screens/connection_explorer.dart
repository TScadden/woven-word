import 'package:flutter/material.dart';

import '../data/bible_data.dart';
import '../data/scripture_text.dart';
import '../theme/ww_theme.dart';

typedef Passage = (int, int);

class ConnectionExplorer extends StatefulWidget {
  const ConnectionExplorer({
    super.key,
    required this.data,
    required this.texts,
    required this.translation,
    required this.start,
  });

  final BibleData data;
  final ScriptureText texts;
  final WwTranslation translation;
  final Passage start;

  @override
  State<ConnectionExplorer> createState() => _ConnectionExplorerState();
}

class _ConnectionExplorerState extends State<ConnectionExplorer> {
  late final _trail = <Passage>[widget.start];
  int _filter = 0;

  String _name(Passage p) => widget.data.refName(p.$1, p.$2);

  void _visit(Passage next) {
    setState(() {
      final seen = _trail.indexOf(next);
      if (seen < 0) {
        _trail.add(next);
      } else {
        _trail.removeRange(seen + 1, _trail.length);
      }
      _filter = 0;
    });
  }

  Widget _verse(Passage p, {bool current = false}) {
    final verses = widget.texts.chapterVerses(widget.translation, widget.data, p.$1);
    final available = p.$2 > 0 && p.$2 <= verses.length;
    return Material(
      color: current ? WwColors.surfaceHigh : WwColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: current ? null : () => _visit(p),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(child: Text(_name(p), style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w600, color: WwColors.goldBright))),
                if (!current) const Icon(Icons.chevron_right, color: WwColors.mutedOnDark),
              ]),
              const SizedBox(height: 8),
              Text(available ? verses[p.$2 - 1] : 'Verse text unavailable',
                  textDirection: widget.translation.isRtl ? TextDirection.rtl : null,
                  style: WwType.readerBody.copyWith(
                      fontSize: current ? 21 : 17, color: WwColors.navInk)),
              if (current) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('Read in chapter'),
                  onPressed: () => Navigator.pop(context, p),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _trail.last;
    final data = widget.data;
    final links = data.verseConnections(p.$1, p.$2);
    final targets = <Passage>[
      for (final link in links)
        if (_filter == 0 || (data.chapters[link[0]].b < 39 ? 1 : 2) == _filter)
          (link[0], link[1]),
    ];
    const labels = ['All', 'Old Testament', 'New Testament'];
    return PopScope<Passage>(
      canPop: _trail.length == 1,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && _trail.length > 1) _visit(_trail[_trail.length - 2]);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Connections'),
          actions: [
            IconButton(tooltip: 'Close explorer', icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context)),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView.builder(
                key: ValueKey(p),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                itemCount: targets.length + 1,
                itemBuilder: (context, index) {
                  if (index > 0) {
                    return Padding(padding: const EdgeInsets.only(top: 12),
                        child: _verse(targets[index - 1]));
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_trail.length > 1)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          child: Row(children: [
                            for (final step in _trail) ...[
                              TextButton(onPressed: () => _visit(step), child: Text(_name(step))),
                              if (step != p) const Icon(Icons.chevron_right, size: 16),
                            ],
                          ]),
                        ),
                      _verse(p, current: true),
                      const SizedBox(height: 22),
                      Text('${targets.length} linked verses', style: WwType.controlLabel),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, children: [
                        for (var i = 0; i < labels.length; i++)
                          ChoiceChip(
                            selected: _filter == i,
                            label: Text(labels[i]),
                            onSelected: (_) => setState(() => _filter = i),
                          ),
                      ]),
                      if (targets.isEmpty)
                        const Padding(padding: EdgeInsets.only(top: 16),
                            child: Text('No connections in this selection.')),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
