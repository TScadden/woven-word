import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/bible_data.dart';
import '../data/historical_scripture.dart';
import '../data/mastery_data.dart';
import '../data/scripture_text.dart';

enum MasteryMode {
  memorize('Memorize', 'Read, hide, and recite', Icons.psychology_rounded, Color(0xff1677b9)),
  quiz('Quiz', 'Match the topic to its reference', Icons.quiz_rounded, Color(0xff7955ba)),
  flashcards('Flashcards', 'Flip, review, and mark what you know', Icons.style_rounded, Color(0xff21846b));

  const MasteryMode(this.label, this.subtitle, this.icon, this.color);
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
}

Future<void> openMasterySource(BuildContext context) async {
  try {
    if (await launchUrl(Uri.parse(masterySource), mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the reference list.')));
  }
}

class MasteryScreen extends StatefulWidget {
  const MasteryScreen({super.key, required this.data, required this.texts,
    required this.prefs, required this.profileId});
  final BibleData data;
  final ScriptureText texts;
  final SharedPreferences prefs;
  final String profileId;

  @override
  State<MasteryScreen> createState() => _MasteryScreenState();
}

class _MasteryScreenState extends State<MasteryScreen> {
  MasteryCourse course = DateTime.now().year == 2027
      ? MasteryCourse.newTestament : MasteryCourse.old;
  Set<String> known = {};
  String get storageKey => 'mastery.known.' + Uri.encodeComponent(widget.profileId);
  List<MasteryPassage> get deck =>
      masteryPassages.where((p) => p.course == course).toList();
  int get count => deck.where((p) => known.contains(p.id)).length;

  @override
  void initState() {
    super.initState();
    known = widget.prefs.getStringList(storageKey)?.toSet() ?? {};
  }

  Future<void> grade(MasteryPassage passage, bool learned) async {
    final next = {...known};
    if (learned) {
      next.add(passage.id);
    } else {
      next.remove(passage.id);
    }
    if (!await widget.prefs.setStringList(storageKey, next.toList())) {
      throw StateError('Unable to save mastery progress');
    }
    if (mounted) setState(() => known = next);
  }

  Future<void> start(MasteryMode mode) async {
    // Preserve canonical order within each group; unfamiliar cards first.
    final cards = [...deck.where((p) => !known.contains(p.id)),
      ...deck.where((p) => known.contains(p.id))];
    await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) =>
      MasterySession(mode: mode, cards: cards, data: widget.data,
        texts: widget.texts, onGrade: grade)));
  }

  Widget tile(MasteryMode mode) => Semantics(
    button: true,
    child: Material(
      color: mode.color.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: mode.color.withValues(alpha: 0.55), width: 1.5)),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => start(mode),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(width: 58, height: 58,
              decoration: BoxDecoration(
                color: mode.color,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(color: mode.color.withValues(alpha: .45),
                  offset: const Offset(0, 4))]),
              child: Icon(mode.icon, color: Colors.white, size: 33)),
            const SizedBox(width: 15),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(mode.label, style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(mode.subtitle, style: Theme.of(context).textTheme.bodyMedium),
            ])),
            const SizedBox(width: 5),
            const Icon(Icons.chevron_right_rounded),
          ])),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(child: ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      children: [
        Text('Doctrinal mastery', style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        Text('Learn the passages. Remember the doctrines.',
            style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 18),
        Wrap(spacing: 8, runSpacing: 7, children: [
          for (final item in MasteryCourse.values)
            ChoiceChip(label: Text(item.label), selected: item == course,
              onSelected: (_) => setState(() => course = item)),
        ]),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xff164774),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [BoxShadow(color: Color(0xff0c3457), offset: Offset(0, 5))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.school_rounded, color: Color(0xffa7ddff), size: 28),
              const SizedBox(width: 10),
              const Expanded(child: Text('Your mastery', style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20))),
              Text('$count / ${deck.length}', style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
            ]),
            const SizedBox(height: 12),
            ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
              minHeight: 11, value: count / deck.length,
              backgroundColor: const Color(0xff32628a), color: const Color(0xff86d6ff))),
            const SizedBox(height: 9),
            const Text('Mark passages you know as you practice.',
              style: TextStyle(color: Color(0xffe0efff))),
          ]),
        ),
        const SizedBox(height: 24),
        for (final mode in MasteryMode.values) ...[
          tile(mode), const SizedBox(height: 14),
        ],
        TextButton.icon(onPressed: () => openMasterySource(context),
          icon: const Icon(Icons.open_in_new_rounded),
          label: const Text('Official passage reference list')),
        Text('Independent study companion · 24 passages per course. '
          'Original learning cues; not official key phrases.',
          textAlign: TextAlign.center, style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12)),
      ],
    ));
  }
}

