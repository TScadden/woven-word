import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/bible_data.dart';
import '../data/historical_scripture.dart';
import '../data/mastery_data.dart';
import '../data/scripture_text.dart';
import '../data/study_progress.dart';

enum MasteryMode {
  memorize('Memorize', 'Recite the verse, then reveal', Icons.psychology_rounded, Color(0xff1677b9)),
  quiz('Quiz', 'Match the topic to its reference', Icons.quiz_rounded, Color(0xff7955ba)),
  flashcards('Flashcards', 'Flip, review, and mark what you know', Icons.style_rounded, Color(0xff21846b));

  const MasteryMode(this.label, this.subtitle, this.icon, this.color);
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;

  Color get face => switch (this) {
    MasteryMode.memorize => const Color(0xff205d91),
    MasteryMode.quiz => const Color(0xff5b448d),
    MasteryMode.flashcards => const Color(0xff176d67),
  };
  Color get depth => switch (this) {
    MasteryMode.memorize => const Color(0xff113b61),
    MasteryMode.quiz => const Color(0xff382855),
    MasteryMode.flashcards => const Color(0xff0c4541),
  };
}

/// Shuffle without creating duplicates or mutating the canonical source.
List<MasteryPassage> shuffledMasteryDeck(List<MasteryPassage> deck,
    Set<String> known, MasteryMode mode, {Random? random}) {
  final rng = random ?? Random();
  if (mode == MasteryMode.quiz) return [...deck]..shuffle(rng);
  final unfamiliar = deck.where((p) => !known.contains(p.id)).toList()..shuffle(rng);
  final familiar = deck.where((p) => known.contains(p.id)).toList()..shuffle(rng);
  return [...unfamiliar, ...familiar];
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
  final _scroll = ScrollController();
  String get storageKey => 'mastery.known.${Uri.encodeComponent(widget.profileId)}';
  List<MasteryPassage> get deck =>
      masteryPassages.where((p) => p.course == course).toList();
  int get count => deck.where((p) => known.contains(p.id)).length;
  MasteryReview get review => MasteryReview(widget.prefs, widget.profileId);
  List<MasteryPassage> get recommendations =>
      review.recommended(deck, known, DateTime.now());
  int get allKnown => masteryPassages.where((p) => known.contains(p.id)).length;

  @override
  void initState() {
    super.initState();
    known = widget.prefs.getStringList(storageKey)?.toSet() ?? {};
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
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
    // The explicit confidence grade is authoritative even if optional
    // recommendation metadata cannot be persisted.
    try {
      await review.record(passage, learned, DateTime.now());
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mastery saved; review history could not be saved.')));
      }
    }
  }

  Future<void> quizGrade(MasteryPassage passage, bool correct) async {
    await review.record(passage, correct, DateTime.now());
    if (mounted) setState(() {});
  }

  Future<void> start(MasteryMode mode, {List<MasteryPassage>? selected}) async {
    final cards = selected == null ? shuffledMasteryDeck(deck, known, mode) : ([...selected]..shuffle());
    if (cards.isEmpty) return;
    await Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) =>
      MasterySession(mode: mode, cards: cards, data: widget.data,
        texts: widget.texts, onGrade: grade, onQuizGrade: quizGrade)));
    if (mounted) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
      setState(() {});
    }
  }

  Widget tile(MasteryMode mode) => Semantics(
    button: true,
    child: Container(
      decoration: BoxDecoration(
        color: mode.face, borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: mode.depth, offset: const Offset(0, 7))]),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: () => start(mode),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(children: [
              Container(width: 58, height: 58,
                decoration: BoxDecoration(
                  color: Color.lerp(mode.color, Colors.white, .24),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: .20), width: 2),
                  boxShadow: [BoxShadow(color: mode.depth, offset: const Offset(0, 4))]),
                child: Icon(mode.icon, color: Colors.white, size: 31)),
              const SizedBox(width: 15),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(mode.label, style: const TextStyle(color: Colors.white,
                    fontSize: 23, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Text(mode.subtitle, style: const TextStyle(color: Color(0xffeff6ff), fontSize: 13)),
              ])),
              const SizedBox(width: 7),
              Container(width: 35, height: 35, decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .2), shape: BoxShape.circle),
                child: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 24)),
            ])),
          ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final recommended = recommendations;
    return SafeArea(child: ListView(
      controller: _scroll,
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
              shape: const StadiumBorder(),
              showCheckmark: false,
              backgroundColor: colors.surfaceContainerHighest,
              side: BorderSide.none,
              selectedColor: const Color(0xff205d91),
              labelStyle: TextStyle(fontWeight: FontWeight.w700,
                color: item == course ? Colors.white : colors.onSurface),
              onSelected: (_) => setState(() => course = item)),
        ]),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xff164774),
            borderRadius: BorderRadius.circular(32),
            boxShadow: const [BoxShadow(color: Color(0xff0b345a), offset: Offset(0, 8))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(width: 40, height: 40,
                decoration: const BoxDecoration(color: Color(0xff78caff), shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: Color(0xff0c3458), offset: Offset(0, 4))]),
                child: const Icon(Icons.school_rounded, color: Color(0xff164774), size: 27)),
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
            Text('$allKnown of ${masteryPassages.length} marked known across all courses.',
              style: const TextStyle(color: Color(0xffe0efff))),
          ]),
        ),
        const SizedBox(height: 24),
        for (final mode in MasteryMode.values) ...[
          tile(mode), const SizedBox(height: 18),
        ],
        Container(padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.insights_rounded, color: colors.primary),
              const SizedBox(width: 8),
              const Expanded(child: Text('Recommended review', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18))),
            ]),
            const SizedBox(height: 8),
            Text(recommended.isEmpty ? 'You’re caught up with suggested reviews. Practice any time.' :
              'Review missed, unfamiliar, or older passages. Here are your next ${recommended.length}.'),
            if (recommended.isNotEmpty) ...[
              const SizedBox(height: 10),
              for (final p in recommended.take(3))
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.bookmark_outline_rounded, color: colors.primary, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text('${p.reference} · ${p.topic}')),
                ]),
              const SizedBox(height: 12),
              FilledButton.icon(onPressed: () => start(MasteryMode.flashcards, selected: recommended),
                icon: const Icon(Icons.style_rounded), label: const Text('Start recommended review')),
            ],
          ])),
        const SizedBox(height: 15),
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
    required this.data, required this.texts, required this.onGrade, this.onQuizGrade});
  final MasteryMode mode;
  final List<MasteryPassage> cards;
  final BibleData data;
  final ScriptureText texts;
  final Future<void> Function(MasteryPassage, bool) onGrade;
  final Future<void> Function(MasteryPassage, bool)? onQuizGrade;
  @override
  State<MasterySession> createState() => _MasterySessionState();
}

