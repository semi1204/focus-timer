import 'dart:async';

import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../models/session.dart';
import 'flip_detector.dart';
import 'focus_timer.dart';

const _screen = MethodChannel('focus_timer/proximity');

class FlipTimerController {
  FlipTimerController(
    this._timer, {
    Stream<double>? z,
    Future<void> Function(bool enable)? setKeepScreenOn,
    Future<void> Function(bool enable)? setProximityLock,
  }) : _z = z ?? accelerometerEventStream().map((e) => e.z),
       _setKeepScreenOn =
           setKeepScreenOn ??
           ((enable) => _screen.invokeMethod('keepScreenOn', enable)),
       _setProximityLock =
           setProximityLock ??
           ((enable) => _screen.invokeMethod('proximityLock', enable));

  final FocusTimerController _timer;
  final Stream<double> _z;
  final Future<void> Function(bool enable) _setKeepScreenOn;
  final Future<void> Function(bool enable) _setProximityLock;
  StreamSubscription<FlipState>? _sub;

  bool get isEnabled => _sub != null;

  Future<void> enable(int subjectId, {String? taskId}) async {
    if (isEnabled) return;
    await _setKeepScreenOn(true);
    _sub = detectFlips(_z).listen((state) {
      if (state == FlipState.faceDown) {
        _setProximityLock(true);
        _timer.start(subjectId, source: SessionSource.flip, taskId: taskId);
      } else {
        _setProximityLock(false);
        if (_timer.source == SessionSource.flip) _timer.stop();
      }
    });
  }

  Future<void> disable() async {
    if (!isEnabled) return;
    unawaited(_sub!.cancel());
    _sub = null;
    if (_timer.source == SessionSource.flip) await _timer.stop();
    await _setProximityLock(false);
    await _setKeepScreenOn(false);
  }
}
