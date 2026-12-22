import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';
import 'package:woven_word/screens/daily_reader.dart';
import 'package:woven_word/screens/notebook.dart';

import 'fake_canon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('actual Abide navigation saves a scripture note in the notebook',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    final data = fakeReaderData();
    final texts = fakeReaderTexts(data);
    await tester.pumpWidget(MaterialApp(
      theme: studyTheme(dark: true),
      home: DailyHome(data: data, texts: texts, store: store, prefs: prefs),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Scriptures').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'John 3:1');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'John 3:1'));
    await tester.pumpAndSettle();
    expect(find.byType(DailyReader), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, '1'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Verse note'));
    await tester.tap(find.text('Verse note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'A private study note');
    await tester.ensureVisible(find.text('Save note'));
    expect(find.text('Save note').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Verse 1 notes'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('A private study note'), findsOneWidget);
    final restored = (await UserDataStore.load(prefs)).data;
    expect(restored.note('default', 'kjv', verseKey(42, 3, 1)),
        'A private study note');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('quoted scripture is readable in the dark note editor',
      (tester) async {
    final theme = studyTheme(dark: true);
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      home: Scaffold(body: Builder(builder: (context) => TextButton(
        onPressed: () => editStudyNote(context, 'John 3:16', 'Loved the world', ''),
        child: const Text('Open note'),
      ))),
    ));
    await tester.tap(find.text('Open note'));
    await tester.pumpAndSettle();
    final quote = tester.widget<Text>(find.text('“Loved the world”'));
    expect(quote.style!.color, theme.colorScheme.onSurface);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });
}
