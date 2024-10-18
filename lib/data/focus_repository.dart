import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/day.dart';
import '../models/goal.dart';
import '../models/note.dart';
import '../models/session.dart';
import '../models/subject.dart';

class FocusRepository {
  FocusRepository._(this._db);

  final Database _db;

  static Future<FocusRepository> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    factory ??= databaseFactory;
    path ??= join(await factory.getDatabasesPath(), 'focus_timer.db');
    final db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 3,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, _) async {
          await _createV1(db);
          await _migrateToV2(db);
          await _migrateToV3(db);
        },
        onUpgrade: (db, oldVersion, _) async {
          if (oldVersion < 2) await _migrateToV2(db);
          if (oldVersion < 3) await _migrateToV3(db);
        },
      ),
    );
    return FocusRepository._(db);
  }

  static Future<void> _createV1(Database db) async {
    await db.execute('''
      CREATE TABLE goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        start_date INTEGER NOT NULL,
        end_date INTEGER,
        goal_hours INTEGER NOT NULL,
        color INTEGER NOT NULL,
        icon TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE subjects (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER NOT NULL REFERENCES goals(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subject_id INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
        started_at INTEGER NOT NULL,
        ended_at INTEGER NOT NULL,
        source TEXT NOT NULL
      )''');
    await db.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal_id INTEGER NOT NULL REFERENCES goals(id) ON DELETE CASCADE,
        created_at INTEGER NOT NULL,
        content TEXT NOT NULL
      )''');
  }

  static Future<void> _migrateToV2(Database db) async {
    await db.execute('ALTER TABLE sessions ADD COLUMN task_id TEXT');
    await db.execute('''
      CREATE TABLE daily_notes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        subject_id INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
        day TEXT NOT NULL,
        content TEXT NOT NULL,
        UNIQUE(subject_id, day)
      )''');
  }

  static Future<void> _migrateToV3(Database db) async {
    await db.execute('''
      CREATE TABLE active_session (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        subject_id INTEGER NOT NULL REFERENCES subjects(id) ON DELETE CASCADE,
        started_at INTEGER NOT NULL,
        ended_at INTEGER NOT NULL,
        source TEXT NOT NULL,
        task_id TEXT
      )''');
  }

  Future<void> close() => _db.close();


  Future<Goal> addGoal(Goal goal) async {
    final id = await _db.insert('goals', goal.toMap());
    return Goal.fromMap({...goal.toMap(), 'id': id});
  }

  Future<List<Goal>> goals() async =>
      (await _db.query('goals', orderBy: 'created_at')).map(Goal.fromMap).toList();

  Future<void> updateGoal(Goal goal) =>
      _db.update('goals', goal.toMap(), where: 'id = ?', whereArgs: [goal.id]);

  Future<void> deleteGoal(int id) =>
      _db.delete('goals', where: 'id = ?', whereArgs: [id]);


  Future<Subject> addSubject(Subject subject) async {
    final id = await _db.insert('subjects', subject.toMap());
    return Subject.fromMap({...subject.toMap(), 'id': id});
  }

  Future<List<Subject>> subjects(int goalId) async => (await _db.query(
    'subjects',
    where: 'goal_id = ?',
    whereArgs: [goalId],
    orderBy: 'created_at',
  )).map(Subject.fromMap).toList();

  Future<void> updateSubject(Subject subject) => _db.update(
    'subjects',
    subject.toMap(),
    where: 'id = ?',
    whereArgs: [subject.id],
  );

  Future<void> deleteSubject(int id) =>
      _db.delete('subjects', where: 'id = ?', whereArgs: [id]);


  Future<Session> addSession(Session session) async {
    final id = await _db.insert('sessions', session.toMap());
    return Session.fromMap({...session.toMap(), 'id': id});
  }

  Future<void> saveActiveSession(Session session) => _db.insert(
    'active_session',
    {...session.toMap(), 'id': 1},
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  Future<Session?> activeSession() async {
    final rows = await _db.query('active_session');
    return rows.isEmpty ? null : Session.fromMap({...rows.first, 'id': null});
  }

  Future<Session?> endActiveSession(Session? session) =>
      _db.transaction((txn) async {
        await txn.delete('active_session');
        if (session == null) return null;
        final id = await txn.insert('sessions', session.toMap());
        return Session.fromMap({...session.toMap(), 'id': id});
      });

  Future<void> deleteSession(int id) =>
      _db.delete('sessions', where: 'id = ?', whereArgs: [id]);

  Future<List<Session>> sessionsForGoal(int goalId) async => (await _db.rawQuery(
    '''
    SELECT s.* FROM sessions s
    JOIN subjects sub ON s.subject_id = sub.id
    WHERE sub.goal_id = ?
    ORDER BY s.started_at DESC''',
    [goalId],
  )).map(Session.fromMap).toList();

  Future<Duration> totalDuration(int goalId) async {
    final rows = await _db.rawQuery(
      '''
      SELECT COALESCE(SUM(s.ended_at - s.started_at), 0) AS total
      FROM sessions s
      JOIN subjects sub ON s.subject_id = sub.id
      WHERE sub.goal_id = ?''',
      [goalId],
    );
    return Duration(milliseconds: rows.first['total'] as int);
  }

  Future<Map<int, Duration>> subjectTotals(int goalId) async {
    final rows = await _db.rawQuery(
      '''
      SELECT sub.id AS subject_id,
             COALESCE(SUM(s.ended_at - s.started_at), 0) AS total
      FROM subjects sub
      LEFT JOIN sessions s ON s.subject_id = sub.id
      WHERE sub.goal_id = ?
      GROUP BY sub.id''',
      [goalId],
    );
    return {
      for (final r in rows)
        r['subject_id'] as int: Duration(milliseconds: r['total'] as int),
    };
  }


  Future<Note> addNote(Note note) async {
    final id = await _db.insert('notes', note.toMap());
    return Note.fromMap({...note.toMap(), 'id': id});
  }

  Future<List<Note>> notes(int goalId) async => (await _db.query(
    'notes',
    where: 'goal_id = ?',
    whereArgs: [goalId],
    orderBy: 'created_at DESC',
  )).map(Note.fromMap).toList();

  Future<void> updateNote(Note note) =>
      _db.update('notes', note.toMap(), where: 'id = ?', whereArgs: [note.id]);

  Future<void> deleteNote(int id) =>
      _db.delete('notes', where: 'id = ?', whereArgs: [id]);


  Future<String?> dailyNote(int subjectId, DateTime day) async {
    final rows = await _db.query(
      'daily_notes',
      columns: ['content'],
      where: 'subject_id = ? AND day = ?',
      whereArgs: [subjectId, dayKey(day)],
    );
    return rows.isEmpty ? null : rows.first['content'] as String;
  }

  Future<void> saveDailyNote(int subjectId, DateTime day, String content) =>
      _db.rawInsert(
        '''
        INSERT INTO daily_notes (subject_id, day, content) VALUES (?, ?, ?)
        ON CONFLICT(subject_id, day) DO UPDATE SET content = excluded.content''',
        [subjectId, dayKey(day), content],
      );

  Future<void> deleteDailyNote(int subjectId, DateTime day) => _db.delete(
    'daily_notes',
    where: 'subject_id = ? AND day = ?',
    whereArgs: [subjectId, dayKey(day)],
  );

  Future<Map<String, Duration>> taskTotals(int subjectId) async {
    final rows = await _db.rawQuery(
      '''
      SELECT task_id, SUM(ended_at - started_at) AS total
      FROM sessions
      WHERE subject_id = ? AND task_id IS NOT NULL
      GROUP BY task_id''',
      [subjectId],
    );
    return {
      for (final r in rows)
        r['task_id'] as String: Duration(milliseconds: r['total'] as int),
    };
  }
}
