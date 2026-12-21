import 'dart:async';

import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/bible_data.dart';
import '../data/come_follow_me.dart';
import '../data/scripture_text.dart';

typedef StudyVerse = (int, int);

const _ink = Color(0xff283745);
const _green = Color(0xff58bd19);
const _blue = Color(0xff119ce5);
const _border = Color(0xffe0e6ea);

class StudyPath extends StatefulWidget {
  const StudyPath({super.key, required this.data, required this.texts, required this.profileId, this.today, this.read, this.initialLink});

  final String profileId;
  final Future<void> Function(int, int, int?)? read;
  final StudyVerse? initialLink;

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
  State<StudyPath> createState() => _StudyPathState();
}

class _StudyPathState extends State<StudyPath> {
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
    if (widget.initialLink != null) _trail.add(widget.initialLink!);
    _load();
    _scheduleRefresh();
  }

  void _scheduleRefresh() {
    if (widget.today != null) return;
    final date = _now;
    final tomorrow = DateTime(date.year, date.month, date.day + 1);
    _midnight = Timer(tomorrow.difference(date), () {
      if (!mounted) return;
      final previous = weekAt(date);
      if (_week == previous && _today >= 0 && _day <= date.weekday % 7) {
        _go(_today);
      } else {
        setState(() {});
      }
      _scheduleRefresh();
    });
  }

  @override
  void dispose() {
    _midnight?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacy = prefs.getStringList('cfm.slots.v1.${widget.profileId}') ?? const <String>[];
      _previousDays.addAll(legacy.map((e) => int.tryParse(e.split(':').last)).whereType<int>());
      final saved = prefs.getStringList(_key) ?? const <String>[];
      if (!mounted) return;
      setState(() {
        _prefs = prefs;
        for (final entry in saved) {
          final parts = entry.split(':');
          final day = int.tryParse(parts.last);
          if (parts.length == 2 && day != null) _slots[parts.first] = day;
        }
      });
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
    if (!ok) _warn();
  }

  Future<void> _open(String url) async {
    try {
      if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Keep the address accessible when no browser is installed.
    }
    if (!mounted) return;
    await showDialog<void>(context: context, builder: (_) => AlertDialog(
      title: const Text('Open this address in your browser'),
      content: SelectableText(url),
    ));
  }

  void _move(int delta) {
    final position = _week * 7 + _day + delta;
    if (position < 0 || position >= lessons.length * 7) return;
    _go(position ~/ 7, position % 7);
  }

  void _go(int index, [int? day]) => setState(() {
    _week = index;
    _day = day ?? (index == _today ? _now.weekday % 7 : 0);
    _jump++;
  });

  Future<void> _browse(int year) async {
    final start = year == 2026 ? 0 : 52;
    final value = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => Theme(data: ThemeData.light(), child: FractionallySizedBox(
        heightFactor: 0.78,
        child: Column(children: [
          Text('$year · ${year == 2026 ? 'Old' : 'New'} Testament',
              style: const TextStyle(color: _ink, fontWeight: FontWeight.w900, fontSize: 20)),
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

  Widget _button(String label, VoidCallback action, Color color) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: color, foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w900, letterSpacing: 1, fontSize: 16),
      ),
      onPressed: action,
      child: Text(label, style: const TextStyle(fontFamily: 'Roboto')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reading = _trail.isNotEmpty;
    return Theme(
      data: ThemeData.light(useMaterial3: true),
      child: PopScope<StudyVerse>(
        canPop: !reading || (widget.initialLink != null && _trail.length == 1),
        onPopInvokedWithResult: (popped, result) {
          if (!popped && _trail.isNotEmpty) _back();
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            automaticallyImplyLeading: false,
            leading: reading || widget.read == null
                ? IconButton(onPressed: _back, icon: const Icon(Icons.arrow_back_rounded))
                : const Icon(Icons.auto_stories_rounded, color: Color(0xff137648)),
            title: Text(reading ? 'Connections' : 'Come, Follow Me',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 21, color: _ink)),
            actions: [
              if (!reading && _today >= 0)
                IconButton(tooltip: 'This week', onPressed: () => _go(_today),
                    icon: const Icon(Icons.today_rounded, color: _blue)),
            ],
          ),
          body: SafeArea(child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(children: [
              Expanded(child: reading ? _links(_trail.last) : _path()),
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
          itemCount: lessons.length - _week,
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
    final history = {..._previousDays, ..._slots.values};
    final streak = dailyStreak(history, _now);
    final earned = history.contains(studyDay(_now));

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
        Row(children: [
          for (final y in [2026, 2027])
            Expanded(child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  backgroundColor: y == year ? const Color(0xffdff4ff) : const Color(0xfff2f5f7),
                  foregroundColor: y == year ? const Color(0xff006ca6) : _ink,
                ),
                onPressed: () => y == year ? _browse(y) : _go(y == 2026 ? 0 : 52),
                child: Text('$y · ${y == 2026 ? 'Old' : 'New'} Testament',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.w800, fontSize: 13)),
              ),
            )),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(tooltip: 'Previous day', onPressed: week == 0 && _day == 0 ? null : () => _move(-1),
              icon: const Icon(Icons.chevron_left_rounded)),
          Expanded(child: TextButton(
            onPressed: () => _browse(year),
            child: Text('${dayNames[_day]} · ${dayLabel(week, _day)}', textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Roboto', color: _ink, fontSize: 17,
                    fontWeight: FontWeight.w900)),
          )),
          IconButton(tooltip: 'Next day', onPressed: week == lessons.length - 1 && _day == 6 ? null : () => _move(1),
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
        Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 12, 12),
          decoration: BoxDecoration(color: const Color(0xff238349),
              borderRadius: BorderRadius.circular(21)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${week == _today ? 'THIS WEEK  ·  ' : ''}${old ? 'OLD' : 'NEW'} TESTAMENT · ${week % 52 + 1}',
                style: const TextStyle(color: Colors.white, fontSize: 12,
                    letterSpacing: 1.3, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(lesson.title, style: const TextStyle(color: Colors.white,
                fontSize: 23, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: LinearProgressIndicator(value: count / 52, minHeight: 7,
                  borderRadius: BorderRadius.circular(5), color: Colors.white,
                  backgroundColor: Colors.white30)),
              const SizedBox(width: 12),
              Text('$count / 52 weeks', style: const TextStyle(color: Colors.white)),
            ]),
          ]),
        ),
        if (week == _week) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(color: const Color(0xfffff3de),
              borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            const Icon(Icons.local_fire_department_rounded, color: Color(0xffe56a05), size: 30),
            const SizedBox(width: 8),
            Expanded(child: Text('$streak-day streak',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: _ink))),
            Text(earned ? 'Today complete' : 'Finish a day',
                style: const TextStyle(color: Color(0xff904109), fontWeight: FontWeight.w700)),
          ]),
        ),
        ],
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _heading('Daily study')),
          Text('${_completed(week)} / 7',
              style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xff238349))),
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
          Material(
            color: const Color(0xffe4f6ff),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => setState(() => _trail.add(focus)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${data.refName(focus.$1, focus.$2)} · KJV',
                      style: const TextStyle(color: Color(0xff006ca6), fontWeight: FontWeight.w900, fontSize: 17)),
                  const SizedBox(height: 6),
                  Text(_text(focus), maxLines: 4, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _ink, fontSize: 16, height: 1.36)),
                  const SizedBox(height: 10),
                  Text('${related.length} linked verses  →', style: const TextStyle(
                      color: Color(0xff006ca6), fontWeight: FontWeight.w900)),
                ]),
              ),
            ),
          ),
          for (final row in related.take(2))
            ListTile(
              contentPadding: const EdgeInsets.only(left: 4),
              leading: const Icon(Icons.link_rounded, color: Color(0xff0875a8)),
              title: Text(data.refName(row[0], row[1]),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: _ink)),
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
          const Text('Week complete', style: TextStyle(color: Color(0xff238349),
              fontSize: 18, fontWeight: FontWeight.bold)),
        if (week + 1 < lessons.length)
          const Divider(height: 20, color: _border),
      ]),
    );
  }

  Widget _heading(String title) => Text(title, style: const TextStyle(
      color: _ink, fontSize: 19, fontWeight: FontWeight.w900));

  String _noteKey(int week) => 'cfm.discussion.$week.${widget.profileId}';
  String _note(int week) => _prefs?.getString(_noteKey(week)) ?? '';

  Future<void> _writeNote(int week) async {
    var draft = _note(week);
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => Theme(
        data: ThemeData.light(),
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

  Widget _discussion(int week) => Material(
    color: const Color(0xffedf5ff),
    borderRadius: BorderRadius.circular(16),
    child: ListTile(
      leading: const Icon(Icons.forum_rounded, color: Color(0xff0875a8)),
      title: Text('Discuss ${dayLabel(week, 7)} · ${lessons[week].title}',
          style: const TextStyle(color: _ink, fontWeight: FontWeight.bold)),
      subtitle: Text(_note(week).isEmpty ? 'Review last week’s lesson' : _note(week),
          maxLines: 3, overflow: TextOverflow.ellipsis),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _stop(week, 6, const []),
    ),
  );

  static const _tasks = [
    'Read the introduction in the official lesson. What do you hope to learn this week?',
    'What does this passage teach you about Jesus Christ?',
    'Choose one phrase and explain it in your own words.',
    'Follow a cross-reference. What does the second passage add?',
    'Try one of the study ideas in the official lesson.',
    'What could you do differently because of this lesson?',
    'Review the official lesson. Choose a verse to share and prepare a thought or question for church.',
  ];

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
    final focus = parts.where((p) => p.chapter != null).firstOrNull;
    final result = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: Colors.white,
      builder: (sheet) => Theme(
        data: ThemeData.light(),
        child: SafeArea(child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: _heading('${dayNames[i]} · ${dayLabel(week, i)}')),
              IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(sheet),
                  icon: const Icon(Icons.close_rounded)),
            ]),
            if (i == 0 && week > 0) ...[
              Text('At church · ${lessons[week - 1].title}', style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Color(0xff0875a8))),
              if (_note(week - 1).isNotEmpty) Text(_note(week - 1)),
              TextButton(onPressed: () => Navigator.pop(sheet, 'previous'),
                  child: const Text('Review last week')),
              const Divider(),
            ],
            Text('${i == 0 ? 'Start this week · ' : ''}${lessons[week].title}',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: _ink)),
            const SizedBox(height: 10),
            Text(_tasks[i], style: const TextStyle(fontSize: 16, height: 1.4, color: _ink)),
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
              Text(_text((focus.chapter!, focus.first)), style: const TextStyle(color: _ink, fontSize: 17, height: 1.4)),
              TextButton(onPressed: () => Navigator.pop(sheet, 'links'),
                  child: const Text('Explore connections')),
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
    return LayoutBuilder(builder: (context, bounds) {
      final width = bounds.maxWidth;
      final textSize = MediaQuery.textScalerOf(context).scale(15);
      final compact = width < 310 || textSize > 19;
      final stride = compact ? 120 + textSize * 4 : 94.0;
      final points = [
        for (var i = start; i < stops.length; i++)
          Offset(width * (compact ? [0.36, 0.59, 0.64, 0.41][i % 4]
              : [0.46, 0.25, 0.31, 0.57, 0.74, 0.64, 0.41, 0.23][i % 8]),
              47 + (i - start) * stride),
      ];
      return SizedBox(
        height: (stops.length - start) * stride,
        child: CustomPaint(
          painter: _TrailPainter(points, [
            for (var i = start; i < stops.length; i++) _slots.containsKey('$week/$i'),
          ]),
          child: Stack(children: [
            for (var i = start; i < stops.length; i++)
              _node(week, i, stops[i], points[i - start], width, compact, i == next),
          ]),
        ),
      );
    });
  }

  Widget _node(int week, int i, List<ReadingPart> stop, Offset point,
      double width, bool compact, bool current) {
    final label = _summary(i, stop);
    final today = week == _today && i == _now.weekday % 7;
    final date = '${dayNames[i].substring(0, 3)} · ${dayLabel(week, i)}';
    final done = _slots.containsKey('$week/$i');
    final left = point.dx < width / 2;
    final color = done ? const Color(0xff53bd21) : current ? _blue : const Color(0xffe1e9f1);
    final shadow = done ? const Color(0xff329112) : current
        ? const Color(0xff0476bb) : const Color(0xffb8c7d6);
    final state = done ? 'Completed' : current ? 'Up next' : 'Reading ${i + 1}';
    void open() => _stop(week, i, stop);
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
                    child: Icon(done ? Icons.check_rounded : i == 6
                        ? Icons.forum_rounded : i == 0 ? Icons.church_rounded
                        : current ? Icons.auto_stories_rounded : Icons.star_rounded, size: 33,
                        color: done || current ? Colors.white : const Color(0xff8399af)),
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
              onTap: open,
              child: Column(mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: compact ? CrossAxisAlignment.center
                    : left ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                children: [
                  Text(today ? 'TODAY · ${dayLabel(week, i)}' : date,
                      style: TextStyle(fontWeight: FontWeight.w900,
                          color: today ? const Color(0xff0075b2) : const Color(0xff536779), fontSize: 13)),
                  Text(label, textAlign: compact ? TextAlign.center : left ? TextAlign.left : TextAlign.right,
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15,
                          color: done ? const Color(0xff257d13) : _ink)),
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
    final data = widget.data;
    final links = data.verseConnections(p.$1, p.$2);
    return ListView.builder(
      key: ValueKey(p),
      padding: const EdgeInsets.all(16),
      itemCount: links.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: const Color(0xffe3f6ff),
                  border: Border.all(color: _blue, width: 2),
                  borderRadius: BorderRadius.circular(22)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${data.refName(p.$1, p.$2)} · KJV', style: const TextStyle(
                    fontSize: 23, color: Color(0xff0078bd), fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                Text(_text(p), style: const TextStyle(fontSize: 19, height: 1.42,
                    color: _ink, fontWeight: FontWeight.w600)),
              ]),
            ),
            const SizedBox(height: 22),
            Text('${links.length} linked verses', style: const TextStyle(
                fontSize: 21, color: _ink, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
          ]);
        }
        final row = links[i - 1];
        final target = (row[0], row[1]);
        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _border, width: 2),
              boxShadow: const [BoxShadow(color: _border, offset: Offset(0, 3))]),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            leading: Icon(Icons.link_rounded, size: 30, color: i.isOdd ? _blue : _green),
            title: Text(data.refName(target.$1, target.$2),
                style: const TextStyle(color: _ink, fontWeight: FontWeight.w900, fontSize: 18)),
            subtitle: Text(_text(target), maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => setState(() => _trail.add(target)),
            ),
          ),
        );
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
  bool shouldRepaint(_TrailPainter oldDelegate) => true;
}
