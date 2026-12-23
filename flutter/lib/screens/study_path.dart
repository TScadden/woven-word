import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;

import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/bible_data.dart';
import '../data/come_follow_me.dart';
import '../data/study_reflections.dart';
import '../data/study_progress.dart';
import '../data/scripture_text.dart';
import '../theme/ww_theme.dart';
import '../widgets/study_bubble.dart';

import 'study_settings.dart';
import 'connection_explorer.dart';
import '../data/scripture_connections.dart';
import '../widgets/scripture_connections_body.dart';
import 'streak.dart';
import '../data/seminary.dart';
import '../data/library_search.dart';
import '../data/tradition.dart';

typedef StudyVerse = (int, int);


const _green = Color(0xff58bd19);
const _blue = Color(0xff119ce5);
const _border = Color(0xffe0e6ea);

class StudyPath extends StatefulWidget {
  const StudyPath({super.key, required this.data, required this.texts, required this.profileId, this.today, this.read, this.initialLink, this.launchExternal, this.shellManagedBack = false});

  final String profileId;
  final Future<void> Function(int, int, int?)? read;
  final StudyVerse? initialLink;
  final Future<bool> Function(Uri)? launchExternal;
  final bool shellManagedBack;

  Future<void> open(BuildContext context, StudyVerse p, [int? last]) async {
    if (read == null) {
      Navigator.pop(context, p);
    } else {
      await read!(p.$1, p.$2, last);
    }
  }
  final DateTime? today;

  final BibleData data;
  final ScriptureText texts;

  @override
  State<StudyPath> createState() => StudyPathState();
}

