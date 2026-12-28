import 'package:flutter/material.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reading_status.dart';

import 'format_helpers.dart';

/// Actions available from a book's quick-action overflow sheet.
enum BookQuickAction {
  open,
  details,
  moveToFolder,
  toggleFavorite,
  toggleStatus,
  delete,
}

/// Presents the quick action bottom sheet for a book card or list row.
Future<BookQuickAction?> showBookQuickActionsSheet(
  BuildContext context, {
  required BookRecord book,
}) {
  final isFinished = book.readingStatus == ReadingStatus.finished;
  final theme = Theme.of(context);
  final colors = theme.colorScheme;

  return showModalBottomSheet<BookQuickAction>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    enableDrag: true,
    builder: (sheetContext) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title.trim().isEmpty
                          ? book.fileName
                          : book.title.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (book.author.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        book.author.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.menu_book_rounded),
                title: const Text('Open Book'),
                onTap: () => Navigator.pop(sheetContext, BookQuickAction.open),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('Book Details & Edit'),
                onTap: () =>
                    Navigator.pop(sheetContext, BookQuickAction.details),
              ),
              ListTile(
                leading: const Icon(Icons.drive_file_move_outlined),
                title: const Text('Move to Folder'),
                onTap: () =>
                    Navigator.pop(sheetContext, BookQuickAction.moveToFolder),
              ),
              ListTile(
                leading: Icon(
                  book.isFavorite
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: book.isFavorite ? const Color(0xFFD69E2E) : null,
                ),
                title: Text(
                  book.isFavorite
                      ? 'Remove from Favorites'
                      : 'Add to Favorites',
                ),
                onTap: () =>
                    Navigator.pop(sheetContext, BookQuickAction.toggleFavorite),
              ),
              ListTile(
                leading: Icon(
                  isFinished
                      ? Icons.auto_stories_outlined
                      : Icons.check_circle_outline_rounded,
                ),
                title: Text(
                  isFinished ? 'Mark as Reading' : 'Mark as Finished',
                ),
                onTap: () =>
                    Navigator.pop(sheetContext, BookQuickAction.toggleStatus),
              ),
              const Divider(),
              ListTile(
                leading: Icon(Icons.delete_outline_rounded, color: colors.error),
                title: Text(
                  'Delete',
                  style: TextStyle(color: colors.error),
                ),
                onTap: () => Navigator.pop(sheetContext, BookQuickAction.delete),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Presents a real vault folder (shelf) picker. Returns `null` when dismissed,
/// or the chosen `shelfRelPath` (empty string `''` represents the Vault Root).
Future<String?> showShelfPickerSheet(
  BuildContext context, {
  required List<ShelfRecord> shelves,
  String? currentShelfRelPath,
  String title = 'Move to Folder',
}) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final sorted = List<ShelfRecord>.from(shelves)
    ..sort((a, b) => a.relPath.toLowerCase().compareTo(b.relPath.toLowerCase()));

  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    enableDrag: true,
    builder: (sheetContext) {
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Text(title, style: theme.textTheme.titleMedium),
              ),
              const Divider(),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.folder_special_outlined),
                      title: const Text('Vault Root'),
                      subtitle: const Text('/'),
                      trailing: currentShelfRelPath == ''
                          ? Icon(Icons.check_rounded, color: colors.primary)
                          : null,
                      onTap: () => Navigator.pop(sheetContext, ''),
                    ),
                    for (final shelf in sorted)
                      if (shelf.relPath.isNotEmpty)
                        ListTile(
                          leading: const Icon(Icons.folder_outlined),
                          title: Text(shelf.name),
                          subtitle: Text(
                            shelf.relPath,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: currentShelfRelPath == shelf.relPath
                              ? Icon(Icons.check_rounded, color: colors.primary)
                              : Text(
                                  '${shelf.bookCount}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                          onTap: () =>
                              Navigator.pop(sheetContext, shelf.relPath),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}

/// Presents a single-choice reading status picker sheet.
Future<ReadingStatus?> showStatusPickerSheet(
  BuildContext context, {
  String title = 'Set Reading Status',
}) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;

  return showModalBottomSheet<ReadingStatus>(
    context: context,
    useSafeArea: true,
    enableDrag: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Text(title, style: theme.textTheme.titleMedium),
              ),
              const Divider(),
              for (final status in ReadingStatus.values)
                ListTile(
                  leading: Icon(
                    Icons.circle,
                    size: 12,
                    color: readingStatusColor(status, colors),
                  ),
                  title: Text(status.label),
                  onTap: () => Navigator.pop(sheetContext, status),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Presents a collection picker sheet for bulk-adding books.
Future<CollectionRecord?> showCollectionPickerSheet(
  BuildContext context, {
  required List<CollectionRecord> collections,
}) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final visible = collections.where((c) => !c.isDeleted).toList(growable: false);

  return showModalBottomSheet<CollectionRecord>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    enableDrag: true,
    builder: (sheetContext) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Text(
                  'Add to Collection',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const Divider(),
              if (visible.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No collections yet. Create one in the Shelves tab.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                )
              else
                for (final col in visible)
                  ListTile(
                    leading: const Icon(Icons.collections_bookmark_outlined),
                    title: Text(col.name),
                    subtitle: col.description.trim().isNotEmpty
                        ? Text(
                            col.description.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )
                        : null,
                    trailing: Text(
                      '${col.bookIds.length}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    onTap: () => Navigator.pop(sheetContext, col),
                  ),
            ],
          ),
        ),
      );
    },
  );
}

/// Presents a tag picker sheet for filtering the library.
Future<String?> showTagFilterSheet(
  BuildContext context, {
  required List<String> tags,
  String? activeTag,
}) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;

  return showModalBottomSheet<String>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    enableDrag: true,
    builder: (sheetContext) {
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.65,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 12, 8),
                child: Row(
                  children: [
                    Text('Filter by Tag', style: theme.textTheme.titleMedium),
                    const Spacer(),
                    if (activeTag != null)
                      TextButton(
                        onPressed: () => Navigator.pop(sheetContext, ''),
                        child: const Text('Clear'),
                      ),
                  ],
                ),
              ),
              const Divider(),
              if (tags.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No tags yet. Add tags on any book detail screen.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                )
              else
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tag in tags)
                          ChoiceChip(
                            label: Text(tag),
                            selected: tag == activeTag,
                            onSelected: (_) => Navigator.pop(sheetContext, tag),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// Shows a confirmation dialog before deleting a book file from the vault.
Future<bool> showDeleteBookDialog(
  BuildContext context, {
  required BookRecord book,
}) async {
  final colors = Theme.of(context).colorScheme;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Delete Book File?'),
        content: Text(
          'This permanently deletes "${book.fileName}" from your vault folder. '
          'Reading notes stay in .readme/ unless removed manually.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

/// Shows a properly disposed text-input dialog (used for tags & file renaming).
Future<String?> showTextInputDialog(
  BuildContext context, {
  required String title,
  required String label,
  String initialValue = '',
  String confirmLabel = 'Save',
  String? hintText,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TextInputDialog(
      title: title,
      label: label,
      initialValue: initialValue,
      confirmLabel: confirmLabel,
      hintText: hintText,
    ),
  );
}

class _TextInputDialog extends StatefulWidget {
  const _TextInputDialog({
    required this.title,
    required this.label,
    required this.initialValue,
    required this.confirmLabel,
    this.hintText,
  });

  final String title;
  final String label;
  final String initialValue;
  final String confirmLabel;
  final String? hintText;

  @override
  State<_TextInputDialog> createState() => _TextInputDialogState();
}

class _TextInputDialogState extends State<_TextInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hintText,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