class _MasterySessionState extends State<MasterySession>
    with SingleTickerProviderStateMixin {
  int index = 0, score = 0;
  bool revealed = false, saving = false, finished = false;
  bool _flipping = false;
  late final AnimationController _flipController;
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
    _flipController = AnimationController(vsync: this,
      duration: const Duration(milliseconds: 320));
    revealed = false;
    if (quiz) chooseOptions();
    if (current.course == MasteryCourse.mormon) {
      loadingBom = true;
      loadBom();
    }
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  Future<void> _flipCard() async {
    if (_flipping || saving) return;
    final showBack = !revealed;
    final target = showBack ? 1.0 : 0.0;
    // Respect reduced-motion settings: switch faces without a rotation.
    if (MediaQuery.disableAnimationsOf(context)) {
      _flipController.value = target;
      setState(() => revealed = showBack);
      return;
    }
    setState(() => _flipping = true);
    try {
      await _flipController.animateTo(target, curve: Curves.easeInOut).orCancel;
      if (mounted) {
        setState(() {
          revealed = showBack;
          _flipping = false;
        });
      }
    } on TickerCanceled {
      // The route can be dismissed during an animation.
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
      revealed = false;
      _flipController.value = 0;
      answer = null;
      if (quiz) chooseOptions();
    }
  });

  Future<void> grade(bool learned) async {
    if (saving || !revealed || _flipping) return;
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

  // Raised, rounded surfaces retain native tap targets and semantic buttons.
  Widget raised(Widget child, Color depth, {double radius = 24}) => Container(
    decoration: BoxDecoration(
      color: depth, borderRadius: BorderRadius.circular(radius),
      boxShadow: [BoxShadow(color: depth, offset: const Offset(0, 5))]),
    child: child,
  );

  ButtonStyle bubbleStyle(Color face, {Color? disabledFace}) =>
    OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white,
      backgroundColor: face,
      disabledBackgroundColor: disabledFace ?? face,
      minimumSize: const Size(48, 54),
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 12),
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w800, fontSize: 16),
      side: BorderSide(color: Colors.white.withValues(alpha: .12), width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    );

  Widget bubbleAction(String text, VoidCallback? onTap, {bool primary = false, IconData? icon}) {
    final face = primary ? const Color(0xff208b76) : widget.mode.face;
    final depth = primary ? const Color(0xff10594c) : widget.mode.depth;
    return raised(OutlinedButton(
      style: bubbleStyle(face), onPressed: onTap,
      child: icon == null ? Text(text, textAlign: TextAlign.center) :
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon), const SizedBox(width: 8),
          Flexible(child: Text(text, textAlign: TextAlign.center)),
        ]),
    ), depth);
  }

  Widget panel(List<Widget> children, {bool scrollable = false, Color? face}) {
    final content = Column(crossAxisAlignment: CrossAxisAlignment.start,
      children: children);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: face ?? widget.mode.face,
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withValues(alpha: .12), width: 2),
        boxShadow: [BoxShadow(color: widget.mode.depth, offset: const Offset(0, 8))],
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: scrollable
            ? SingleChildScrollView(
                key: const ValueKey('mastery.flashcard.face-scroll'),
                primary: false,
                child: content)
            : content,
      ),
    );
  }

  List<Widget> readingWidgets(MasteryReading? reading) => [
    if (loadingBom) const LinearProgressIndicator()
    else if (reading == null) ...[
      const Text('Reference practice · passage text not bundled'),
      TextButton.icon(onPressed: () => openMasterySource(context),
        style: TextButton.styleFrom(foregroundColor: const Color(0xffd8f6ff)),
        icon: const Icon(Icons.open_in_new), label: const Text('Open official reference list')),
    ] else ...[
      Text(reading.edition, style: const TextStyle(fontWeight: FontWeight.w700)),
      if (reading.edition != 'King James Version')
        const Text('Historical wording may differ from current editions.'),
      const SizedBox(height: 12),
      for (var i = 0; i < reading.verses.length; i++)
        Padding(padding: const EdgeInsets.only(bottom: 8),
          child: Text('${reading.verseNumber(i)}  ${reading.verses[i]}',
            style: const TextStyle(fontSize: 18, height: 1.45))),
      if (current.course == MasteryCourse.mormon)
        const Text(historicalBomCredit, style: TextStyle(fontSize: 11)),
    ],
  ];

  Widget practiceHeader(String title) => Row(children: [
    Container(width: 42, height: 42, decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .23), shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: widget.mode.depth, offset: const Offset(0, 3))]),
      child: Icon(widget.mode.icon, color: Colors.white, size: 25)),
    const SizedBox(width: 8),
    Expanded(child: Text(title,
      style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
  ]);

  Widget topic() => Text(current.topic,
    style: Theme.of(context).textTheme.titleLarge
      ?.copyWith(fontWeight: FontWeight.w800, color: Colors.white));

  Widget reference() => Text(current.reference,
    style: Theme.of(context).textTheme.headlineSmall
      ?.copyWith(fontWeight: FontWeight.w900, color: Colors.white));

  Widget recallPrompt(String hint) => Column(children: [
    const SizedBox(height: 22),
    Center(child: Container(width: 95, height: 95,
      decoration: BoxDecoration(color: const Color(0xff379b91), shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: widget.mode.depth, offset: const Offset(0, 6))]),
      child: Icon(flashcards ? Icons.flip_camera_android_rounded : Icons.visibility_off_rounded,
        size: 49, color: Colors.white))),
    const SizedBox(height: 12),
    Center(child: Text(hint, textAlign: TextAlign.center)),
  ]);

  Widget gradeActions() => Row(children: [
    Expanded(child: bubbleAction('Practice again', saving ? null : () => grade(false))),
    const SizedBox(width: 10),
    Expanded(child: bubbleAction('I know it', saving ? null : () => grade(true), primary: true)),
  ]);

  // A fixed outer footprint keeps the 3D rotation centred even when the back
  // contains many verses. Both faces can scroll independently at large font
  // sizes. Only the visible face exists in the element/semantics tree.
  Widget flashcardPractice(MasteryReading? reading) {
    final height = (MediaQuery.sizeOf(context).height * .42)
        .clamp(300.0, 420.0).toDouble();
    final canFlip = !saving && !_flipping;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: height,
        child: AnimatedBuilder(
          animation: _flipController,
          builder: (context, _) {
            final progress = _flipController.value;
            final back = progress >= .5;
            // Rotate the front from 0 to +90°, then the back from -90° to
            // 0. Switching at the edge-on point prevents mirrored writing.
            final angle = (back ? progress - 1 : progress) * pi;
            return Transform(
              key: const ValueKey('mastery.flashcard.rotation'),
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, .0015)
                ..rotateY(angle),
              child: IgnorePointer(
                ignoring: _flipping,
                child: ExcludeSemantics(
                  excluding: _flipping,
                  child: Semantics(
                    key: const ValueKey('mastery.flashcard.tap'),
                    container: true,
                    button: true,
                    enabled: canFlip,
                    // The moving face is deliberately unavailable to both
                    // assistive technology and tap interaction until settled.
                    label: _flipping ? null : (back ? 'Flashcard back' : 'Flashcard front'),
                    hint: _flipping ? null : (back ? 'Flip back to the topic' : 'Flip for the reference and passage'),
                    onTap: canFlip ? _flipCard : null,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      excludeFromSemantics: true,
                      onTap: canFlip ? _flipCard : null,
                      child: KeyedSubtree(
                        key: ValueKey(back),
                        child: back
                          ? panel([
                              practiceHeader('REFERENCE & PASSAGE'),
                              const SizedBox(height: 18),
                              reference(),
                              const SizedBox(height: 12),
                              ...readingWidgets(reading),
                            ], scrollable: true, face: const Color(0xff155e59))
                          : panel([
                              practiceHeader('RECALL THE REFERENCE'),
                              const SizedBox(height: 18),
                              topic(),
                              recallPrompt('Recall the reference, then tap to flip.'),
                            ], scrollable: true),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      const SizedBox(height: 25),
      bubbleAction(revealed ? 'Flip back' : 'Flip card',
        canFlip ? _flipCard : null, icon: Icons.flip_camera_android_rounded),
      if (revealed && !_flipping) ...[
        const SizedBox(height: 17),
        gradeActions(),
      ],
    ]);
  }

  Widget practice() {
    final reading = masteryReading(current, widget.data, widget.texts, bom);
    if (flashcards) return flashcardPractice(reading);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      panel([
        practiceHeader('RECITE THE PASSAGE'),
        const SizedBox(height: 18),
        topic(),
        const SizedBox(height: 15),
        reference(),
        if (revealed) ...[
          const SizedBox(height: 10),
          ...readingWidgets(reading),
        ] else
          recallPrompt('Recite the scripture before revealing.'),
      ]),
      const SizedBox(height: 25),
      bubbleAction(revealed ? 'Hide answer' : 'Reveal answer',
        saving ? null : () => setState(() => revealed = !revealed),
        icon: revealed ? Icons.visibility_off : Icons.visibility),
      if (revealed) ...[
        const SizedBox(height: 17),
        gradeActions(),
      ],
    ]);
  }

  Future<void> chooseAnswer(MasteryPassage choice) async {
    if (answer != null || saving) return;
    final correct = choice.id == current.id;
    final record = widget.onQuizGrade;
    setState(() { answer = choice; if (correct) score++; saving = record != null; });
    if (record == null) return;
    try {
      await record(current, correct);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Review result could not be saved.')));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget question() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    panel([
      Row(children: [
        Container(width: 42, height: 42, decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .23), shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: widget.mode.depth, offset: const Offset(0, 3))]),
          child: const Icon(Icons.quiz_rounded, color: Colors.white, size: 25)),
        const SizedBox(width: 10), const Expanded(child: Text('WHICH PASSAGE?',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1))),
      ]),
      const SizedBox(height: 12),
      Text(current.topic, style: Theme.of(context).textTheme.headlineSmall
          ?.copyWith(fontWeight: FontWeight.w900, color: Colors.white)),
    ]),
    const SizedBox(height: 25),
    for (final choice in choices)
      Padding(padding: const EdgeInsets.only(bottom: 16),
        child: raised(OutlinedButton(
          style: bubbleStyle(const Color(0xff285c87),
            disabledFace: answer == null ? null :
              choice.id == current.id ? const Color(0xff218b62) :
              choice.id == answer!.id ? const Color(0xffab4856) : const Color(0xff455770)),
          onPressed: answer == null ? () => chooseAnswer(choice) : null,
          child: Text(choice.reference, textAlign: TextAlign.center)),
          const Color(0xff173853))),
    if (answer != null) ...[
      panel([
        Text(answer!.id == current.id ? 'Correct!' : 'Not quite. The answer is:',
          style: const TextStyle(fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        Text(current.reference), Text(current.topic),
        const SizedBox(height: 12),
        ...readingWidgets(masteryReading(current, widget.data, widget.texts, bom)),
      ]),
    ],
  ]);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.mode.label)),
    bottomNavigationBar: quiz && answer != null && !finished
      ? SafeArea(child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: bubbleAction(index + 1 == total ? 'See results' : 'Next question',
            saving ? null : next, primary: true),
        ))
      : null,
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
          bubbleAction('Back to Mastery', () => Navigator.pop(context), primary: true),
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
