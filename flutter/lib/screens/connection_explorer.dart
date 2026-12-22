import 'package:flutter/material.dart';

import '../data/bible_data.dart';
import '../data/historical_scripture.dart';
import '../data/scripture_connections.dart';
import '../data/scripture_text.dart';
import '../widgets/scripture_connections_body.dart';

typedef Passage = (int, int);

class ConnectionExplorer extends StatefulWidget {
  const ConnectionExplorer({
    super.key,
    required this.data,
    required this.texts,
    required this.translation,
    required this.start,
    this.onReadBible,
  }) : historicalStart = null;

  const ConnectionExplorer.historical({
    super.key,
    required this.data,
    required this.texts,
    required this.translation,
    required this.historicalStart,
    this.onReadBible,
  }) : start = null;

  final BibleData data;
  final ScriptureText texts;
  final WwTranslation translation;
  final Passage? start;
  final ConnectionNode? historicalStart;

  /// Abide study can open its own Bible reader; the legacy reader receives
  /// a Bible reference as its route result instead.
  final void Function(Passage)? onReadBible;

  @override
  State<ConnectionExplorer> createState() => _ConnectionExplorerState();
}

class _ConnectionExplorerState extends State<ConnectionExplorer> {
  late final _catalog = ScriptureConnectionCatalog(widget.data, widget.texts, widget.translation);
  late final _trail = <ConnectionNode>[
    widget.historicalStart ?? _catalog.bible(widget.start!.$1, widget.start!.$2)
  ];

  void _visit(ConnectionNode node) {
    setState(() {
      final seen = _trail.indexWhere((n) => n.reference == node.reference);
      if (seen < 0) {
        _trail.add(node);
      } else {
        _trail.removeRange(seen + 1, _trail.length);
      }
    });
  }

  void _back() {
    if (_trail.length > 1) {
      setState(() => _trail.removeLast());
    } else {
      Navigator.pop(context);
    }
  }

  void _read(ConnectionNode node) {
    final bible = node.bible;
    if (bible == null) {
      openHistoricalConnectionVerse(context, node);
    } else if (widget.onReadBible != null) {
      widget.onReadBible!(bible);
    } else {
      Navigator.pop(context, bible);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope<Passage>(
    canPop: _trail.length == 1,
    onPopInvokedWithResult: (popped, result) {
      if (!popped && _trail.length > 1) _back();
    },
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Connections'),
        leading: IconButton(tooltip: 'Previous passage', onPressed: _back,
          icon: const Icon(Icons.arrow_back_rounded)),
        actions: [
          IconButton(tooltip: 'Close explorer', icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context)),
        ],
      ),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(children: [
          if (_trail.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal, reverse: true,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                for (var i = 0; i < _trail.length; i++) ...[
                  TextButton(onPressed: () => _visit(_trail[i]),
                      child: Text(_trail[i].reference)),
                  if (i < _trail.length - 1) const Icon(Icons.chevron_right, size: 16),
                ]
              ]),
            ),
          Expanded(child: ScriptureConnectionsBody(
            catalog: _catalog, center: _trail.last, onExplore: _visit, onRead: _read,
          )),
        ]),
      ))),
    ),
  );
}

/// Historical connections deliberately open only their verified passage,
/// without making any claim that the entire modern volume is bundled.
void openHistoricalConnectionVerse(BuildContext context, ConnectionNode node) {
  Navigator.push<void>(context, MaterialPageRoute(builder: (context) => Scaffold(
    appBar: AppBar(title: Text(node.reference)),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(node.volume.edition, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 18),
        for (final verse in node.verses)
          Padding(padding: const EdgeInsets.only(bottom: 16),
            child: SelectableText(verse,
              style: const TextStyle(fontFamily: 'Georgia', fontSize: 20, height: 1.5))),
        if (node.volume == ConnectionVolume.mormon)
          const Text(historicalBomCredit),
        if (node.volume == ConnectionVolume.dc)
          const Text('1921 edition, 1923 printing. Verified historical passage; wording may differ from newer editions.'),
      ],
    )),
  )));
}
