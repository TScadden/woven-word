import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/scripture_connections.dart';

/// Shared, offline, interactive connection surface for daily study and reader
/// navigation. The owner controls the central passage and navigation stack.
class ScriptureConnectionsBody extends StatefulWidget {
  const ScriptureConnectionsBody({
    super.key,
    required this.catalog,
    required this.center,
    required this.onExplore,
    required this.onRead,
  });

  final ScriptureConnectionCatalog catalog;
  final ConnectionNode center;
  final void Function(ConnectionNode) onExplore;
  final void Function(ConnectionNode) onRead;

  @override
  State<ScriptureConnectionsBody> createState() => _ScriptureConnectionsBodyState();
}

class _ScriptureConnectionsBodyState extends State<ScriptureConnectionsBody> {
  bool _map = true;
  ConnectionVolume? _filter;
  int _page = 0;
  static const _pageSize = 4;
  late List<ScriptureConnection> _links;

  @override
  void initState() {
    super.initState();
    _links = widget.catalog.linksFrom(widget.center);
  }

  @override
  void didUpdateWidget(ScriptureConnectionsBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.center.reference != widget.center.reference ||
        oldWidget.catalog.data != widget.catalog.data ||
        oldWidget.catalog.translation != widget.catalog.translation) {
      _links = widget.catalog.linksFrom(widget.center);
      _page = 0;
      _filter = null;
    }
  }

  Future<void> _details(ScriptureConnection link) async {
    final mode = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (link.theme != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Chip(label: Text(link.theme!),
                    avatar: const Icon(Icons.lightbulb_outline, size: 18)),
                ),
              Text(link.target.reference, style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(_edition(link.target), style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 12),
              Text(link.target.verses.isEmpty ? 'Verse text unavailable' : link.target.excerpt,
                  style: const TextStyle(fontSize: 18, height: 1.45, fontFamily: 'Georgia')),
              const SizedBox(height: 22),
              const Text('Why it connects', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(link.explanation, style: const TextStyle(fontSize: 16, height: 1.4)),
              const SizedBox(height: 8),
              Text(link.source, style: Theme.of(context).textTheme.labelSmall),
              if (link.target.volume == ConnectionVolume.mormon) ...[
                const SizedBox(height: 6),
                Text(widget.catalog.historicalCredit, style: Theme.of(context).textTheme.labelSmall),
              ],
              const SizedBox(height: 20),
              _BubbleAction(label: 'Explore from here', icon: Icons.hub_rounded,
                  onTap: () => Navigator.pop(context, 'explore')),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.menu_book_rounded),
                label: const Text('Read verse'),
                onPressed: () => Navigator.pop(context, 'read'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (mode == 'explore') widget.onExplore(link.target);
    if (mode == 'read') widget.onRead(link.target);
  }

  String _edition(ConnectionNode node) => node.volume == ConnectionVolume.bible
      ? widget.catalog.translation.label
      : node.volume.edition;

  Color _volumeColor(ConnectionVolume volume) => switch (volume) {
    ConnectionVolume.bible => const Color(0xff266bbd),
    ConnectionVolume.mormon => const Color(0xff15877e),
    ConnectionVolume.dc => const Color(0xff6556b8),
  };

  Widget _choice(String label, bool selected, VoidCallback onTap, {IconData? icon, Key? key}) {
    final colors = Theme.of(context).colorScheme;
    return ChoiceChip(
      key: key,
      selected: selected,
      showCheckmark: false,
      avatar: icon == null ? null : Icon(icon, size: 17,
          color: selected ? Colors.white : colors.onSurface),
      selectedColor: const Color(0xff276db6),
      backgroundColor: colors.surfaceContainerHighest,
      label: Text(label),
      labelStyle: TextStyle(
        color: selected ? Colors.white : colors.onSurface,
        fontWeight: FontWeight.w800,
      ),
      shape: const StadiumBorder(),
      side: BorderSide.none,
      onSelected: (_) => onTap(),
    );
  }

  Widget _controls(List<ScriptureConnection> shown) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(spacing: 8, runSpacing: 5, children: [
        _choice('Map', _map, () => setState(() { _map = true; }),
            key: const ValueKey('connections-map-toggle'), icon: Icons.hub_rounded),
        _choice('List', !_map, () => setState(() { _map = false; }),
            key: const ValueKey('connections-list-toggle'), icon: Icons.list_rounded),
      ]),
      const SizedBox(height: 4),
      Wrap(spacing: 7, runSpacing: 5, children: [
        _choice('All', _filter == null, () => setState(() {
          _filter = null; _page = 0;
        })),
        for (final volume in ConnectionVolume.values)
          _choice(volume.label, _filter == volume, () => setState(() {
            _filter = volume; _page = 0;
          })),
      ]),
      const SizedBox(height: 12),
      Text('${shown.length} linked verses', style: Theme.of(context).textTheme.titleMedium
          ?.copyWith(fontWeight: FontWeight.w900)),
      const SizedBox(height: 4),
      Text('Bible cross-references and selected thematic links.',
          style: Theme.of(context).textTheme.bodySmall),
    ],
  );

  Widget _centerPreview() {
    final colors = Theme.of(context).colorScheme;
    final node = widget.center;
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.outlineVariant),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${node.reference} · ${_edition(node)}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(node.verses.isEmpty ? 'Verse text unavailable' : node.excerpt,
            maxLines: 4, overflow: TextOverflow.ellipsis,
            style: const TextStyle(height: 1.45, fontSize: 16)),
        Align(alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(onPressed: () => widget.onRead(node),
            icon: const Icon(Icons.menu_book_rounded, size: 18), label: const Text('Read current verse'))),
      ]),
    );
  }

  Widget _targetBubble(ScriptureConnection link, double width, double height) {
    final color = _volumeColor(link.target.volume);
    return Semantics(
      button: true,
      label: '${link.target.reference}, ${link.target.volume.label}, show connection details',
      child: Material(
        key: ValueKey('connection-node-${link.target.reference}'),
        color: color,
        borderRadius: BorderRadius.circular(21),
        child: InkWell(
          borderRadius: BorderRadius.circular(21),
          onTap: () => _details(link),
          child: Container(
            width: width, height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: Colors.white24, width: 1.5),
              boxShadow: [BoxShadow(color: Color.lerp(color, Colors.black, .45)!,
                  offset: const Offset(0, 4))],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
            alignment: Alignment.center,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(child: Text(link.target.reference, maxLines: 3,
                overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 14,
                  fontWeight: FontWeight.w900))),
              if (link.theme != null) ...[
                const SizedBox(height: 3),
                Flexible(child: Text(link.theme!, textAlign: TextAlign.center,
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70,
                    fontSize: 11, fontWeight: FontWeight.w600))),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  Widget _graph(List<ScriptureConnection> shown) {
    final start = _page * _pageSize;
    final visible = shown.skip(start).take(_pageSize).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xff132f4b), Color(0xff14253a)],
          ),
          border: Border.all(color: const Color(0xff3a6385)),
        ),
        padding: const EdgeInsets.all(8),
        child: LayoutBuilder(builder: (context, constraints) {
          final w = constraints.maxWidth;
          final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.5);
          final nodeWidth = (w - 14) / 2;
          final nodeHeight = math.max(66.0, 66.0 * scale);
          final hubSize = math.min(w * .48, 136.0 * math.min(scale, 1.25));
          final h = nodeHeight * 2 + hubSize + 70;
          final center = Offset(w / 2, h / 2);
          final topY = nodeHeight / 2 + 9;
          final bottomY = h - nodeHeight / 2 - 10;
          final leftX = nodeWidth / 2;
          final rightX = w - nodeWidth / 2;
          final locations = switch (visible.length) {
            1 => [Offset(w / 2, topY)],
            2 => [Offset(w / 2, topY), Offset(w / 2, bottomY)],
            3 => [Offset(leftX, topY), Offset(rightX, topY), Offset(w / 2, bottomY)],
            _ => [Offset(leftX, topY), Offset(rightX, topY),
                  Offset(leftX, bottomY), Offset(rightX, bottomY)],
          };
          return SizedBox(height: h, child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: CustomPaint(
                key: const ValueKey('connection-map-edges'),
                painter: _ConnectionPainter(center, locations.take(visible.length).toList()),
              )),
              Positioned(left: center.dx - hubSize / 2, top: center.dy - hubSize / 2,
                width: hubSize, height: hubSize, child: Material(
                  color: const Color(0xff2869ab), shape: const CircleBorder(),
                  child: InkWell(customBorder: const CircleBorder(),
                    onTap: () => widget.onRead(widget.center),
                    child: Container(decoration: BoxDecoration(
                      shape: BoxShape.circle, border: Border.all(color: const Color(0xff7fc9ff), width: 2.5),
                      boxShadow: const [BoxShadow(color: Color(0xff0c1c31), offset: Offset(0, 5))]),
                      padding: const EdgeInsets.all(8), alignment: Alignment.center,
                      child: Text(widget.center.reference, textAlign: TextAlign.center,
                        maxLines: 4, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))),
                  ),
                )),
              for (var i = 0; i < visible.length; i++)
                Positioned(left: locations[i].dx - nodeWidth / 2,
                  top: locations[i].dy - nodeHeight / 2,
                  child: _targetBubble(visible[i], nodeWidth, nodeHeight)),
              if (visible.isEmpty)
                const Positioned(bottom: 8, left: 0, right: 0, child: Text(
                  'No linked passages in this filter.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white70))),
            ],
          ));
        }),
      ),
      if (shown.length > _pageSize)
        Row(children: [
          IconButton(tooltip: 'Previous connections', icon: const Icon(Icons.chevron_left_rounded),
            onPressed: _page > 0 ? () => setState(() => _page--) : null),
          Expanded(child: Text('${start + 1}–${start + visible.length} of ${shown.length}',
            textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
          IconButton(tooltip: 'Next connections', icon: const Icon(Icons.chevron_right_rounded),
            onPressed: start + visible.length < shown.length ? () => setState(() => _page++) : null),
        ]),
      if (visible.isNotEmpty)
        const Padding(padding: EdgeInsets.only(top: 8, bottom: 12),
          child: Text('Tap a bubble to see the passage and explore from there.',
            textAlign: TextAlign.center)),
    ]);
  }

  Widget _listItem(ScriptureConnection link) {
    final color = _volumeColor(link.target.volume);
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: () => _details(link),
          leading: CircleAvatar(backgroundColor: color,
            foregroundColor: Colors.white, child: const Icon(Icons.link_rounded)),
          title: Text(link.target.reference, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(link.target.verses.isEmpty ? link.source : link.target.excerpt,
              maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = _links.where((link) => _filter == null || link.target.volume == _filter).toList();
    return ListView.builder(
      key: ValueKey((widget.center.reference, _map)),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _map ? 1 : shown.length + 1,
      itemBuilder: (context, index) {
        if (index > 0) return _listItem(shown[index - 1]);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _controls(shown),
          const SizedBox(height: 14),
          if (_map) ...[
            _graph(shown),
            const SizedBox(height: 6),
          ],
          _centerPreview(),
          if (!_map && shown.isEmpty)
            const Padding(padding: EdgeInsets.all(16), child: Text('No linked passages in this filter.')),
        ]);
      },
    );
  }
}

class _ConnectionPainter extends CustomPainter {
  const _ConnectionPainter(this.center, this.nodes);
  final Offset center;
  final List<Offset> nodes;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xff6fb4de)..strokeWidth = 2.5
      ..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    for (final node in nodes) {
      final dy = (center.dy + node.dy) / 2;
      canvas.drawPath(Path()..moveTo(center.dx, center.dy)
        ..cubicTo(center.dx, dy, node.dx, dy, node.dx, node.dy), paint);
    }
  }
  @override
  bool shouldRepaint(covariant _ConnectionPainter oldDelegate) => true;
}

class _BubbleAction extends StatelessWidget {
  const _BubbleAction({required this.label, required this.icon, required this.onTap});
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(22),
      boxShadow: const [BoxShadow(color: Color(0xff163656), offset: Offset(0, 5))]),
    child: FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xff286ebc), foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
      onPressed: onTap, icon: Icon(icon),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w800))),
  );
}
