import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_timer/data/focus_repository.dart';
import 'package:focus_timer/models/goal.dart';
import 'package:focus_timer/models/note.dart';
import 'package:focus_timer/models/session.dart';
import 'package:focus_timer/models/subject.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers.dart';

void main() {
  late FocusRepository repo;

  setUp(() async => repo = await openTestRepo());
  tearDown(() => repo.close());

  Session session(int subjectId, int hour, int hours) => Session(
    subjectId: subjectId,
    startedAt: DateTime(2024, 9, 28, hour),
    endedAt: DateTime(2024, 9, 28, hour + hours),
    source: SessionSource.manual,
  );

  test('goal round trip, default hours, update', () async {
    final goal = await repo.addGoal(testGoal(goalHours: 10000));
    expect(goal.id, isNotNull);

    var goals = await repo.goals();
    expect(goals.single.name, '회계사');
    expect(goals.single.goalHours, 10000);
    expect(goals.single.endDate, isNull);

    await repo.updateGoal(Goal(
      id: goal.id,
      name: 'CPA',
      startDate: goal.startDate,
      goalHours: 2000,
      color: goal.color,
      icon: goal.icon,
      createdAt: goal.createdAt,
    ));
    goals = await repo.goals();
    expect(goals.single.name, 'CPA');
    expect(goals.single.goalHours, 2000);
  });

  test('subject totals roll up to the goal total', () async {
    final goal = await repo.addGoal(testGoal());
    final fin = await repo.addSubject(
      Subject(goalId: goal.id!, name: '재무회계', createdAt: DateTime(2024, 9, 28)),
    );
    final tax = await repo.addSubject(
      Subject(goalId: goal.id!, name: '세법', createdAt: DateTime(2024, 9, 28)),
    );
    final empty = await repo.addSubject(
      Subject(goalId: goal.id!, name: '원가', createdAt: DateTime(2024, 9, 28)),
    );
    await repo.addSession(session(fin.id!, 9, 2));
    await repo.addSession(session(fin.id!, 13, 1));
    final taxSession = await repo.addSession(session(tax.id!, 15, 3));

    expect(await repo.totalDuration(goal.id!), const Duration(hours: 6));
    expect(await repo.subjectTotals(goal.id!), {
      fin.id!: const Duration(hours: 3),
      tax.id!: const Duration(hours: 3),
      empty.id!: Duration.zero,
    });
    final sessions = await repo.sessionsForGoal(goal.id!);
    expect(sessions.map((s) => s.startedAt.hour), [15, 13, 9]);

    await repo.deleteSession(taxSession.id!);
    expect(await repo.totalDuration(goal.id!), const Duration(hours: 3));
  });

  test('goals do not share time', () async {
    final a = await repo.addGoal(testGoal(name: 'A'));
    final b = await repo.addGoal(testGoal(name: 'B'));
    final sa = await repo.addSubject(Subject(goalId: a.id!, name: 'x', createdAt: DateTime(2024)));
    await repo.addSession(session(sa.id!, 9, 2));

    expect(await repo.totalDuration(a.id!), const Duration(hours: 2));
    expect(await repo.totalDuration(b.id!), Duration.zero);
  });

  test('deleting a goal cascades to subjects, sessions and notes', () async {
    final goal = await repo.addGoal(testGoal());
    final sub = await repo.addSubject(Subject(goalId: goal.id!, name: 'x', createdAt: DateTime(2024)));
    await repo.addSession(session(sub.id!, 9, 1));
    await repo.addNote(Note(goalId: goal.id!, createdAt: DateTime(2024), content: 'n'));

    await repo.deleteGoal(goal.id!);

    expect(await repo.goals(), isEmpty);
    expect(await repo.subjects(goal.id!), isEmpty);
    expect(await repo.sessionsForGoal(goal.id!), isEmpty);
    expect(await repo.notes(goal.id!), isEmpty);
  });

  test('notes CRUD', () async {
    final goal = await repo.addGoal(testGoal());
    final note = await repo.addNote(Note(goalId: goal.id!, createdAt: DateTime(2024), content: 'a'));
    await repo.updateNote(Note(id: note.id, goalId: goal.id!, createdAt: note.createdAt, content: 'b'));
    expect((await repo.notes(goal.id!)).single.content, 'b');
    await repo.deleteNote(note.id!);
    expect(await repo.notes(goal.id!), isEmpty);
  });

  test('daily notes: one per subject per day, upsert and delete', () async {
    final goal = await repo.addGoal(testGoal());
    final sub = await repo.addSubject(Subject(goalId: goal.id!, name: 'x', createdAt: DateTime(2024)));
    final day = DateTime(2024, 9, 28, 15, 30);

    expect(await repo.dailyNote(sub.id!, day), isNull);
    await repo.saveDailyNote(sub.id!, day, 'a');
    await repo.saveDailyNote(sub.id!, DateTime(2024, 9, 28), 'b'); // same day
    await repo.saveDailyNote(sub.id!, DateTime(2024, 9, 29), 'c');

    expect(await repo.dailyNote(sub.id!, day), 'b');
    expect(await repo.dailyNote(sub.id!, DateTime(2024, 9, 29)), 'c');

    await repo.deleteDailyNote(sub.id!, day);
    expect(await repo.dailyNote(sub.id!, day), isNull);
  });

  test('task totals sum sessions per task within the subject', () async {
    final goal = await repo.addGoal(testGoal());
    final sub = await repo.addSubject(Subject(goalId: goal.id!, name: 'x', createdAt: DateTime(2024)));
    Session taskSession(int hour, int hours, String? taskId) => Session(
      subjectId: sub.id!,
      startedAt: DateTime(2024, 9, 28, hour),
      endedAt: DateTime(2024, 9, 28, hour + hours),
      source: SessionSource.timer,
      taskId: taskId,
    );
    await repo.addSession(taskSession(9, 1, 't1'));
    await repo.addSession(taskSession(11, 2, 't1'));
    await repo.addSession(taskSession(14, 1, 't2'));
    await repo.addSession(taskSession(16, 1, null));

    expect(await repo.taskTotals(sub.id!), {
      't1': const Duration(hours: 3),
      't2': const Duration(hours: 1),
    });
    expect(await repo.totalDuration(goal.id!), const Duration(hours: 5));
  });

  test('upgrading a v1 database keeps data and adds task support', () async {
    sqfliteFfiInit();
    final dir = await Directory.systemTemp.createTemp('focus_timer_test');
    final path = p.join(dir.path, 'v1.db');
    final factory = databaseFactoryFfiNoIsolate;

    final v1 = await factory.openDatabase(path, options: OpenDatabaseOptions(
      version: 1,
      onCreate: (db, _) async {
        await db.execute('CREATE TABLE goals (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, start_date INTEGER NOT NULL, end_date INTEGER, goal_hours INTEGER NOT NULL, color INTEGER NOT NULL, icon TEXT NOT NULL, created_at INTEGER NOT NULL)');
        await db.execute('CREATE TABLE subjects (id INTEGER PRIMARY KEY AUTOINCREMENT, goal_id INTEGER NOT NULL REFERENCES goals(id) ON DELETE CASCADE, name TEXT NOT NULL, created_at INTEGER NOT NULL)');
        await db.execute('CREATE TABLE sessions (id INTEGER PRIMARY KEY AUTOINCREMENT, subject_id INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE, started_at INTEGER NOT NULL, ended_at INTEGER NOT NULL, source TEXT NOT NULL)');
        await db.execute('CREATE TABLE notes (id INTEGER PRIMARY KEY AUTOINCREMENT, goal_id INTEGER NOT NULL REFERENCES goals(id) ON DELETE CASCADE, created_at INTEGER NOT NULL, content TEXT NOT NULL)');
      },
    ));
    await v1.insert('goals', {'name': 'CPA', 'start_date': 0, 'goal_hours': 1500, 'color': 0, 'icon': 'check', 'created_at': 0});
    await v1.insert('subjects', {'goal_id': 1, 'name': 'Tax', 'created_at': 0});
    await v1.insert('sessions', {'subject_id': 1, 'started_at': 0, 'ended_at': 9000000, 'source': 'manual'});
    await v1.close();

    final upgraded = await FocusRepository.open(factory: factory, path: path);
    expect((await upgraded.goals()).single.name, 'CPA');
    expect(await upgraded.totalDuration(1), const Duration(minutes: 150));
    expect((await upgraded.sessionsForGoal(1)).single.taskId, isNull);
    await upgraded.saveDailyNote(1, DateTime(2024, 9, 28), 'doc');
    expect(await upgraded.dailyNote(1, DateTime(2024, 9, 28)), 'doc');
    expect(await upgraded.activeSession(), isNull);

    await upgraded.close();
    await dir.delete(recursive: true);
  });
}
