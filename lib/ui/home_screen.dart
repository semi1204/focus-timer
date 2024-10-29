import 'package:flutter/material.dart';

import '../data/focus_repository.dart';
import '../logic/progress.dart';
import '../models/goal.dart';
import '../models/session.dart';
import 'common.dart';
import 'goal_detail_screen.dart';
import 'goal_form_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repo, this.recovered});

  final FocusRepository repo;
  final Session? recovered;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<(Goal, Duration)> _goals = [];

  @override
  void initState() {
    super.initState();
    _load();
    if (widget.recovered case final session?) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('중단됐던 측정 ${formatHms(session.duration)}을 저장했어요'),
        ));
      });
    }
  }

  Future<void> _load() async {
    final goals = await widget.repo.goals();
    final items = [
      for (final g in goals) (g, await widget.repo.totalDuration(g.id!)),
    ];
    if (mounted) setState(() => _goals = items);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Focus Timer')),
      body: _goals.isEmpty
          ? const Center(child: Text('+ 버튼으로 목표를 만들어 보세요'))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final (goal, total) in _goals)
                  Card(
                    child: ListTile(
                      leading: GoalIconBox(color: goal.color, icon: goal.icon),
                      title: Text(goal.name),
                      subtitle: Text(
                        '${formatHours(total)} / ${goal.goalHours}시간 · '
                        '${GoalProgress(total: total, goalHours: goal.goalHours).percent.toStringAsFixed(2)}%',
                      ),
                      onTap: () => _open(
                        GoalDetailScreen(repo: widget.repo, goal: goal),
                      ),
                    ),
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _open(GoalFormScreen(repo: widget.repo)),
        child: const Icon(Icons.add),
      ),
    );
  }
}
