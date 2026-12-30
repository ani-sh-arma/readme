import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/widgets/pressable_scale.dart';
import 'package:readme/core/widgets/state_views.dart';
import 'package:readme/data/repositories/vault_repository.dart';

import '../cubit/vault_browser_cubit.dart';
import '../cubit/vault_browser_state.dart';
import 'vault_browser_dialogs.dart';
import 'vault_browser_widgets.dart';

/// Vault Browser screen exposing real vault Folders/Shelves, Collections
/// (built-in Smart Lists + custom user collections), and Tags.
class VaultBrowserScreen extends StatelessWidget {
  const VaultBrowserScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<VaultBrowserCubit>(
      create: (ctx) => VaultBrowserCubit(
        vaultRepo: ctx.read<VaultRepository>(),
      ),
      child: const _VaultBrowserView(),
    );
  }
}

class _VaultBrowserView extends StatelessWidget {
  const _VaultBrowserView();

  void _showSnack(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _onCreateFolder(
    BuildContext context,
    VaultBrowserState state,
  ) async {
    final cubit = context.read<VaultBrowserCubit>();
    final parentLabel = state.breadcrumbs.last.label;
    final name = await showCreateFolderDialog(
      context,
      parentLabel: parentLabel,
    );
    if (name == null || !context.mounted) return;
    final ok = await cubit.createFolder(name);
    if (ok && context.mounted) {
      _showSnack(context, 'Created folder "$name"');
    }
  }

  Future<void> _onRenameFolder(
    BuildContext context,
    ShelfRecord shelf,
  ) async {
    final cubit = context.read<VaultBrowserCubit>();
    final newName = await showRenameFolderDialog(
      context,
      currentName: shelf.name,
    );
    if (newName == null || newName == shelf.name || !context.mounted) return;
    final ok = await cubit.renameFolder(shelf.relPath, newName);
    if (ok && context.mounted) {
      _showSnack(context, 'Renamed to "$newName"');
    }
  }

  Future<void> _onCustomizeFolder(
    BuildContext context,
    ShelfRecord shelf,
  ) async {
    final cubit = context.read<VaultBrowserCubit>();
    final result = await showCustomizeFolderDialog(context, shelf: shelf);
    if (result == null || !context.mounted) return;
    final ok = await cubit.updateFolderAppearance(
      shelf.relPath,
      iconName: result.iconName,
      colorHex: result.colorHex,
    );
    if (ok && context.mounted) {
      _showSnack(context, 'Updated "${shelf.name}" appearance');
    }
  }

  Future<void> _onDeleteFolder(
    BuildContext context,
    ShelfRecord shelf,
    int bookCount,
  ) async {
    final cubit = context.read<VaultBrowserCubit>();
    final confirmed = await showDeleteFolderDialog(
      context,
      folderName: shelf.name,
      bookCount: bookCount,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await cubit.deleteFolder(shelf.relPath);
    if (ok && context.mounted) {
      _showSnack(context, 'Deleted folder "${shelf.name}"');
    }
  }

  Future<void> _onMoveBook(
    BuildContext context,
    VaultBrowserState state,
    BookRecord book,
  ) async {
    final cubit = context.read<VaultBrowserCubit>();
    final target = await showMoveBookToFolderDialog(
      context,
      book: book,
      destinations: state.allFolderDestinations,
    );
    if (target == null || !context.mounted) return;
    final ok = await cubit.moveBookToFolder(book.bookId, target);
    if (ok && context.mounted) {
      final destLabel = target.isEmpty ? state.vaultName : target;
      _showSnack(context, 'Moved "${book.title}" to $destLabel');
    }
  }

  Future<void> _onCreateCollection(BuildContext context) async {
    final cubit = context.read<VaultBrowserCubit>();
    final result = await showCollectionEditorDialog(context);
    if (result == null || !context.mounted) return;
    final ok = await cubit.createCollection(
      result.name,
      description: result.description,
    );
    if (ok && context.mounted) {
      _showSnack(context, 'Created collection "${result.name}"');
    }
  }

  Future<void> _onRenameCollection(
    BuildContext context,
    CollectionRecord collection,
  ) async {
    final cubit = context.read<VaultBrowserCubit>();
    final result = await showCollectionEditorDialog(
      context,
      existing: collection,
    );
    if (result == null || !context.mounted) return;
    final ok = await cubit.renameCollection(
      collection,
      result.name,
      description: result.description,
    );
    if (ok && context.mounted) {
      _showSnack(context, 'Updated "${result.name}"');
    }
  }

  Future<void> _onDeleteCollection(
    BuildContext context,
    CollectionRecord collection,
  ) async {
    final cubit = context.read<VaultBrowserCubit>();
    final confirmed = await showDeleteCollectionDialog(
      context,
      name: collection.name,
    );
    if (!confirmed || !context.mounted) return;
    final ok = await cubit.deleteCollection(collection.id);
    if (ok && context.mounted) {
      _showSnack(context, 'Deleted collection "${collection.name}"');
    }
  }

  Future<void> _onEditCollectionBooks(
    BuildContext context,
    VaultBrowserState state,
    CollectionRecord collection,
  ) async {
    final cubit = context.read<VaultBrowserCubit>();
    final updatedIds = await showAddBooksToCollectionDialog(
      context,
      collection: collection,
      allBooks: state.activeBooks,
      coverPaths: state.coverPaths,
    );
    if (updatedIds == null || !context.mounted) return;
    final ok = await cubit.setCollectionBooks(collection.id, updatedIds);
    if (ok && context.mounted) {
      _showSnack(context, 'Updated books in "${collection.name}"');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<VaultBrowserCubit, VaultBrowserState>(
      listenWhen: (prev, curr) => curr.error != null && curr.error != prev.error,
      listener: (context, state) {
        final error = state.error;
        if (error != null) {
          _showSnack(context, error);
          context.read<VaultBrowserCubit>().clearError();
        }
      },
      builder: (context, state) {
        final cubit = context.read<VaultBrowserCubit>();
        final canPopSubfolder = state.section == VaultBrowserSection.folders &&
            state.currentFolderRelPath.isNotEmpty;
        final canPopCollectionDetail =
            state.section == VaultBrowserSection.collections &&
                (state.selectedCollectionId != null ||
                    state.selectedSmartList != null);

        final showAddButton = state.section == VaultBrowserSection.folders ||
            state.section == VaultBrowserSection.collections;

        return PopScope(
          canPop: !canPopSubfolder && !canPopCollectionDetail,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (canPopSubfolder) {
              cubit.navigateUp();
            } else if (canPopCollectionDetail) {
              cubit
                ..selectCollection(null)
                ..selectSmartList(null);
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Vault'),
              actions: [
                IconButton(
                  tooltip: 'Rescan vault',
                  onPressed: state.syncProgress.isScanning
                      ? null
                      : () => cubit.syncNow(),
                  icon: state.syncProgress.isScanning
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : const Icon(Icons.refresh_rounded),
                ),
                if (showAddButton)
                  IconButton(
                    tooltip: state.section == VaultBrowserSection.folders
                        ? 'New Folder'
                        : 'New Collection',
                    onPressed: state.isBusy
                        ? null
                        : () {
                            if (state.section == VaultBrowserSection.folders) {
                              _onCreateFolder(context, state);
                            } else {
                              _onCreateCollection(context);
                            }
                          },
                    icon: const Icon(Icons.add_rounded),
                  ),
                const SizedBox(width: 4),
              ],
            ),
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: _SectionSegmentedControl(
                      selected: state.section,
                      onChanged: (section) {
                        HapticFeedback.selectionClick();
                        cubit.selectSection(section);
                      },
                    ),
                  ),
                  Expanded(
                    child: state.isLoading
                        ? const LoadingStateView(label: 'Loading vault...')
                        : switch (state.section) {
                            VaultBrowserSection.folders => _FoldersSection(
                                state: state,
                                onRescan: cubit.syncNow,
                                onOpenFolder: cubit.openFolder,
                                onCreateFolder: () =>
                                    _onCreateFolder(context, state),
                                onRenameFolder: (shelf) =>
                                    _onRenameFolder(context, shelf),
                                onCustomizeFolder: (shelf) =>
                                    _onCustomizeFolder(context, shelf),
                                onDeleteFolder: (shelf, count) =>
                                    _onDeleteFolder(context, shelf, count),
                                onMoveBook: (book) =>
                                    _onMoveBook(context, state, book),
                                onToggleFavorite: (book) =>
                                    cubit.toggleFavorite(book.bookId),
                              ),
                            VaultBrowserSection.collections =>
                              _CollectionsSection(
                                state: state,
                                onCreateCollection: () =>
                                    _onCreateCollection(context),
                                onRenameCollection: (c) =>
                                    _onRenameCollection(context, c),
                                onDeleteCollection: (c) =>
                                    _onDeleteCollection(context, c),
                                onEditCollectionBooks: (c) =>
                                    _onEditCollectionBooks(context, state, c),
                                onSelectCollection: cubit.selectCollection,
                                onSelectSmartList: cubit.selectSmartList,
                                onMoveBook: (book) =>
                                    _onMoveBook(context, state, book),
                                onToggleFavorite: (book) =>
                                    cubit.toggleFavorite(book.bookId),
                                onRemoveFromCollection:
                                    (collectionId, bookId) =>
                                        cubit.removeBookFromCollection(
                                  collectionId,
                                  bookId,
                                ),
                              ),
                            VaultBrowserSection.tags => _TagsSection(
                                state: state,
                                onSelectTag: cubit.selectTag,
                                onMoveBook: (book) =>
                                    _onMoveBook(context, state, book),
                                onToggleFavorite: (book) =>
                                    cubit.toggleFavorite(book.bookId),
                              ),
                          },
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

class _SectionSegmentedControl extends StatelessWidget {
  const _SectionSegmentedControl({
    required this.selected,
    required this.onChanged,
  });

  final VaultBrowserSection selected;
  final ValueChanged<VaultBrowserSection> onChanged;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final showIcons = constraints.maxWidth >= 420 && textScale <= 1.2;
        return SegmentedButton<VaultBrowserSection>(
          showSelectedIcon: false,
          selected: {selected},
          onSelectionChanged: (selection) {
            if (selection.isNotEmpty) {
              onChanged(selection.first);
            }
          },
          segments: [
            ButtonSegment<VaultBrowserSection>(
              value: VaultBrowserSection.folders,
              icon: showIcons ? const Icon(Icons.folder_outlined, size: 18) : null,
              label: const Text(
                'Folders',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ButtonSegment<VaultBrowserSection>(
              value: VaultBrowserSection.collections,
              icon: showIcons
                  ? const Icon(Icons.collections_bookmark_outlined, size: 18)
                  : null,
              label: const Text(
                'Collections',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ButtonSegment<VaultBrowserSection>(
              value: VaultBrowserSection.tags,
              icon: showIcons ? const Icon(Icons.label_outline_rounded, size: 18) : null,
              label: const Text(
                'Tags',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// Folders section
// -----------------------------------------------------------------------------

class _FoldersSection extends StatelessWidget {
  const _FoldersSection({
    required this.state,
    required this.onRescan,
    required this.onOpenFolder,
    required this.onCreateFolder,
    required this.onRenameFolder,
    required this.onCustomizeFolder,
    required this.onDeleteFolder,
    required this.onMoveBook,
    required this.onToggleFavorite,
  });

  final VaultBrowserState state;
  final Future<void> Function() onRescan;
  final ValueChanged<String> onOpenFolder;
  final VoidCallback onCreateFolder;
  final ValueChanged<ShelfRecord> onRenameFolder;
  final ValueChanged<ShelfRecord> onCustomizeFolder;
  final void Function(ShelfRecord shelf, int bookCount) onDeleteFolder;
  final ValueChanged<BookRecord> onMoveBook;
  final ValueChanged<BookRecord> onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final childShelves = state.childShelves;
    final folderBooks = state.booksInCurrentFolder;
    final isInsideSubfolder = state.currentFolderRelPath.isNotEmpty;
    final isEmpty = childShelves.isEmpty && folderBooks.isEmpty;

    return RefreshIndicator(
      onRefresh: onRescan,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            sliver: SliverToBoxAdapter(
              child: VaultStatusHeader(
                vaultName: state.vaultName,
                vaultDescriptor: state.vaultDescriptor,
                bookCount: state.activeBooks.length,
                folderCount: state.shelves.length,
                syncProgress: state.syncProgress,
                onRescan: onRescan,
              ),
            ),
          ),
          if (isInsideSubfolder)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 2, 12, 8),
              sliver: SliverToBoxAdapter(
                child: FolderBreadcrumbBar(
                  breadcrumbs: state.breadcrumbs,
                  onSelect: onOpenFolder,
                ),
              ),
            ),
          if (isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyStateView(
                icon: Icons.create_new_folder_outlined,
                title: isInsideSubfolder
                    ? 'This folder is empty'
                    : 'No folders or books yet',
                subtitle: isInsideSubfolder
                    ? 'Create a subfolder here or move books into this folder.'
                    : 'Create folders to organize your vault or drop books into your vault directory.',
                actionLabel: 'Create Folder',
                onAction: onCreateFolder,
              ),
            )
          else ...[
            if (childShelves.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Folders (${childShelves.length})',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final textScale =
                        MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
                    final crossAxisCount =
                        constraints.crossAxisExtent >= 680 && textScale <= 1.3
                            ? 3
                            : (constraints.crossAxisExtent >= 420 &&
                                    textScale <= 1.25
                                ? 2
                                : 1);

                    if (crossAxisCount == 1) {
                      return SliverList.separated(
                        itemCount: childShelves.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final shelf = childShelves[index];
                          final count = state.bookCountInFolder(shelf.relPath);
                          return FolderCard(
                            shelf: shelf,
                            bookCount: count,
                            previewBooks:
                                state.previewBooksForFolder(shelf.relPath),
                            coverPaths: state.coverPaths,
                            onTap: () => onOpenFolder(shelf.relPath),
                            onMenuAction: (action) =>
                                _handleFolderAction(action, shelf, count),
                          );
                        },
                      );
                    }

                    final rows = <Widget>[];
                    for (var i = 0; i < childShelves.length; i += crossAxisCount) {
                      final rowItems = childShelves
                          .skip(i)
                          .take(crossAxisCount)
                          .toList(growable: false);
                      rows.add(
                        Padding(
                          padding: EdgeInsets.only(
                            bottom:
                                i + crossAxisCount < childShelves.length ? 10 : 0,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var j = 0; j < crossAxisCount; j++) ...[
                                if (j > 0) const SizedBox(width: 10),
                                Expanded(
                                  child: j < rowItems.length
                                      ? _buildFolderCard(rowItems[j])
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }
                    return SliverList.list(children: rows);
                  },
                ),
              ),
            ],
            if (folderBooks.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    isInsideSubfolder
                        ? 'Books in this folder (${folderBooks.length})'
                        : 'Books at vault root (${folderBooks.length})',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.separated(
                  itemCount: folderBooks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final book = folderBooks[index];
                    return VaultBookRow(
                      book: book,
                      coverFilePath: state.coverPaths[book.bookId],
                      onOpenReader: () =>
                          context.push('/reader/${book.bookId}'),
                      onOpenDetails: () => context.push('/book/${book.bookId}'),
                      onMoveToFolder: () => onMoveBook(book),
                      onToggleFavorite: () => onToggleFavorite(book),
                    );
                  },
                ),
              ),
            ] else
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ],
      ),
    );
  }

  Widget _buildFolderCard(ShelfRecord shelf) {
    final count = state.bookCountInFolder(shelf.relPath);
    return FolderCard(
      shelf: shelf,
      bookCount: count,
      previewBooks: state.previewBooksForFolder(shelf.relPath),
      coverPaths: state.coverPaths,
      onTap: () => onOpenFolder(shelf.relPath),
      onMenuAction: (action) => _handleFolderAction(action, shelf, count),
    );
  }

  void _handleFolderAction(
    FolderMenuAction action,
    ShelfRecord shelf,
    int count,
  ) {
    switch (action) {
      case FolderMenuAction.rename:
        onRenameFolder(shelf);
      case FolderMenuAction.customize:
        onCustomizeFolder(shelf);
      case FolderMenuAction.delete:
        onDeleteFolder(shelf, count);
    }
  }
}

// -----------------------------------------------------------------------------
// Collections section
// -----------------------------------------------------------------------------

enum _CollectionMenuAction { addBooks, rename, delete }

class _CollectionsSection extends StatelessWidget {
  const _CollectionsSection({
    required this.state,
    required this.onCreateCollection,
    required this.onRenameCollection,
    required this.onDeleteCollection,
    required this.onEditCollectionBooks,
    required this.onSelectCollection,
    required this.onSelectSmartList,
    required this.onMoveBook,
    required this.onToggleFavorite,
    required this.onRemoveFromCollection,
  });

  final VaultBrowserState state;
  final VoidCallback onCreateCollection;
  final ValueChanged<CollectionRecord> onRenameCollection;
  final ValueChanged<CollectionRecord> onDeleteCollection;
  final ValueChanged<CollectionRecord> onEditCollectionBooks;
  final ValueChanged<String?> onSelectCollection;
  final ValueChanged<SmartCollectionKind?> onSelectSmartList;
  final ValueChanged<BookRecord> onMoveBook;
  final ValueChanged<BookRecord> onToggleFavorite;
  final void Function(String collectionId, String bookId)
      onRemoveFromCollection;

  @override
  Widget build(BuildContext context) {
    final selectedSmart = state.selectedSmartList;
    if (selectedSmart != null) {
      return _SmartListDetailView(
        kind: selectedSmart,
        books: state.booksForSmartList(selectedSmart),
        coverPaths: state.coverPaths,
        onBack: () => onSelectSmartList(null),
        onMoveBook: onMoveBook,
        onToggleFavorite: onToggleFavorite,
      );
    }

    final selectedCollection = state.selectedCollection;
    if (selectedCollection != null) {
      return _CollectionDetailView(
        collection: selectedCollection,
        books: state.booksForCollection(selectedCollection),
        coverPaths: state.coverPaths,
        onBack: () => onSelectCollection(null),
        onAddBooks: () => onEditCollectionBooks(selectedCollection),
        onRename: () => onRenameCollection(selectedCollection),
        onDelete: () => onDeleteCollection(selectedCollection),
        onMoveBook: onMoveBook,
        onToggleFavorite: onToggleFavorite,
        onRemoveBook: (bookId) =>
            onRemoveFromCollection(selectedCollection.id, bookId),
      );
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final collections = state.activeCollections;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Text(
              'Smart Lists',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverLayoutBuilder(
            builder: (context, constraints) {
              final textScale =
                  MediaQuery.textScalerOf(context).scale(14.0) / 14.0;
              final columns = constraints.crossAxisExtent >= 640 && textScale <= 1.3
                  ? 4
                  : (textScale <= 1.5 ? 2 : 1);
              const kinds = SmartCollectionKind.values;
              final rows = <Widget>[];
              for (var i = 0; i < kinds.length; i += columns) {
                final slice = kinds.skip(i).take(columns).toList();
                rows.add(
                  Padding(
                    padding: EdgeInsets.only(
                      bottom: i + columns < kinds.length ? 10 : 0,
                    ),
                    child: Row(
                      children: [
                        for (var j = 0; j < columns; j++) ...[
                          if (j > 0) const SizedBox(width: 10),
                          Expanded(
                            child: j < slice.length
                                ? _SmartListCard(
                                    kind: slice[j],
                                    count:
                                        state.booksForSmartList(slice[j]).length,
                                    onTap: () => onSelectSmartList(slice[j]),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }
              return SliverList.list(children: rows);
            },
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Custom Collections (${collections.length})',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onCreateCollection,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New'),
                ),
              ],
            ),
          ),
        ),
        if (collections.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            sliver: SliverToBoxAdapter(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.collections_bookmark_outlined,
                        size: 32,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No custom collections yet',
                        style: theme.textTheme.titleSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Group books across folders without moving files on disk.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),
                      FilledButton.tonalIcon(
                        onPressed: onCreateCollection,
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Create Collection'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverList.separated(
              itemCount: collections.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final collection = collections[index];
                final matchedBooks = state.booksForCollection(collection);
                return _CollectionCard(
                  collection: collection,
                  books: matchedBooks,
                  coverPaths: state.coverPaths,
                  onTap: () => onSelectCollection(collection.id),
                  onAddBooks: () => onEditCollectionBooks(collection),
                  onRename: () => onRenameCollection(collection),
                  onDelete: () => onDeleteCollection(collection),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _SmartListCard extends StatelessWidget {
  const _SmartListCard({
    required this.kind,
    required this.count,
    required this.onTap,
  });

  final SmartCollectionKind kind;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (icon, tint) = switch (kind) {
      SmartCollectionKind.favourites => (
          Icons.favorite_rounded,
          const Color(0xFFBE185D),
        ),
      SmartCollectionKind.readingNow => (
          Icons.auto_stories_rounded,
          colors.primary,
        ),
      SmartCollectionKind.wantToRead => (
          Icons.bookmark_rounded,
          const Color(0xFFB45309),
        ),
      SmartCollectionKind.finished => (
          Icons.check_circle_rounded,
          const Color(0xFF0F766E),
        ),
    };

    return PressableScale(
      onPressed: onTap,
      minTouchTarget: false,
      semanticLabel: '${kind.label}, $count books',
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: tint),
                  ),
                  const Spacer(),
                  Text(
                    '$count',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                kind.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({
    required this.collection,
    required this.books,
    required this.coverPaths,
    required this.onTap,
    required this.onAddBooks,
    required this.onRename,
    required this.onDelete,
  });

  final CollectionRecord collection;
  final List<BookRecord> books;
  final Map<String, String?> coverPaths;
  final VoidCallback onTap;
  final VoidCallback onAddBooks;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final description = collection.description.trim();

    return PressableScale(
      onPressed: onTap,
      minTouchTarget: false,
      child: Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (books.isNotEmpty)
                    MiniCoverStrip(
                      books: books,
                      coverPaths: coverPaths,
                      coverWidth: 32,
                      coverHeight: 46,
                    )
                  else
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colors.primaryContainer.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.collections_bookmark_rounded,
                        size: 22,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          collection.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${books.length} ${books.length == 1 ? 'book' : 'books'}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  PopupMenuButton<_CollectionMenuAction>(
                    tooltip: 'Collection options',
                    icon: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                    onSelected: (action) {
                      switch (action) {
                        case _CollectionMenuAction.addBooks:
                          onAddBooks();
                        case _CollectionMenuAction.rename:
                          onRename();
                        case _CollectionMenuAction.delete:
                          onDelete();
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: _CollectionMenuAction.addBooks,
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.playlist_add_rounded, size: 20),
                          title: Text('Add Books'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: _CollectionMenuAction.rename,
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.edit_rounded, size: 20),
                          title: Text('Rename'),
                        ),
                      ),
                      PopupMenuItem(
                        value: _CollectionMenuAction.delete,
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: colors.error,
                          ),
                          title: Text(
                            'Delete',
                            style: TextStyle(color: colors.error),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  TextButton.icon(
                    onPressed: onAddBooks,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Books'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmartListDetailView extends StatelessWidget {
  const _SmartListDetailView({
    required this.kind,
    required this.books,
    required this.coverPaths,
    required this.onBack,
    required this.onMoveBook,
    required this.onToggleFavorite,
  });

  final SmartCollectionKind kind;
  final List<BookRecord> books;
  final Map<String, String?> coverPaths;
  final VoidCallback onBack;
  final ValueChanged<BookRecord> onMoveBook;
  final ValueChanged<BookRecord> onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 16, 8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Back to collections',
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kind.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      '${books.length} ${books.length == 1 ? 'book' : 'books'} · ${kind.subtitle}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: books.isEmpty
              ? EmptyStateView(
                  icon: Icons.collections_bookmark_outlined,
                  title: 'No books in ${kind.label}',
                  subtitle: kind.subtitle,
                  actionLabel: 'Back to Collections',
                  onAction: onBack,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: books.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return VaultBookRow(
                      book: book,
                      coverFilePath: coverPaths[book.bookId],
                      showFolderChip: true,
                      onOpenReader: () =>
                          context.push('/reader/${book.bookId}'),
                      onOpenDetails: () => context.push('/book/${book.bookId}'),
                      onMoveToFolder: () => onMoveBook(book),
                      onToggleFavorite: () => onToggleFavorite(book),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _CollectionDetailView extends StatelessWidget {
  const _CollectionDetailView({
    required this.collection,
    required this.books,
    required this.coverPaths,
    required this.onBack,
    required this.onAddBooks,
    required this.onRename,
    required this.onDelete,
    required this.onMoveBook,
    required this.onToggleFavorite,
    required this.onRemoveBook,
  });

  final CollectionRecord collection;
  final List<BookRecord> books;
  final Map<String, String?> coverPaths;
  final VoidCallback onBack;
  final VoidCallback onAddBooks;
  final VoidCallback onRename;
  final VoidCallback onDelete;
  final ValueChanged<BookRecord> onMoveBook;
  final ValueChanged<BookRecord> onToggleFavorite;
  final ValueChanged<String> onRemoveBook;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Back to collections',
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      collection.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      '${books.length} ${books.length == 1 ? 'book' : 'books'}'
                      '${collection.description.trim().isEmpty ? '' : ' · ${collection.description.trim()}'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Add books',
                onPressed: onAddBooks,
                icon: const Icon(Icons.playlist_add_rounded),
              ),
              PopupMenuButton<_CollectionMenuAction>(
                tooltip: 'Collection options',
                onSelected: (action) {
                  switch (action) {
                    case _CollectionMenuAction.addBooks:
                      onAddBooks();
                    case _CollectionMenuAction.rename:
                      onRename();
                    case _CollectionMenuAction.delete:
                      onDelete();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: _CollectionMenuAction.rename,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.edit_rounded, size: 20),
                      title: Text('Rename'),
                    ),
                  ),
                  PopupMenuItem(
                    value: _CollectionMenuAction.delete,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: colors.error,
                      ),
                      title: Text(
                        'Delete',
                        style: TextStyle(color: colors.error),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: books.isEmpty
              ? EmptyStateView(
                  icon: Icons.playlist_add_rounded,
                  title: 'No books in "${collection.name}"',
                  subtitle: 'Add books from anywhere in your vault.',
                  actionLabel: 'Add Books',
                  onAction: onAddBooks,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: books.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final book = books[index];
                    return VaultBookRow(
                      book: book,
                      coverFilePath: coverPaths[book.bookId],
                      showFolderChip: true,
                      onOpenReader: () =>
                          context.push('/reader/${book.bookId}'),
                      onOpenDetails: () => context.push('/book/${book.bookId}'),
                      onMoveToFolder: () => onMoveBook(book),
                      onToggleFavorite: () => onToggleFavorite(book),
                      onRemoveFromCollection: () => onRemoveBook(book.bookId),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Tags section
// -----------------------------------------------------------------------------

class _TagsSection extends StatefulWidget {
  const _TagsSection({
    required this.state,
    required this.onSelectTag,
    required this.onMoveBook,
    required this.onToggleFavorite,
  });

  final VaultBrowserState state;
  final ValueChanged<String?> onSelectTag;
  final ValueChanged<BookRecord> onMoveBook;
  final ValueChanged<BookRecord> onToggleFavorite;

  @override
  State<_TagsSection> createState() => _TagsSectionState();
}

class _TagsSectionState extends State<_TagsSection> {
  final TextEditingController _searchController = TextEditingController();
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
    final allTags = widget.state.tagCounts;

    if (allTags.isEmpty) {
      return const EmptyStateView(
        icon: Icons.label_outline_rounded,
        title: 'No tags yet',
        subtitle: 'Add tags on any book’s details page to browse them here.',
      );
    }

    final filteredTags = allTags.entries
        .where(
          (entry) => _query.isEmpty || entry.key.toLowerCase().contains(_query),
        )
        .toList(growable: false);

    final selectedTag = widget.state.selectedTag;
    final matchedBooks = widget.state.booksForSelectedTag;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          sliver: SliverToBoxAdapter(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Filter tags...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear filter',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: _searchController.clear,
                      ),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: filteredTags.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'No tags matching "$_query".',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  )
                : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final entry in filteredTags)
                        FilterChip(
                          selected: selectedTag != null &&
                              selectedTag.toLowerCase() ==
                                  entry.key.toLowerCase(),
                          label: Text('#${entry.key} (${entry.value})'),
                          onSelected: (isSelected) {
                            HapticFeedback.selectionClick();
                            widget.onSelectTag(isSelected ? entry.key : null);
                          },
                        ),
                    ],
                  ),
          ),
        ),
        if (selectedTag == null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            sliver: SliverToBoxAdapter(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.touch_app_outlined,
                        size: 20,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Tap a tag above to view its matching books.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        else ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '#$selectedTag (${matchedBooks.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  TextButton(
                    onPressed: () => widget.onSelectTag(null),
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ),
          ),
          if (matchedBooks.isEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'No books currently carry the tag "#$selectedTag".',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverList.separated(
                itemCount: matchedBooks.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final book = matchedBooks[index];
                  return VaultBookRow(
                    book: book,
                    coverFilePath: widget.state.coverPaths[book.bookId],
                    showFolderChip: true,
                    onOpenReader: () => context.push('/reader/${book.bookId}'),
                    onOpenDetails: () => context.push('/book/${book.bookId}'),
                    onMoveToFolder: () => widget.onMoveBook(book),
                    onToggleFavorite: () => widget.onToggleFavorite(book),
                  );
                },
              ),
            ),
        ],
      ],
    );
  }
}
