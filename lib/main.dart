import 'package:flutter/material.dart';

import 'theme.dart';
import 'welcome_screen.dart';

void main() {
  runApp(const TrinzApp());
}

class TrinzApp extends StatelessWidget {
  const TrinzApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Trinz Currency',
      debugShowCheckedModeBanner: false,
      theme: buildTrinzTheme(),
      home: const WelcomeScreen(),
    );
  }
}