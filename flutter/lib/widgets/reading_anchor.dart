import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../data/reading_place.dart';
import '../data/user_data.dart';

/// Anchors a reading location to the first visible verse and its relative
/// position, not the raw list scroll offset. Resuming starts from that verse;
/// changed text size or orientation safely recomputes its rendered position.
class ReadingAnchor {
  ReadingAnchor({ScrollController? controller})
    : controller = controller ?? ScrollController(keepScrollOffset: false),
      _ownsController = controller == null;

  final ScrollController controller;
  final bool _ownsController;
  final _keys = <int, GlobalKey>{};
  Object? _token;
  int _first = 1, _last = 1;
  bool _alive = true;
  UserDataStore? _store;
  String? _profile;
  ReadingPlace Function(int, double)? _place;

  void dispose() {
    _alive = false;
    if (_ownsController) controller.dispose();
  }

  GlobalKey keyFor(int verse) => _keys.putIfAbsent(verse, GlobalKey.new);

  void configure({
    required Object token,
    required UserDataStore? store,
    required int first,
    required int last,
    required ReadingPlace Function(int, double) place,
    double? resumeFraction,
  }) {
    if (_token == token) return;
    _token = token;
    _keys.clear();
    _first = first;
    _last = last;
    _store = store;
    _profile = store?.data.activeProfileId;
    _place = place;
    if (store == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_alive || _token != token) return;
      if (resumeFraction != null && controller.hasClients) {
        final box = _keys[first]?.currentContext?.findRenderObject();
        if (box is RenderBox && box.attached && box.hasSize) {
          final viewport = RenderAbstractViewport.of(box);
          final top = viewport.getOffsetToReveal(box, 0).offset;
          final offset = top + box.size.height * resumeFraction.clamp(0.0, .99);
          controller.jumpTo(
            offset.clamp(0.0, controller.position.maxScrollExtent),
          );
        }
      }
      _save(first, resumeFraction ?? 0);
    });
  }

  void _save(int verse, double fraction) {
    final store = _store;
    final profile = _profile;
    final makePlace = _place;
    if (!_alive ||
        store == null ||
        profile == null ||
        makePlace == null ||
        store.data.activeProfileId != profile) {
      return;
    }
    final value = makePlace(
      verse,
      (fraction.clamp(0.0, .99) * 100).round() / 100,
    );
    // Failed local writes do not claim a new position: the previous anchor
    // remains valid and the next scroll can retry.
    store.saveReadingPlace(profile, value).catchError((Object _) {});
  }

  bool onScroll(ScrollEndNotification notification) {
    if (notification.depth != 0 || !controller.hasClients) return false;
    final position = controller.position;
    final pixels = position.pixels;
    final bottom = pixels + position.viewportDimension;
    int? verse;
    double? bestTop;
    double fraction = 0;
    for (final entry in _keys.entries) {
      final box = entry.value.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final viewport = RenderAbstractViewport.of(box);
      final top = viewport.getOffsetToReveal(box, 0).offset;
      if (top + box.size.height <= pixels || top >= bottom) continue;
      if (bestTop == null || top < bestTop) {
        bestTop = top;
        verse = entry.key;
        fraction = box.size.height <= 0
            ? 0
            : ((pixels - top) / box.size.height).clamp(0.0, .99);
      }
    }
    _save(
      verse ?? (pixels >= position.maxScrollExtent - 1 ? _last : _first),
      fraction,
    );
    return false;
  }
}
