import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_timer/logic/tasks.dart';

Node task(String text, {bool checked = false, Attributes? attrs, List<Node>? children}) =>
    todoListNode(checked: checked, text: text, attributes: attrs, children: children);

void main() {
  final today = DateTime(2024, 9, 28, 21);

  group('taskFixes', () {
    test('gives missing and duplicate ids a fresh one, keeps the first', () {
      var n = 0;
      final doc = Document(root: pageNode(children: [
        task('a', attrs: {TaskKeys.id: 'x'}),
        task('b'),
        task('copy of a', attrs: {TaskKeys.id: 'x'}),
        paragraphNode(text: 'not a task'),
      ]));
      final fixes = taskFixes(doc, today: today, newId: () => 'new${n++}');
      final tasks = doc.root.children;
      expect(fixes.containsKey(tasks[0]), isFalse);
      expect(fixes[tasks[1]], {TaskKeys.id: 'new0'});
      expect(fixes[tasks[2]], {TaskKeys.id: 'new1'});
      expect(fixes.containsKey(tasks[3]), isFalse);
    });

    test('a copy pasted above the original gets the new id', () {
      final original = task('original', attrs: {TaskKeys.id: 'x'});
      final doc = Document(root: pageNode(children: [
        task('pasted copy', attrs: {TaskKeys.id: 'x'}),
        original,
      ]));
      final fixes = taskFixes(
        doc,
        today: today,
        newId: () => 'new',
        existing: {doc.root.children[1]},
      );
      expect(fixes[doc.root.children[0]], {TaskKeys.id: 'new'});
      expect(fixes.containsKey(doc.root.children[1]), isFalse);
    });

    test('done date follows the checkbox, including nested tasks', () {
      final doc = Document(root: pageNode(children: [
        task('checked', checked: true, attrs: {TaskKeys.id: 'a'}, children: [
          task('nested unchecked', attrs: {TaskKeys.id: 'b', TaskKeys.doneOn: '2024-09-01'}),
        ]),
        task('already done', checked: true, attrs: {TaskKeys.id: 'c', TaskKeys.doneOn: '2024-09-01'}),
      ]));
      final fixes = taskFixes(doc, today: today, newId: () => 'unused');
      final parent = doc.root.children[0];
      expect(fixes[parent], {TaskKeys.doneOn: '2024-09-28'});
      expect(fixes[parent.children[0]], {TaskKeys.doneOn: null});
      expect(fixes.containsKey(doc.root.children[1]), isFalse);
    });
  });

  test('headingProgress counts tasks until the next same-or-higher heading', () {
    final doc = Document(root: pageNode(children: [
      headingNode(level: 2, text: '저녁'),
      task('1', checked: true),
      task('2', children: [task('2.1', checked: true), task('2.2')]),
      headingNode(level: 3, text: 'sub'),
      task('3'),
      headingNode(level: 2, text: '밤'),
      task('4', checked: true),
    ]));
    final nodes = doc.root.children;
    expect(headingProgress(nodes[0]), (2, 5));
    expect(headingProgress(nodes[3]), (0, 1));
    expect(headingProgress(nodes[5]), (1, 1));
  });

  test('taskMetaText shows set fields and time, skips the rest', () {
    final full = task('x', attrs: {
      TaskKeys.priority: 'high',
      TaskKeys.startedOn: '2024-09-28',
      TaskKeys.due: '2024-09-30',
      TaskKeys.doneOn: '2024-09-28',
    });
    expect(
      taskMetaText(full, const Duration(hours: 1, minutes: 25)),
      '⏫  🚀 09-28  📅 09-30  ✅ 09-28  01:25:00',
    );
    expect(taskMetaText(task('y'), null), '');
    expect(taskMetaText(task('z'), Duration.zero), '');
  });

  test('hasText looks at nested blocks too', () {
    expect(hasText(Document(root: pageNode(children: [task('')]))), isFalse);
    expect(hasText(Document(root: pageNode(children: [task('', children: [task(' x ')])]))), isTrue);
  });
}