class StudyPathState extends State<StudyPath> with WidgetsBindingObserver {
  Color get _ink => Theme.of(context).colorScheme.onSurface;
  bool get _dark => Theme.of(context).brightness == Brightness.dark;
  FreezeStore? _store;
  bool get _haptics => _prefs?.getBool(StudyFeedback.preferenceKey) ?? true;
  Schedule? get _schedule => _prefs == null ? null : Schedule(_prefs!, _now);
  int get _first => _schedule?.pin == 2027 ? 52 : 0;
  int get _end => _schedule?.pin == 2026 ? 52 : lessons.length;
  late int _seen;
  int _class = 0;
  void _reset() {
    _seen = studyDay(_now);
    final s = _schedule;
    if (s != null && s.seminary) {
      final plan = _classes(s);
      final i = plan.indexWhere((v) => studyDay(v.$1) >= _seen);
      _class = i > 0 && i < plan.length && plan[i].$1.year > s.year ? i-1 : i < 0 && plan.isNotEmpty ? plan.length - 1 : i < 0 ? 0 : i;
    }
    _go(_today >= _first && _today < _end ? _today :
        _schedule?.pin == null && _now.year >= 2027 ? _end - 1 : _first);
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      if (_seen != studyDay(_now)) _reset();
      _scheduleRefresh();
    }
  }
  Future<void> _settings() async {
    final s = _schedule;
    if (s == null) return;
    StudyFeedback.select(_haptics);
    await Navigator.push<void>(context, WwPageRoute(builder: (_) => StudySettings(s)));
    if (mounted) _reset();
  }
  Set<int> get _history => {..._previousDays, ..._slots.values};
  Widget _streakAction() {
    final store = _store;
    final status = Streak(_history, studyDay(_now), store?.credits ?? []);
    final completed = _history.contains(studyDay(_now));
    return Tooltip(
      message: '${status.length}-day streak',
      excludeFromSemantics: true,
      child: Semantics(
        label: '${status.length}-day streak, ${completed ? 'Today complete' : 'Finish a day'}',
        child: TextButton(
          key: const ValueKey('study-streak-action'),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xffffa125),
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 5),
            tapTargetSize: MaterialTapTargetSize.padded,
          ),
          onPressed: store == null ? null : () async {
            StudyFeedback.select(_haptics);
            await Navigator.push<void>(context,
                WwPageRoute(builder: (_) => StreakScreen(_history, store, today: widget.today)));
            if (mounted) setState(() {});
          },
          child: ExcludeSemantics(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.local_fire_department_rounded, size: 26),
              const SizedBox(width: 2),
              Text('${status.length}', style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w900)),
            ]),
          ),
        ),
      ),
    );
  }
  List<(DateTime, int)> _classes(Schedule s) => [
    if (s.pin != 2027) ..._yearPlan(s, 2026),
    if (s.pin != 2026) ..._yearPlan(s, 2027),
  ];

  List<(DateTime, int)> _yearPlan(Schedule s, int year) {
    final prefs = s.prefs;
    return meetings(year, s.days, DateTime.tryParse(prefs.getString('class.date.$year') ?? '') ??
        DateTime(year,1,4), prefs.getInt('class.lesson.$year') ?? 1, s.summer);
  }

  Future<void> _lesson(DateTime date, int n) async {
    final year = date.year;
    final ref = curriculum[year]![n-1];
    final done = _slots.containsKey('$year/$n');
    final address = verseAddress(widget.data, WwTradition.none,
        ref.split(RegExp(r'[–;,]')).first.replaceAll(': ', ':').replaceFirstMapped(RegExp(r' (\d+)$'), (m) => ' ${m[1]}:1'));
    final result = await showModalBottomSheet<String>(context: context, showDragHandle: true,
      isScrollControlled: true, sheetAnimationStyle: wwSheetAnimationStyle(context),
      builder: (ctx) => SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20,0,20,24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Lesson $n · ${MaterialLocalizations.of(ctx).formatMediumDate(date)}'),
          const SizedBox(height: 8),
          _heading(ref),
          if (address != null) ListTile(leading: const Icon(Icons.menu_book_rounded),
            title: const Text('Read chapter'), onTap: () => Navigator.pop(ctx,'read')),
          ListTile(leading: const Icon(Icons.open_in_new_rounded), title: Text('Student manual · Lesson $n'),
            subtitle: const Text('Open official student lesson'),
            onTap: () => _open(studentLessonUrl(year, n))),
          _button(done ? 'UNDO COMPLETION' : 'MARK COMPLETE', () => Navigator.pop(ctx,'mark'), const Color(0xff238349)),
        ]))));
    if (!mounted) return;
    if (result == 'mark') await _toggle(year,n);
    if (result == 'read' && address != null && mounted) await widget.open(context,address);
  }

  Widget _seminary(Schedule s) {
    final plan = _classes(s);
    if (plan.isEmpty) return Center(child: TextButton(onPressed: _settings, child: const Text('Set class days')));
    final start = _class.clamp(0,plan.length-1);
    final (date,n) = plan[start];
    final year = date.year;
    final refs = curriculum[year]!;
    final count = _slots.keys.where((k) => k.startsWith('$year/')).length;
    bool done(int i) => _slots.containsKey('${plan[i].$1.year}/${plan[i].$2}');
    var next = start;
    while (next < plan.length && done(next)) { next++; }
    final dates = MaterialLocalizations.of(context);
    return ListView.builder(key: ValueKey('class-$year-$start-$_jump'),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 1 + ((plan.length-start)/8).ceil(), itemBuilder: (context,index) {
        if (index == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              IconButton(tooltip: 'Previous class', onPressed: start == 0 ? null : () { StudyFeedback.select(_haptics); setState(() => _class = start-1); }, icon: const Icon(Icons.chevron_left)),
              Expanded(child: Text(dates.formatMediumDate(date), textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w900,fontSize:17))),
              IconButton(tooltip: 'Next class', onPressed: start+1 == plan.length ? null : () { StudyFeedback.select(_haptics); setState(() => _class = start+1); }, icon: const Icon(Icons.chevron_right)),
            ]),
            StudyRaisedPanel(face: const Color(0xff238349), edge: const Color(0xff185e35),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
                Text('$year · ${year == 2026 ? "OLD" : "NEW"} TESTAMENT · LESSON $n',
                  style: const TextStyle(color: Colors.white,fontWeight: FontWeight.w800,fontSize:12)),
                const SizedBox(height:6),
                Text(refs[n-1],style: const TextStyle(color: Colors.white,fontSize:22,fontWeight:FontWeight.w900)),
                const SizedBox(height:8),
                _cardProgress(count / refs.length, '$count / ${refs.length} lessons'),
              ])),
            Row(children: [Expanded(child:_heading('Class schedule')),
              IconButton(tooltip:'Edit class schedule',onPressed:_settings,icon:const Icon(Icons.tune))]),
          ]);
        }
        final first = start+(index-1)*8;
        final last = (first+8).clamp(0,plan.length);
        return _trailLayout(first,last,done,(i,point,width,compact) {
          final (day,number) = plan[i];
          return _node(day.year,number,const [],point,width,compact,i==next,classDate: day);
        });
      });
  }
  final _trail = <StudyVerse>[];
  DateTime get _now => widget.today ?? DateTime.now();
  int get _today => weekAt(_now);
  late int _week = _today >= 0 ? _today : (_now.year >= 2027 ? lessons.length - 1 : 0);
  late int _day = _today >= 0 ? _now.weekday % 7 : 0;
  final _slots = <String, int>{};
  SharedPreferences? _prefs;
  bool _saving = false;
  Timer? _midnight;
  String get _key => 'cfm.days.v2.${widget.profileId}';
  final _previousDays = <int>{};

  int _completed(int week) {
    var count = 0;
    for (var i = 0; i < 7; i++) {
      if (_slots.containsKey('$week/$i')) count++;
    }
    return count;
  }

  bool _finished(int week) => _completed(week) == 7;

  @override
  void initState() {
    super.initState();
    _seen = studyDay(_now);
    WidgetsBinding.instance.addObserver(this);
    if (widget.initialLink != null) _trail.add(widget.initialLink!);
    _load();
    _scheduleRefresh();
  }

  void _scheduleRefresh() {
    _midnight?.cancel();
    if (widget.today != null) return;
    final date = _now;
    final tomorrow = DateTime(date.year, date.month, date.day + 1);
    _midnight = Timer(tomorrow.difference(date), () {
      if (!mounted) return;
      _reset();
      _scheduleRefresh();
    });
  }

  @override
  void dispose() {
    _midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _store?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final store = await FreezeStore.load(prefs, widget.profileId,
          today: studyDay(_now));
      if (!mounted) {
        store.dispose();
        return;
      }
      final legacy = prefs.getStringList('cfm.slots.v1.${widget.profileId}') ?? const <String>[];
      _previousDays.addAll(legacy.map((e) => int.tryParse(e.split(':').last)).whereType<int>());
      final saved = prefs.getStringList(_key) ?? const <String>[];
      setState(() {
        _prefs = prefs;
        _store = store;
        for (final entry in saved) {
          final parts = entry.split(':');
          final day = int.tryParse(parts.last);
          if (parts.length == 2 && day != null) _slots[parts.first] = day;
        }
      });
      _reset();
    } catch (_) {
      if (mounted) _warn();
    }
  }

  void _warn() {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Study progress unavailable. Reopen to retry.')));
  }

  Future<void> _toggle(int week, int index) async {
    final prefs = _prefs;
    if (prefs == null || _saving) return;
    final key = '$week/$index';
    final next = Map.of(_slots);
    if (next.remove(key) == null) next[key] = studyDay(_now);
    setState(() => _saving = true);
    final completing = next.containsKey(key);
    var ok = false;
    try {
      ok = await prefs.setStringList(_key,
          [for (final e in next.entries) '${e.key}:${e.value}']);
    } catch (_) {
      // Keep the last confirmed progress if local storage fails.
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) {
        _slots
          ..clear()
          ..addAll(next);
      }
    });
    if (!ok) {
      _warn();
    } else if (completing) {
      await StudyFeedback.complete(_haptics);
    } else {
      await StudyFeedback.select(_haptics);
    }
  }

  Future<void> _open(String url) async {
    try {
      final uri = Uri.parse(url);
      final opened = await (widget.launchExternal?.call(uri) ??
          launchUrl(uri, mode: LaunchMode.externalApplication));
      if (opened) return;
    } catch (_) {
      // Keep the address accessible when no browser is installed.
    }
    if (!mounted) return;
    await wwShowDialog<void>(context: context, builder: (_) => AlertDialog(
      title: const Text('Open this address in your browser'),
      content: SelectableText(url),
    ));
  }

  void _move(int delta) {
    final position = _week * 7 + _day + delta;
    if (position < _first * 7 || position >= _end * 7) return;
    StudyFeedback.select(_haptics);
    _go(position ~/ 7, position % 7);
  }

  void _go(int index, [int? day]) => setState(() {
    _week = index;
    _day = day ?? (index == _today ? _now.weekday % 7 : 0);
    _jump++;
  });

  Future<void> _browse(int year) async {
    StudyFeedback.select(_haptics);
    final start = year == 2026 ? 0 : 52;
    final value = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      showDragHandle: true,
      isScrollControlled: true,
      sheetAnimationStyle: wwSheetAnimationStyle(context),
      builder: (_) => Theme(data: Theme.of(context), child: FractionallySizedBox(
        heightFactor: 0.78,
        child: Column(children: [
          Text('$year · ${year == 2026 ? 'Old' : 'New'} Testament',
              style: TextStyle(color: _ink, fontWeight: FontWeight.w900, fontSize: 20)),
          Expanded(child: ListView.builder(
            itemCount: 52,
            itemBuilder: (context, i) {
              final id = start + i;
              return ListTile(
                selected: id == _week,
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(lessons[id].title),
                subtitle: Text(weekLabel(id)),
                trailing: _finished(id) ? const Icon(Icons.check_circle, color: _green) : null,
                onTap: () => Navigator.pop(context, id),
              );
            },
          )),
        ]),
      )),
    );
    if (mounted && value != null) _go(value);
  }

  void _back() {
    if (_trail.isEmpty || (widget.initialLink != null && _trail.length == 1)) {
      Navigator.pop(context);
    } else {
      setState(() => _trail.removeLast());
    }
  }

  /// Inline connections live inside the same route as the Study tab.
  /// The root shell invokes this only when Study is visible.
  bool handleInlineBack() {
    if (!widget.shellManagedBack || _trail.isEmpty) return false;
    setState(() => _trail.removeLast());
    return true;
  }

  Widget _withBackScope(Widget child) {
    // An embedded StudyPath shares the shell's root route. Registering a
    // second PopScope there would receive attempted pops while offstage.
    if (widget.shellManagedBack) return child;
    return PopScope<StudyVerse>(
      canPop: _trail.isEmpty || (widget.initialLink != null && _trail.length == 1),
      onPopInvokedWithResult: (popped, result) {
        if (!popped && _trail.isNotEmpty) _back();
      },
      child: child,
    );
  }

  Widget _button(String label, VoidCallback action, Color color) {
    return StudyBubble(
      face: color,
      edge: Color.lerp(color, Colors.black, .24)!,
      radius: 18,
      minHeight: 54,
      // Completion feedback must follow successful local persistence, never
      // the initial tap. Undo is also acknowledged only after storage.
      haptics: _haptics && label != 'MARK COMPLETE' && label != 'UNDO COMPLETION',
      onPressed: action,
      child: Text(label, textAlign: TextAlign.center, style: TextStyle(
        color: studyInkOn(color), fontWeight: FontWeight.w900, letterSpacing: 1, fontSize: 16)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reading = _trail.isNotEmpty;
    final s = _schedule;
    final seminary = s?.seminary == true;
    return Theme(
      data: Theme.of(context),
      child: _withBackScope(
        Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AppBar(
            backgroundColor: Theme.of(context).colorScheme.surface,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            leading: reading || widget.read == null
                ? IconButton(onPressed: _back, icon: const Icon(Icons.arrow_back_rounded))
                : Icon(Icons.auto_stories_rounded, color: Theme.of(context).colorScheme.primary),
            titleSpacing: 0,
            title: FittedBox(
              fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
              child: Text(reading ? 'Connections' : seminary ? 'Seminary' : 'Come, Follow Me',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 19, color: _ink)),
            ),
            actions: [
              if (!reading) _streakAction(),
              if (!reading)
                IconButton(tooltip: 'This week', onPressed: _reset,
                    icon: const Icon(Icons.today_rounded, color: _blue)),
              if (!reading) IconButton(tooltip: "Settings", onPressed: _settings, icon: const Icon(Icons.settings_outlined)),
            ],
          ),
          body: SafeArea(child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(children: [
              Expanded(child: reading ? _links(_trail.last) : seminary ? _seminary(s!) : _path()),
              if (reading)
                Padding(padding: const EdgeInsets.all(16),
                  child: _button('READ IN CHAPTER', () => widget.open(context, _trail.last), _blue)),
            ]),
          ))),
        ),
      ),
    );
  }

  int _jump = 0;
  Widget _path() {
    return CustomScrollView(
      key: PageStorageKey('study-${widget.profileId}-$_week-$_jump'),
      slivers: [
        SliverList.builder(
          itemCount: _end - _week,
          itemBuilder: (_, i) => _section(_week + i),
        ),
      ],
    );
  }

  Widget _section(int week) {
    final lesson = lessons[week];
    final data = widget.data;
    final readings = lesson.readings(data).toList();
    final plan = dailyPlan(data, week);
    final old = week < 52;
    final year = old ? 2026 : 2027;
    final count = List.generate(52, (i) => i + (old ? 0 : 52)).where(_finished).length;

    final focus = switch (week) {
      51 => (data.books[22].start + 60, 1),
      52 => (data.books[41].start, 37),
      57 => (data.books[42].start + 2, 16),
      _ => readings.firstOrNull,
    };
    final related = focus == null ? <List<int>>[] : data.verseConnections(focus.$1, focus.$2);
    return Padding(
      key: ValueKey('week-$week'),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (week == _week) ...[
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(tooltip: 'Previous day', onPressed: week == _first && _day == 0 ? null : () => _move(-1),
              icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(child: TextButton(
            onPressed: () => _browse(year),
            child: Text('${dayNames[_day]} · ${dayLabel(week, _day)}', textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Roboto', color: _ink, fontSize: 17,
                    fontWeight: FontWeight.w900)),
          )),
          IconButton(tooltip: 'Next day', onPressed: week == _end - 1 && _day == 6 ? null : () => _move(1),
              icon: const Icon(Icons.chevron_right_rounded)),
        ]),
        ] else
          TextButton.icon(
            key: ValueKey('jump-$week'),
            onPressed: () => _go(week),
            icon: const Icon(Icons.calendar_month_rounded),
            label: Text('${weekLabel(week)} · $year',
                style: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w800)),
          ),
        StudyRaisedPanel(
          padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
          face: const Color(0xff238349), edge: const Color(0xff185e35),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${week == _today ? 'THIS WEEK  ·  ' : ''}${old ? 'OLD' : 'NEW'} TESTAMENT · ${week % 52 + 1}',
                style: const TextStyle(color: Colors.white, fontSize: 12,
                    letterSpacing: 1.3, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(lesson.title, style: const TextStyle(color: Colors.white,
                fontSize: 23, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            _cardProgress(count / 52, '$count / 52 weeks'),
          ]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _heading('Daily study')),
          Text('${_completed(week)} / 7',
              style: TextStyle(fontWeight: FontWeight.w900, color: _dark ? const Color(0xff91dafa) : const Color(0xff238349))),
        ]),
        const SizedBox(height: 6),
        if (week > 0 && _today == week && _now.weekday == DateTime.sunday)
          _discussion(week - 1),
        _route(week, plan),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.menu_book_rounded, color: Color(0xff238349)),
          title: const Text('Official lesson', style: TextStyle(fontWeight: FontWeight.bold)),
          subtitle: const Text('ChurchofJesusChrist.org'),
          trailing: const Icon(Icons.open_in_new_rounded),
          onTap: () => _open(manualUrl(week)),
        ),
        if (focus != null) ...[
          const SizedBox(height: 18),
          _heading('Explore connections'),
          const SizedBox(height: 10),
          StudyBubble(
            face: _dark ? const Color(0xff193645) : const Color(0xffe4f6ff),
            edge: _dark ? const Color(0xff102631) : const Color(0xffb8dce9),
            radius: 18,
            haptics: _haptics,
            onPressed: () => setState(() => _trail.add(focus)),
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${data.refName(focus.$1, focus.$2)} · KJV',
                      style: TextStyle(color: _dark ? const Color(0xff91dafa) : const Color(0xff006ca6), fontWeight: FontWeight.w900, fontSize: 17)),
                  const SizedBox(height: 6),
                  Text(_text(focus), maxLines: 4, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _ink, fontSize: 16, height: 1.36)),
                  const SizedBox(height: 10),
                  Text('${related.length} linked verses  →', style: TextStyle(
                      color: _dark ? const Color(0xff91dafa) : const Color(0xff006ca6), fontWeight: FontWeight.w900)),
                ]),
          ),
          for (final row in related.take(2))
            ListTile(
              contentPadding: const EdgeInsets.only(left: 4),
              leading: const Icon(Icons.link_rounded, color: Color(0xff0875a8)),
              title: Text(data.refName(row[0], row[1]),
                  style: TextStyle(fontWeight: FontWeight.w800, color: _ink)),
              subtitle: Text(_text((row[0], row[1])),
                  maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => setState(() {
                _trail.add(focus);
                _trail.add((row[0], row[1]));
              }),
            ),
        ],
        const SizedBox(height: 16),
        if (_finished(week))
          Text('Week complete', style: TextStyle(color: _dark ? _green : const Color(0xff238349),
              fontSize: 18, fontWeight: FontWeight.bold)),
        if (week + 1 < lessons.length)
          const Divider(height: 20, color: _border),
      ]),
    );
  }

  Widget _cardProgress(double value, String label) {
    final meter = TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.clamp(0.0, 1.0).toDouble()),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero : const Duration(milliseconds: 220),
      builder: (context, progress, _) => LinearProgressIndicator(
        value: progress, minHeight: 7,
        borderRadius: BorderRadius.circular(5),
        color: Colors.white, backgroundColor: Colors.white30,
      ),
    );
    final caption = Text(label, style: const TextStyle(color: Colors.white));
    return LayoutBuilder(builder: (context, bounds) =>
      bounds.maxWidth < 250 || MediaQuery.textScalerOf(context).scale(14) > 18
        ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            meter, const SizedBox(height: 6), caption,
          ])
        : Row(children: [
            Expanded(child: meter), const SizedBox(width: 12), caption,
          ]));
  }

  Widget _heading(String title) => Text(title, style: TextStyle(
      color: _ink, fontSize: 19, fontWeight: FontWeight.w900));

  String _noteKey(int week) => 'cfm.discussion.$week.${widget.profileId}';
  String _note(int week) => _prefs?.getString(_noteKey(week)) ?? '';

  Future<void> _writeNote(int week) async {
    var draft = _note(week);
    final value = await wwShowDialog<String>(
      context: context,
      builder: (ctx) => Theme(
        data: Theme.of(context),
        child: AlertDialog(
          scrollable: true,
          title: const Text('For Sunday'),
          content: TextFormField(
            initialValue: draft, autofocus: true, minLines: 3, maxLines: 7,
            maxLength: 800, onChanged: (text) => draft = text,
            decoration: const InputDecoration(hintText: 'A verse, thought or question to share'),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, draft.trim()), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (value == null || !mounted) return;
    try {
      final saved = await _prefs?.setString(_noteKey(week), value);
      if (!mounted) return;
      if (saved != true) _warn();
      setState(() {});
    } catch (_) {
      if (mounted) _warn();
    }
  }

  String _reflectionNote(int week, int day) => _prefs?.getString(
      studyReflectionKey(widget.profileId, week, day)) ?? '';

  Future<void> _writeReflectionNote(int week, int day) async {
    final prefs = _prefs;
    if (prefs == null) return;
    var draft = _reflectionNote(week, day);
    final value = await showDialog<String>(context: context, builder: (ctx) =>
      AlertDialog(scrollable: true, title: const Text('Your reflection'),
        content: TextFormField(initialValue: draft, autofocus: true, minLines: 3,
          maxLines: 6, maxLength: 800, onChanged: (text) => draft = text,
          decoration: const InputDecoration(hintText: 'What did you learn from this passage?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, draft.trim()), child: const Text('Save')),
        ]));
    if (value == null || !mounted) return;
    try {
      final key = studyReflectionKey(widget.profileId, week, day);
      final saved = value.isEmpty ? await prefs.remove(key) : await prefs.setString(key, value);
      if (!mounted) return;
      if (!saved) _warn();
      setState(() {});
    } catch (_) {
      if (mounted) _warn();
    }
  }

  Widget _discussion(int week) => Material(
    color: _dark ? const Color(0xff193645) : const Color(0xffedf5ff),
    borderRadius: BorderRadius.circular(16),
    child: ListTile(
      leading: const Icon(Icons.forum_rounded, color: Color(0xff0875a8)),
      title: Text('Discuss ${dayLabel(week, 7)} · ${lessons[week].title}',
          style: TextStyle(color: _ink, fontWeight: FontWeight.bold)),
      subtitle: Text(_note(week).isEmpty ? 'Review last week’s lesson' : _note(week),
          maxLines: 3, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _stop(week, 6, const []),
    ),
  );

  String _summary(int day, List<ReadingPart> parts) {
    if (day == 6) return 'Prepare for church';
    if (parts.isEmpty) {
      return const ['Lesson overview', 'Reflect', 'Explain a verse',
        'Find a connection', 'Study the lesson', 'Apply it'][day];
    }
    return parts.length == 1 ? parts.first.label : '${parts.length} readings';
  }

  Future<void> _stop(int week, int i, List<ReadingPart> parts) async {
    final done = _slots.containsKey('$week/$i');
    final review = i == 6;
    final reflection = studyReflection(widget.data, widget.texts, week, i, parts);
    final insight = reflection.insight;
    final focus = parts.where((p) => p.chapter != null).firstOrNull;
    final result = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true,
      sheetAnimationStyle: wwSheetAnimationStyle(context),
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheet) => Theme(
        data: Theme.of(context),
        child: SafeArea(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: _heading('${dayNames[i]} · ${dayLabel(week, i)}')),
              IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(sheet),
                  icon: const Icon(Icons.close_rounded)),
            ]),
            if (i == 0 && week > 0) ...[
              Text('At church · ${lessons[week - 1].title}', style: TextStyle(
                  fontWeight: FontWeight.bold, color: _dark ? const Color(0xff91dafa) : const Color(0xff0875a8))),
              if (_note(week - 1).isNotEmpty) Text(_note(week - 1)),
              TextButton(onPressed: () => Navigator.pop(sheet, 'previous'),
                  child: const Text('Review last week')),
              const Divider(),
            ],
            Text('${i == 0 ? 'Start this week · ' : ''}${lessons[week].title}',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: _ink)),
            const SizedBox(height: 10),
            Text('Reflect · ${reflection.reference}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800,
                    color: Theme.of(sheet).colorScheme.primary)),
            const SizedBox(height: 5),
            Text(reflection.question, style: TextStyle(fontSize: 16, height: 1.4, color: _ink)),
            if (_reflectionNote(week, i).isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(_reflectionNote(week, i)),
            ],
            TextButton.icon(icon: const Icon(Icons.edit_note_rounded),
              onPressed: () => Navigator.pop(sheet, 'reflection'),
              label: Text(_reflectionNote(week, i).isEmpty ? 'Write a reflection' : 'Edit reflection')),
            if (review) ...[
              const SizedBox(height: 12),
              Text('Discuss at church · ${dayLabel(week, 7)}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              if (_note(week).isNotEmpty) Text(_note(week)),
              OutlinedButton.icon(
                icon: const Icon(Icons.edit_note_rounded),
                onPressed: () => Navigator.pop(sheet, 'note'),
                label: Text(_note(week).isEmpty ? 'Add discussion note' : 'Edit discussion note'),
              ),
            ],
            for (final (index, part) in parts.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.menu_book_rounded, color: Color(0xff0875a8)),
                title: Text(part.label, style: const TextStyle(fontWeight: FontWeight.bold)),
                trailing: Icon(part.url == null ? Icons.chevron_right : Icons.open_in_new),
                onTap: () => Navigator.pop(sheet, '$index'),
              ),
            if (focus != null) ...[
              Text('Starting verse · KJV', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(_text((focus.chapter!, focus.first)), style: TextStyle(color: _ink, fontSize: 17, height: 1.4)),
              TextButton(onPressed: () => Navigator.pop(sheet, 'links'),
                  child: const Text('Explore connections')),
            ],
            if (insight != null) ...[
              const SizedBox(height: 8),
              Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                color: Theme.of(sheet).colorScheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${insight.kind} · ${insight.reference}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Text(insight.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Text(insight.body, style: const TextStyle(fontSize: 15, height: 1.4)),
                    TextButton.icon(
                      onPressed: () => Navigator.pop(sheet, 'insight'),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: Text(insight.sourceLabel),
                    ),
                  ]),
                ),
              ),
            ],
            TextButton.icon(
              onPressed: () => Navigator.pop(sheet, 'lesson'),
              icon: const Icon(Icons.open_in_new_rounded),
              label: const Text('Official lesson'),
            ),
            const SizedBox(height: 8),
            _button(done ? 'UNDO COMPLETION' : 'MARK COMPLETE',
                () => Navigator.pop(sheet, 'toggle'), const Color(0xff238349)),
          ]),
        )),
      ),
    );
    if (!mounted || result == null) return;
    if (result == 'previous') {
      await _stop(week - 1, 6, const []);
    } else if (result == 'lesson') {
      await _open(manualUrl(week));
    } else if (result == 'insight' && insight != null) {
      await _open(insight.sourceUrl);
    } else if (result == 'reflection') {
      await _writeReflectionNote(week, i);
      if (mounted) await _stop(week, i, parts);
    } else if (result == 'note') {
      await _writeNote(week);
      if (mounted) await _stop(week, i, parts);
    } else if (result == 'links' && focus != null) {
      setState(() => _trail.add((focus.chapter!, focus.first)));
    } else if (result == 'toggle') {
      await _toggle(week, i);
    } else {
      final part = parts[int.parse(result)];
      if (part.url != null) {
        await _open(part.url!);
      } else {
        await widget.open(context, (part.chapter!, part.first), part.last);
        if (mounted && widget.read != null) await _stop(week, i, parts);
      }
    }
  }

  Widget _route(int week, List<List<ReadingPart>> stops) {
    final start = week == _week ? _day : 0;
    var next = start;
    while (next < stops.length && _slots.containsKey('$week/$next')) {
      next++;
    }
    if (week == _today && start <= _now.weekday % 7 && !_slots.containsKey('$week/${_now.weekday % 7}')) {
      next = _now.weekday % 7;
    }
    return _trailLayout(start,stops.length,(i) => _slots.containsKey('$week/$i'),
        (i,point,width,compact) => _node(week,i,stops[i],point,width,compact,i==next));
  }

  Widget _trailLayout(int start,int end,bool Function(int) done,
      Widget Function(int,Offset,double,bool) node) {
    return LayoutBuilder(builder: (context, bounds) {
      final width = bounds.maxWidth;
      final textSize = MediaQuery.textScalerOf(context).scale(15);
      final compact = width < 310 || textSize > 19;
      final stride = compact ? 124 + textSize * 4.5 : 94.0;
      final points = [
        for (var i = start; i < end; i++)
          Offset(width * (compact ? [0.36, 0.59, 0.64, 0.41][i % 4]
              : [0.46, 0.25, 0.31, 0.57, 0.74, 0.64, 0.41, 0.23][i % 8]),
              47 + (i - start) * stride),
      ];
      return SizedBox(
        height: (end - start) * stride,
        child: CustomPaint(
          painter: _TrailPainter(points, [
            for (var i = start; i < end; i++) done(i),
          ]),
          child: Stack(children: [
            for (var i = start; i < end; i++)
              node(i,points[i-start],width,compact),
          ]),
        ),
      );
    });
  }

  Widget _node(int week, int i, List<ReadingPart> stop, Offset point,
      double width, bool compact, bool current, {DateTime? classDate}) {
    final label = classDate == null ? _summary(i, stop) : curriculum[week]![i-1];
    final today = week == _today && i == _now.weekday % 7;
    final date = classDate != null ? '${MaterialLocalizations.of(context).formatMediumDate(classDate)} · $week' : '${dayNames[i].substring(0, 3)} · ${dayLabel(week, i)}';
    final done = _slots.containsKey('$week/$i');
    final left = point.dx < width / 2;
    final color = done ? const Color(0xff53bd21) : current ? _blue : const Color(0xffe1e9f1);
    final shadow = done ? const Color(0xff329112) : current
        ? const Color(0xff0476bb) : const Color(0xffb8c7d6);
    final state = done ? 'Completed' : current ? 'Up next' : 'Reading ${i + 1}';
    void open() {
      StudyFeedback.select(_haptics);
      if (classDate != null) {
        _lesson(classDate,i);
      } else {
        _stop(week,i,stop);
      }
    }
    return Positioned(
      top: point.dy - 43, left: 0, right: 0,
      child: Stack(children: [
        Positioned(
          left: point.dx - 43,
          top: 0,
          child: Semantics(
            button: true, label: '$date, $label, $state', onTap: open,
            child: ExcludeSemantics(child: GestureDetector(
              key: ValueKey('slot-$week-$i'),
              onTap: open,
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero : const Duration(milliseconds: 180),
                width: 86, height: 86,
                padding: const EdgeInsets.fromLTRB(7, 6, 7, 12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                  border: Border.all(width: 4,
                      color: current ? const Color(0xffb9e9ff) : Colors.white),
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(36),
                        boxShadow: [BoxShadow(offset: const Offset(0, 6), color: shadow)]),
                    child: AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero : const Duration(milliseconds: 240),
                      transitionBuilder: (child, animation) => ScaleTransition(
                        scale: Tween<double>(begin: .8, end: 1).animate(
                          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                        child: FadeTransition(opacity: animation, child: child),
                      ),
                      child: Icon(done ? Icons.check_rounded : classDate != null ? (current ? Icons.auto_stories_rounded : Icons.star_rounded) : i == 6
                          ? Icons.forum_rounded : i == 0 ? Icons.church_rounded
                          : current ? Icons.auto_stories_rounded : Icons.star_rounded,
                          key: ValueKey('symbol-$week-$i-$done-$current'), size: 33,
                          color: done || current ? Colors.white : const Color(0xff8399af)),
                    ),
                  ),
                ),
              ),
            )),
          ),
        ),
        Padding(
          padding: compact ? const EdgeInsets.only(top: 86)
              : EdgeInsets.only(left: left ? point.dx + 49 : 0,
                  right: left ? 0 : width - point.dx + 49),
          child: SizedBox(
            width: double.infinity,
            height: compact ? null : 86,
            child: ExcludeSemantics(child: InkWell(
              borderRadius: BorderRadius.circular(14),
              enableFeedback: false,
              onTap: open,
              child: Column(mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: compact ? CrossAxisAlignment.center
                    : left ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                children: [
                  Text(today ? 'TODAY · ${dayLabel(week, i)}' : date,
                      maxLines: compact ? 2 : 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w900,
                          color: _dark ? const Color(0xffadd8ed) : today ? const Color(0xff0075b2) : const Color(0xff536779), fontSize: 13)),
                  if (compact)
                    Text(label, maxLines: 3, overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800,
                        fontSize: 15, color: done ? (_dark ? _green : const Color(0xff257d13)) : _ink))
                  else
                    Flexible(child: Text(label, maxLines: 3, overflow: TextOverflow.ellipsis,
                      textAlign: left ? TextAlign.left : TextAlign.right,
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15,
                        color: done ? (_dark ? _green : const Color(0xff257d13)) : _ink))),
                ]),
            )),
          ),
        ),
      ]),
    );
  }

  String _text(StudyVerse p) =>
      widget.texts.verseText(WwTranslation.kjv, widget.data, p.$1, p.$2);

  Widget _links(StudyVerse p) {
    final catalog = ScriptureConnectionCatalog(widget.data, widget.texts, WwTranslation.kjv);
    return ScriptureConnectionsBody(
      catalog: catalog,
      center: catalog.bible(p.$1, p.$2),
      onRead: (node) {
        final bible = node.bible;
        if (bible != null) {
          widget.open(context, bible);
        } else {
          openHistoricalConnectionVerse(context, node);
        }
      },
      onExplore: (node) {
        final bible = node.bible;
        if (bible != null) {
          setState(() => _trail.add(bible));
        } else {
          Navigator.push<Passage>(context, WwPageRoute(builder: (_) =>
            ConnectionExplorer.historical(
              data: widget.data, texts: widget.texts,
              translation: WwTranslation.kjv, historicalStart: node,
              onReadBible: (p) => widget.open(context, p),
            )));
        }
      },
    );
  }
}

class _TrailPainter extends CustomPainter {
  const _TrailPainter(this.points, this.done);

  final List<Offset> points;
  final List<bool> done;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    for (var i = 1; i < points.length; i++) {
      final a = points[i - 1];
      final b = points[i];
      final middle = (a.dy + b.dy) / 2;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, middle, b.dx, middle, b.dx, b.dy);
      paint.color = done[i - 1] ? const Color(0xffa1de70) : const Color(0xffe1e9f1);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_TrailPainter oldDelegate) =>
      !listEquals(points, oldDelegate.points) || !listEquals(done, oldDelegate.done);
}