import 'package:appflowy_editor/appflowy_editor.dart';

import '../models/day.dart';
import 'progress.dart';

class TaskKeys {
  static const id = 'taskId';
  static const startedOn = 'startedOn';
  static const doneOn = 'doneOn';
  static const due = 'due';
  static const scheduled = 'scheduled';
  static const priority = 'priority';
}

enum Priority {
  highest('🔺'),
  high('⏫'),
  medium('🔼'),
  low('🔽'),
  lowest('⏬');

  const Priority(this.emoji);
  final String emoji;
}

bool isTask(Node node) => node.type == TodoListBlockKeys.type;

bool isChecked(Node task) => task.attributes[TodoListBlockKeys.checked] == true;

Iterable<Node> _descendants(Node node) sync* {
  for (final child in node.children) {
    yield child;
    yield* _descendants(child);
  }
}

bool hasText(Document doc) => _descendants(doc.root)
    .any((node) => node.delta?.toPlainText().trim().isNotEmpty ?? false);

Iterable<Node> tasksOf(Document doc) => _descendants(doc.root).where(isTask);

Map<Node, Attributes> taskFixes(
  Document doc, {
  required DateTime today,
  required String Function() newId,
  Set<Node> existing = const {},
}) {
  final tasks = tasksOf(doc).toList();
  final owners = <String, Node>{};
  for (final task in tasks) {
    final id = task.attributes[TaskKeys.id] as String?;
    if (id == null) continue;
    final owner = owners[id];
    if (owner == null || (!existing.contains(owner) && existing.contains(task))) {
      owners[id] = task;
    }
  }

  final fixes = <Node, Attributes>{};
  for (final task in tasks) {
    final update = <String, dynamic>{};
    final id = task.attributes[TaskKeys.id] as String?;
    if (id == null || !identical(owners[id], task)) update[TaskKeys.id] = newId();
    final doneOn = task.attributes[TaskKeys.doneOn];
    if (isChecked(task) && doneOn == null) update[TaskKeys.doneOn] = dayKey(today);
    if (!isChecked(task) && doneOn != null) update[TaskKeys.doneOn] = null;
    if (update.isNotEmpty) fixes[task] = update;
  }
  return fixes;
}

int _headingLevel(Node heading) =>
    heading.attributes[HeadingBlockKeys.level] as int? ?? 1;

(int, int) headingProgress(Node heading) {
  final level = _headingLevel(heading);
  var done = 0;
  var total = 0;
  for (var node = heading.next; node != null; node = node.next) {
    if (node.type == HeadingBlockKeys.type && _headingLevel(node) <= level) break;
    for (final task in [node, ..._descendants(node)].where(isTask)) {
      total++;
      if (isChecked(task)) done++;
    }
  }
  return (done, total);
}

String taskMetaText(Node task, Duration? total) {
  String? day(String key) => (task.attributes[key] as String?)?.substring(5);
  final priority = Priority.values
      .where((p) => p.name == task.attributes[TaskKeys.priority])
      .firstOrNull;
  return [
    if (priority?.emoji != null) priority!.emoji,
    if (day(TaskKeys.startedOn) case final d?) '🚀 $d',
    if (day(TaskKeys.scheduled) case final d?) '⏳ $d',
    if (day(TaskKeys.due) case final d?) '📅 $d',
    if (day(TaskKeys.doneOn) case final d?) '✅ $d',
    if (total != null && total > Duration.zero) formatHms(total),
  ].join('  ');
}
