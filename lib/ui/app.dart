import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../data/focus_repository.dart';
import '../models/session.dart';
import 'home_screen.dart';

class App extends StatelessWidget {
  const App({super.key, required this.repo, this.recovered});

  final FocusRepository repo;

  final Session? recovered;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Focus Timer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF9BE15D),
        scaffoldBackgroundColor: const Color(0xFF141414),
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        AppFlowyEditorLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ko'), Locale('en')],
      home: HomeScreen(repo: repo, recovered: recovered),
    );
  }
}
