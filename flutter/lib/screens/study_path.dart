import 'package:flutter/material.dart';

import '../data/bible_data.dart';
import '../data/scripture_text.dart';

typedef StudyVerse = (int, int);

const _ink = Color(0xff283745);
const _green = Color(0xff58bd19);
const _blue = Color(0xff119ce5);
const _border = Color(0xffe0e6ea);

class StudyPath extends StatefulWidget {
  const StudyPath({super.key, required this.data, required this.texts});

  final BibleData data;
  final ScriptureText texts;

  @override
  State<StudyPath> createState() => _StudyPathState();
}

class _StudyPathState extends State<StudyPath> {
  static const _lessons = [
    ('John 3', 16, 'God’s love', Icons.favorite_rounded),
    ('Luke 2', 11, 'The birth of Jesus', Icons.star_rounded),
    ('Matthew 3', 16, 'Baptism', Icons.water_drop_rounded),
    ('Matthew 5', 14, 'A light to the world', Icons.wb_sunny_rounded),
    ('John 11', 25, 'The resurrection', Icons.eco_rounded),
  ];

  final _seen = <int>{};
  final _trail = <StudyVerse>[];
  int _step = 0;

  void _start(int i) {
    final item = _lessons[i];
    setState(() {
      _step = (i + 1) % _lessons.length;
      _seen.add(i);
      _trail.add((widget.data.parseSearch(item.$1)!, item.$2));
    });
  }

  void _back() {
    if (_trail.isEmpty) {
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
        canPop: !reading,
        onPopInvokedWithResult: (popped, result) {
          if (!popped && _trail.isNotEmpty) _back();
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(onPressed: _back, icon: const Icon(Icons.arrow_back_rounded)),
            title: Text(reading ? 'Connections' : 'Woven Word',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 24,
                    color: reading ? _ink : const Color(0xff379613))),
            actions: [
              const Icon(Icons.auto_stories_rounded, color: _blue),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text('${_seen.length} / ${_lessons.length}',
                    style: const TextStyle(color: _ink, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          body: SafeArea(child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(children: [
              Expanded(child: reading ? _links(_trail.last) : _path()),
              Padding(
                padding: const EdgeInsets.all(16),
                child: reading
                    ? _button('READ IN CHAPTER', () => Navigator.pop(context, _trail.last), _blue)
                    : _button(_seen.isEmpty ? 'START STUDY' : 'CONTINUE',
                        () => _start(_step), _green),
              ),
            ]),
          ))),
        ),
      ),
    );
  }

  Widget _path() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: const Color(0xff42a514),
            borderRadius: BorderRadius.circular(22)),
        child: const Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('STUDY PATH', style: TextStyle(color: Colors.white, letterSpacing: 1.6,
                fontSize: 13, fontWeight: FontWeight.w800)),
            SizedBox(height: 6),
            Text('The life of Jesus', style: TextStyle(color: Colors.white,
                fontWeight: FontWeight.w900, fontSize: 24)),
          ])),
          Icon(Icons.menu_book_rounded, color: Colors.white, size: 42),
        ]),
      ),
      const SizedBox(height: 24),
      for (var i = 0; i < _lessons.length; i++) _node(i),
    ],
  );

  Widget _node(int i) {
    final (chapter, verse, title, icon) = _lessons[i];
    final color = _seen.contains(i) ? _green : i == _step ? _blue : const Color(0xff8599ab);
    return Padding(
      padding: EdgeInsets.only(left: [4.0, 42.0, 66.0, 42.0, 4.0][i], bottom: 26),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _start(i),
        child: Row(children: [
          Container(
            height: 72, width: 76,
            decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(36),
              boxShadow: [BoxShadow(color: Color.alphaBlend(Colors.black26, color),
                  offset: const Offset(0, 6))],
            ),
            child: Icon(_seen.contains(i) ? Icons.check_rounded : icon,
                size: 36, color: Colors.white),
          ),
          const SizedBox(width: 18),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$chapter:$verse', style: TextStyle(color: i == _step ? const Color(0xff0078bd) : _ink, fontSize: 16,
                fontWeight: FontWeight.w900)),
            Text(title, style: const TextStyle(color: _ink, fontWeight: FontWeight.w700,
                fontSize: 16)),
          ])),
        ]),
      ),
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
