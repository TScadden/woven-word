import 'package:flutter/material.dart';

import 'screens/daily_home.dart';


import 'screens/study_settings.dart';

void main() {
  runApp(const WovenWordApp());
}

class WovenWordApp extends StatelessWidget {
  const WovenWordApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(valueListenable: darkStudy, builder: (_, dark, child) => MaterialApp(
      title: 'Come, Follow Me Study',
      debugShowCheckedModeBanner: false,
      theme: studyTheme(dark: dark),
      home: const StudyLaunch(),
    ));
  }
}
