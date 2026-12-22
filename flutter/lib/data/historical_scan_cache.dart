import 'dart:async';
import 'dart:collection';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

typedef HistoricalScanLoader = Future<Map<int, Uint8List>> Function(int firstPage);

/// The original scan is bundled in eight-page ZIPs. Keep a small number of
/// already-inflated archives and decode each on a worker, not the UI isolate.
class HistoricalScanCache {
  HistoricalScanCache({HistoricalScanLoader? loader})
      : _loader = loader ?? _loadScanArchive;

  static const firstPage = 17;
  static const lastPage = 273;
  static const pagesPerArchive = 8;
  static const maxCachedArchives = 3;

  final HistoricalScanLoader _loader;
  final _cache = LinkedHashMap<int, Map<int, Uint8List>>();
  _ScanRequest? _active;
  _ScanRequest? _queued;
  bool _disposed = false;
  int? _selectedPage;

  static int archiveStart(int page) =>
      firstPage + ((page - firstPage) ~/ pagesPerArchive) * pagesPerArchive;

  bool _valid(int page) => page >= firstPage && page <= lastPage;

  /// Load only the first and latest requested ZIP when users turn pages
  /// rapidly. Obsolete queued work resolves null rather than throwing an
  /// unhandled cancellation/error into a page that is no longer visible.
  Future<Uint8List?> page(int page, {int direction = 1}) async {
    if (_disposed || !_valid(page)) return null;
    _selectedPage = page;
    final first = archiveStart(page);
    final result = await _archive(first, foreground: true);
    final bytes = result?[page];
    if (!_disposed && bytes != null && _selectedPage == page) {
      // All pages in this ZIP are now warm. Prefetch just the adjacent
      // archive when approaching its boundary, so ordinary Next/Previous
      // taps do not initiate another ZIP decode.
      final distance = direction < 0 ? page - first : first + pagesPerArchive - 1 - page;
      if (distance <= 2) {
        final neighbor = first + (direction < 0 ? -pagesPerArchive : pagesPerArchive);
        if (_valid(neighbor)) unawaited(_archive(neighbor, foreground: false));
      }
    }
    return bytes;
  }

  /// A failed image decode is retryable with fresh bytes rather than reusing
  /// a poisoned cache entry.
  void invalidate(int page) {
    if (_valid(page)) _cache.remove(archiveStart(page));
  }

  Future<Map<int, Uint8List>?> _archive(int first, {required bool foreground}) {
    if (_disposed) return Future.value(null);
    if (foreground && _queued?.first != first) {
      _queued?.finish(null);
      _queued = null;
    }
    final cached = _cache.remove(first);
    if (cached != null) {
      _cache[first] = cached; // touch the LRU entry
      return Future.value(cached);
    }
    final active = _active;
    if (active?.first == first) return active!.completion.future;
    final queued = _queued;
    if (queued?.first == first) return queued!.completion.future;

    // Never displace the requested page just for speculative warming.
    if (!foreground && queued != null) return Future.value(null);
    final request = _ScanRequest(first);
    if (active == null) {
      _start(request);
    } else {
      _queued = request;
    }
    return request.completion.future;
  }

  void _start(_ScanRequest request) {
    _active = request;
    unawaited(_run(request));
  }

  Future<void> _run(_ScanRequest request) async {
    Map<int, Uint8List>? result;
    try {
      result = await _loader(request.first);
      if (!_disposed) {
        _cache[request.first] = result;
        while (_cache.length > maxCachedArchives) {
          _cache.remove(_cache.keys.first);
        }
      }
    } catch (_) {
      // Missing/corrupt assets are surfaced by the reader's retry state.
      result = null;
    } finally {
      request.finish(_disposed ? null : result);
      if (!_disposed) {
        _active = null;
        final next = _queued;
        _queued = null;
        if (next != null) _start(next);
      }
    }
  }

  void dispose() {
    _disposed = true;
    _selectedPage = null;
    _cache.clear();
    _queued?.finish(null);
    _active?.finish(null);
    _queued = null;
    _active = null;
  }
}

class _ScanRequest {
  _ScanRequest(this.first);

  final int first;
  final completion = Completer<Map<int, Uint8List>?>();

  void finish(Map<int, Uint8List>? result) {
    if (!completion.isCompleted) completion.complete(result);
  }
}

Future<Map<int, Uint8List>> _loadScanArchive(int first) async {
  final bytes = await rootBundle.load('assets/dc1921/pages-$first.zip');
  return compute(_inflateScanArchive, bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
}

Map<int, Uint8List> _inflateScanArchive(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final pages = <int, Uint8List>{};
  for (final file in archive.files) {
    if (!file.isFile || !file.name.endsWith('.png')) continue;
    final page = int.tryParse(file.name.substring(0, file.name.length - 4));
    if (page != null) pages[page] = Uint8List.fromList(file.content);
  }
  if (pages.isEmpty) throw const FormatException('Historical scan is empty');
  return pages;
}
