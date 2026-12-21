import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:woven_word/data/bible_data.dart';
import 'package:woven_word/data/scripture_text.dart';
import 'package:woven_word/screens/study_path.dart';

void main() {
  testWidgets('Capture study path and actual links', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(412, 892);
    addTearDown(tester.view.reset);
    final input = await tester.runAsync(() async {
      final font = FontLoader('Roboto');
      for (final style in ['Regular', 'Bold']) {
        final bytes = File('/usr/share/fonts/truetype/liberation/LiberationSans-$style.ttf');
        final fallback = File('/usr/share/fonts/truetype/dejavu/DejaVuSans${style == 'Bold' ? '-Bold' : ''}.ttf');
        font.addFont(Future.value(ByteData.sublistView(
            (bytes.existsSync() ? bytes : fallback).readAsBytesSync())));
      }
      await font.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
      final data = await BibleData.load();
      final texts = await ScriptureText.load();
      return (data, texts);
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: MaterialApp(
      debugShowCheckedModeBanner: false,
      home: StudyPath(data: input!.$1, texts: input.$2),
    )));
    Future<void> save(String name) async {
      await tester.pumpAndSettle();
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory('captures').createSync();
        File('captures/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        image.dispose();
      });
    }
    await save('Study-Path');
    await tester.tap(find.text('START STUDY'));
    await tester.pumpAndSettle();
    expect(find.textContaining('John 3:16'), findsWidgets);
    await save('Connections');
  });
}
