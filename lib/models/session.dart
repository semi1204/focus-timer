enum SessionSource { timer, flip, manual }

class Session {
  final int? id;
  final int subjectId;
  final DateTime startedAt;
  final DateTime endedAt;
  final SessionSource source;

  final String? taskId;

  const Session({
    this.id,
    required this.subjectId,
    required this.startedAt,
    required this.endedAt,
    required this.source,
    this.taskId,
  });

  Duration get duration => endedAt.difference(startedAt);

  Map<String, Object?> toMap() => {
    'id': id,
    'subject_id': subjectId,
    'started_at': startedAt.millisecondsSinceEpoch,
    'ended_at': endedAt.millisecondsSinceEpoch,
    'source': source.name,
    'task_id': taskId,
  };

  factory Session.fromMap(Map<String, Object?> m) => Session(
    id: m['id'] as int?,
    subjectId: m['subject_id'] as int,
    startedAt: DateTime.fromMillisecondsSinceEpoch(m['started_at'] as int),
    endedAt: DateTime.fromMillisecondsSinceEpoch(m['ended_at'] as int),
    source: SessionSource.values.byName(m['source'] as String),
    taskId: m['task_id'] as String?,
  );
}
