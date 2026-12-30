import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:readme/app/theme/motion_tokens.dart';
import 'package:readme/core/models/book_format.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reading_status.dart';
import 'package:readme/core/widgets/state_views.dart';
import 'package:readme/data/repositories/vault_repository.dart';

import '../cubit/library_cubit.dart';
import '../cubit/library_state.dart';
import '../widgets/book_card.dart';
import '../widgets/continue_reading_strip.dart';
import '../widgets/format_helpers.dart';
import '../widgets/library_sheets.dart';

/// Main vault Library screen with Continue Reading hero, FTS5 search,
/// sort/filter bar, responsive grid/compact/list views, and multi-select bulk actions.
class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LibraryCubit>(
      create: (context) => LibraryCubit(context.read<VaultRepository>()),
      child: const _LibraryView(),
    );
  }
}

class _LibraryView extends StatefulWidget {
  const _LibraryView();

  @override
  State<_LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<_LibraryView> {
  bool _searchOpen = false;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    final next = !_searchOpen;
    setState(() => _searchOpen = next);
    if (next) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    } else {
      _searchController.clear();
      _searchFocusNode.unfocus();
      context.read<LibraryCubit>().setSearchQuery('');
    }
  }

  void _clearSearchAndFilters() {
    _searchController.clear();
    if (_searchOpen) {
      _searchFocusNode.unfocus();
      setState(() => _searchOpen = false);
    }
    context.read<LibraryCubit>().clearSearchAndFilters();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _handleBookAction(
    BookRecord book,
    BookQuickAction action,
  ) async {
    final cubit = context.read<LibraryCubit>();
    try {
      switch (action) {
        case BookQuickAction.open:
          context.push('/reader/${book.bookId}');
        case BookQuickAction.details:
          context.push('/book/${book.bookId}');
        case BookQuickAction.moveToFolder:
          final target = await showShelfPickerSheet(
            context,
            shelves: cubit.state.shelves,
            currentShelfRelPath: book.shelfRelPath,
          );
          if (target == null || !mounted) return;
          await cubit.moveBookToShelf(book.bookId, target);
          _showMessage(
            target.isEmpty
                ? 'Moved "${book.title}" to Vault Root'
                : 'Moved "${book.title}" to $target',
          );
        case BookQuickAction.toggleFavorite:
          await cubit.toggleFavorite(book.bookId);
        case BookQuickAction.toggleStatus:
          final next = book.readingStatus == ReadingStatus.finished
              ? ReadingStatus.reading
              : ReadingStatus.finished;
          await cubit.setBookStatus(book.bookId, next);
          _showMessage('Marked as ${next.label}');
        case BookQuickAction.delete:
          final confirmed = await showDeleteBookDialog(context, book: book);
          if (!confirmed || !mounted) return;
          await cubit.deleteBook(book.bookId);
          _showMessage('Deleted "${book.fileName}"');
      }
    } catch (error) {
      _showMessage('Action failed: $error');
    }
  }

  Future<void> _openQuickActions(BookRecord book) async {
    final action = await showBookQuickActionsSheet(context, book: book);
    if (action == null || !mounted) return;
    await _handleBookAction(book, action);
  }

  Future<void> _handleBulkMove() async {
    final cubit = context.read<LibraryCubit>();
    final target = await showShelfPickerSheet(
      context,
      shelves: cubit.state.shelves,
      title: 'Move ${cubit.state.selectedBookIds.length} Books to Folder',
    );
    if (target == null || !mounted) return;
    try {
      final count = await cubit.bulkMoveToShelf(target);
      _showMessage(
        target.isEmpty
            ? 'Moved $count books to Vault Root'
            : 'Moved $count books to $target',
      );
    } catch (error) {
      _showMessage('Move failed: $error');
    }
  }

  Future<void> _handleBulkTag() async {
    final cubit = context.read<LibraryCubit>();
    final tag = await showTextInputDialog(
      context,
      title: 'Add Tag to Selected',
      label: 'Tag name',
      hintText: 'e.g. Sci-Fi, Classics',
      confirmLabel: 'Add Tag',
    );
    if (tag == null || !mounted) return;
    try {
      final count = await cubit.bulkAddTag(tag);
      _showMessage('Added "$tag" to $count books');
    } catch (error) {
      _showMessage('Tag update failed: $error');
    }
  }

  Future<void> _handleBulkStatus() async {
    final cubit = context.read<LibraryCubit>();
    final status = await showStatusPickerSheet(
      context,
      title: 'Set Status for ${cubit.state.selectedBookIds.length} Books',
    );
    if (status == null || !mounted) return;
    try {
      final count = await cubit.bulkSetStatus(status);
      _showMessage('Updated $count books to ${status.label}');
    } catch (error) {
      _showMessage('Status update failed: $error');
    }
  }

  Future<void> _handleBulkCollection() async {
    final cubit = context.read<LibraryCubit>();
    final col = await showCollectionPickerSheet(
      context,
      collections: cubit.state.collections,
    );
    if (col == null || !mounted) return;
    try {
      final count = await cubit.bulkAddToCollection(col.id);
      _showMessage('Added $count books to "${col.name}"');
    } catch (error) {
      _showMessage('Collection update failed: $error');
    }
  }

  Future<void> _pickVaultFolder() async {
    final repo = context.read<VaultRepository>();
    try {
      final handle = await repo.pickAndOpenVault();
      if (handle != null && mounted) {
        await context.read<LibraryCubit>().refresh();
      }
    } catch (error) {
      _showMessage('Could not open folder: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return BlocBuilder<LibraryCubit, LibraryState>(
      builder: (context, state) {
        final cubit = context.read<LibraryCubit>();
        final showHero = !state.hasActiveFilters &&
            state.searchQuery.trim().isEmpty &&
            state.continueReading.isNotEmpty;

        return PopScope(
          canPop: !state.isSelectionMode,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && state.isSelectionMode) {
              cubit.clearSelection();
            }
          },
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: RefreshIndicator(
                onRefresh: cubit.refresh,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    _buildAppBar(context, state, cubit),
                    if (state.syncProgress.isScanning)
                      SliverToBoxAdapter(
                        child: _SyncProgressBanner(state: state),
                      ),
                    if (state.syncProgress.isOffline)
                      SliverToBoxAdapter(
                        child: _OfflineVaultBanner(
                          onRetry: cubit.refresh,
                          onChangeFolder: _pickVaultFolder,
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: AnimatedSwitcher(
                        duration: reduceMotion
                            ? const Duration(milliseconds: 90)
                            : kDurationFast,
                        switchInCurve: kEaseOut,
                        switchOutCurve: kEaseOut.flipped,
                        transitionBuilder: (child, animation) {
                          if (reduceMotion) {
                            return FadeTransition(
                              opacity: animation,
                              child: child,
                            );
                          }
                          return FadeTransition(
                            opacity: animation,
                            child: ScaleTransition(
                              scale: Tween<double>(begin: 0.97, end: 1.0)
                                  .animate(animation),
                              alignment: Alignment.topCenter,
                              child: child,
                            ),
                          );
                        },
                        child: _searchOpen
                            ? Padding(
                                key: const ValueKey('search-bar-open'),
                                padding:
                                    const EdgeInsets.fromLTRB(16, 4, 16, 12),
                                child: SearchBar(
                                  controller: _searchController,
                                  focusNode: _searchFocusNode,
                                  elevation: const WidgetStatePropertyAll(0),
                                  hintText: 'Search title, author, tags…',
                                  leading: const Icon(Icons.search_rounded),
                                  trailing: [
                                    if (_searchController.text.isNotEmpty)
                                      IconButton(
                                        tooltip: 'Clear search',
                                        onPressed: () {
                                          _searchController.clear();
                                          cubit.setSearchQuery('');
                                          setState(() {});
                                        },
                                        icon: const Icon(Icons.close_rounded),
                                      ),
                                  ],
                                  onChanged: (value) {
                                    cubit.setSearchQuery(value);
                                    setState(() {});
                                  },
                                ),
                              )
                            : const SizedBox.shrink(
                                key: ValueKey('search-bar-closed'),
                              ),
                      ),
                    ),
                    if (showHero)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6, bottom: 16),
                          child: ContinueReadingStrip(
                            books: state.continueReading,
                            coverPaths: state.coverPaths,
                            readingSpeedWpm: state.readingSpeedWpm,
                            onResumeBook: (book) =>
                                context.push('/reader/${book.bookId}'),
                            onOpenDetails: (book) =>
                                context.push('/book/${book.bookId}'),
                          ),
                        ),
                      ),
                    if (state.books.isNotEmpty)
                      SliverToBoxAdapter(
                        child: _SortFilterBar(
                          state: state,
                          onSortSelected: cubit.setSortField,
                          onToggleAscending: cubit.toggleAscending,
                          onFormatSelected: cubit.setFormatFilter,
                          onStatusSelected: cubit.setStatusFilter,
                          onToggleFavorites: cubit.toggleFavoritesOnly,
                          onOpenTagPicker: () async {
                            final picked = await showTagFilterSheet(
                              context,
                              tags: state.allTags,
                              activeTag: state.tagFilter,
                            );
                            if (picked == null || !mounted) return;
                            cubit.setTagFilter(picked.isEmpty ? null : picked);
                          },
                          onClearFilters: cubit.clearFilters,
                        ),
                      ),
                    ..._buildBodySlivers(context, state, cubit),
                    const SliverPadding(padding: EdgeInsets.only(bottom: 32)),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAppBar(
    BuildContext context,
    LibraryState state,
    LibraryCubit cubit,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (state.isSelectionMode) {
      return SliverAppBar(
        pinned: true,
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
        leading: IconButton(
          tooltip: 'Cancel selection',
          onPressed: cubit.clearSelection,
          icon: const Icon(Icons.close_rounded),
        ),
        title: Text(
          '${state.selectedBookIds.length}',
          style: theme.textTheme.titleLarge?.copyWith(
            color: colors.onPrimaryContainer,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Select all',
            onPressed: cubit.selectAllFiltered,
            icon: const Icon(Icons.select_all_rounded),
          ),
          IconButton(
            tooltip: 'Move to folder',
            onPressed: _handleBulkMove,
            icon: const Icon(Icons.drive_file_move_outlined),
          ),
          IconButton(
            tooltip: 'Add tag',
            onPressed: _handleBulkTag,
            icon: const Icon(Icons.label_outline_rounded),
          ),
          IconButton(
            tooltip: 'Set status',
            onPressed: _handleBulkStatus,
            icon: const Icon(Icons.flag_outlined),
          ),
          IconButton(
            tooltip: 'Add to collection',
            onPressed: _handleBulkCollection,
            icon: const Icon(Icons.collections_bookmark_outlined),
          ),
        ],
      );
    }

    final viewModeIcon = switch (state.viewMode) {
      LibraryViewMode.grid => Icons.grid_view_rounded,
      LibraryViewMode.compactGrid => Icons.apps_rounded,
      LibraryViewMode.list => Icons.view_agenda_outlined,
    };
    final viewModeTooltip = switch (state.viewMode) {
      LibraryViewMode.grid => 'View: Grid (tap for compact)',
      LibraryViewMode.compactGrid => 'View: Compact (tap for list)',
      LibraryViewMode.list => 'View: List (tap for grid)',
    };

    return SliverAppBar(
      floating: true,
      snap: true,
      title: Text(
        'ReadMe',
        style: theme.textTheme.headlineMedium?.copyWith(
          fontFamily: 'Serif',
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      actions: [
        IconButton(
          tooltip: _searchOpen ? 'Close search' : 'Search library',
          onPressed: _toggleSearch,
          icon: Icon(
            _searchOpen ? Icons.search_off_rounded : Icons.search_rounded,
          ),
        ),
        IconButton(
          tooltip: viewModeTooltip,
          onPressed: () {
            HapticFeedback.selectionClick();
            cubit.cycleViewMode();
          },
          icon: Icon(viewModeIcon),
        ),
        IconButton(
          tooltip: 'Rescan vault',
          onPressed: state.syncProgress.isScanning ? null : cubit.refresh,
          icon: const Icon(Icons.sync_rounded),
        ),
      ],
    );
  }

  List<Widget> _buildBodySlivers(
    BuildContext context,
    LibraryState state,
    LibraryCubit cubit,
  ) {
    if (state.isLoading && state.books.isEmpty) {
      return const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: LoadingStateView(label: 'Opening your library…'),
        ),
      ];
    }

    if (state.error != null && state.books.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorStateView(
            message: state.error!,
            onRetry: cubit.refresh,
          ),
        ),
      ];
    }

    if (state.books.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyStateView(
            icon: Icons.auto_stories_outlined,
            title: 'No books in vault yet',
            subtitle:
                'Add EPUB, PDF, MOBI, CBZ, TXT, or Markdown files to your '
                'vault folder and rescan.',
            actionLabel: 'Rescan Vault',
            onAction: cubit.refresh,
            secondaryActionLabel: 'Change Folder',
            onSecondaryAction: _pickVaultFolder,
          ),
        ),
      ];
    }

    if (state.filteredBooks.isEmpty) {
      final hasQuery = state.searchQuery.trim().isNotEmpty;
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: EmptyStateView(
            icon: Icons.filter_list_off_rounded,
            title: 'No books match your filters',
            subtitle: hasQuery
                ? 'Try a different search term or clear active filters.'
                : 'Adjust or clear your active filters to see your library.',
            actionLabel: 'Clear Filters',
            onAction: _clearSearchAndFilters,
          ),
        ),
      ];
    }

    final books = state.filteredBooks;
    if (state.viewMode == LibraryViewMode.list) {
      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          sliver: SliverList.separated(
            itemCount: books.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final book = books[index];
              final selected = state.selectedBookIds.contains(book.bookId);
              return BookListTile(
                key: ValueKey('list-${book.bookId}'),
                book: book,
                coverPath: state.coverPaths[book.bookId],
                isSelectionMode: state.isSelectionMode,
                isSelected: selected,
                onTap: () {
                  if (state.isSelectionMode) {
                    cubit.toggleSelectBook(book.bookId);
                  } else {
                    context.push('/reader/${book.bookId}');
                  }
                },
                onLongPress: () => cubit.toggleSelectBook(book.bookId),
                onMorePressed: () => _openQuickActions(book),
              );
            },
          ),
        ),
      ];
    }

    final isCompact = state.viewMode == LibraryViewMode.compactGrid;
    final maxExtent = isCompact ? 135.0 : 195.0;
    final spacing = isCompact ? 10.0 : 14.0;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        sliver: SliverLayoutBuilder(
          builder: (context, constraints) {
            final availableWidth = constraints.crossAxisExtent;
            final columns =
                ((availableWidth + spacing) / (maxExtent + spacing))
                    .ceil()
                    .clamp(2, 10);
            final cellWidth =
                (availableWidth - spacing * (columns - 1)) / columns;
            final coverHeight = (cellWidth - 4) / 0.68;
            final baseFooter = isCompact ? 56.0 : 88.0;
            final mainAxisExtent =
                coverHeight + (baseFooter * textScale.clamp(1.0, 1.9));

            return SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final book = books[index];
                  final selected = state.selectedBookIds.contains(book.bookId);
                  void onTap() {
                    if (state.isSelectionMode) {
                      cubit.toggleSelectBook(book.bookId);
                    } else {
                      context.push('/reader/${book.bookId}');
                    }
                  }

                  if (isCompact) {
                    return BookCompactCard(
                      key: ValueKey('compact-${book.bookId}'),
                      book: book,
                      coverPath: state.coverPaths[book.bookId],
                      isSelectionMode: state.isSelectionMode,
                      isSelected: selected,
                      onTap: onTap,
                      onLongPress: () => cubit.toggleSelectBook(book.bookId),
                      onMorePressed: () => _openQuickActions(book),
                    );
                  }
                  return BookGridCard(
                    key: ValueKey('grid-${book.bookId}'),
                    book: book,
                    coverPath: state.coverPaths[book.bookId],
                    isSelectionMode: state.isSelectionMode,
                    isSelected: selected,
                    onTap: onTap,
                    onLongPress: () => cubit.toggleSelectBook(book.bookId),
                    onMorePressed: () => _openQuickActions(book),
                  );
                },
                childCount: books.length,
              ),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: maxExtent,
                mainAxisSpacing: spacing,
                crossAxisSpacing: spacing,
                mainAxisExtent: mainAxisExtent,
              ),
            );
          },
        ),
      ),
    ];
  }
}