class MasterySession extends StatefulWidget {
  const MasterySession({super.key, required this.mode, required this.cards,
    required this.data, required this.texts, required this.onGrade});
  final MasteryMode mode;
  final List<MasteryPassage> cards;
  final BibleData data;
  final ScriptureText texts;
  final Future<void> Function(MasteryPassage, bool) onGrade;
  @override
  State<MasterySession> createState() => _MasterySessionState();
}

class _MasterySessionState extends State<MasterySession> {
  int index = 0, score = 0;
  bool revealed = false, saving = false, finished = false;
  MasteryPassage? answer;
  List<MasteryPassage> choices = [];
  HistoricalScripture? bom;
  bool loadingBom = false;
  MasteryPassage get current => widget.cards[index];
  bool get quiz => widget.mode == MasteryMode.quiz;
  bool get flashcards => widget.mode == MasteryMode.flashcards;
  int get total => quiz ? min(10, widget.cards.length) : widget.cards.length;

  @override
  void initState() {
    super.initState();
    revealed = widget.mode == MasteryMode.memorize;
    if (quiz) chooseOptions();
    if (!quiz && current.course == MasteryCourse.mormon) {
      loadingBom = true;
      loadBom();
    }
  }

  Future<void> loadBom() async {
    try {
      final reading = await HistoricalScripture.load();
      if (mounted) setState(() { bom = reading; loadingBom = false; });
    } catch (_) {
      if (mounted) setState(() => loadingBom = false);
    }
  }

  void chooseOptions() {
    choices = widget.cards.where((p) => p.id != current.id).toList()..shuffle();
    choices = [current, ...choices.take(3)]..shuffle();
  }

  void next() => setState(() {
    if (index + 1 == total) {
      finished = true;
    } else {
      index++;
      revealed = widget.mode == MasteryMode.memorize;
      answer = null;
      if (quiz) chooseOptions();
    }
  });

