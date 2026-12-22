import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:woven_word/data/historical_scan_cache.dart';
import 'package:woven_word/screens/historical_reader.dart';

Map<int, Uint8List> archive(int first) => {
  for (var page = first; page < first + 8; page++)
    page: Uint8List.fromList([page & 255]),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('deduplicates in-flight ZIP loads and reuses the same immutable page bytes', () async {
    final calls = <int>[];
    final gate = Completer<Map<int, Uint8List>>();
    final cache = HistoricalScanCache(loader: (first) {
      calls.add(first);
      return gate.future;
    });
    addTearDown(cache.dispose);
    final first = cache.page(17);
    final second = cache.page(18);
    expect(calls, [17]);
    gate.complete(archive(17));
    final firstBytes = await first;
    expect(await second, [18]);
    expect(await cache.page(17), same(firstBytes));
    expect(calls, [17]);
  });

  test('rapid cross-archive requests load only the in-flight and latest ZIP', () async {
    final calls = <int>[];
    final gates = <int, Completer<Map<int, Uint8List>>>{};
    final cache = HistoricalScanCache(loader: (first) {
      calls.add(first);
      return (gates[first] = Completer()).future;
    });
    addTearDown(cache.dispose);
    final first = cache.page(17);
    final staleOne = cache.page(25);
    final staleTwo = cache.page(41);
    final current = cache.page(49);
    expect(calls, [17]);
    expect(await staleOne, isNull);
    expect(await staleTwo, isNull);
    gates[17]!.complete(archive(17));
    expect(await first, [17]);
    expect(calls, [17, 49]);
    gates[49]!.complete(archive(49));
    expect(await current, [49]);
  });

  test('prefetches adjoining ZIP only near boundary and coalesces navigation', () async {
    final calls = <int>[];
    final gates = <int, Completer<Map<int, Uint8List>>>{};
    final cache = HistoricalScanCache(loader: (first) {
      calls.add(first);
      return (gates[first] = Completer()).future;
    });
    addTearDown(cache.dispose);
    final start = cache.page(22);
    gates[17]!.complete(archive(17));
    expect(await start, [22]);
    expect(calls, [17, 25]);
    expect(await cache.page(23), [23]);
    final next = cache.page(25);
    expect(calls, [17, 25]);
    gates[25]!.complete(archive(25));
    expect(await next, [25]);
  });

  test('bounded LRU, retry after corrupt page, and disposal while loading', () async {
    final calls = <int>[];
    final cache = HistoricalScanCache(loader: (first) async {
      calls.add(first);
      if (first == 49 && calls.where((p) => p == 49).length == 1) {
        throw const FormatException('bad ZIP');
      }
      return archive(first);
    });
    addTearDown(cache.dispose);
    for (final page in [17, 25, 33]) {
      expect(await cache.page(page), isNotNull);
    }
    expect(await cache.page(17), [17]); // refresh recency
    expect(await cache.page(49), isNull);
    expect(await cache.page(49), [49]);
    // 25 was the least-recently used archive.
    expect(await cache.page(17), [17]);
    expect(await cache.page(25), [25]);
    expect(calls, [17, 25, 33, 49, 49, 25]);
    cache.invalidate(25);
    expect(await cache.page(25), [25]);
    expect(calls.last, 25);
    expect(calls.where((p) => p == 25), hasLength(3));

    final gate = Completer<Map<int, Uint8List>>();
    final closing = HistoricalScanCache(loader: (_) => gate.future);
    final active = closing.page(17);
    final queued = closing.page(33);
    closing.dispose();
    expect(await active, isNull);
    expect(await queued, isNull);
    gate.complete(archive(17));
    expect(await closing.page(25), isNull);
  });

  testWidgets('reader rapid Next taps keep newest page when older ZIP finishes', (tester) async {
    final calls = <int>[];
    final gates = <int, Completer<Map<int, Uint8List>>>{};
    final cache = HistoricalScanCache(loader: (first) {
      calls.add(first);
      return (gates[first] = Completer()).future;
    });
    final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');
    Map<int, Uint8List> images(int first) => {
      for (var page = first; page < first + 8; page++) page: png,
    };
    await tester.pumpWidget(MaterialApp(home: HistoricalDcPageReader(
      startPage: 23, label: 'Section 7', scanCache: cache,
    )));
    expect(calls, [17]);
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump();
    }
    expect(find.text('1921 edition · printed page 13'), findsOneWidget);
    expect(calls, [17]);
    gates[17]!.complete(images(17));
    await tester.pump();
    await tester.pump();
    expect(calls, [17, 25]);
    expect(find.byType(Image), findsNothing);
    gates[25]!.complete(images(25));
    await tester.pump();
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.semanticLabel, 'Historical printed page 13');
    expect(tester.takeException(), isNull);
    // Reversing in the current ZIP should not require another ZIP load.
    await tester.tap(find.text('Previous'));
    await tester.pump();
    await tester.pump();
    expect(calls, [17, 25]);
    expect(tester.widget<Image>(find.byType(Image)).semanticLabel,
      'Historical printed page 12');
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