class _SyncProgressBanner extends StatelessWidget {
  const _SyncProgressBanner({required this.state});

  final LibraryState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final progress = state.syncProgress;
    final label = progress.totalCount > 0
        ? 'Scanning vault (${progress.scannedCount}/${progress.totalCount})'
        : 'Syncing vault…';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress.fraction,
              minHeight: 3,
              backgroundColor: colors.surfaceContainerHighest,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            progress.currentFile != null
                ? '$label · ${progress.currentFile}'
                : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineVaultBanner extends StatelessWidget {
  const _OfflineVaultBanner({
    required this.onRetry,
    required this.onChangeFolder,
  });

  final VoidCallback onRetry;
  final VoidCallback onChangeFolder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.errorContainer.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.error.withValues(alpha: 0.35)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.cloud_off_rounded, size: 18, color: colors.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Vault folder is currently unavailable',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Showing cached library index. Reconnect storage or pick the folder again.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onErrorContainer,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilledButton.tonal(
                    onPressed: onRetry,
                    child: const Text('Retry'),
                  ),
                  TextButton(
                    onPressed: onChangeFolder,
                    child: const Text('Reconnect Folder'),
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

class _SortFilterBar extends StatelessWidget {
  const _SortFilterBar({
    required this.state,
    required this.onSortSelected,
    required this.onToggleAscending,
    required this.onFormatSelected,
    required this.onStatusSelected,
    required this.onToggleFavorites,
    required this.onOpenTagPicker,
    required this.onClearFilters,
  });

  final LibraryState state;
  final ValueChanged<LibrarySortField> onSortSelected;
  final VoidCallback onToggleAscending;
  final ValueChanged<BookFormat?> onFormatSelected;
  final ValueChanged<ReadingStatus?> onStatusSelected;
  final VoidCallback onToggleFavorites;
  final VoidCallback onOpenTagPicker;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            PopupMenuButton<LibrarySortField>(
              tooltip: 'Sort books',
              initialValue: state.sortField,
              onSelected: onSortSelected,
              itemBuilder: (context) => [
                for (final field in LibrarySortField.values)
                  PopupMenuItem<LibrarySortField>(
                    value: field,
                    child: Row(
                      children: [
                        Expanded(child: Text(sortFieldLabel(field))),
                        if (field == state.sortField)
                          Icon(
                            state.ascending
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            size: 16,
                            color: colors.primary,
                          ),
                      ],
                    ),
                  ),
              ],
              child: Chip(
                avatar: GestureDetector(
                  onTap: onToggleAscending,
                  child: Icon(
                    state.ascending
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 16,
                    color: colors.primary,
                  ),
                ),
                label: Text(sortFieldLabel(state.sortField)),
              ),
            ),
            const SizedBox(width: 8),
            if (state.hasActiveFilters) ...[
              ActionChip(
                avatar: Icon(Icons.close_rounded, size: 16, color: colors.error),
                label: Text(
                  'Clear filters',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.error,
                  ),
                ),
                onPressed: onClearFilters,
              ),
              const SizedBox(width: 8),
            ],
            FilterChip(
              avatar: Icon(
                state.favoritesOnly
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                size: 16,
                color: state.favoritesOnly ? const Color(0xFFD69E2E) : null,
              ),
              label: const Text('Favorites'),
              selected: state.favoritesOnly,
              showCheckmark: false,
              onSelected: (_) => onToggleFavorites(),
            ),
            const SizedBox(width: 8),
            if (state.allTags.isNotEmpty) ...[
              FilterChip(
                avatar: const Icon(Icons.label_outline_rounded, size: 16),
                label: Text(state.tagFilter ?? 'Tag'),
                selected: state.tagFilter != null,
                showCheckmark: false,
                onSelected: (_) => onOpenTagPicker(),
              ),
              const SizedBox(width: 8),
            ],
            ChoiceChip(
              label: const Text('All'),
              selected: state.formatFilter == null,
              showCheckmark: false,
              onSelected: (_) => onFormatSelected(null),
            ),
            for (final format in state.availableFormats) ...[
              const SizedBox(width: 6),
              ChoiceChip(
                label: Text(format.label),
                selected: state.formatFilter == format,
                showCheckmark: false,
                onSelected: (_) => onFormatSelected(format),
              ),
            ],
            const SizedBox(width: 10),
            for (final status in ReadingStatus.values) ...[
              ChoiceChip(
                label: Text(status.label),
                selected: state.statusFilter == status,
                showCheckmark: false,
                onSelected: (_) => onStatusSelected(status),
              ),
              const SizedBox(width: 6),
            ],
          ],
        ),
      ),
    );
  }
}