  Future<void> grade(bool learned) async {
    if (saving) return;
    setState(() => saving = true);
    try {
      await widget.onGrade(current, learned);
      if (!mounted) return;
      setState(() => saving = false);
      next();
    } catch (_) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Progress could not be saved. Please try again.')));
    }
  }

  Widget panel(List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: widget.mode.color.withValues(alpha: .13),
      borderRadius: BorderRadius.circular(26),
      border: Border.all(color: widget.mode.color.withValues(alpha: .60), width: 2),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
  );

  List<Widget> readingWidgets(MasteryReading? reading) => [
    if (loadingBom) const LinearProgressIndicator()
    else if (reading == null) ...[
      const Text('Reference practice · passage text not bundled'),
      TextButton.icon(onPressed: () => openMasterySource(context),
        icon: const Icon(Icons.open_in_new), label: const Text('Open official reference list')),
    ] else ...[
      Text(reading.edition, style: const TextStyle(fontWeight: FontWeight.w700)),
      if (current.course == MasteryCourse.mormon)
        const Text('Historical wording may differ from current editions.'),
      const SizedBox(height: 12),
      for (var i = 0; i < reading.verses.length; i++)
        Padding(padding: const EdgeInsets.only(bottom: 8),
          child: Text('${reading.first + i}  ${reading.verses[i]}',
            style: const TextStyle(fontSize: 18, height: 1.45))),
      if (current.course == MasteryCourse.mormon)
        const Text(historicalBomCredit, style: TextStyle(fontSize: 11)),
    ],
  ];

  Widget practice() {
    final reading = masteryReading(current, widget.data, widget.texts, bom);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      panel([
        Row(children: [
          Icon(widget.mode.icon, color: widget.mode.color, size: 28),
          const SizedBox(width: 8),
          Expanded(child: Text(flashcards ? 'RECALL THE REFERENCE' : 'READ & RECITE',
            style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
        ]),
        const SizedBox(height: 18),
        Text(current.topic, style: Theme.of(context).textTheme.titleLarge
          ?.copyWith(fontWeight: FontWeight.w800)),
        if (revealed) ...[
          const SizedBox(height: 15),
          Text(current.reference, style: Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          ...readingWidgets(reading),
        ] else ...[
          const SizedBox(height: 22),
          Center(child: Icon(Icons.visibility_off_rounded,
            size: 48, color: widget.mode.color)),
          const SizedBox(height: 12),
          const Center(child: Text('Try to recall it before revealing.')),
        ],
      ]),
      const SizedBox(height: 18),
      OutlinedButton.icon(
        onPressed: saving ? null : () => setState(() => revealed = !revealed),
        icon: Icon(revealed ? Icons.visibility_off : Icons.visibility),
        label: Text(revealed ? 'Hide answer' : (flashcards ? 'Flip card' : 'Reveal answer'))),
      if (revealed) ...[
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: OutlinedButton(onPressed: saving ? null : () => grade(false),
            child: const Text('Practice again', textAlign: TextAlign.center))),
          const SizedBox(width: 8),
          Expanded(child: FilledButton(onPressed: saving ? null : () => grade(true),
            child: const Text('I know it', textAlign: TextAlign.center))),
        ]),
      ],
    ]);
  }

  Widget question() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    panel([
      const Text('WHICH PASSAGE?', style: TextStyle(
        fontWeight: FontWeight.w900, letterSpacing: 1)),
      const SizedBox(height: 12),
      Text(current.topic, style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.w900)),
    ]),
    const SizedBox(height: 18),
    for (final choice in choices)
      Padding(padding: const EdgeInsets.only(bottom: 10),
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            backgroundColor: answer == null ? null :
              choice.id == current.id ? Colors.green.withValues(alpha: .22) :
              choice.id == answer!.id ? Colors.red.withValues(alpha: .18) : null),
          onPressed: answer == null ? () => setState(() {
            answer = choice;
            if (choice.id == current.id) score++;
          }) : null,
          child: Text(choice.reference, textAlign: TextAlign.center))),
    if (answer != null) ...[
      panel([
        Text(answer!.id == current.id ? 'Correct!' : 'Not quite. The answer is:',
          style: const TextStyle(fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        Text(current.reference), Text(current.topic),
      ]),
      const SizedBox(height: 12),
      FilledButton(onPressed: next, child: Text(index + 1 == total ? 'See results' : 'Next question')),
    ],
  ]);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.mode.label)),
    body: SafeArea(child: ListView(
      key: ValueKey(finished ? -1 : index),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
      children: [
        if (finished) ...[
          const SizedBox(height: 32),
          const Icon(Icons.emoji_events_rounded, size: 90, color: Color(0xffe9aa30)),
          const SizedBox(height: 18),
          Text('Practice complete!', textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Text(quiz ? '$score / $total correct' : '$total passages reviewed',
            textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Back to Mastery')),
        ] else ...[
          Text(current.course.label, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(9),
              child: LinearProgressIndicator(value: (index + 1) / total, minHeight: 10))),
            const SizedBox(width: 12),
            Text('${index + 1}/$total', style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 24),
          if (quiz) question() else practice(),
        ],
      ],
    )),
  );
}
