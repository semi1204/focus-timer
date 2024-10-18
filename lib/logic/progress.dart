import '../models/goal.dart';
import '../models/note.dart';
import '../models/session.dart';

class GoalProgress {
  const GoalProgress({required this.total, required this.goalHours});

  final Duration total;
  final int goalHours;

  Duration get goal => Duration(hours: goalHours);

  Duration get left => total >= goal ? Duration.zero : goal - total;

  double get percent =>
      (total.inMilliseconds / goal.inMilliseconds * 100).clamp(0, 100).toDouble();
}

String formatHms(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

sealed class HistoryEntry {
  DateTime get at;
}

class StartEntry extends HistoryEntry {
  StartEntry(this.goal);
  final Goal goal;
  @override
  DateTime get at => goal.startDate;
}

class SessionEntry extends HistoryEntry {
  SessionEntry(this.session);
  final Session session;

  @override
  DateTime get at => session.endedAt;
}

class NoteEntry extends HistoryEntry {
  NoteEntry(this.note);
  final Note note;
  @override
  DateTime get at => note.createdAt;
}

List<HistoryEntry> buildHistory(
  Goal goal,
  List<Session> sessions,
  List<Note> notes,
) => [
  StartEntry(goal),
  ...sessions.map(SessionEntry.new),
  ...notes.map(NoteEntry.new),
]..sort((a, b) => b.at.compareTo(a.at));
