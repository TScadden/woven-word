import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:woven_word/widgets/study_reminder_tile.dart';

void main() {
  const channel = MethodChannel('abide/test_reminders');
  testWidgets('reminder starts off; explicit toggle enables and cancels', (tester) async {
    var enabled = false;
    final methods = <String>[];
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      methods.add(call.method);
      if (call.method == 'enable') {
        expect(call.arguments, {'hour': 8, 'minute': 0});
        enabled = true;
      }
      if (call.method == 'disable') enabled = false;
      return {'enabled': enabled, 'allowed': true, 'hour': 8, 'minute': 0};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: StudyReminderTile(channel: channel))));
    await tester.pumpAndSettle();
    final toggle = find.byKey(const ValueKey('study-reminder-toggle'));
    expect(tester.widget<SwitchListTile>(toggle).value, false);
    expect(methods, ['status']);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, true);
    expect(find.byKey(const ValueKey('study-reminder-time')), findsOneWidget);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, false);
    expect(methods, ['status', 'enable', 'disable']);
  });
  testWidgets('permission denial never claims a reminder is enabled', (tester) async {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async =>
      {'enabled': false, 'allowed': false, 'hour': 8, 'minute': 0});
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: StudyReminderTile(channel: channel))));
    await tester.pumpAndSettle();
    final toggle = find.byKey(const ValueKey('study-reminder-toggle'));
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, false);
    expect(find.textContaining('Allow Abide notifications'), findsOneWidget);
    expect(find.byKey(const ValueKey('study-reminder-time')), findsNothing);
  });
}
