import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_timer/logic/flip_detector.dart';

const sample = Duration(milliseconds: 200);

void main() {
  late StreamController<double> z;
  late List<FlipState> states;

  void hold(FakeAsync async, double value, Duration d) {
    for (var t = Duration.zero; t < d; t += sample) {
      z.add(value);
      async.elapse(sample);
    }
  }

  void run(void Function(FakeAsync async) body) => fakeAsync((async) {
    z = StreamController<double>();
    states = [];
    detectFlips(z.stream).listen(states.add);
    body(async);
  });

  test('face down after holding, face up after lifting', () => run((async) {
    hold(async, 9.8, const Duration(seconds: 2));
    expect(states, isEmpty);

    hold(async, -9.8, const Duration(seconds: 1));
    expect(states, isEmpty, reason: 'not held long enough yet');
    hold(async, -9.8, const Duration(seconds: 1));
    expect(states, [FlipState.faceDown]);

    hold(async, -9.8, const Duration(seconds: 10));
    expect(states, [FlipState.faceDown], reason: 'emits only on change');

    hold(async, 3.0, const Duration(seconds: 1));
    expect(states, [FlipState.faceDown, FlipState.faceUp]);
  }));

  test('brief face-down tilt is ignored', () => run((async) {
    hold(async, -9.8, const Duration(milliseconds: 800));
    hold(async, 9.8, const Duration(seconds: 3));
    expect(states, isEmpty);
  }));

  test('jitter while face down does not flip back up', () => run((async) {
    hold(async, -9.8, const Duration(seconds: 2));
    expect(states, [FlipState.faceDown]);

    hold(async, -7.0, const Duration(seconds: 2));
    hold(async, 0.0, const Duration(milliseconds: 200));
    hold(async, -9.8, const Duration(seconds: 2));
    expect(states, [FlipState.faceDown]);
  }));
}
