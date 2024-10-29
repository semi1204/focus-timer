import 'package:flutter/material.dart';

import '../data/focus_repository.dart';
import '../models/goal.dart';
import 'common.dart';

class GoalFormScreen extends StatefulWidget {
  const GoalFormScreen({super.key, required this.repo, this.goal});

  final FocusRepository repo;
  final Goal? goal;

  @override
  State<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends State<GoalFormScreen> {
  late final _name = TextEditingController(text: widget.goal?.name);
  late final _hours = TextEditingController(
    text: '${widget.goal?.goalHours ?? Goal.defaultGoalHours}',
  );
  late DateTime _start = widget.goal?.startDate ?? DateTime.now();
  late DateTime? _end = widget.goal?.endDate;
  late int _color = widget.goal?.color ?? goalColors.first;
  late String _icon = widget.goal?.icon ?? goalIcons.keys.first;

  @override
  void dispose() {
    _name.dispose();
    _hours.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return null;
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final hours = int.tryParse(_hours.text.trim());
    if (name.isEmpty || hours == null || hours <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('이름과 목표 시간(1 이상)을 입력하세요')),
      );
      return;
    }
    var goal = Goal(
      id: widget.goal?.id,
      name: name,
      startDate: _start,
      endDate: _end,
      goalHours: hours,
      color: _color,
      icon: _icon,
      createdAt: widget.goal?.createdAt ?? DateTime.now(),
    );
    if (widget.goal == null) {
      goal = await widget.repo.addGoal(goal);
    } else {
      await widget.repo.updateGoal(goal);
    }
    if (mounted) Navigator.pop(context, goal);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.goal == null ? '새 목표' : '목표 수정')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Section(
            '목표 이름',
            TextField(
              controller: _name,
              decoration: const InputDecoration(hintText: '예: 회계사'),
            ),
          ),
          _Section(
            '시작일',
            OutlinedButton(
              onPressed: () async {
                final d = await _pickDateTime(_start);
                if (d != null) setState(() => _start = d);
              },
              child: Text(formatDateTime(_start)),
            ),
          ),
          _Section(
            '종료일',
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final d = await _pickDateTime(_end ?? _start);
                      if (d != null) setState(() => _end = d);
                    },
                    child: Text(_end == null ? '선택 안 함' : formatDateTime(_end!)),
                  ),
                ),
                if (_end != null)
                  IconButton(
                    onPressed: () => setState(() => _end = null),
                    icon: const Icon(Icons.clear),
                  ),
              ],
            ),
          ),
          _Section(
            '목표 시간',
            TextField(
              controller: _hours,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(suffixText: '시간'),
            ),
          ),
          _Section(
            '색',
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final c in goalColors)
                  GestureDetector(
                    onTap: () => setState(() => _color = c),
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: c == _color ? Colors.white : Colors.transparent,
                      child: CircleAvatar(radius: 15, backgroundColor: Color(c)),
                    ),
                  ),
              ],
            ),
          ),
          _Section(
            '아이콘',
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final key in goalIcons.keys)
                  GestureDetector(
                    onTap: () => setState(() => _icon = key),
                    child: Opacity(
                      opacity: key == _icon ? 1 : 0.35,
                      child: GoalIconBox(color: _color, icon: key, size: 44),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _save,
            child: Text(widget.goal == null ? '시작' : '저장'),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.label, this.child);

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
