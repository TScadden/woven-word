import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/data/user_data.dart';
import 'package:woven_word/screens/daily_home.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('three real library design previews', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
    final input = await tester.runAsync(() async {
      final font = FontLoader('Roboto');
      for (final style in ['Regular', 'Bold']) {
        final bytes = File('/usr/share/fonts/truetype/liberation/LiberationSans-$style.ttf');
        final fallback = File('/usr/share/fonts/truetype/dejavu/DejaVuSans${style == 'Bold' ? '-Bold' : ''}.ttf');
        if (bytes.existsSync() || fallback.existsSync()) {
          font.addFont(Future.value(ByteData.sublistView((bytes.existsSync() ? bytes : fallback).readAsBytesSync())));
        }
      }
      await font.load();
      final serif = File('/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf');
      if (serif.existsSync()) {
        final loader = FontLoader('Georgia')
          ..addFont(Future.value(ByteData.sublistView(serif.readAsBytesSync())));
        await loader.load();
      }
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
      final data = await BibleData.load();
      final texts = await ScriptureText.load();
      return (data, texts);
    });
    final (data, texts) = input!;
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = await UserDataStore.load(prefs);
    for (final design in ['bookshelf', 'compact', 'rows']) {
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: studyTheme(dark: true),
        home: DailyHome(key: ValueKey(design), data: data, texts: texts, store: store,
          prefs: prefs, shelfPreview: design),
      )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scriptures').last);
      await tester.pumpAndSettle();
      expect(find.text('Scripture library'), findsOneWidget);
      expect(find.text('Old Testament'), findsOneWidget);
      expect(find.text('New Testament'), findsOneWidget);
      expect(find.text('Book of Mormon'), findsOneWidget);
      expect(find.text('Doctrine & Covenants'), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (const bool.fromEnvironment('CAPTURE')) {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory('captures').createSync();
          File('captures/library-$design.png').writeAsBytesSync(png!.buffer.asUint8List());
          image.dispose();
        });
      }
      await tester.tap(find.text('New Testament'));
      await tester.pumpAndSettle();
      expect(find.text('Matthew'), findsOneWidget);
      await tester.tap(find.byTooltip('Back to scripture library'));
      await tester.pumpAndSettle();
      expect(find.text('Scripture library'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
