import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_timer/data/focus_repository.dart';
import 'package:focus_timer/logic/focus_timer.dart';
import 'package:focus_timer/models/session.dart';
import 'package:focus_timer/models/subject.dart';

import 'helpers.dart';

void main() {
  late FocusRepository repo;
  late int goalId;
  late int subjectId;
  late DateTime now;
  late FocusTimerController timer;

  setUp(() async {
    repo = await openTestRepo();
    goalId = (await repo.addGoal(testGoal())).id!;
    subjectId = (await repo.addSubject(
      Subject(goalId: goalId, name: '세법', createdAt: DateTime(2024)),
    )).id!;
    now = DateTime(2024, 9, 28, 9);
    timer = FocusTimerController(repo, now: () => now);
  });

  tearDown(() async {
    timer.dispose();
    await repo.close();
  });

  test('elapsed follows the clock and stop saves the session', () async {
    timer.start(subjectId);
    expect(timer.isRunning, isTrue);

    now = now.add(const Duration(minutes: 25));
    expect(timer.elapsed, const Duration(minutes: 25));

    final saved = await timer.stop();
    expect(timer.isRunning, isFalse);
    expect(timer.elapsed, Duration.zero);
    expect(saved!.duration, const Duration(minutes: 25));
    expect(saved.source, SessionSource.timer);
    expect(await repo.totalDuration(goalId), const Duration(minutes: 25));
  });

  test('start while running is ignored; stop while idle returns null', () async {
    timer.start(subjectId);
    now = now.add(const Duration(minutes: 5));
    timer.start(subjectId, source: SessionSource.flip);
    expect(timer.source, SessionSource.timer);
    expect(timer.elapsed, const Duration(minutes: 5));

    await timer.stop();
    expect(await timer.stop(), isNull);
  });

  test('sessions under a minute are not saved', () async {
    timer.start(subjectId);
    now = now.add(const Duration(seconds: 59));
    expect(await timer.stop(), isNull);
    expect(timer.isRunning, isFalse);
    expect(await repo.sessionsForGoal(goalId), isEmpty);

    timer.start(subjectId);
    now = now.add(minSessionDuration);
    expect(await timer.stop(), isNotNull);
  });

  test('the running session is written down, and cleared on stop', () async {
    timer.start(subjectId);
    now = now.add(const Duration(seconds: 1));
    final active = await repo.activeSession();
    expect(active!.subjectId, subjectId);
    expect(active.startedAt, DateTime(2024, 9, 28, 9));

    now = now.add(const Duration(minutes: 5));
    await timer.stop();
    expect(await repo.activeSession(), isNull);
    expect(await repo.sessionsForGoal(goalId), hasLength(1));
  });

  test('a session interrupted by the app dying is saved up to its last write', () async {
    await repo.saveActiveSession(Session(
      subjectId: subjectId,
      startedAt: now,
      endedAt: now.add(const Duration(minutes: 40)),
      source: SessionSource.flip,
      taskId: 't1',
    ));

    final recovered = await recoverInterruptedSession(repo);

    expect(recovered!.duration, const Duration(minutes: 40));
    expect(recovered.taskId, 't1');
    expect(await repo.activeSession(), isNull);
    expect((await repo.sessionsForGoal(goalId)).single.source, SessionSource.flip);
    expect(await recoverInterruptedSession(repo), isNull, reason: 'only once');
  });

  test('an interrupted session under a minute is dropped', () async {
    await repo.saveActiveSession(Session(
      subjectId: subjectId,
      startedAt: now,
      endedAt: now.add(const Duration(seconds: 20)),
      source: SessionSource.timer,
    ));
    expect(await recoverInterruptedSession(repo), isNull);
    expect(await repo.activeSession(), isNull);
    expect(await repo.sessionsForGoal(goalId), isEmpty);
  });

  test('heartbeat rewrites the running session every 30 seconds', () => fakeAsync((async) {
    final fake = FakeRepo();
    final start = DateTime(2024, 9, 28, 9);
    final t = FocusTimerController(fake, now: () => async.getClock(start).now());

    t.start(1);
    async.elapse(const Duration(seconds: 65));
    expect(fake.active.map((s) => s.endedAt.difference(start)), [
      Duration.zero,
      const Duration(seconds: 30),
      const Duration(seconds: 60),
    ]);

    t.stop();
    async.elapse(const Duration(minutes: 5));
    async.flushMicrotasks();
    expect(fake.active, hasLength(3), reason: 'no writes after stop');
    expect(fake.saved.single.duration, const Duration(seconds: 65));
    t.dispose();
  }));
}
