import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_timer/logic/flip_timer.dart';
import 'package:focus_timer/logic/focus_timer.dart';
import 'package:focus_timer/models/session.dart';
import 'package:focus_timer/models/subject.dart';

import 'helpers.dart';

void main() {
  const sample = Duration(milliseconds: 200);

  late FakeRepo repo;
  late FocusTimerController timer;
  late StreamController<double> z;
  late List<String> screen;
  late FlipTimerController flip;

  void setUpFlip(FakeAsync async) {
    repo = FakeRepo();
    timer = FocusTimerController(repo, now: () => async.getClock(DateTime(2024, 9, 28, 9)).now());
    z = StreamController<double>();
    screen = [];
    flip = FlipTimerController(
      timer,
      z: z.stream,
      setKeepScreenOn: (on) async => screen.add('keepOn:$on'),
      setProximityLock: (on) async => screen.add('prox:$on'),
    );
  }

  void hold(FakeAsync async, double value, Duration d) {
    for (var t = Duration.zero; t < d; t += sample) {
      z.add(value);
      async.elapse(sample);
    }
  }

  test('face down starts, face up stops and saves a flip session', () => fakeAsync((async) {
    setUpFlip(async);
    flip.enable(7, taskId: 'task-1');
    async.flushMicrotasks();
    expect(screen, ['keepOn:true'], reason: 'no proximity lock until face down');

    hold(async, -9.8, const Duration(seconds: 2));
    expect(screen, ['keepOn:true', 'prox:true']);
    expect(timer.isRunning, isTrue);
    expect(timer.subjectId, 7);
    expect(timer.source, SessionSource.flip);

    hold(async, -9.8, const Duration(minutes: 30));
    hold(async, 5.0, const Duration(seconds: 1));
    async.flushMicrotasks();

    expect(timer.isRunning, isFalse);
    final s = repo.saved.single;
    expect(s.source, SessionSource.flip);
    expect(s.subjectId, 7);
    expect(s.taskId, 'task-1');
    expect(screen, ['keepOn:true', 'prox:true', 'prox:false']);
    expect(s.duration, const Duration(minutes: 30, seconds: 1));

    flip.disable();
    async.flushMicrotasks();
    expect(screen, ['keepOn:true', 'prox:true', 'prox:false', 'prox:false', 'keepOn:false']);
    timer.dispose();
  }));

  test('disable while face down saves the running session', () => fakeAsync((async) {
    setUpFlip(async);
    flip.enable(1);
    hold(async, -9.8, const Duration(minutes: 2));
    expect(timer.isRunning, isTrue);

    flip.disable();
    async.flushMicrotasks();
    expect(timer.isRunning, isFalse);
    expect(repo.saved, hasLength(1));
    expect(flip.isEnabled, isFalse);
    timer.dispose();
  }));

  test('a brief flip (under a minute) is not saved', () => fakeAsync((async) {
    setUpFlip(async);
    flip.enable(1);
    hold(async, -9.8, const Duration(seconds: 30));
    expect(timer.isRunning, isTrue);
    hold(async, 5.0, const Duration(seconds: 1));
    async.flushMicrotasks();

    expect(timer.isRunning, isFalse);
    expect(repo.saved, isEmpty);
    timer.dispose();
  }));

  test('lifting does not stop a manually started timer', () => fakeAsync((async) {
    setUpFlip(async);
    timer.start(1);
    flip.enable(1);
    hold(async, -9.8, const Duration(seconds: 2));
    hold(async, 5.0, const Duration(seconds: 1));
    async.flushMicrotasks();

    expect(timer.isRunning, isTrue);
    expect(timer.source, SessionSource.timer);
    expect(repo.saved, isEmpty);
    expect(screen, ['keepOn:true', 'prox:true', 'prox:false'],
        reason: 'screen still goes off while face down');

    flip.disable();
    async.flushMicrotasks();
    expect(timer.isRunning, isTrue, reason: 'manual timer is not ours to stop');
    timer.dispose();
  }));

  test('works with the real repository', () async {
    final real = await openTestRepo();
    final goal = await real.addGoal(testGoal());
    final sub = await real.addSubject(Subject(goalId: goal.id!, name: 'x', createdAt: DateTime(2024)));
    var now = DateTime(2024, 9, 28, 9);
    final t = FocusTimerController(real, now: () => now);
    final f = FlipTimerController(t, z: const Stream.empty(), setKeepScreenOn: (_) async {}, setProximityLock: (_) async {});
    await f.enable(sub.id!);
    t.start(sub.id!, source: SessionSource.flip);
    now = now.add(const Duration(minutes: 2));
    await f.disable();
    expect((await real.sessionsForGoal(goal.id!)).single.source, SessionSource.flip);
    t.dispose();
    await real.close();
  });
}
