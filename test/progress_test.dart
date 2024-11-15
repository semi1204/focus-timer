import 'package:flutter_test/flutter_test.dart';
import 'package:focus_timer/logic/progress.dart';
import 'package:focus_timer/models/note.dart';
import 'package:focus_timer/models/session.dart';

import 'helpers.dart';

void main() {
  test('new goal: nothing done, all left', () {
    const p = GoalProgress(total: Duration.zero, goalHours: 1500);
    expect(p.left, const Duration(hours: 1500));
    expect(p.percent, 0);
  });

  test('partial progress', () {
    const p = GoalProgress(total: Duration(hours: 15), goalHours: 1500);
    expect(p.left, const Duration(hours: 1485));
    expect(p.percent, closeTo(1.0, 1e-9));
  });

  test('over the goal clamps to 100% and zero left', () {
    const p = GoalProgress(total: Duration(hours: 12000), goalHours: 10000);
    expect(p.left, Duration.zero);
    expect(p.percent, 100);
  });

  test('formatHms', () {
    expect(formatHms(Duration.zero), '00:00:00');
    expect(formatHms(const Duration(hours: 1, minutes: 2, seconds: 3)), '01:02:03');
    expect(formatHms(const Duration(hours: 123, seconds: 59)), '123:00:59');
  });

  test('history: start entry plus sessions and notes, newest first', () {
    final goal = testGoal();
    final session = Session(
      subjectId: 1,
      startedAt: DateTime(2024, 9, 28, 9),
      endedAt: DateTime(2024, 9, 28, 10),
      source: SessionSource.timer,
    );
    final note = Note(goalId: 1, createdAt: DateTime(2024, 9, 29), content: 'hi');

    final history = buildHistory(goal, [session], [note]);

    expect(history.map((e) => e.runtimeType), [NoteEntry, SessionEntry, StartEntry]);
    expect(history.last.at, goal.startDate);
  });
}
