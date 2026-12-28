import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_theme.dart';
import 'package:readme/features/reader/cubit/reader_cubit.dart';
import 'package:readme/features/reader/cubit/reader_state.dart';
import 'package:readme/features/reader/engines/reader_engine.dart';

/// Supported highlight color keys shared across reader widgets.
const List<String> kHighlightColorKeys = [
  'yellow',
  'green',
  'blue',
  'pink',
  'purple',
];

/// Maps a persisted highlight color key to its display swatch color.
Color highlightColorForKey(String key) {
  return switch (key) {
    'green' => const Color(0xFF4CAF50),
    'blue' => const Color(0xFF2196F3),
    'pink' => const Color(0xFFE91E63),
    'purple' => const Color(0xFF9C27B0),
    _ => const Color(0xFFFFC107),
  };
}

/// Shared modal dialog for creating or editing a highlight note and color.
Future<({String color, String note})?> showHighlightEditorDialog(
  BuildContext context, {
  required String quote,
  String initialColor = 'yellow',
  String initialNote = '',
  String title = 'Highlight note',
}) {
  return showDialog<({String color, String note})>(
    context: context,
    builder: (_) => _HighlightEditorDialog(
      quote: quote,
      initialColor: initialColor,
      initialNote: initialNote,
      title: title,
    ),
  );
}

class _HighlightEditorDialog extends StatefulWidget {
  const _HighlightEditorDialog({
    required this.quote,
    required this.initialColor,
    required this.initialNote,
    required this.title,
  });

  final String quote;
  final String initialColor;
  final String initialNote;
  final String title;

  @override
  State<_HighlightEditorDialog> createState() => _HighlightEditorDialogState();
}

class _HighlightEditorDialogState extends State<_HighlightEditorDialog> {
  late final TextEditingController _noteController;
  late String _color;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.initialNote);
    _color = kHighlightColorKeys.contains(widget.initialColor)
        ? widget.initialColor
        : 'yellow';
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final swatch = highlightColorForKey(_color);

    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  color: swatch.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border(left: BorderSide(color: swatch, width: 3.5)),
                ),
                child: Text(
                  widget.quote,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final key in kHighlightColorKeys)
                    Semantics(
                      button: true,
                      selected: _color == key,
                      label: '$key highlight',
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => _color = key),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: highlightColorForKey(key),
                              shape: BoxShape.circle,
                              border: _color == key
                                  ? Border.all(
                                      color: colorScheme.onSurface,
                                      width: 2.5,
                                    )
                                  : null,
                            ),
                            child: _color == key
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: Colors.black87,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _noteController,
                maxLines: 3,
                minLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: 'Add your thoughts…',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop((
            color: _color,
            note: _noteController.text.trim(),
          )),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// 3-tab modal bottom sheet for Contents (TOC), Bookmarks, and Highlights.
class ReaderNavigationSheet extends StatefulWidget {
  const ReaderNavigationSheet({
    super.key,
    required this.engineHandle,
    this.initialTab = 0,
  });

  final ReaderEngineHandle? engineHandle;
  final int initialTab;

  /// Presents the navigation sheet bound to [cubit].
  static Future<void> show(
    BuildContext context, {
    required ReaderCubit cubit,
    required ReaderEngineHandle? engineHandle,
    int initialTab = 0,
  }) {
    final brightness = MediaQuery.platformBrightnessOf(context);
    final activeTheme = cubit.state.resolveVisuals(brightness).theme;
    final sheetBg = Color.alphaBlend(
      activeTheme.foregroundColor
          .withValues(alpha: activeTheme.isDark ? 0.06 : 0.03),
      activeTheme.backgroundColor,
    );

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: true,
      backgroundColor: sheetBg,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: ReaderNavigationSheet(
          engineHandle: engineHandle,
          initialTab: initialTab,
        ),
      ),
    );
  }

  @override
  State<ReaderNavigationSheet> createState() => _ReaderNavigationSheetState();
}

