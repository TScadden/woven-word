import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/seminary.dart';
import '../widgets/study_reminder_tile.dart';
import '../theme/ww_theme.dart';
import '../widgets/study_bubble.dart';
import 'package:url_launcher/url_launcher.dart';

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
    final dark = Theme.of(context).brightness == Brightness.dark;
    const blue = Color(0xff119ce5);
    const green = Color(0xff55b91c);
    Widget heading(String label, IconData icon, Color color) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 20, 0, 12),
      child: Row(children: [
        Icon(icon, color: color, size: 25),
        const SizedBox(width: 9),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900))),
      ]));
    Widget bubble(String label, bool active, VoidCallback tap,
        {IconData? icon, Color accent = blue, bool compact = false, String? hint}) {
      final face = active ? accent : dark ? const Color(0xff233643) : Colors.white;
      final edge = active ? Color.lerp(accent, Colors.black, .26)! :
          dark ? const Color(0xff354c5c) : const Color(0xffdce5eb);
      final ink = active ? studyInkOn(face) : dark ? const Color(0xffe0ecf5) : const Color(0xff425b6a);
      final radius = BorderRadius.circular(compact ? 40 : 19);
      return Semantics(selected: active, button: true, label: hint,
        child: StudyBubble(face: face, edge: edge, radius: radius.topLeft.x,
          onPressed: tap, haptics: p.getBool(StudyFeedback.preferenceKey) ?? true,
          border: active ? accent : edge, minHeight: compact ? 48 : 56,
          padding: EdgeInsets.symmetric(vertical: 8, horizontal: compact ? 0 : 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, color: ink, size: 22), const SizedBox(width: 7)],
              Flexible(child: Text(label, textAlign: TextAlign.center, style: TextStyle(
                fontWeight: FontWeight.w900, fontSize: compact ? 15 : 17, color: ink))),
            ])));
    }
    Widget choices(List<Widget> buttons, [double gap = 12]) => LayoutBuilder(
      builder: (context, bounds) {
        // Keep weekday controls comfortably tappable on small phones, and
        // give wordy choices room for larger accessibility text.
        final scaled = MediaQuery.textScalerOf(context).scale(15);
        final minWidth = buttons.length == 7 ? 48.0 : (scaled > 20 ? 120.0 : 84.0);
        final columns = ((bounds.maxWidth + gap) / (minWidth + gap)).floor().clamp(1, buttons.length);
        final width = (bounds.maxWidth - (columns - 1) * gap) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: 10,
          children: [for (final button in buttons) SizedBox(width: width, child: button)],
        );
      },
    );
    Widget note(String text) => Padding(padding: const EdgeInsets.fromLTRB(4, 13, 4, 0),
      child: Text(text, style: TextStyle(fontWeight: FontWeight.w600,
        color: dark ? const Color(0xffb4cbd8) : const Color(0xff516b7d))));
    return Scaffold(
      appBar: AppBar(title: const Text('Settings', style: TextStyle(fontWeight: FontWeight.w900))),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: ListView(padding: const EdgeInsets.fromLTRB(18, 0, 18, 36), children: [
          heading('Study year', Icons.calendar_month_rounded, blue),
          choices([for (final y in [0, 2026, 2027])
            bubble(y == 0 ? 'Auto' : '$y', (s.pin ?? 0) == y,
              () => save(y == 0 ? p.remove('study.year') : p.setInt('study.year', y)))]),
          note(s.pin == null
            ? 'Your 2027 plan starts ${s.seminary ? "January 1" : "Sunday, December 27"} in your local time.'
            : 'Stays in $year until you select Auto.'),
          heading('Appearance', Icons.palette_rounded, const Color(0xffad87fa)),
          choices([for (final night in [true,false])
            bubble(night ? 'Dark' : 'Light', darkStudy.value == night, () {
              darkStudy.value = night;
              save(p.setBool('study.dark', night));
            }, icon: night ? Icons.nightlight_round : Icons.wb_sunny_rounded,
              accent: const Color(0xff8861df))]),
          heading('Feedback', Icons.vibration_rounded, const Color(0xff8861df)),
          bubble(
            (p.getBool(StudyFeedback.preferenceKey) ?? true) ? 'Touch feedback on' : 'Touch feedback off',
            p.getBool(StudyFeedback.preferenceKey) ?? true,
            () => save(p.setBool(StudyFeedback.preferenceKey,
               !(p.getBool(StudyFeedback.preferenceKey) ?? true))),
            icon: (p.getBool(StudyFeedback.preferenceKey) ?? true)
                ? Icons.vibration_rounded : Icons.phone_android_rounded,
            accent: const Color(0xff8861df),
          ),
          note('Gentle vibrations on navigation and confirmed study completion. Motion follows your device’s accessibility setting.'),
          heading('Study plan', Icons.auto_stories_rounded, green),
          bubble('Come, Follow Me', !s.seminary, () => save(p.setBool('study.seminary', false)),
            icon: !s.seminary ? Icons.check_circle_rounded : Icons.menu_book_rounded, accent: green),
          const SizedBox(height: 14),
          bubble('Seminary mode', s.seminary, () => save(p.setBool('study.seminary', true)),
            icon: s.seminary ? Icons.check_circle_rounded : Icons.school_rounded, accent: green),
          if (!s.seminary) note('Study Sunday through Saturday and bring your notes to church on Sunday.'),
          if (s.seminary) ...[
            heading('Class schedule', Icons.school_rounded, const Color(0xffffae38)),
            choices([for (var i = 1; i <= 7; i++)
              bubble('MTWTFSS'[i-1], s.days.contains('$i'), () {
                final days = s.days.contains('$i') ? s.days.replaceAll('$i', '') : '${s.days}$i';
                if (days.isNotEmpty) save(p.setString('class.days', days));
              }, compact: true, hint: const ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'][i-1])], 6),
            note('Follow the student lessons. Choose your class days and starting lesson to match your class. Adjust after breaks.'),
            const SizedBox(height: 12),
            bubble('Start · ${MaterialLocalizations.of(context).formatMediumDate(s.start)}', false, () async {
              final date = await showDatePicker(context: context, initialDate: s.start,
                firstDate: DateTime(year), lastDate: DateTime(year,12,31));
              if (date != null && mounted) save(p.setString('class.date.$year', date.toIso8601String()));
            }, icon: Icons.event_rounded),
            const SizedBox(height: 14),
            bubble('Lesson ${s.number} · ${curriculum[year]![s.number-1]}', false, () async {
              final refs = curriculum[year]!;
              final n = await showModalBottomSheet<int>(context: context, showDragHandle: true,
                sheetAnimationStyle: wwSheetAnimationStyle(context),
                builder: (sheet) => SafeArea(child: ListView.builder(
                  itemCount: refs.length, itemExtent: 76,
                  controller: ScrollController(initialScrollOffset: (s.number-1)*76.0),
                  itemBuilder: (_, i) => ListTile(
                    selected: i+1 == s.number, leading: CircleAvatar(child: Text('${i+1}')),
                    title: Text(refs[i], maxLines: 2, overflow: TextOverflow.ellipsis),
                    onTap: () => Navigator.pop(sheet, i+1)))));
              if (n != null && mounted) save(p.setInt('class.lesson.$year', n));
            }, icon: Icons.expand_more_rounded),
            const SizedBox(height: 14),
            bubble('Skip June and July', s.summer, () => save(p.setBool('class.summer', !s.summer)),
              icon: s.summer ? Icons.check_circle_rounded : Icons.circle_outlined, accent: green),
            if (s.plan.isEmpty) note('Choose an earlier date or another weekday.'),
          ],
          const SizedBox(height: 18),
          const StudyReminderTile(),
          bubble('Privacy policy', false, () async {
            const url = 'https://abide-study-privacy.piledecho64.chatgpt.site';
            try {
              if (await launchUrl(Uri.parse(url),mode:LaunchMode.externalApplication)) return;
            } catch (_) {}
            if (!context.mounted) return;
            await wwShowDialog<void>(context:context,builder:(ctx) => AlertDialog(
              title: const Text('Abide privacy policy'),content:const SelectableText(url),
              actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close'))]));
          }, icon: Icons.privacy_tip_outlined),
        ]),
      ))),
    );
  }
}
