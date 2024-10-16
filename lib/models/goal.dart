class Goal {
  static const defaultGoalHours = 10000;

  final int? id;
  final String name;
  final DateTime startDate;
  final DateTime? endDate;
  final int goalHours;

  final int color;

  final String icon;
  final DateTime createdAt;

  const Goal({
    this.id,
    required this.name,
    required this.startDate,
    this.endDate,
    this.goalHours = defaultGoalHours,
    required this.color,
    required this.icon,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'start_date': startDate.millisecondsSinceEpoch,
    'end_date': endDate?.millisecondsSinceEpoch,
    'goal_hours': goalHours,
    'color': color,
    'icon': icon,
    'created_at': createdAt.millisecondsSinceEpoch,
  };

  factory Goal.fromMap(Map<String, Object?> m) => Goal(
    id: m['id'] as int,
    name: m['name'] as String,
    startDate: DateTime.fromMillisecondsSinceEpoch(m['start_date'] as int),
    endDate: m['end_date'] == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(m['end_date'] as int),
    goalHours: m['goal_hours'] as int,
    color: m['color'] as int,
    icon: m['icon'] as String,
    createdAt: DateTime.fromMillisecondsSinceEpoch(m['created_at'] as int),
  );
}
