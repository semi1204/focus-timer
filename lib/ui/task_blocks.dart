import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../logic/tasks.dart';
import '../models/day.dart';

class TaskBlockBuilder extends TodoListBlockComponentBuilder {
  TaskBlockBuilder({required this.totals})
    : super(
        configuration: standardBlockComponentConfiguration.copyWith(
          placeholderText: (_) => '할 일',
        ),
      );

  final ValueListenable<Map<String, Duration>> totals;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _WithTrailing(
      node: node,
      configuration: configuration,
      crossAxisAlignment: CrossAxisAlignment.start,
      trailing: ValueListenableBuilder(
        valueListenable: totals,
        builder: (context, totals, _) => _Faded(
          taskMetaText(node, totals[node.attributes[TaskKeys.id]]),
        ),
      ),
      child: super.build(blockComponentContext),
    );
  }
}

class HeadingProgressBuilder extends HeadingBlockComponentBuilder {
  HeadingProgressBuilder({required this.documentChanges})
    : super(
        configuration: standardBlockComponentConfiguration.copyWith(
          placeholderText: (node) =>
              '제목 ${node.attributes[HeadingBlockKeys.level]}',
        ),
      );

  final Listenable documentChanges;

  @override
  BlockComponentWidget build(BlockComponentContext blockComponentContext) {
    final node = blockComponentContext.node;
    return _WithTrailing(
      node: node,
      configuration: configuration,
      crossAxisAlignment: CrossAxisAlignment.center,
      trailing: ListenableBuilder(
        listenable: documentChanges,
        builder: (context, _) {
          final (done, total) = headingProgress(node);
          if (total == 0) return const SizedBox.shrink();
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 40,
                child: LinearProgressIndicator(
                  value: done / total,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 6),
              _Faded('[$done/$total]'),
            ],
          );
        },
      ),
      child: super.build(blockComponentContext),
    );
  }
}

class _WithTrailing extends BlockComponentStatelessWidget {
  const _WithTrailing({
    required super.node,
    required super.configuration,
    required this.crossAxisAlignment,
    required this.trailing,
    required this.child,
  });

  final CrossAxisAlignment crossAxisAlignment;
  final Widget trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Expanded(child: child),
        Padding(
          padding: EdgeInsets.only(
            top: crossAxisAlignment == CrossAxisAlignment.start ? 10 : 0,
            left: 4,
          ),
          child: trailing,
        ),
      ],
    );
  }
}

class _Faded extends StatelessWidget {
  const _Faded(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45),
      ),
    );
  }
}

MobileToolbarItem taskToolbarItem({
  required void Function(Node task) onStartTimer,
  required void Function(Node task) onAddTime,
}) {
  return MobileToolbarItem.action(
    itemIconBuilder: (context, editorState, service) =>
        const Icon(Icons.timer_outlined),
    actionHandler: (context, editorState) {
      final selection = editorState.selection;
      final task = selection == null
          ? null
          : editorState.getNodeAtPath(selection.start.path);
      if (task == null || !isTask(task)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('체크박스 줄에 커서를 두세요')),
        );
        return;
      }
      showModalBottomSheet<void>(
        context: context,
        builder: (context) => SafeArea(
          child: _TaskSheet(
            editorState: editorState,
            task: task,
            onStartTimer: onStartTimer,
            onAddTime: onAddTime,
          ),
        ),
      );
    },
  );
}

class _TaskSheet extends StatelessWidget {
  const _TaskSheet({
    required this.editorState,
    required this.task,
    required this.onStartTimer,
    required this.onAddTime,
  });

  final EditorState editorState;
  final Node task;
  final void Function(Node task) onStartTimer;
  final void Function(Node task) onAddTime;

  @override
  Widget build(BuildContext context) {
    Future<void> set(String key, Object? value) async {
      final transaction = editorState.transaction..updateNode(task, {key: value});
      await editorState.apply(transaction, withUpdateSelection: false);
    }

    Future<void> pickDay(String key) async {
      final day = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(2000),
        lastDate: DateTime(2100),
      );
      if (day != null) await set(key, dayKey(day));
    }

    return ListenableBuilder(
      listenable: task,
      builder: (context, _) {
        Widget dateChip(String emoji, String label, String key) {
          final value = task.attributes[key] as String?;
          return InputChip(
            label: Text('$emoji ${value ?? label}'),
            onPressed: () => pickDay(key),
            onDeleted: value == null ? null : () => set(key, null),
          );
        }

        final priority = task.attributes[TaskKeys.priority];
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onStartTimer(task);
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('타이머'),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      onAddTime(task);
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('시간 추가'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  dateChip('📅', '마감일', TaskKeys.due),
                  dateChip('⏳', '예정일', TaskKeys.scheduled),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final p in Priority.values)
                    ChoiceChip(
                      label: Text(p.emoji),
                      selected: priority == p.name,
                      onSelected: (on) => set(TaskKeys.priority, on ? p.name : null),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
