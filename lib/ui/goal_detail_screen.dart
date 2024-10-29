import 'package:flutter/material.dart';

import '../data/focus_repository.dart';
import '../logic/progress.dart';
import '../models/goal.dart';
import '../models/note.dart';
import '../models/session.dart';
import '../models/subject.dart';
import 'common.dart';
import 'daily_note_screen.dart';
import 'goal_form_screen.dart';
import 'note_editor_screen.dart';
import 'timer_screen.dart';

class GoalDetailScreen extends StatefulWidget {
  const GoalDetailScreen({super.key, required this.repo, required this.goal});

  final FocusRepository repo;
  final Goal goal;

  @override
  State<GoalDetailScreen> createState() => _GoalDetailScreenState();
}

class _GoalDetailScreenState extends State<GoalDetailScreen> {
  FocusRepository get _repo => widget.repo;
  late Goal _goal = widget.goal;
  List<Subject> _subjects = [];
  Map<int, Duration> _subjectTotals = {};
  Duration _total = Duration.zero;
  List<HistoryEntry> _history = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = _goal.id!;
    final subjects = await _repo.subjects(id);
    final totals = await _repo.subjectTotals(id);
    final total = await _repo.totalDuration(id);
    final history = buildHistory(
      _goal,
      await _repo.sessionsForGoal(id),
      await _repo.notes(id),
    );
    if (!mounted) return;
    setState(() {
      _subjects = subjects;
      _subjectTotals = totals;
      _total = total;
      _history = history;
    });
  }

  Future<T?> _push<T>(Widget screen) async {
    final result = await Navigator.push<T>(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    await _load();
    return result;
  }

  void _snack(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<Subject?> _pickSubject() async {
    if (_subjects.isEmpty) {
      _snack('먼저 과목을 추가하세요');
      return null;
    }
    if (_subjects.length == 1) return _subjects.first;
    return showModalBottomSheet<Subject>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final s in _subjects)
              ListTile(title: Text(s.name), onTap: () => Navigator.pop(context, s)),
          ],
        ),
      ),
    );
  }

  Future<void> _startTimer() async {
    final subject = await _pickSubject();
    if (subject == null) return;
    await _push(TimerScreen(repo: _repo, goal: _goal, subject: subject));
  }

  Future<void> _addTime() async {
    final subject = await _pickSubject();
    if (subject == null || !mounted) return;
    final duration = await showAddTimeDialog(context, subject.name);
    if (duration == null || duration <= Duration.zero) return;
    final now = DateTime.now();
    await _repo.addSession(Session(
      subjectId: subject.id!,
      startedAt: now.subtract(duration),
      endedAt: now,
      source: SessionSource.manual,
    ));
    await _load();
  }

  Future<void> _addSubject() async {
    final name = await promptText(context, '과목 추가');
    if (name == null || name.isEmpty) return;
    await _repo.addSubject(
      Subject(goalId: _goal.id!, name: name, createdAt: DateTime.now()),
    );
    await _load();
  }

  Future<void> _renameSubject(Subject s) async {
    final name = await promptText(context, '이름 변경', initial: s.name);
    if (name == null || name.isEmpty) return;
    await _repo.updateSubject(
      Subject(id: s.id, goalId: s.goalId, name: name, createdAt: s.createdAt),
    );
    await _load();
  }

  Future<void> _deleteSubject(Subject s) async {
    if (!await confirm(context, '"${s.name}" 과목과 기록을 모두 삭제할까요?')) return;
    await _repo.deleteSubject(s.id!);
    await _load();
  }

  Future<void> _editGoal() async {
    final updated = await Navigator.push<Goal>(
      context,
      MaterialPageRoute(builder: (_) => GoalFormScreen(repo: _repo, goal: _goal)),
    );
    if (updated != null) _goal = updated;
    await _load();
  }

  Future<void> _deleteGoal() async {
    if (!await confirm(context, '"${_goal.name}" 목표와 모든 기록을 삭제할까요?')) return;
    await _repo.deleteGoal(_goal.id!);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _openNote([Note? note]) =>
      _push(NoteEditorScreen(repo: _repo, goalId: _goal.id!, note: note));

  @override
  Widget build(BuildContext context) {
    final color = Color(_goal.color);
    return Scaffold(
      appBar: AppBar(
        title: Text(_goal.name),
        centerTitle: true,
        actions: [
          PopupMenuButton<VoidCallback>(
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              PopupMenuItem(value: _editGoal, child: const Text('수정')),
              PopupMenuItem(value: _deleteGoal, child: const Text('삭제')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _summaryCard(color),
          const SizedBox(height: 24),
          _header('과목', '과목 추가', _addSubject, color),
          if (_subjects.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text('과목을 추가하세요 · 탭하면 오늘 작업 노트, ▶는 바로 타이머'),
            ),
          for (final s in _subjects)
            Card(
              child: ListTile(
                title: Text(s.name),
                subtitle: Text(formatHms(_subjectTotals[s.id] ?? Duration.zero)),
                onTap: () => _push(DailyNoteScreen(repo: _repo, goal: _goal, subject: s)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(Icons.play_arrow, color: color),
                      onPressed: () => _push(TimerScreen(repo: _repo, goal: _goal, subject: s)),
                    ),
                    PopupMenuButton<VoidCallback>(
                      onSelected: (action) => action(),
                      itemBuilder: (_) => [
                        PopupMenuItem(value: () => _renameSubject(s), child: const Text('이름 변경')),
                        PopupMenuItem(value: () => _deleteSubject(s), child: const Text('삭제')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),
          _header('히스토리', '노트 추가', _openNote, color),
          for (final e in _history) _historyTile(e, color),
        ],
      ),
    );
  }

  Widget _summaryCard(Color color) {
    final progress = GoalProgress(total: _total, goalHours: _goal.goalHours);
    final textTheme = Theme.of(context).textTheme;
    final buttonStyle = FilledButton.styleFrom(
      backgroundColor: color.withValues(alpha: 0.15),
      foregroundColor: color,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                GoalIconBox(color: _goal.color, icon: _goal.icon, size: 72),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatHms(_total),
                      style: textTheme.headlineLarge?.copyWith(
                        color: color,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text('남은 시간  ${formatHours(progress.left)}'),
                    Text('목표  ${_goal.goalHours}시간'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: progress.percent / 100,
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 4),
            Text('${progress.percent.toStringAsFixed(2)}%', style: textTheme.bodySmall),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: buttonStyle,
                    onPressed: _addTime,
                    child: const Text('시간 추가'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    style: buttonStyle,
                    onPressed: _startTimer,
                    child: const Text('타이머 시작'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(String title, String action, VoidCallback onAction, Color color) {
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const Spacer(),
        TextButton(
          onPressed: onAction,
          child: Text(action, style: TextStyle(color: color)),
        ),
      ],
    );
  }

  Widget _historyTile(HistoryEntry e, Color color) {
    final subjectNames = {for (final s in _subjects) s.id: s.name};
    return Card(
      child: switch (e) {
        StartEntry() => ListTile(
          leading: Icon(Icons.star_border, color: color),
          title: Text(formatDateTime(e.at)),
          subtitle: const Text('The Pathway Begins.'),
        ),
        SessionEntry(:final session) => ListTile(
          leading: Icon(switch (session.source) {
            SessionSource.flip => Icons.flip,
            SessionSource.timer => Icons.timer_outlined,
            SessionSource.manual => Icons.edit_calendar_outlined,
          }, color: color),
          title: Text(formatDateTime(e.at)),
          subtitle: Text(
            '${subjectNames[session.subjectId] ?? ''} · ${formatHms(session.duration)}',
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              if (!await confirm(context, '이 기록을 삭제할까요?')) return;
              await _repo.deleteSession(session.id!);
              await _load();
            },
          ),
        ),
        NoteEntry(:final note) => ListTile(
          leading: Icon(Icons.notes, color: color),
          title: Text(formatDateTime(e.at)),
          subtitle: Text(
            notePreview(note.content),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () => _openNote(note),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              if (!await confirm(context, '이 노트를 삭제할까요?')) return;
              await _repo.deleteNote(note.id!);
              await _load();
            },
          ),
        ),
      },
    );
  }
}
