import 'package:focus_timer/data/focus_repository.dart';
import 'package:focus_timer/models/goal.dart';
import 'package:focus_timer/models/session.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<FocusRepository> openTestRepo() {
  sqfliteFfiInit();
  return FocusRepository.open(
    factory: databaseFactoryFfiNoIsolate,
    path: inMemoryDatabasePath,
  );
}

Goal testGoal({String name = '회계사', int goalHours = 1500}) => Goal(
  name: name,
  startDate: DateTime(2024, 9, 27, 23),
  goalHours: goalHours,
  color: 0xFF9BE15D,
  icon: 'check',
  createdAt: DateTime(2024, 9, 27, 23),
);

class FakeRepo implements FocusRepository {
  final saved = <Session>[];

  final active = <Session>[];

  @override
  Future<void> saveActiveSession(Session session) async => active.add(session);

  @override
  Future<Session?> endActiveSession(Session? session) async {
    if (session != null) saved.add(session);
    return session;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
