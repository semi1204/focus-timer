import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/focus_repository.dart';
import '../models/session.dart';

const minSessionDuration = Duration(minutes: 1);

const activeSessionHeartbeat = Duration(seconds: 30);

Future<Session?> recoverInterruptedSession(FocusRepository repo) async {
  final session = await repo.activeSession();
  if (session == null) return null;
  return repo.endActiveSession(
    session.duration < minSessionDuration ? null : session,
  );
}

class FocusTimerController extends ChangeNotifier {
  FocusTimerController(this._repo, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final FocusRepository _repo;
  final DateTime Function() _now;

  int? _subjectId;
  DateTime? _startedAt;
  SessionSource? _source;
  String? _taskId;
  Timer? _ticker;
  Timer? _heartbeat;

  bool get isRunning => _startedAt != null;
  int? get subjectId => _subjectId;
  SessionSource? get source => _source;

  Duration get elapsed =>
      _startedAt == null ? Duration.zero : _now().difference(_startedAt!);

  Session _session() => Session(
    subjectId: _subjectId!,
    startedAt: _startedAt!,
    endedAt: _now(),
    source: _source!,
    taskId: _taskId,
  );

  void _writeDown() => unawaited(_repo.saveActiveSession(_session()));

  void start(
    int subjectId, {
    SessionSource source = SessionSource.timer,
    String? taskId,
  }) {
    if (isRunning) return;
    _subjectId = subjectId;
    _startedAt = _now();
    _source = source;
    _taskId = taskId;
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => notifyListeners());
    _heartbeat = Timer.periodic(activeSessionHeartbeat, (_) => _writeDown());
    _writeDown();
    notifyListeners();
  }

  Future<Session?> stop() async {
    if (!isRunning) return null;
    final session = _session();
    _ticker?.cancel();
    _ticker = null;
    _heartbeat?.cancel();
    _heartbeat = null;
    _subjectId = null;
    _startedAt = null;
    _source = null;
    _taskId = null;
    notifyListeners();
    return _repo.endActiveSession(
      session.duration < minSessionDuration ? null : session,
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _heartbeat?.cancel();
    super.dispose();
  }
}
