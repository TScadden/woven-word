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
    final local = editable.globalToLocal(p);
    final length = widget.text.toPlainText().length;
    // A caret is between characters; taps on the right half of a colored
    // glyph can resolve to its trailing caret. Use the actual rendered
    // character box to select that glyph, rather than the adjacent span.
    for (final index in [position.offset, position.offset - 1]) {
      if (index < 0 || index >= length) continue;
      final boxes = editable.getBoxesForSelection(
        TextSelection(baseOffset: index, extentOffset: index + 1));
      if (boxes.any((box) => box.toRect().contains(local))) {
        widget.onWordOffset(index);
        return;
      }
    }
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

/// Retains the platform selection toolbar and overflow handling. Explicit
/// Android labels use the app's normal sans font rather than inheriting the
/// selected verse's serif font (or the widget-test fallback).
Widget readerSelectionToolbar(BuildContext context, {
  required TextSelectionToolbarAnchors anchors,
  required List<ContextMenuButtonItem> buttonItems,
}) {
  final buttons = AdaptiveTextSelectionToolbar.getAdaptiveButtons(context, buttonItems);
  return AdaptiveTextSelectionToolbar(anchors: anchors, children: [
    for (final button in buttons)
      if (button is TextSelectionToolbarTextButton && button.child is Text)
        button.copyWith(child: Text((button.child as Text).data ?? '',
          style: const TextStyle(fontFamily: 'Roboto')))
      else button,
  ]);
}
