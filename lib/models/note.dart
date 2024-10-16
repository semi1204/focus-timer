class Note {
  final int? id;
  final int goalId;
  final DateTime createdAt;
  final String content;

  const Note({
    this.id,
    required this.goalId,
    required this.createdAt,
    required this.content,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'goal_id': goalId,
    'created_at': createdAt.millisecondsSinceEpoch,
    'content': content,
  };

  factory Note.fromMap(Map<String, Object?> m) => Note(
    id: m['id'] as int,
    goalId: m['goal_id'] as int,
    createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
    content: m['content'] as String,
  );
}
