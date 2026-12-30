import 'package:flutter/material.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/widgets/book_cover_widget.dart';

import 'vault_browser_widgets.dart';

String? _validateFolderName(String? value) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) return 'Enter a folder name.';
  if (trimmed == '.' || trimmed == '..') return 'Invalid folder name.';
  if (trimmed.contains('/') || trimmed.contains(r'\')) {
    return 'Folder name cannot contain slashes.';
  }
  return null;
}

/// Prompts for a new folder name to create inside the current vault directory.
Future<String?> showCreateFolderDialog(
  BuildContext context, {
  required String parentLabel,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _SingleNameDialog(
      title: 'New Folder',
      subtitle: 'Inside $parentLabel',
      label: 'Folder name',
      hintText: 'e.g. Science Fiction',
      confirmLabel: 'Create',
      validator: _validateFolderName,
    ),
  );
}

/// Prompts for a new name when renaming an existing folder on disk.
Future<String?> showRenameFolderDialog(
  BuildContext context, {
  required String currentName,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _SingleNameDialog(
      title: 'Rename Folder',
      subtitle: 'Renames the folder directly in your vault.',
      label: 'New name',
      initialValue: currentName,
      confirmLabel: 'Rename',
      validator: _validateFolderName,
    ),
  );
}

/// Confirms deleting a real vault folder and indicates how many books it holds.
Future<bool> showDeleteFolderDialog(
  BuildContext context, {
  required String folderName,
  required int bookCount,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final colors = Theme.of(dialogContext).colorScheme;
      final warning = bookCount > 0
          ? 'This will permanently delete "$folderName" and the $bookCount '
              '${bookCount == 1 ? 'book' : 'books'} inside it from your vault.'
          : 'This will permanently delete the empty folder "$folderName" from '
              'your vault.';
      return AlertDialog(
        title: const Text('Delete Folder?'),
        content: Text(warning),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

/// Dialog for customizing a folder's icon and tint color stored in
/// `.readme/collections.json`.
Future<({String? iconName, String? colorHex})?> showCustomizeFolderDialog(
  BuildContext context, {
  required ShelfRecord shelf,
}) {
  return showDialog<({String? iconName, String? colorHex})>(
    context: context,
    builder: (_) => _CustomizeFolderDialog(shelf: shelf),
  );
}

class _CustomizeFolderDialog extends StatefulWidget {
  const _CustomizeFolderDialog({required this.shelf});

  final ShelfRecord shelf;

  @override
  State<_CustomizeFolderDialog> createState() => _CustomizeFolderDialogState();
}

class _CustomizeFolderDialogState extends State<_CustomizeFolderDialog> {
  late String? _iconName = widget.shelf.iconName ?? 'folder';
  late String? _colorHex = widget.shelf.colorHex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final previewColor = parseShelfColor(_colorHex, colors.primary);
    final previewIcon = shelfIconForName(_iconName);

    return AlertDialog(
      title: const Text('Customize Folder'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: previewColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(previewIcon, color: previewColor, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.shelf.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Color', style: theme.textTheme.labelLarge),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final option in kShelfColorOptions)
                    _ColorSwatchButton(
                      color: option.color ?? colors.primary,
                      label: option.label,
                      selected: _colorHex == option.hex,
                      onTap: () => setState(() => _colorHex = option.hex),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Icon', style: theme.textTheme.labelLarge),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in kShelfIconOptions)
                    _IconChoiceButton(
                      icon: option.icon,
                      label: option.label,
                      tint: previewColor,
                      selected: _iconName == option.name,
                      onTap: () => setState(() => _iconName = option.name),
                    ),
                ],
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
          onPressed: () => Navigator.of(context).pop(
            (iconName: _iconName, colorHex: _colorHex),
          ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _ColorSwatchButton extends StatelessWidget {
  const _ColorSwatchButton({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: selected
                ? Border.all(color: colors.onSurface, width: 2.5)
                : Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.6),
                  ),
          ),
          child: selected
              ? Icon(
                  Icons.check_rounded,
                  size: 20,
                  color: ThemeData.estimateBrightnessForColor(color) ==
                          Brightness.dark
                      ? Colors.white
                      : const Color(0xFF111318),
                )
              : null,
        ),
      ),
    );
  }
}

class _IconChoiceButton extends StatelessWidget {
  const _IconChoiceButton({
    required this.icon,
    required this.label,
    required this.tint,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: selected
                  ? tint.withValues(alpha: 0.18)
                  : colors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? tint : colors.outlineVariant,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Icon(
              icon,
              size: 22,
              color: selected ? tint : colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Dialog letting the user move a book file to another folder (or Vault root).
Future<String?> showMoveBookToFolderDialog(
  BuildContext context, {
  required BookRecord book,
  required List<({String label, String relPath})> destinations,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) {
      final theme = Theme.of(dialogContext);
      final colors = theme.colorScheme;
      return AlertDialog(
        title: const Text('Move to Folder'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 420),
          child: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: destinations.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (_, index) {
                      final dest = destinations[index];
                      final isCurrent = dest.relPath == book.shelfRelPath;
                      return ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        tileColor: isCurrent
                            ? colors.primaryContainer.withValues(alpha: 0.4)
                            : null,
                        leading: Icon(
                          dest.relPath.isEmpty
                              ? Icons.home_rounded
                              : Icons.folder_rounded,
                          color:
                              isCurrent ? colors.primary : colors.onSurfaceVariant,
                        ),
                        title: Text(
                          dest.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: isCurrent
                            ? Text(
                                'Current',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: colors.primary,
                                ),
                              )
                            : null,
                        onTap: isCurrent
                            ? null
                            : () =>
                                Navigator.of(dialogContext).pop(dest.relPath),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
        ],
      );
    },
  );
}

/// Dialog for creating or editing a user collection's name and description.
Future<({String name, String description})?> showCollectionEditorDialog(
  BuildContext context, {
  CollectionRecord? existing,
}) {
  return showDialog<({String name, String description})>(
    context: context,
    builder: (_) => _CollectionEditorDialog(existing: existing),
  );
}

class _CollectionEditorDialog extends StatefulWidget {
  const _CollectionEditorDialog({this.existing});

  final CollectionRecord? existing;

  @override
  State<_CollectionEditorDialog> createState() =>
      _CollectionEditorDialogState();
}

class _CollectionEditorDialogState extends State<_CollectionEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController =
      TextEditingController(text: widget.existing?.name ?? '');
  late final TextEditingController _descriptionController =
      TextEditingController(text: widget.existing?.description ?? '');

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop((
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Collection' : 'New Collection'),
      content: Form(
        key: _formKey,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Collection name',
                  hintText: 'e.g. Summer Reading',
                ),
                validator: (value) {
                  if ((value?.trim() ?? '').isEmpty) {
                    return 'Enter a collection name.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                textInputAction: TextInputAction.done,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: 'Short note about this list',
                ),
                onFieldSubmitted: (_) => _submit(),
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
          onPressed: _submit,
          child: Text(isEdit ? 'Save' : 'Create'),
        ),
      ],
    );
  }
}

/// Confirms deleting a user collection (books in the vault are untouched).
Future<bool> showDeleteCollectionDialog(
  BuildContext context, {
  required String name,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final colors = Theme.of(dialogContext).colorScheme;
      return AlertDialog(
        title: const Text('Delete Collection?'),
        content: Text(
          'Remove "$name"? Your book files in the vault will not be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}

/// Searchable multi-select picker dialog for choosing books in a collection.
Future<List<String>?> showAddBooksToCollectionDialog(
  BuildContext context, {
  required CollectionRecord collection,
  required List<BookRecord> allBooks,
  required Map<String, String?> coverPaths,
}) {
  return showDialog<List<String>>(
    context: context,
    builder: (_) => _AddBooksToCollectionDialog(
      collection: collection,
      allBooks: allBooks,
      coverPaths: coverPaths,
    ),
  );
}

class _AddBooksToCollectionDialog extends StatefulWidget {
  const _AddBooksToCollectionDialog({
    required this.collection,
    required this.allBooks,
    required this.coverPaths,
  });

  final CollectionRecord collection;
  final List<BookRecord> allBooks;
  final Map<String, String?> coverPaths;

  @override
  State<_AddBooksToCollectionDialog> createState() =>
      _AddBooksToCollectionDialogState();
}

class _AddBooksToCollectionDialogState
    extends State<_AddBooksToCollectionDialog> {
  final TextEditingController _searchController = TextEditingController();
  late final Set<String> _selectedIds = Set<String>.from(
    widget.collection.bookIds,
  );
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      final next = _searchController.text.trim().toLowerCase();
      if (next != _query) {
        setState(() => _query = next);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final filtered = widget.allBooks.where((book) {
      if (_query.isEmpty) return true;
      return book.title.toLowerCase().contains(_query) ||
          book.author.toLowerCase().contains(_query) ||
          book.fileName.toLowerCase().contains(_query);
    }).toList()
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));

    return AlertDialog(
      title: Text(
        'Books in ${widget.collection.name}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 480),
        child: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search books...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: _searchController.clear,
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            widget.allBooks.isEmpty
                                ? 'No books in your vault yet.'
                                : 'No matching books.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        itemBuilder: (_, index) {
                          final book = filtered[index];
                          final checked = _selectedIds.contains(book.bookId);
                          return CheckboxListTile(
                            value: checked,
                            dense: true,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            secondary: BookCoverWidget(
                              book: book,
                              coverFilePath: widget.coverPaths[book.bookId],
                              width: 30,
                              height: 44,
                              borderRadius: BorderRadius.circular(5),
                              showFormatBadge: false,
                            ),
                            title: Text(
                              book.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: book.author.trim().isEmpty
                                ? null
                                : Text(
                                    book.author,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                            onChanged: (value) {
                              setState(() {
                                if (value ?? false) {
                                  _selectedIds.add(book.bookId);
                                } else {
                                  _selectedIds.remove(book.bookId);
                                }
                              });
                            },
                          );
                        },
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
          onPressed: () {
            // Preserve existing order for retained books, append newly added.
            final ordered = <String>[
              for (final id in widget.collection.bookIds)
                if (_selectedIds.contains(id)) id,
              for (final id in _selectedIds)
                if (!widget.collection.bookIds.contains(id)) id,
            ];
            Navigator.of(context).pop(ordered);
          },
          child: Text('Save (${_selectedIds.length})'),
        ),
      ],
    );
  }
}

class _SingleNameDialog extends StatefulWidget {
  const _SingleNameDialog({
    required this.title,
    this.subtitle,
    required this.label,
    this.hintText,
    this.initialValue = '',
    required this.confirmLabel,
    required this.validator,
  });

  final String title;
  final String? subtitle;
  final String label;
  final String? hintText;
  final String initialValue;
  final String confirmLabel;
  final FormFieldValidator<String> validator;

  @override
  State<_SingleNameDialog> createState() => _SingleNameDialogState();
}

class _SingleNameDialogState extends State<_SingleNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.subtitle != null) ...[
              Text(
                widget.subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextFormField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: widget.label,
                hintText: widget.hintText,
              ),
              validator: widget.validator,
              onFieldSubmitted: (_) => _submit(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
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
