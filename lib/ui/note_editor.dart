import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/material.dart';

class NoteEditor extends StatelessWidget {
  const NoteEditor({
    super.key,
    required this.editorState,
    required this.scrollController,
    this.autoFocus = false,
    this.extraToolbarItems = const [],
    this.blockComponentBuilders,
  });

  final EditorState editorState;
  final EditorScrollController scrollController;
  final bool autoFocus;

  final List<MobileToolbarItem> extraToolbarItems;

  final Map<String, BlockComponentBuilder>? blockComponentBuilders;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MobileToolbarV2(
      editorState: editorState,
      toolbarHeight: 48,
      backgroundColor: scheme.surfaceContainerHigh,
      foregroundColor: scheme.onSurfaceVariant,
      iconColor: scheme.onSurface,
      tabBarSelectedForegroundColor: scheme.onSurface,
      itemOutlineColor: scheme.outlineVariant,
      outlineColor: scheme.outlineVariant,
      primaryColor: scheme.primary,
      onPrimaryColor: scheme.onPrimary,
      itemHighlightColor: scheme.primary,
      toolbarItems: [
        ...extraToolbarItems,
        textDecorationMobileToolbarItemV2,
        buildTextAndBackgroundColorMobileToolbarItem(),
        blocksMobileToolbarItem,
        linkMobileToolbarItem,
        dividerMobileToolbarItem,
      ],
      child: Column(
        children: [
          Expanded(
            child: MobileFloatingToolbar(
              editorState: editorState,
              editorScrollController: scrollController,
              toolbarBuilder: (context, anchor, closeToolbar) =>
                  AdaptiveTextSelectionToolbar.editable(
                    clipboardStatus: ClipboardStatus.pasteable,
                    onCopy: () {
                      copyCommand.execute(editorState);
                      closeToolbar();
                    },
                    onCut: () => cutCommand.execute(editorState),
                    onPaste: () => pasteCommand.execute(editorState),
                    onSelectAll: () => selectAllCommand.execute(editorState),
                    onLiveTextInput: null,
                    onLookUp: null,
                    onSearchWeb: null,
                    onShare: null,
                    anchors: TextSelectionToolbarAnchors(primaryAnchor: anchor),
                  ),
              child: AppFlowyEditor(
                editorState: editorState,
                editorScrollController: scrollController,
                autoFocus: autoFocus,
                blockComponentBuilders:
                    blockComponentBuilders ?? standardBlockComponentBuilderMap,
                editorStyle: EditorStyle.mobile(
                  cursorColor: scheme.primary,
                  dragHandleColor: scheme.primary,
                  selectionColor: scheme.primary.withValues(alpha: 0.3),
                  textStyleConfiguration: TextStyleConfiguration(
                    text: TextStyle(fontSize: 16, color: scheme.onSurface),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                footer: const SizedBox(height: 100),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
