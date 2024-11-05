import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

import '../data/focus_repository.dart';
import '../models/note.dart';
import 'note_editor.dart';

String notePreview(String content) {
  final doc = Document.fromJson(jsonDecode(content) as Map<String, dynamic>);
  for (final node in doc.root.children) {
    final text = node.delta?.toPlainText().trim() ?? '';
    if (text.isNotEmpty) return text;
  }
  return '';
}

class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    required this.repo,
    required this.goalId,
    this.note,
  });

  final FocusRepository repo;
  final int goalId;

  final Note? note;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final _editorState = EditorState(
    document: widget.note == null
        ? Document.blank(withInitialText: true)
        : Document.fromJson(
            jsonDecode(widget.note!.content) as Map<String, dynamic>,
          ),
  );
  late final _scroll = EditorScrollController(
    editorState: _editorState,
    shrinkWrap: false,
  );

  @override
  void dispose() {
    _scroll.dispose();
    _editorState.dispose();
    super.dispose();
  }

  Future<void> _saveAndLeave() async {
    final content = jsonEncode(_editorState.document.toJson());
    final note = widget.note;
    if (notePreview(content).isEmpty) {
      if (note != null) await widget.repo.deleteNote(note.id!);
    } else if (note == null) {
      await widget.repo.addNote(
        Note(goalId: widget.goalId, createdAt: DateTime.now(), content: content),
      );
    } else if (content != note.content) {
      await widget.repo.updateNote(
        Note(id: note.id, goalId: note.goalId, createdAt: note.createdAt, content: content),
      );
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _saveAndLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('노트')),
        body: SafeArea(
          child: NoteEditor(
            editorState: _editorState,
            scrollController: _scroll,
            autoFocus: widget.note == null,
          ),
        ),
      ),
    );
  }
}
