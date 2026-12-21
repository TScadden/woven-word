import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/bible_data.dart';
import '../data/scripture_text.dart';
import '../data/user_data.dart';
import 'daily_reader.dart';
import 'notebook.dart';
import 'study_path.dart';
import 'study_settings.dart';

const studyGreen = Color(0xff137648);

ThemeData studyTheme({bool dark = false}) => dark ? ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: studyGreen, brightness: Brightness.dark, surface: const Color(0xff111d24), primary: const Color(0xff89dfa8)), scaffoldBackgroundColor: const Color(0xff111d24)) : ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: studyGreen, primary: studyGreen,
      surface: Colors.white, secondaryContainer: const Color(0xffd5f5df)),
  scaffoldBackgroundColor: Colors.white,
  appBarTheme: const AppBarTheme(backgroundColor: Colors.white,
      foregroundColor: Color(0xff203c34), surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(fontFamily: 'Roboto', color: Color(0xff203c34), fontSize: 21, fontWeight: FontWeight.w900)),
  inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: const Color(0xfff0f6f2),
      border: OutlineInputBorder(borderSide: BorderSide.none, borderRadius: BorderRadius.circular(16))),
);

class StudyLaunch extends StatefulWidget {
  const StudyLaunch({super.key});
  @override
  State<StudyLaunch> createState() => _StudyLaunchState();
}

class _StudyLaunchState extends State<StudyLaunch> {
  Future<DailyHome> _load() async {
    final input = await (BibleData.load(), ScriptureText.load(), SharedPreferences.getInstance()).wait;
    darkStudy.value = input.$3.getBool("study.dark") ?? true;
    final store = await UserDataStore.load(input.$3);
    return DailyHome(data: input.$1, texts: input.$2, store: store, prefs: input.$3);
  }

  late Future<DailyHome> _future = _load();

  @override
  Widget build(BuildContext context) => FutureBuilder<DailyHome>(
    future: _future,
    builder: (context, snap) {
      if (snap.hasError) {
        return Scaffold(body: Center(child: FilledButton(
          onPressed: () => setState(() => _future = _load()), child: const Text('Retry loading scriptures'),
        )));
      }
      return snap.data ?? const StudySplash();
    },
  );
}

class StudySplash extends StatelessWidget {
  const StudySplash({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: studyGreen,
    body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      CustomPaint(size: Size.square(164), painter: _BookMark()),
      Text('Come, Follow Me', style: TextStyle(color: Colors.white,
          fontWeight: FontWeight.w900, fontSize: 29)),
      SizedBox(height: 8),
      Text('DAILY STUDY', style: TextStyle(color: Color(0xffffdf92),
          letterSpacing: 3, fontWeight: FontWeight.w800)),
    ])),
  );
}

class _BookMark extends CustomPainter {
  const _BookMark();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 108);
    void draw(Path path, int color) => canvas.drawPath(path..close(), Paint()..color = Color(color));
    draw(Path()..moveTo(54,22)..lineTo(57,31)..lineTo(66,34)..lineTo(57,37)
        ..lineTo(54,46)..lineTo(51,37)..lineTo(42,34)..lineTo(51,31), 0xffffd162);
    for (var side = 0; side < 2; side++) {
      canvas.save();
      if (side == 1) {
        canvas.translate(108, 0);
        canvas.scale(-1, 1);
      }
      draw(Path()..moveTo(27,45)..quadraticBezierTo(39,42,52,50)..lineTo(52,80)
          ..quadraticBezierTo(40,73,27,75), 0xff86deb4);
      draw(Path()..moveTo(24,49)..quadraticBezierTo(39,48,52,55)..lineTo(52,84)
          ..quadraticBezierTo(39,77,24,78), 0xffffffff);
      canvas.restore();
    }
    draw(Path()..moveTo(66,52)..lineTo(73,50)..lineTo(73,69)..lineTo(69,66)..lineTo(66,70), 0xffffc653);
  }
  @override
  bool shouldRepaint(_BookMark oldDelegate) => false;
}

class DailyHome extends StatefulWidget {
  const DailyHome({super.key, required this.data, required this.texts, required this.store, required this.prefs});
  final BibleData data;
  final ScriptureText texts;
  final UserDataStore store;
  final SharedPreferences prefs;

  @override
  State<DailyHome> createState() => _DailyHomeState();
}

class _DailyHomeState extends State<DailyHome> {
  int tab = 0;
  UserData get user => widget.store.data;

  Future<void> _read(int ch, int verse, int? last) async {
    await Navigator.push<void>(context, MaterialPageRoute(builder: (_) => DailyReader(
      data: widget.data, texts: widget.texts, store: widget.store,
      chapter: ch, first: verse, last: last, links: _links,
    )));
    if (mounted) setState(() {});
  }

  void _links(int ch, int v) {
    Navigator.push<StudyVerse>(context, MaterialPageRoute(builder: (_) => StudyPath(
      data: widget.data, texts: widget.texts, profileId: user.activeProfileId,
      read: _read, initialLink: (ch, v),
    )));
  }

  Future<void> _profiles() async {
    final choice = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true, showDragHandle: true,
      builder: (sheet) => SafeArea(child: SingleChildScrollView(child: Column(children: [
        for (final id in user.profileIds)
          ListTile(title: Text(user.profileName(id)), leading: const Icon(Icons.person_outline),
              trailing: user.activeProfileId == id ? const Icon(Icons.check, color: studyGreen) : null,
              onTap: () => Navigator.pop(sheet, id)),
        ListTile(leading: const Icon(Icons.edit_outlined), title: const Text('Rename profile'),
            onTap: () => Navigator.pop(sheet, '#rename')),
        ListTile(leading: const Icon(Icons.person_add_alt), title: const Text('Create profile'),
            onTap: () => Navigator.pop(sheet, '#create')),
        const Padding(padding: EdgeInsets.all(18), child: Text(
          'Independent study companion. Profiles are stored on this device and anyone using this app can switch between them.')),
      ]))),
    );
    if (!mounted || choice == null) return;
    if (choice == '#rename' || choice == '#create') {
      var name = choice == '#create' ? '' : user.profileName(user.activeProfileId);
      final accepted = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Profile name'),
        content: TextFormField(initialValue: name, autofocus: true, maxLength: 40, onChanged: (v) => name = v),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ));
      if (!mounted || accepted != true || name.trim().isEmpty) return;
      if (choice == '#create') {
        user.createProfile(name);
      } else {
        user.renameProfile(user.activeProfileId, name);
      }
    } else {
      user.setActiveProfile(choice);
    }
    setState(() {});
    try {
      await widget.store.save();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile could not be saved.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: tab, children: [
      StudyPath(key: ValueKey(user.activeProfileId), data: widget.data, texts: widget.texts,
          profileId: user.activeProfileId, read: _read),
      ScriptureShelf(data: widget.data, texts: widget.texts, read: _read),
      StudyNotebook(key: ValueKey('profile-${user.activeProfileId}'), bible: widget.data,
          store: widget.store, prefs: widget.prefs, onProfiles: _profiles),
    ]),
    bottomNavigationBar: NavigationBar(
      backgroundColor: Theme.of(context).colorScheme.surface,
      height: 70, selectedIndex: tab, onDestinationSelected: (i) => setState(() => tab = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.route_rounded), label: 'Study'),
        NavigationDestination(icon: Icon(Icons.auto_stories_rounded), label: 'Scriptures'),
        NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
      ],
    ),
  );
}
