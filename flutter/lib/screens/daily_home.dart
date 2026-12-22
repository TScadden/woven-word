import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/bible_data.dart';
import '../data/scripture_text.dart';
import '../data/user_data.dart';
import 'daily_reader.dart';
import 'notebook.dart';
import 'mastery_screen.dart';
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
        return PopScope<Object?>(canPop: false,
          child: Scaffold(body: Center(child: FilledButton(
            onPressed: () => setState(() => _future = _load()), child: const Text('Retry loading scriptures'),
          ))));
      }
      return snap.data ?? const PopScope<Object?>(canPop: false, child: StudySplash());
    },
  );
}

class StudySplash extends StatelessWidget {
  const StudySplash({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff172748),
    body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Image.asset('assets/app_icon.png', width: 164, height: 164,
          fit: BoxFit.contain, semanticLabel: 'Abide book'),
      const Text('Abide', style: TextStyle(color: Colors.white,
          fontWeight: FontWeight.w900, fontSize: 29)),
      const SizedBox(height: 8),
      const Text('DAILY STUDY', style: TextStyle(color: Color(0xffffdf92),
          letterSpacing: 3, fontWeight: FontWeight.w800)),
    ])),
  );
}

class DailyHome extends StatefulWidget {
  const DailyHome({super.key, required this.data, required this.texts, required this.store, required this.prefs, this.studyToday});
  final BibleData data;
  final ScriptureText texts;
  final UserDataStore store;
  final SharedPreferences prefs;
  final DateTime? studyToday;

  @override
  State<DailyHome> createState() => _DailyHomeState();
}

class _DailyHomeState extends State<DailyHome> {
  int tab = 0;
  final _tabHistory = <int>[];
  final _shelfKey = GlobalKey<ScriptureShelfState>();
  GlobalKey<StudyPathState> _studyKey = GlobalKey<StudyPathState>();
  String? _studyProfile;
  UserData get user => widget.store.data;

  void _selectTab(int next) {
    if (next == tab) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _tabHistory.add(tab);
      tab = next;
    });
  }

  // The host route owns root-tab back dispatch. Pushed routes and modal
  // surfaces pop first through the Navigator as usual. A hidden IndexedStack
  // child must not consume a back event meant for the visible tab.
  void _backAtRoot() {
    if (tab == 0 && (_studyKey.currentState?.handleInlineBack() ?? false)) return;
    if (tab == 1 && (_shelfKey.currentState?.handleInlineBack() ?? false)) return;
    if (_tabHistory.isEmpty) return; // Study launch root: never exit on a swipe.
    FocusScope.of(context).unfocus();
    setState(() => tab = _tabHistory.removeLast());
  }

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
  Widget build(BuildContext context) {
    // Preserve in-tab state while moving between tabs, but never reuse a
    // prior profile's StudyPath. The old implementation keyed it by profile.
    if (_studyProfile != user.activeProfileId) {
      _studyProfile = user.activeProfileId;
      _studyKey = GlobalKey<StudyPathState>();
    }
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backAtRoot();
      },
      child: Scaffold(
        body: IndexedStack(index: tab, children: [
          StudyPath(key: _studyKey, data: widget.data, texts: widget.texts,
              profileId: user.activeProfileId, read: _read, shellManagedBack: true,
              today: widget.studyToday),
          ScriptureShelf(key: _shelfKey, data: widget.data, texts: widget.texts, read: _read, explore: _links),
          MasteryScreen(key: ValueKey('mastery-${user.activeProfileId}'), data: widget.data,
              texts: widget.texts, prefs: widget.prefs, profileId: user.activeProfileId),
          StudyNotebook(key: ValueKey('profile-${user.activeProfileId}'), bible: widget.data,
              store: widget.store, prefs: widget.prefs, onProfiles: _profiles),
        ]),
        bottomNavigationBar: NavigationBar(
          backgroundColor: Theme.of(context).colorScheme.surface,
          height: 70, selectedIndex: tab, onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.route_rounded), label: 'Study'),
            NavigationDestination(icon: Icon(Icons.auto_stories_rounded), label: 'Scriptures'),
            NavigationDestination(icon: Icon(Icons.school_rounded), label: 'Mastery'),
            NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
