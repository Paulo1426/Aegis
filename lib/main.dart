import 'package:flutter/material.dart';

import 'screens/home_menu_screen.dart';
import 'theme/palais_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aegis',
      debugShowCheckedModeBanner: false,
      theme: PalaisTheme.light,
      home: const HomeMenuScreen(),
    );
  }
}
