import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/historical_scripture.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/daily_reader.dart';
import 'package:woven_word/screens/historical_reader.dart';
import 'package:woven_word/widgets/chapter_swipe.dart';

import 'fake_canon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var tick = 0;
  Future<void> drag(WidgetTester tester, Offset start, Offset delta, {
    Duration hold = Duration.zero,
    PointerDeviceKind kind = PointerDeviceKind.touch,
  }) async {
    final at = Duration(seconds: ++tick * 3);
    final gesture = await tester.createGesture(kind: kind);
    await gesture.down(start, timeStamp: at);
    if (hold != Duration.zero) await tester.pump(hold);
    for (var i = 1; i <= 4; i++) {
      final time = at + hold + Duration(milliseconds: 40 * i);
      await gesture.moveBy(delta / 4, timeStamp: time);
      await tester.pump(const Duration(milliseconds: 40));
    }
    await gesture.up(timeStamp: at + hold + const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
  }

  void sizePhone(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
  }

  Finder readerText() => find.descendant(
    of: find.byType(ChapterSwipe),
    matching: find.byType(SelectableText),
  ).hitTestable();

  String title(WidgetTester tester) =>
      (tester.widget<AppBar>(find.byType(AppBar).last).title! as Text).data!;

  testWidgets('Abide scripture search reader turns chapters in both directions '
      'with actual scripture text, but not from either system edge',
      (tester) async {
    sizePhone(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final data = fakeReaderData();
    final texts = fakeReaderTexts(data);
    await tester.pumpWidget(MaterialApp(
      theme: studyTheme(dark: true),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          systemGestureInsets: const EdgeInsets.only(left: 48, right: 48)),
        child: child!,
      ),
      home: DailyHome(data: data, texts: texts, store: store, prefs: prefs),
    ));
    await tester.pumpAndSettle();

    Future<void> search(String reference) async {
      await tester.enterText(find.byType(TextField), reference);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, reference));
      await tester.pumpAndSettle();
      expect(find.byType(DailyReader), findsOneWidget);
    }

    await tester.tap(find.text('Scriptures').last);
    await tester.pumpAndSettle();
    await search('John 3:4');
    expect(title(tester), 'John 3');
    expect(find.textContaining('KJV John 3:4'), findsOneWidget);

    var at = tester.getCenter(readerText().first);
    await drag(tester, at, const Offset(-125, 0));
    expect(title(tester), 'John 4');
    expect(find.textContaining('KJV John 4:1'), findsOneWidget);

    at = tester.getCenter(readerText().first);
    await drag(tester, at, const Offset(125, 0));
    expect(title(tester), 'John 3');
    expect(find.textContaining('KJV John 3:1'), findsOneWidget);

    at = tester.getCenter(readerText().first);
    await drag(tester, Offset(36, at.dy), const Offset(130, 0));
    expect(title(tester), 'John 3');
    await drag(tester, Offset(376, at.dy), const Offset(-130, 0));
    expect(title(tester), 'John 3');

    // Do not page while scrolling vertically, even if the scroll drifts.
    final scroll = find.descendant(of: find.byType(ChapterSwipe),
      matching: find.byType(Scrollable)).first;
    final position = tester.state<ScrollableState>(scroll).position;
    await drag(tester, at, const Offset(-40, -220));
    expect(title(tester), 'John 3');
    expect(position.pixels, greaterThan(0));

    // A held word continues to belong to text selection, not chapter turns.
    at = tester.getCenter(readerText().first);
    await drag(tester, at, const Offset(-115, 0),
        hold: const Duration(milliseconds: 650));
    expect(title(tester), 'John 3');
    expect(tester.takeException(), isNull);

    // A new route has no swipe-history layer; native/toolbar back still
    // returns to the same scripture shelf.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(DailyReader), findsNothing);
    expect(find.byType(ScriptureShelf), findsOneWidget);
    await search('Genesis 1:1');
    await drag(tester, tester.getCenter(readerText().first), const Offset(130, 0));
    expect(title(tester), 'Genesis 1');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await search('Revelation 22:1');
    await drag(tester, tester.getCenter(readerText().first), const Offset(-130, 0));
    expect(title(tester), 'Revelation 22');
    expect(tester.takeException(), isNull);
  });

  testWidgets('real historical Book of Mormon shelf opens reader; swipes '
      'reset verse offset and stop at book boundaries', (tester) async {
    sizePhone(tester);
    final local = await tester.runAsync(HistoricalScripture.load);
    final nephi = local!.books.first;
    await tester.pumpWidget(MaterialApp(
      theme: studyTheme(dark: true),
      home: const HistoricalBomShelf(),
    ));
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1 Nephi 1:2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(HistoricalChapterReader), findsOneWidget);
    expect(title(tester), '1 Nephi 1');
    expect(find.text('2  ${nephi.chapters[0][1]}'), findsOneWidget);
    final at = tester.getCenter(readerText().first);
    await drag(tester, at, const Offset(125, 0));
    expect(title(tester), '1 Nephi 1');
    await drag(tester, at, const Offset(-125, 0));
    expect(title(tester), '1 Nephi 2');
    expect(find.text('1  ${nephi.chapters[1][0]}'), findsOneWidget);
    await drag(tester, tester.getCenter(readerText().first), const Offset(125, 0));
    expect(title(tester), '1 Nephi 1');
    expect(find.text('1  ${nephi.chapters[0][0]}'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '1 Nephi ${nephi.chapters.length}:1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(title(tester), '1 Nephi ${nephi.chapters.length}');
    await drag(tester, tester.getCenter(readerText().first), const Offset(-125, 0));
    expect(title(tester), '1 Nephi ${nephi.chapters.length}');
    expect(tester.takeException(), isNull);
  });

  testWidgets('touch classifier ignores mouse selection, small moves, '
      'double-tap drag, multi-touch, and cancelled pointers', (tester) async {
    sizePhone(tester);
    var next = 0;
    var previous = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ChapterSwipe(
        onNext: () => next++,
        onPrevious: () => previous++,
        child: const SizedBox.expand(),
      )),
    ));
    const at = Offset(206, 395);
    await drag(tester, at, const Offset(-30, 0));
    await drag(tester, at, const Offset(-130, 0), kind: PointerDeviceKind.mouse);
    expect(next, 0);
    final down = Duration(seconds: ++tick * 3);
    final tap = await tester.createGesture();
    await tap.down(at, timeStamp: down);
    await tap.up(timeStamp: down + const Duration(milliseconds: 40));
    final second = await tester.createGesture();
    await second.down(at, timeStamp: down + const Duration(milliseconds: 100));
    await second.moveBy(const Offset(-130, 0),
        timeStamp: down + const Duration(milliseconds: 200));
    await second.up(timeStamp: down + const Duration(milliseconds: 240));
    expect(next, 0);

    final multiStart = Duration(seconds: ++tick * 3);
    final one = await tester.createGesture();
    final two = await tester.createGesture();
    await one.down(at, timeStamp: multiStart);
    await two.down(at + const Offset(0, 50),
        timeStamp: multiStart + const Duration(milliseconds: 10));
    await one.moveBy(const Offset(-130, 0),
        timeStamp: multiStart + const Duration(milliseconds: 200));
    await one.up(timeStamp: multiStart + const Duration(milliseconds: 250));
    await two.up(timeStamp: multiStart + const Duration(milliseconds: 260));
    expect(next, 0);

    final cancelled = await tester.startGesture(at);
    await cancelled.moveBy(const Offset(-130, 0));
    await cancelled.cancel();
    expect(next, 0);
    await drag(tester, at, const Offset(-130, 0));
    await drag(tester, at, const Offset(130, 0));
    expect(next, 1);
    expect(previous, 1);
  });
}
