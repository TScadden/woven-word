import 'package:flutter/material.dart';

import 'screens/daily_home.dart';


void main() {
  runApp(const WovenWordApp());
}

class WovenWordApp extends StatelessWidget {
  const WovenWordApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Come, Follow Me Study',
      debugShowCheckedModeBanner: false,
      theme: studyTheme(),
      home: const StudyLaunch(),
    );
  }
}
