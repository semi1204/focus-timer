import 'package:flutter/material.dart';

import 'data/focus_repository.dart';
import 'logic/focus_timer.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await FocusRepository.open();
  final recovered = await recoverInterruptedSession(repo);
  runApp(App(repo: repo, recovered: recovered));
}
