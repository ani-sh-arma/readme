import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reading_status.dart';
import 'package:readme/core/widgets/book_cover_widget.dart';
import 'package:readme/core/widgets/state_views.dart';
import 'package:readme/data/repositories/vault_repository.dart';

import '../widgets/format_helpers.dart';
import '../widgets/library_sheets.dart';

/// Full Book Details & Metadata Editor screen (`/book/:bookId`).
class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({
    super.key,
    required this.bookId,
  });

  final String bookId;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  late Stream<BookRecord?> _bookStream;
  late Stream<List<BookmarkRecord>> _bookmarksStream;
  late Stream<List<HighlightRecord>> _highlightsStream;
  late Stream<List<ShelfRecord>> _shelvesStream;

  String? _resolvedCoverPath;
  String? _coverKey;
  bool _isUpdatingCover = false;
  int _notesTab = 0; // 0 = Highlights, 1 = Bookmarks

  @override
  void initState() {
    super.initState();
    _initStreams();
  }

  @override
  void didUpdateWidget(covariant BookDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bookId != widget.bookId) {
      _resolvedCoverPath = null;
      _coverKey = null;
      _initStreams();
    }
  }

  void _initStreams() {
    final repo = context.read<VaultRepository>();
    _bookStream = repo.watchBook(widget.bookId);
    _bookmarksStream = repo.watchBookmarks(widget.bookId);
    _highlightsStream = repo.watchHighlights(widget.bookId);
    _shelvesStream = repo.watchShelves();
  }

  void _maybeResolveCover(BookRecord book) {
    final nextKey = '${book.bookId}|${book.coverRelPath ?? ''}';
    if (_coverKey == nextKey) return;
    _coverKey = nextKey;

    if (book.coverRelPath == null || book.coverRelPath!.isEmpty) {
      _resolvedCoverPath = null;
      return;
    }

    final repo = context.read<VaultRepository>();
    unawaited(
      repo.resolveCoverPath(book).then((path) {
        if (!mounted || _coverKey != nextKey) return;
        setState(() => _resolvedCoverPath = path);
      }).catchError((_) {}),
    );
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _changeCover(BookRecord book) async {
    setState(() => _isUpdatingCover = true);
    try {
      final files = await FilePicker.pickFiles(type: FileType.image);
      if (files.isEmpty || !mounted) return;
      final bytes = await files.first.readAsBytes();
      if (!mounted) return;
      final repo = context.read<VaultRepository>();
      await repo.setCustomCover(book.bookId, bytes);
      _coverKey = null;
      _showSnack('Cover updated');
    } catch (error) {
      _showSnack('Could not update cover: $error');
    } finally {
      if (mounted) setState(() => _isUpdatingCover = false);
    }
  }

  Future<void> _editMetadata(BookRecord book) async {
    final result = await showDialog<_MetadataDraft>(
      context: context,
      builder: (_) => _EditMetadataDialog(book: book),
    );
    if (result == null || !mounted) return;
    final repo = context.read<VaultRepository>();
    try {
      await repo.updateBookMetadata(
        book.bookId,
        title: result.title,
        author: result.author,
        series: result.series,
        clearSeries: result.series == null,
        seriesIndex: result.seriesIndex,
        clearSeriesIndex: result.seriesIndex == null,
        genre: result.genre,
        clearGenre: result.genre == null,
        description: result.description,
        clearDescription: result.description == null,
      );
      _showSnack('Metadata saved');
    } catch (error) {
      _showSnack('Could not save metadata: $error');
    }
  }

  Future<void> _addTag(BookRecord book) async {
    final tag = await showTextInputDialog(
      context,
      title: 'Add Tag',
      label: 'Tag name',
      hintText: 'e.g. Favorite, History',
      confirmLabel: 'Add',
    );
    if (tag == null || !mounted) return;
    if (book.tags.any((t) => t.toLowerCase() == tag.toLowerCase())) {
      _showSnack('Tag "$tag" is already added');
      return;
    }
    try {
      await context.read<VaultRepository>().updateBookMetadata(
        book.bookId,
        tags: [...book.tags, tag],
      );
    } catch (error) {
      _showSnack('Could not add tag: $error');
    }
  }

  Future<void> _removeTag(BookRecord book, String tag) async {
    try {
      await context.read<VaultRepository>().updateBookMetadata(
        book.bookId,
        tags: book.tags.where((t) => t != tag).toList(growable: false),
      );
    } catch (error) {
      _showSnack('Could not remove tag: $error');
    }
  }

  Future<void> _moveToFolder(
    BookRecord book,
    List<ShelfRecord> shelves,
  ) async {
    final target = await showShelfPickerSheet(
      context,
      shelves: shelves,
      currentShelfRelPath: book.shelfRelPath,
    );
    if (target == null || !mounted) return;
    try {
      await context.read<VaultRepository>().moveBookToShelf(book.bookId, target);
      _showSnack(
        target.isEmpty
            ? 'Moved to Vault Root'
            : 'Moved to $target',
      );
    } catch (error) {
      _showSnack('Could not move file: $error');
    }
  }

  Future<void> _renameFile(BookRecord book) async {
    final newName = await showTextInputDialog(
      context,
      title: 'Rename Book File',
      label: 'File name',
      initialValue: book.fileName,
      confirmLabel: 'Rename',
    );
    if (newName == null || !mounted) return;
    try {
      await context.read<VaultRepository>().renameBookFile(book.bookId, newName);
      _showSnack('File renamed');
    } catch (error) {
      _showSnack('Could not rename file: $error');
    }
  }

  Future<void> _deleteFile(BookRecord book) async {
    final confirmed = await showDeleteBookDialog(context, book: book);
    if (!confirmed || !mounted) return;
    try {
      await context.read<VaultRepository>().deleteBook(book.bookId);
      if (mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/');
        }
      }
    } catch (error) {
      _showSnack('Could not delete file: $error');
    }
  }

  Future<void> _copyNotesAsMarkdown({
    required BookRecord book,
    required List<HighlightRecord> highlights,
    required List<BookmarkRecord> bookmarks,
  }) async {
    final buffer = StringBuffer()
      ..writeln('# ${book.title}')
      ..writeln();
    if (book.author.trim().isNotEmpty) {
      buffer
        ..writeln('**Author:** ${book.author.trim()}')
        ..writeln();
    }

    if (highlights.isNotEmpty) {
      buffer
        ..writeln('## Highlights (${highlights.length})')
        ..writeln();
      for (final h in highlights) {
        buffer.writeln('> ${h.selectedText.trim()}');
        if (h.note.trim().isNotEmpty) {
          buffer.writeln('>');
          buffer.writeln('> **Note:** ${h.note.trim()}');
        }
        buffer
          ..writeln('— *${h.location.displayLabel}*')
          ..writeln();
      }
    }

    if (bookmarks.isNotEmpty) {
      buffer
        ..writeln('## Bookmarks (${bookmarks.length})')
        ..writeln();
      for (final b in bookmarks) {
        final label = b.label.trim().isNotEmpty
            ? b.label.trim()
            : b.location.displayLabel;
        buffer.writeln('- **$label** (${b.location.displayLabel})');
      }
      buffer.writeln();
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    _showSnack('Copied notes as Markdown');
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<VaultRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book Details'),
      ),
      body: StreamBuilder<BookRecord?>(
        stream: _bookStream,
        builder: (context, bookSnap) {
          if (bookSnap.connectionState == ConnectionState.waiting &&
              !bookSnap.hasData) {
            return const LoadingStateView(label: 'Loading book…');
          }
          if (bookSnap.hasError) {
            return ErrorStateView(message: '${bookSnap.error}');
          }
          final book = bookSnap.data;
          if (book == null) {
            return EmptyStateView(
              icon: Icons.menu_book_outlined,
              title: 'Book not found',
              subtitle: 'This book may have been moved or removed from the vault.',
              actionLabel: 'Go Back',
              onAction: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            );
          }

          _maybeResolveCover(book);
          final wpm = repo.currentConfig.goals.readingSpeedWpm;

          return StreamBuilder<List<ShelfRecord>>(
            stream: _shelvesStream,
            initialData: const [],
            builder: (context, shelfSnap) {
              final shelves = shelfSnap.data ?? const [];
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _HeroHeader(
                          book: book,
                          coverPath: _resolvedCoverPath,
                          isUpdatingCover: _isUpdatingCover,
                          readingSpeedWpm: wpm,
                          onReadPressed: () =>
                              context.push('/reader/${book.bookId}'),
                          onChangeCover: () => _changeCover(book),
                        ),
                        const SizedBox(height: 16),
                        _RatingAndStatusCard(
                          book: book,
                          onRatingChanged: (rating) {
                            HapticFeedback.selectionClick();
                            final clearing = book.rating == rating;
                            unawaited(
                              repo.updateBookMetadata(
                                book.bookId,
                                rating: clearing ? null : rating,
                                clearRating: clearing,
                              ),
                            );
                          },
                          onToggleFavorite: () {
                            HapticFeedback.selectionClick();
                            unawaited(repo.toggleFavorite(book.bookId));
                          },
                          onStatusChanged: (status) {
                            HapticFeedback.selectionClick();
                            unawaited(repo.setReadingStatus(book.bookId, status));
                          },
                        ),
                        const SizedBox(height: 14),
                        _MetadataCard(
                          book: book,
                          onEditMetadata: () => _editMetadata(book),
                          onAddTag: () => _addTag(book),
                          onRemoveTag: (tag) => _removeTag(book, tag),
                        ),
                        const SizedBox(height: 14),
                        _VaultFileCard(
                          book: book,
                          readingSpeedWpm: wpm,
                          onMoveToFolder: () => _moveToFolder(book, shelves),
                          onRenameFile: () => _renameFile(book),
                          onDeleteFile: () => _deleteFile(book),
                        ),
                        const SizedBox(height: 14),
                        _NotesSection(
                          book: book,
                          selectedTab: _notesTab,
                          onTabChanged: (index) =>
                              setState(() => _notesTab = index),
                          highlightsStream: _highlightsStream,
                          bookmarksStream: _bookmarksStream,
                          onOpenLocation: (location) => context.push(
                            '/reader/${book.bookId}',
                            extra: location,
                          ),
                          onDeleteHighlight: (id) =>
                              unawaited(repo.deleteHighlight(book.bookId, id)),
                          onDeleteBookmark: (id) =>
                              unawaited(repo.deleteBookmark(book.bookId, id)),
                          onCopyMarkdown: (highlights, bookmarks) =>
                              _copyNotesAsMarkdown(
                            book: book,
                            highlights: highlights,
                            bookmarks: bookmarks,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({
    required this.book,
    required this.coverPath,
    required this.isUpdatingCover,
    required this.readingSpeedWpm,
    required this.onReadPressed,
    required this.onChangeCover,
  });

  final BookRecord book;
  final String? coverPath;
  final bool isUpdatingCover;
  final int readingSpeedWpm;
  final VoidCallback onReadPressed;
  final VoidCallback onChangeCover;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pct = (book.progress.clamp(0.0, 1.0) * 100).round();
    final hasStarted = book.progress > 0.005;
    final eta = book.estimatedTimeRemaining(readingSpeedWpm);
    final readingTime = formatReadingDuration(book.totalReadingSeconds);

    final seriesLabel = book.series?.trim();
    final seriesText = (seriesLabel != null && seriesLabel.isNotEmpty)
        ? book.seriesIndex != null
            ? '$seriesLabel #${_formatSeriesIndex(book.seriesIndex!)}'
            : seriesLabel
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final stackVertically =
                constraints.maxWidth < 300 || textScale >= 1.5;

            final coverSection = Column(
              children: [
                BookCoverWidget(
                  book: book,
                  coverFilePath: coverPath,
                  width: 112,
                  height: 164,
                  borderRadius: const BorderRadius.all(Radius.circular(12)),
                  showFormatBadge: true,
                  showProgressBar: true,
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: isUpdatingCover ? null : onChangeCover,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: isUpdatingCover
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.image_outlined, size: 16),
                  label: const Text('Change Cover'),
                ),
              ],
            );

            final infoSection = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title.trim().isEmpty ? book.fileName : book.title.trim(),
                  style: theme.textTheme.headlineMedium,
                ),
                if (book.author.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    book.author.trim(),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
                if (seriesText != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    seriesText,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                ],
                if (book.genre != null && book.genre!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      child: Text(
                        book.genre!.trim(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: book.progress.clamp(0.0, 1.0),
                    minHeight: 6,
                    backgroundColor: colors.surfaceContainerHighest,
                    color: colors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    '$pct% complete',
                    ?readingTime,
                    if (eta != null) formatDurationEta(eta),
                  ].join(' • '),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (stackVertically) ...[
                  Center(child: coverSection),
                  const SizedBox(height: 12),
                  infoSection,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      coverSection,
                      const SizedBox(width: 16),
                      Expanded(child: infoSection),
                    ],
                  ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: kMinInteractiveDimension,
                  ),
                  child: FilledButton.icon(
                    onPressed: onReadPressed,
                    icon: Icon(
                      hasStarted
                          ? Icons.play_arrow_rounded
                          : Icons.menu_book_rounded,
                    ),
                    label: Text(
                      hasStarted ? 'Continue Reading' : 'Start Reading',
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RatingAndStatusCard extends StatelessWidget {
  const _RatingAndStatusCard({
    required this.book,
    required this.onRatingChanged,
    required this.onToggleFavorite,
    required this.onStatusChanged,
  });

  final BookRecord book;
  final ValueChanged<int> onRatingChanged;
  final VoidCallback onToggleFavorite;
  final ValueChanged<ReadingStatus> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rating = book.rating ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Rating', style: theme.textTheme.titleSmall),
                const Spacer(),
                IconButton(
                  tooltip: book.isFavorite
                      ? 'Remove from favorites'
                      : 'Add to favorites',
                  onPressed: onToggleFavorite,
                  icon: Icon(
                    book.isFavorite
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: book.isFavorite
                        ? const Color(0xFFD69E2E)
                        : colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 2,
              children: [
                for (var star = 1; star <= 5; star++)
                  IconButton(
                    tooltip: 'Rate $star stars',
                    onPressed: () => onRatingChanged(star),
                    icon: Icon(
                      star <= rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: star <= rating
                          ? const Color(0xFFD69E2E)
                          : colors.outline,
                      size: 28,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Reading Status', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final status in ReadingStatus.values)
                  ChoiceChip(
                    label: Text(status.label),
                    selected: book.readingStatus == status,
                    showCheckmark: false,
                    onSelected: (_) => onStatusChanged(status),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetadataCard extends StatelessWidget {
  const _MetadataCard({
    required this.book,
    required this.onEditMetadata,
    required this.onAddTag,
    required this.onRemoveTag,
  });

  final BookRecord book;
  final VoidCallback onEditMetadata;
  final VoidCallback onAddTag;
  final ValueChanged<String> onRemoveTag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final description = book.description?.trim() ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Metadata & Tags', style: theme.textTheme.titleMedium),
                const Spacer(),
                TextButton.icon(
                  onPressed: onEditMetadata,
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit Metadata'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (description.isNotEmpty) ...[
              Text(
                description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 14),
            ] else ...[
              Text(
                'No description added yet.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text('Tags', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in book.tags)
                  InputChip(
                    label: Text(tag),
                    onDeleted: () => onRemoveTag(tag),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Tag'),
                  onPressed: onAddTag,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VaultFileCard extends StatelessWidget {
  const _VaultFileCard({
    required this.book,
    required this.readingSpeedWpm,
    required this.onMoveToFolder,
    required this.onRenameFile,
    required this.onDeleteFile,
  });

  final BookRecord book;
  final int readingSpeedWpm;
  final VoidCallback onMoveToFolder;
  final VoidCallback onRenameFile;
  final VoidCallback onDeleteFile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final readingTime =
        formatReadingDuration(book.totalReadingSeconds) ?? 'Not started';
    final eta = book.estimatedTimeRemaining(readingSpeedWpm);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Vault File', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            _DetailRow(label: 'Path', value: book.relativePath),
            _DetailRow(label: 'Format', value: book.format.label),
            _DetailRow(label: 'File Size', value: formatFileSize(book.fileSize)),
            _DetailRow(label: 'Reading Time', value: readingTime),
            if (eta != null)
              _DetailRow(label: 'Estimated ETA', value: formatDurationEta(eta)),
            if (book.lastOpenedAt != null)
              _DetailRow(
                label: 'Last Read',
                value: formatShortDate(book.lastOpenedAt!),
              ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onMoveToFolder,
                  icon: const Icon(Icons.drive_file_move_outlined, size: 18),
                  label: const Text('Move to Folder'),
                ),
                OutlinedButton.icon(
                  onPressed: onRenameFile,
                  icon: const Icon(Icons.drive_file_rename_outline, size: 18),
                  label: const Text('Rename File'),
                ),
                OutlinedButton.icon(
                  onPressed: onDeleteFile,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.error,
                    side: BorderSide(color: colors.error.withValues(alpha: 0.45)),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Delete File'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotesSection extends StatelessWidget {
  const _NotesSection({
    required this.book,
    required this.selectedTab,
    required this.onTabChanged,
    required this.highlightsStream,
    required this.bookmarksStream,
    required this.onOpenLocation,
    required this.onDeleteHighlight,
    required this.onDeleteBookmark,
    required this.onCopyMarkdown,
  });

  final BookRecord book;
  final int selectedTab;
  final ValueChanged<int> onTabChanged;
  final Stream<List<HighlightRecord>> highlightsStream;
  final Stream<List<BookmarkRecord>> bookmarksStream;
  final ValueChanged<BookLocation> onOpenLocation;
  final ValueChanged<String> onDeleteHighlight;
  final ValueChanged<String> onDeleteBookmark;
  final void Function(
    List<HighlightRecord> highlights,
    List<BookmarkRecord> bookmarks,
  ) onCopyMarkdown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return StreamBuilder<List<HighlightRecord>>(
      stream: highlightsStream,
      initialData: const [],
      builder: (context, hSnap) {
        final highlights = hSnap.data ?? const [];
        return StreamBuilder<List<BookmarkRecord>>(
          stream: bookmarksStream,
          initialData: const [],
          builder: (context, bSnap) {
            final bookmarks = bSnap.data ?? const [];
            final hasAny = highlights.isNotEmpty || bookmarks.isNotEmpty;

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Text('Notes & Marks', style: theme.textTheme.titleMedium),
                        if (hasAny)
                          TextButton.icon(
                            onPressed: () =>
                                onCopyMarkdown(highlights, bookmarks),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text('Copy Notes as Markdown'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<int>(
                      segments: [
                        ButtonSegment<int>(
                          value: 0,
                          label: Text('Highlights (${highlights.length})'),
                        ),
                        ButtonSegment<int>(
                          value: 1,
                          label: Text('Bookmarks (${bookmarks.length})'),
                        ),
                      ],
                      selected: {selectedTab},
                      onSelectionChanged: (set) => onTabChanged(set.first),
                    ),
                    const SizedBox(height: 12),
                    if (selectedTab == 0) ...[
                      if (highlights.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'No highlights saved for this book yet.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        for (final h in highlights)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Material(
                                color: colors.surfaceContainer,
                                child: InkWell(
                                  onTap: () => onOpenLocation(h.location),
                                  child: IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Container(
                                          width: 4,
                                          color: highlightColorSwatch(h.color),
                                        ),
                                        Expanded(
                                          child: Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                              12,
                                              10,
                                              4,
                                              10,
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        h.selectedText.trim(),
                                                        style: theme
                                                            .textTheme.bodyMedium,
                                                      ),
                                                      if (h.note
                                                          .trim()
                                                          .isNotEmpty) ...[
                                                        const SizedBox(height: 6),
                                                        Text(
                                                          h.note.trim(),
                                                          style: theme.textTheme
                                                              .bodySmall
                                                              ?.copyWith(
                                                            color: colors
                                                                .onSurfaceVariant,
                                                            fontStyle:
                                                                FontStyle.italic,
                                                          ),
                                                        ),
                                                      ],
                                                      const SizedBox(height: 6),
                                                      Text(
                                                        h.location.displayLabel,
                                                        style: theme.textTheme
                                                            .labelSmall
                                                            ?.copyWith(
                                                          color: colors.primary,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip: 'Delete highlight',
                                                  onPressed: () =>
                                                      onDeleteHighlight(h.id),
                                                  icon: Icon(
                                                    Icons.delete_outline_rounded,
                                                    size: 18,
                                                    color:
                                                        colors.onSurfaceVariant,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                    ] else ...[
                      if (bookmarks.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            'No bookmarks saved for this book yet.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        for (final b in bookmarks)
                          ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 6),
                            leading: Icon(
                              Icons.bookmark_rounded,
                              color: colors.primary,
                            ),
                            title: Text(
                              b.label.trim().isNotEmpty
                                  ? b.label.trim()
                                  : (b.chapterTitle.trim().isNotEmpty
                                      ? b.chapterTitle.trim()
                                      : 'Bookmark'),
                            ),
                            subtitle: Text(b.location.displayLabel),
                            trailing: IconButton(
                              tooltip: 'Delete bookmark',
                              onPressed: () => onDeleteBookmark(b.id),
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            onTap: () => onOpenLocation(b.location),
                          ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _MetadataDraft {
  const _MetadataDraft({
    required this.title,
    required this.author,
    this.series,
    this.seriesIndex,
    this.genre,
    this.description,
  });

  final String title;
  final String author;
  final String? series;
  final double? seriesIndex;
  final String? genre;
  final String? description;
}

class _EditMetadataDialog extends StatefulWidget {
  const _EditMetadataDialog({required this.book});

  final BookRecord book;

  @override
  State<_EditMetadataDialog> createState() => _EditMetadataDialogState();
}

class _EditMetadataDialogState extends State<_EditMetadataDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _seriesController;
  late final TextEditingController _seriesIndexController;
  late final TextEditingController _genreController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    _titleController = TextEditingController(text: b.title);
    _authorController = TextEditingController(text: b.author);
    _seriesController = TextEditingController(text: b.series ?? '');
    _seriesIndexController = TextEditingController(
      text: b.seriesIndex == null ? '' : _formatSeriesIndex(b.seriesIndex!),
    );
    _genreController = TextEditingController(text: b.genre ?? '');
    _descriptionController = TextEditingController(text: b.description ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _seriesController.dispose();
    _seriesIndexController.dispose();
    _genreController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final series = _seriesController.text.trim();
    final indexRaw = _seriesIndexController.text.trim();
    final genre = _genreController.text.trim();
    final description = _descriptionController.text.trim();

    Navigator.pop(
      context,
      _MetadataDraft(
        title: title,
        author: _authorController.text.trim(),
        series: series.isEmpty ? null : series,
        seriesIndex: indexRaw.isEmpty ? null : double.tryParse(indexRaw),
        genre: genre.isEmpty ? null : genre,
        description: description.isEmpty ? null : description,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Metadata'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _authorController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Author'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _seriesController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Series'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _seriesIndexController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: '#'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _genreController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Genre'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descriptionController,
                maxLines: 4,
                minLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

String _formatSeriesIndex(double value) {
  return value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}
