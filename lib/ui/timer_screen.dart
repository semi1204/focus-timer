import 'package:flutter/material.dart';

import '../data/focus_repository.dart';
import '../logic/flip_timer.dart';
import '../logic/focus_timer.dart';
import '../logic/progress.dart';
import '../models/goal.dart';
import '../models/session.dart';
import '../models/subject.dart';

class TimerScreen extends StatefulWidget {
  const TimerScreen({
    super.key,
    required this.repo,
    required this.goal,
    required this.subject,
    this.taskId,
    this.taskTitle,
  });

  final FocusRepository repo;
  final Goal goal;
  final Subject subject;
  final String? taskId;
  final String? taskTitle;

  @override
  State<TimerScreen> createState() => _TimerScreenState();
}

class _TimerScreenState extends State<TimerScreen> {
  late final _timer = FocusTimerController(widget.repo);
  late final _flip = FlipTimerController(_timer);

  @override
  void initState() {
    super.initState();
    _flip.enable(widget.subject.id!, taskId: widget.taskId);
  }

  @override
  void dispose() {
    _timer.dispose();
    super.dispose();
  }

  Future<void> _stop() async {
    final saved = await _timer.stop();
    if (saved == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('1분 미만이라 저장하지 않았어요')),
      );
    }
  }

  Future<void> _leave() async {
    await _flip.disable();
    await _timer.stop();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final color = Color(widget.goal.color);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.subject.name), centerTitle: true),
        body: Center(
          child: ListenableBuilder(
            listenable: _timer,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.taskTitle case final title?)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                Text(
                  formatHms(_timer.elapsed),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 8),
                Text(switch (_timer.source) {
                  null => '폰을 엎어두면 자동으로 측정돼요',
                  SessionSource.flip => '엎어서 측정 중 · 들면 저장',
                  _ => '측정 중',
                }),
                const SizedBox(height: 32),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: color,
                    minimumSize: const Size(160, 52),
                  ),
                  onPressed: _timer.isRunning
                      ? _stop
                      : () => _timer.start(
                          widget.subject.id!,
                          taskId: widget.taskId,
                        ),
                  child: Text(_timer.isRunning ? '정지' : '시작'),
                ),
                const SizedBox(height: 12),
                Text(
                  '1분 미만은 저장되지 않아요',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
