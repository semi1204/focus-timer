class Subject {
  final int? id;
  final int goalId;
  final String name;
  final DateTime createdAt;

  const Subject({
    this.id,
    required this.goalId,
    required this.name,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'goal_id': goalId,
    'name': name,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  factory Subject.fromMap(Map<String, Object?> m) => Subject(
    id: m['id'] as int,
    goalId: m['goal_id'] as int,
    name: m['name'] as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
  );
}
