import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../data/focus_repository.dart';
import '../logic/tasks.dart';
import '../models/day.dart';
import '../models/goal.dart';
import '../models/session.dart';
import '../models/subject.dart';
import 'common.dart';
import 'note_editor.dart';
import 'task_blocks.dart';
import 'timer_screen.dart';

class DailyNoteScreen extends StatefulWidget {
  const DailyNoteScreen({
    super.key,
    required this.repo,
    required this.goal,
    required this.subject,
  });

  final FocusRepository repo;
  final Goal goal;
  final Subject subject;

  @override
  State<DailyNoteScreen> createState() => _DailyNoteScreenState();
}

class _DailyNoteScreenState extends State<DailyNoteScreen> {
  FocusRepository get _repo => widget.repo;
  int get _subjectId => widget.subject.id!;

  DateTime _day = DateUtils.dateOnly(DateTime.now());
  EditorState? _editorState;
  EditorScrollController? _scroll;
  StreamSubscription<(TransactionTime, Transaction)>? _changes;
  final _totals = ValueNotifier<Map<String, Duration>>({});
  final _documentChanges = ValueNotifier(0);
  final _random = Random();

  final _knownTasks = <Node>{};

  late final _builders = {
    ...standardBlockComponentBuilderMap,
    TodoListBlockKeys.type: TaskBlockBuilder(totals: _totals),
    HeadingBlockKeys.type: HeadingProgressBuilder(documentChanges: _documentChanges),
  };
  late final _toolbarItems = [
    taskToolbarItem(onStartTimer: _startTimer, onAddTime: _addTime),
  ];

  @override
  void initState() {
    super.initState();
    _open(_day);
  }

  @override
  void dispose() {
    _changes?.cancel();
    _scroll?.dispose();
    _editorState?.dispose();
    _totals.dispose();
    _documentChanges.dispose();
    super.dispose();
  }

  Future<void> _open(DateTime day) async {
    final content = await _repo.dailyNote(_subjectId, day);
    final totals = await _repo.taskTotals(_subjectId);
    if (!mounted) return;

    final editorState = EditorState(
      document: content == null
          ? Document(root: pageNode(children: [todoListNode(checked: false)]))
          : Document.fromJson(jsonDecode(content) as Map<String, dynamic>),
    );
    final oldChanges = _changes;
    final oldScroll = _scroll;
    final oldState = _editorState;
    _changes = editorState.transactionStream.listen((event) {
      if (event.$1 != TransactionTime.after) return;
      _documentChanges.value++;
      Future(() => _fixTasks(editorState));
    });
    _knownTasks
      ..clear()
      ..addAll(tasksOf(editorState.document));
    setState(() {
      _day = day;
      _editorState = editorState;
      _scroll = EditorScrollController(editorState: editorState, shrinkWrap: false);
      _totals.value = totals;
    });
    await oldChanges?.cancel();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      oldScroll?.dispose();
      oldState?.dispose();
    });
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
      '${_random.nextInt(1 << 30).toRadixString(36)}';

  Future<void> _fixTasks(EditorState editorState) async {
    if (editorState.isDisposed) return;
    final fixes = taskFixes(
      editorState.document,
      today: DateTime.now(),
      newId: _newId,
      existing: _knownTasks,
    );
    _knownTasks
      ..clear()
      ..addAll(tasksOf(editorState.document));
    if (fixes.isEmpty) return;
    final transaction = editorState.transaction;
    fixes.forEach(transaction.updateNode);
    await editorState.apply(
      transaction,
      options: const ApplyOptions(recordUndo: false),
      withUpdateSelection: false,
    );
  }

  Future<void> _save() async {
    final doc = _editorState?.document;
    if (doc == null) return;
    if (hasText(doc)) {
      await _repo.saveDailyNote(_subjectId, _day, jsonEncode(doc.toJson()));
    } else {
      await _repo.deleteDailyNote(_subjectId, _day);
    }
  }

  Future<void> _goTo(DateTime day) async {
    await _save();
    await _open(day);
  }

  Future<void> _pickDay() async {
    final day = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (day != null) await _goTo(day);
  }

  Future<String> _prepareTask(Node task) async {
    final editorState = _editorState!;
    await _fixTasks(editorState);
    if (task.attributes[TaskKeys.startedOn] == null) {
      final transaction = editorState.transaction
        ..updateNode(task, {TaskKeys.startedOn: dayKey(DateTime.now())});
      await editorState.apply(transaction, withUpdateSelection: false);
    }
    await _save();
    return task.attributes[TaskKeys.id] as String;
  }

  String _title(Node task) {
    final text = task.delta?.toPlainText().trim() ?? '';
    return text.isEmpty ? widget.subject.name : text;
  }

  Future<void> _startTimer(Node task) async {
    final taskId = await _prepareTask(task);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TimerScreen(
          repo: _repo,
          goal: widget.goal,
          subject: widget.subject,
          taskId: taskId,
          taskTitle: _title(task),
        ),
      ),
    );
    _totals.value = await _repo.taskTotals(_subjectId);
  }

  Future<void> _addTime(Node task) async {
    final duration = await showAddTimeDialog(context, _title(task));
    if (duration == null || duration <= Duration.zero) return;
    final taskId = await _prepareTask(task);
    final now = DateTime.now();
    await _repo.addSession(Session(
      subjectId: _subjectId,
      startedAt: now.subtract(duration),
      endedAt: now,
      source: SessionSource.manual,
      taskId: taskId,
    ));
    _totals.value = await _repo.taskTotals(_subjectId);
  }

  @override
  Widget build(BuildContext context) {
    final editorState = _editorState;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _save();
        if (context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.subject.name),
          centerTitle: true,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(44),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () =>
                      _goTo(DateTime(_day.year, _day.month, _day.day - 1)),
                  icon: const Icon(Icons.chevron_left),
                ),
                TextButton(onPressed: _pickDay, child: Text(dayKey(_day))),
                IconButton(
                  onPressed: () =>
                      _goTo(DateTime(_day.year, _day.month, _day.day + 1)),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ),
        body: editorState == null
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: NoteEditor(
                  key: ValueKey(_day),
                  editorState: editorState,
                  scrollController: _scroll!,
                  extraToolbarItems: _toolbarItems,
                  blockComponentBuilders: _builders,
                ),
              ),
      ),
    );
  }
}
