import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Keeps native selection and the surrounding chapter-swipe pointer listener.
/// Only a recognized simple tap opens the word study, not a long press or drag.
class WordTapText extends StatefulWidget {
  const WordTapText({super.key, required this.text, required this.style,
    required this.onWordOffset, required this.contextMenuBuilder});
  final TextSpan text;
  final TextStyle style;
  final ValueChanged<int> onWordOffset;
  final EditableTextContextMenuBuilder contextMenuBuilder;

  @override
  State<WordTapText> createState() => _WordTapTextState();
}

class _WordTapTextState extends State<WordTapText> {
  Offset? _down;
  RenderEditable? _editable(RenderObject? node) {
    if (node is RenderEditable) return node;
    RenderEditable? found;
    node?.visitChildren((child) => found ??= _editable(child));
    return found;
  }

  void _tap() {
    final p = _down;
    _down = null;
    final editable = _editable(context.findRenderObject());
    if (p == null || editable == null || !editable.attached) return;
    final position = editable.getPositionForPoint(p);
    widget.onWordOffset(position.offset);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) => _down = event.position,
    onPointerCancel: (_) => _down = null,
    child: SelectableText.rich(widget.text, style: widget.style,
      onTap: _tap, contextMenuBuilder: widget.contextMenuBuilder),
  );
}
