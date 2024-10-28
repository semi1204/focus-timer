import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const goalColors = <int>[
  0xFF9BE15D,
  0xFFC2185B,
  0xFF42A5F5,
  0xFFFFB300,
  0xFFAB47BC,
  0xFF26A69A,
  0xFFFF7043,
  0xFF78909C,
];

const goalIcons = <String, IconData>{
  'check': Icons.check,
  'book': Icons.menu_book,
  'school': Icons.school,
  'code': Icons.code,
  'calculate': Icons.calculate,
  'language': Icons.language,
  'music': Icons.music_note,
  'fitness': Icons.fitness_center,
};

final _dateTime = DateFormat('yyyy.MM.dd HH:mm');

String formatDateTime(DateTime d) => _dateTime.format(d);

String formatHours(Duration d) {
  final text = (d.inMinutes / 60).toStringAsFixed(1);
  return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text}시간';
}

class GoalIconBox extends StatelessWidget {
  const GoalIconBox({
    super.key,
    required this.color,
    required this.icon,
    this.size = 48,
  });

  final int color;
  final String icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Color(color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        border: Border.all(color: c),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(goalIcons[icon] ?? Icons.check, color: c, size: size * 0.55),
    );
  }
}

Future<String?> promptText(
  BuildContext context,
  String title, {
  String initial = '',
}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(controller: controller, autofocus: true),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, controller.text.trim()),
          child: const Text('확인'),
        ),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String message) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('삭제'),
        ),
      ],
    ),
  );
  return ok ?? false;
}

Future<Duration?> showAddTimeDialog(BuildContext context, String title) =>
    showDialog<Duration>(
      context: context,
      builder: (_) => _AddTimeDialog(title: title),
    );

class _AddTimeDialog extends StatefulWidget {
  const _AddTimeDialog({required this.title});

  final String title;

  @override
  State<_AddTimeDialog> createState() => _AddTimeDialogState();
}

class _AddTimeDialogState extends State<_AddTimeDialog> {
  final _hours = TextEditingController();
  final _minutes = TextEditingController();

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('시간 추가 · ${widget.title}'),
      content: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _hours,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '시간'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _minutes,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '분'),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(
            context,
            Duration(
              hours: int.tryParse(_hours.text) ?? 0,
              minutes: int.tryParse(_minutes.text) ?? 0,
            ),
          ),
          child: const Text('추가'),
        ),
      ],
    );
  }
}
