import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Turns scripture pages for a deliberate horizontal finger swipe.
///
/// Observe pointer events without taking the gesture arena: on Android a
/// SelectableText owns its horizontal drag recognizer, and a vertical
/// Scrollable or a text-selection long press must still receive its events.
/// Only one quick, sufficiently horizontal touch that starts away from the
/// system back-gesture edges can turn a chapter. The actual navigation remains
/// in the reader, so it can use the same bounds and state as its arrow buttons.
class ChapterSwipe extends StatefulWidget {
  const ChapterSwipe({
    super.key,
    required this.child,
    this.onNext,
    this.onPrevious,
  });

  final Widget child;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;

  @override
  State<ChapterSwipe> createState() => _ChapterSwipeState();
}

class _ChapterSwipeState extends State<ChapterSwipe> {
  static const _edgeMargin = 24.0;
  static const _intentSlop = 12.0;
  static const _minTravel = 72.0;
  static const _intentTimeout = Duration(milliseconds: 300);
  static const _swipeTimeout = Duration(milliseconds: 900);
  final _touches = <int>{};
  int? _candidate;
  Offset _origin = Offset.zero;
  Duration _startedAt = Duration.zero;
  double _maxVertical = 0;
  bool _horizontal = false;
  Offset? _lastTapPosition;
  Duration? _lastTapTime;

  void _down(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.touch) return;
    _touches.add(event.pointer);
    if (_touches.length != 1) {
      _candidate = null;
      return;
    }
    _candidate = null;
    final media = MediaQuery.of(context);
    final left = math.max(_edgeMargin, media.systemGestureInsets.left);
    final right = math.max(_edgeMargin, media.systemGestureInsets.right);
    if (event.position.dx <= left ||
        event.position.dx >= media.size.width - right) {
      return;
    }

    // Flutter supports double-tap-and-drag word selection. Don't interpret a
    // second touch that belongs to the same double tap as a chapter swipe.
    final lastTap = _lastTapTime;
    final lastPosition = _lastTapPosition;
    if (lastTap != null &&
        lastPosition != null &&
        event.timeStamp - lastTap <= kDoubleTapTimeout &&
        (event.position - lastPosition).distance <= kDoubleTapSlop) {
      return;
    }
    _candidate = event.pointer;
    _origin = event.position;
    _startedAt = event.timeStamp;
    _maxVertical = 0;
    _horizontal = false;
  }

  void _move(PointerEvent event) {
    if (_candidate != event.pointer) return;
    final delta = event.position - _origin;
    final dx = delta.dx.abs();
    final dy = delta.dy.abs();
    _maxVertical = math.max(_maxVertical, dy);
    if (!_horizontal && math.max(dx, dy) >= _intentSlop) {
      // Vertical scroll and a drag following a held word belong to the
      // underlying reader/selector, not to chapter navigation.
      if (event.timeStamp - _startedAt > _intentTimeout || dx < dy * 1.6) {
        _candidate = null;
        return;
      }
      _horizontal = true;
    }
    if (_horizontal && _maxVertical >= _intentSlop &&
        _maxVertical > dx / 1.6) {
      _candidate = null;
    }
  }

  void _up(PointerUpEvent event) {
    if (event.kind != PointerDeviceKind.touch) return;
    final ownsGesture = _candidate == event.pointer && _touches.length == 1;
    _touches.remove(event.pointer);
    if (!ownsGesture) return;
    _move(event);
    if (_candidate != event.pointer) return;
    _candidate = null;
    final delta = event.position - _origin;
    final elapsed = event.timeStamp - _startedAt;
    if (!_horizontal) {
      if (elapsed <= _intentTimeout && delta.distance < _intentSlop) {
        _lastTapPosition = event.position;
        _lastTapTime = event.timeStamp;
      }
      return;
    }
    if (elapsed > _swipeTimeout ||
        delta.dx.abs() < _minTravel ||
        _maxVertical > delta.dx.abs() / 2) {
      return;
    }
    final turn = delta.dx < 0 ? widget.onNext : widget.onPrevious;
    if (turn != null) {
      _lastTapTime = null;
      _lastTapPosition = null;
      turn();
    }
  }

  void _cancel(PointerCancelEvent event) {
    _touches.remove(event.pointer);
    if (_candidate == event.pointer) _candidate = null;
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _cancel,
    child: widget.child,
  );
}
