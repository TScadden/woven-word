import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/bible_data.dart';
import '../data/study_progress.dart';

class StudyRecapScreen extends StatefulWidget {
  const StudyRecapScreen({
    super.key,
    required this.bible,
    required this.prefs,
    required this.profileId,
    this.today,
  });
  final BibleData bible;
  final SharedPreferences prefs;
  final String profileId;
  final DateTime? today;

  @override
  State<StudyRecapScreen> createState() => _StudyRecapScreenState();
}

class _StudyRecapScreenState extends State<StudyRecapScreen> {
  late int week = recapWeekStart(widget.today ?? DateTime.now());

  @override
  Widget build(BuildContext context) {
    final now = widget.today ?? DateTime.now();
    final current = recapWeekStart(now);
    final recap = StudyRecap.load(
      widget.prefs,
      widget.profileId,
      widget.bible,
      week,
      now,
    );
    final dates = MaterialLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final range =
        '${dates.formatShortMonthDay(recapDate(week))} – ${dates.formatShortMonthDay(recapDate(week + 6))}, ${recapDate(week + 6).year}';
    return Scaffold(
      appBar: AppBar(title: const Text('Weekly recap')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 650),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Previous week',
                      onPressed: () => setState(() => week -= 7),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Text(
                        range,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Next week',
                      onPressed: week >= current
                          ? null
                          : () => setState(() => week += 7),
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xff205d91),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: const [
                      BoxShadow(color: Color(0xff113b61), offset: Offset(0, 7)),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        week == current
                            ? 'Your study this week'
                            : 'Your study that week',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${recap.days.length} / 7 active days',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (var i = 0; i < 7; i++)
                            Expanded(
                              child: Column(
                                children: [
                                  Text(
                                    'SMTWTFS'[i],
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Tooltip(
                                    message:
                                        '${dates.formatMediumDate(recapDate(week + i))}: ${recap.days.contains(week + i) ? "study recorded" : "no completion recorded"}',
                                    child: Semantics(
                                      label: recap.days.contains(week + i)
                                          ? 'Study recorded'
                                          : 'No completion recorded',
                                      child: Container(
                                        height: 32,
                                        width: 32,
                                        decoration: BoxDecoration(
                                          color: recap.days.contains(week + i)
                                              ? const Color(0xff87d8ae)
                                              : const Color(0xff104476),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          recap.days.contains(week + i)
                                              ? Icons.check_rounded
                                              : Icons.remove_rounded,
                                          color: recap.days.contains(week + i)
                                              ? const Color(0xff164f47)
                                              : Colors.white54,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '${recap.readings.length} recorded lesson${recap.readings.length == 1 ? "" : "s"}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'What you studied',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                if (recap.readings.isEmpty)
                  _RecapPanel(
                    child: Text(
                      recap.unknownDays.isEmpty
                          ? 'No lessons marked complete this week. Start a lesson to build your recap.'
                          : 'Older study records have dates but no saved lesson details.',
                    ),
                  ),
                for (final item in recap.readings)
                  _RecapPanel(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.auto_stories_rounded, color: colors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dates.formatShortMonthDay(recapDate(item.day)),
                                style: TextStyle(
                                  color: colors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                item.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(item.detail),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 19),
                Text(
                  'Your takeaways',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                if (recap.notes.isEmpty)
                  const _RecapPanel(
                    child: Text(
                      'No reflections or discussion notes saved for these study weeks yet.',
                    ),
                  ),
                for (final note in recap.notes)
                  _RecapPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          note.title,
                          style: TextStyle(
                            color: colors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          note.text,
                          style: const TextStyle(fontSize: 16, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 19),
                const Text(
                  'Based only on your saved completions and notes on this device. Marking a lesson complete is not a measure of understanding.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecapPanel extends StatelessWidget {
  const _RecapPanel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
}