class _ReaderNavigationSheetState extends State<ReaderNavigationSheet> {
  static final DateFormat _dateFormat = DateFormat.yMMMd();
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 2);
  }

  List<({TocEntry entry, int depth})> _flattenToc(
    List<TocEntry> nodes, [
    int depth = 0,
  ]) {
    final flat = <({TocEntry entry, int depth})>[];
    for (final node in nodes) {
      flat.add((entry: node, depth: depth));
      if (node.children.isNotEmpty) {
        flat.addAll(_flattenToc(node.children, depth + 1));
      }
    }
    return flat;
  }

  Future<void> _promptAddBookmark(
    BuildContext context,
    ReaderCubit cubit,
  ) async {
    final label = await showDialog<String>(
      context: context,
      builder: (_) => const _BookmarkLabelDialog(),
    );
    if (label == null) return;
    await cubit.addBookmark(label);
  }

  @override
  Widget build(BuildContext context) {
    final platformBrightness = MediaQuery.platformBrightnessOf(context);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.80;

    return BlocBuilder<ReaderCubit, ReaderState>(
      builder: (context, state) {
        final cubit = context.read<ReaderCubit>();
        final theme = state.resolveVisuals(platformBrightness).theme;
        final fg = theme.foregroundColor;
        final border = fg.withValues(alpha: 0.14);

        return SizedBox(
          height: maxHeight,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      _NavTabPill(
                        label: 'Contents',
                        count: state.toc.length,
                        selected: _tabIndex == 0,
                        theme: theme,
                        onTap: () => setState(() => _tabIndex = 0),
                      ),
                      _NavTabPill(
                        label: 'Bookmarks',
                        count: state.bookmarks.length,
                        selected: _tabIndex == 1,
                        theme: theme,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                      _NavTabPill(
                        label: 'Highlights',
                        count: state.highlights.length,
                        selected: _tabIndex == 2,
                        theme: theme,
                        onTap: () => setState(() => _tabIndex = 2),
                      ),
                    ],
                  ),
                ),
              ),
              Divider(height: 1, color: border),
              Expanded(
                child: IndexedStack(
                  index: _tabIndex,
                  children: [
                    _buildTocList(context, state.toc, theme),
                    _buildBookmarksList(context, cubit, state.bookmarks, theme),
                    _buildHighlightsList(
                      context,
                      cubit,
                      state.highlights,
                      theme,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTocList(
    BuildContext context,
    List<TocEntry> toc,
    ReaderTheme theme,
  ) {
    final flat = _flattenToc(toc);
    if (flat.isEmpty) {
      return _EmptyPane(
        icon: Icons.format_list_bulleted_rounded,
        title: 'No table of contents',
        subtitle: 'This file does not include chapter metadata.',
        theme: theme,
      );
    }

    final fg = theme.foregroundColor;
    final bottomPad = MediaQuery.paddingOf(context).bottom + 16;

    return ListView.separated(
      padding: EdgeInsets.only(top: 6, bottom: bottomPad),
      itemCount: flat.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        indent: 16,
        endIndent: 16,
        color: fg.withValues(alpha: 0.08),
      ),
      itemBuilder: (context, index) {
        final item = flat[index];
        final indent = 16.0 + (item.depth.clamp(0, 5) * 18.0);
        return InkWell(
          onTap: () {
            widget.engineHandle?.goToTocEntry(item.entry);
            Navigator.of(context).pop();
          },
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(minHeight: kMinInteractiveDimension),
            child: Padding(
              padding: EdgeInsets.fromLTRB(indent, 10, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.entry.title.trim().isEmpty
                          ? 'Untitled section'
                          : item.entry.title.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: item.depth == 0 ? 14 : 13,
                        fontWeight:
                            item.depth == 0 ? FontWeight.w600 : FontWeight.w400,
                        color: item.depth == 0
                            ? fg
                            : fg.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                  if (item.entry.page != null && item.entry.page! > 0) ...[
                    const SizedBox(width: 8),
                    Text(
                      'p. ${item.entry.page}',
                      style: TextStyle(
                        fontSize: 12,
                        color: fg.withValues(alpha: 0.55),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBookmarksList(
    BuildContext context,
    ReaderCubit cubit,
    List<BookmarkRecord> bookmarks,
    ReaderTheme theme,
  ) {
    final fg = theme.foregroundColor;
    final bottomPad = MediaQuery.paddingOf(context).bottom + 16;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(minHeight: kMinInteractiveDimension),
              child: OutlinedButton.icon(
                onPressed: () => _promptAddBookmark(context, cubit),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.accentColor,
                  side: BorderSide(
                    color: theme.accentColor.withValues(alpha: 0.45),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.bookmark_add_outlined, size: 19),
                label: const Text('Add Bookmark'),
              ),
            ),
          ),
        ),
        Expanded(
          child: bookmarks.isEmpty
              ? _EmptyPane(
                  icon: Icons.bookmark_border_rounded,
                  title: 'No bookmarks yet',
                  subtitle: 'Save pages to jump back quickly.',
                  theme: theme,
                )
              : ListView.separated(
                  padding: EdgeInsets.only(bottom: bottomPad),
                  itemCount: bookmarks.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    indent: 16,
                    endIndent: 16,
                    color: fg.withValues(alpha: 0.08),
                  ),
                  itemBuilder: (context, index) {
                    final bm = bookmarks[index];
                    final displayTitle =
                        bm.label.trim().isNotEmpty ? bm.label.trim() : 'Bookmark';
                    final chapter = bm.chapterTitle.trim().isNotEmpty
                        ? bm.chapterTitle.trim()
                        : (bm.location.chapterTitle?.trim() ?? '');

                    return InkWell(
                      onTap: () {
                        widget.engineHandle?.goToLocation(bm.location);
                        Navigator.of(context).pop();
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.bookmark_rounded,
                              size: 20,
                              color: theme.accentColor,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    displayTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: fg,
                                    ),
                                  ),
                                  if (chapter.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      chapter,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: fg.withValues(alpha: 0.72),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 3),
                                  Text(
                                    '${bm.location.displayLabel} · ${_dateFormat.format(bm.createdAt.toLocal())}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: fg.withValues(alpha: 0.55),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Delete bookmark',
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: fg.withValues(alpha: 0.6),
                              ),
                              onPressed: () => cubit.deleteBookmark(bm.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHighlightsList(
    BuildContext context,
    ReaderCubit cubit,
    List<HighlightRecord> highlights,
    ReaderTheme theme,
  ) {
    if (highlights.isEmpty) {
      return _EmptyPane(
        icon: Icons.border_color_outlined,
        title: 'No highlights yet',
        subtitle: 'Select text while reading to highlight or add a note.',
        theme: theme,
      );
    }

    final fg = theme.foregroundColor;
    final bottomPad = MediaQuery.paddingOf(context).bottom + 16;

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPad),
      itemCount: highlights.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final hl = highlights[index];
        final swatch = highlightColorForKey(hl.color);
        final chapter = hl.chapterTitle.trim().isNotEmpty
            ? hl.chapterTitle.trim()
            : (hl.location.chapterTitle?.trim() ?? '');

        return Material(
          color: fg.withValues(alpha: 0.045),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              widget.engineHandle?.goToLocation(hl.location);
              Navigator.of(context).pop();
            },
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 12, 8, 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: fg.withValues(alpha: 0.1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.only(left: 10),
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: swatch, width: 3.5)),
                    ),
                    child: Text(
                      hl.selectedText,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: fg,
                      ),
                    ),
                  ),
                  if (hl.note.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(left: 13.5),
                      child: Text(
                        hl.note.trim(),
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          color: fg.withValues(alpha: 0.78),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const SizedBox(width: 13.5),
                      Expanded(
                        child: Text(
                          chapter.isNotEmpty
                              ? '$chapter · ${hl.location.displayLabel}'
                              : hl.location.displayLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: fg.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit highlight',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.edit_outlined,
                          size: 18,
                          color: fg.withValues(alpha: 0.65),
                        ),
                        onPressed: () async {
                          final edited = await showHighlightEditorDialog(
                            context,
                            quote: hl.selectedText,
                            initialColor: hl.color,
                            initialNote: hl.note,
                            title: 'Edit highlight',
                          );
                          if (edited != null) {
                            await cubit.updateHighlight(
                              hl.copyWith(
                                color: edited.color,
                                note: edited.note,
                              ),
                            );
                          }
                        },
                      ),
                      IconButton(
                        tooltip: 'Delete highlight',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: fg.withValues(alpha: 0.65),
                        ),
                        onPressed: () => cubit.deleteHighlight(hl.id),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavTabPill extends StatelessWidget {
  const _NavTabPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.theme,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final ReaderTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? theme.backgroundColor
        : theme.foregroundColor.withValues(alpha: 0.72);

    return Expanded(
      child: Material(
        color: selected ? theme.foregroundColor : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Center(
                child: Text(
                  count > 0 ? '$label ($count)' : label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: fg,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyPane extends StatelessWidget {
  const _EmptyPane({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.theme,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final ReaderTheme theme;

  @override
  Widget build(BuildContext context) {
    final fg = theme.foregroundColor;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 36, color: fg.withValues(alpha: 0.35)),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: fg.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: fg.withValues(alpha: 0.58),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookmarkLabelDialog extends StatefulWidget {
  const _BookmarkLabelDialog();

  @override
  State<_BookmarkLabelDialog> createState() => _BookmarkLabelDialogState();
}

class _BookmarkLabelDialogState extends State<_BookmarkLabelDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add bookmark'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Label (optional)',
          hintText: 'e.g. Key quote, revisit later',
        ),
        onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
