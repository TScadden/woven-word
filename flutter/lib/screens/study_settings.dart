import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/seminary.dart';

final darkStudy = ValueNotifier(true);

class Schedule {
  Schedule(this.prefs, this.now);
  final SharedPreferences prefs;
  final DateTime now;
  int? get pin => prefs.getInt('study.year');
  int get year => studyYear(now, pin);
  bool get seminary => prefs.getBool('study.seminary') ?? false;
  String get days => prefs.getString('class.days') ?? '1234';
  bool get summer => prefs.getBool('class.summer') ?? true;
  int get number => prefs.getInt('class.lesson.$year') ?? 1;
  DateTime get start => DateTime.tryParse(prefs.getString('class.date.$year') ?? '') ?? DateTime(year, 1, 4);
  List<(DateTime, int)> get plan => meetings(year, days, start, number, summer);
}

class StudySettings extends StatefulWidget {
  const StudySettings(this.schedule, {super.key});
  final Schedule schedule;
  @override
  State<StudySettings> createState() => _StudySettingsState();
}

class _StudySettingsState extends State<StudySettings> {
  Future<void> save(Future<bool> write) async {
    setState(() {});
    try {
      if (await write) return;
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not save this setting.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.schedule;
    final p = s.prefs;
    final year = s.year;
    Widget heading(String label) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Text(label, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)));
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 36), children: [
          heading('Study year'),
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: 0, label: Text('Auto')),
              ButtonSegment(value: 2026, label: Text('2026')),
              ButtonSegment(value: 2027, label: Text('2027'))],
            selected: {s.pin ?? 0},
            onSelectionChanged: (v) => save(v.first == 0 ? p.remove('study.year') : p.setInt('study.year', v.first))),
          Padding(padding: const EdgeInsets.all(8), child: Text(s.pin == null
            ? 'Uses your local time. The 2027 plan starts ${s.seminary ? "January 1, 2027" : "Sunday, December 27, 2026"}.'
            : 'Stays in $year until you select Auto.')),
          heading('Appearance'),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: true, icon: Icon(Icons.dark_mode_outlined), label: Text('Dark')),
              ButtonSegment(value: false, icon: Icon(Icons.light_mode_outlined), label: Text('Light'))],
            selected: {darkStudy.value}, onSelectionChanged: (v) {
              darkStudy.value = v.first;
              save(p.setBool('study.dark', v.first));
            }),
          heading('Study plan'),
          Card(margin: EdgeInsets.zero, child: SwitchListTile(
            title: const Text('Seminary mode'),
            subtitle: Text(s.seminary ? 'Seminary teacher manual · $year' : 'Come, Follow Me · Sunday to Saturday'),
            value: s.seminary, onChanged: (v) => save(p.setBool('study.seminary', v)))),
          if (s.seminary) ...[
            heading('Class schedule'),
            const Text('Match your teacher’s pace. Lesson numbers follow the scripture manual. Adjust after breaks or Life Preparation days.'),
            Row(children: [for (var i = 1; i <= 7; i++)
              Expanded(child: IconButton(
                tooltip: const ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'][i-1],
                isSelected: s.days.contains('$i'),
                style: IconButton.styleFrom(backgroundColor: s.days.contains('$i') ? Theme.of(context).colorScheme.secondaryContainer : null),
                icon: Text('MTWTFSS'[i-1]), onPressed: () {
                  final days = s.days.contains('$i') ? s.days.replaceAll('$i', '') : '${s.days}$i';
                  if (days.isNotEmpty) save(p.setString('class.days', days));
                }))]),
            ListTile(contentPadding: EdgeInsets.zero, title: const Text('First class on or after'),
              trailing: Text(MaterialLocalizations.of(context).formatMediumDate(s.start)),
              onTap: () async {
                final date = await showDatePicker(context: context, initialDate: s.start,
                  firstDate: DateTime(year), lastDate: DateTime(year,12,31));
                if (date != null && mounted) save(p.setString('class.date.$year', date.toIso8601String()));
              }),
            DropdownButton<int>(isExpanded: true, value: s.number,
              items: [for (final e in curriculum[year]!.indexed)
                DropdownMenuItem(value: e.$1+1, child: Text('Lesson ${e.$1+1} · ${e.$2}', overflow: TextOverflow.ellipsis))],
              onChanged: (n) { if (n != null) save(p.setInt('class.lesson.$year', n)); }),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Skip June and July'),
              value: s.summer, onChanged: (v) => save(p.setBool('class.summer', v))),
            if (s.plan.isEmpty) const Text('Choose an earlier date or another weekday.'),
          ],
        ]),
      ))),
    );
  }
}
