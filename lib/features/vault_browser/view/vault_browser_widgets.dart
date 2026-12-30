import 'package:flutter/material.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/widgets/book_cover_widget.dart';
import 'package:readme/core/widgets/pressable_scale.dart';
import 'package:readme/data/vault/vault_sync_service.dart';

/// Curated icon options stored in `.readme/collections.json` as `iconName`.
const List<({String name, String label, IconData icon})> kShelfIconOptions = [
  (name: 'folder', label: 'Folder', icon: Icons.folder_rounded),
  (name: 'auto_stories', label: 'Stories', icon: Icons.auto_stories_rounded),
  (name: 'menu_book', label: 'Book', icon: Icons.menu_book_rounded),
  (name: 'rocket_launch', label: 'Sci-Fi', icon: Icons.rocket_launch_rounded),
  (name: 'science', label: 'Science', icon: Icons.science_rounded),
  (name: 'history_edu', label: 'History', icon: Icons.history_edu_rounded),
  (name: 'psychology', label: 'Mind', icon: Icons.psychology_rounded),
  (name: 'palette', label: 'Art', icon: Icons.palette_rounded),
  (name: 'school', label: 'Study', icon: Icons.school_rounded),
  (name: 'terminal', label: 'Tech', icon: Icons.terminal_rounded),
  (name: 'explore', label: 'Travel', icon: Icons.explore_rounded),
  (name: 'work', label: 'Work', icon: Icons.work_rounded),
  (name: 'favorite', label: 'Loved', icon: Icons.favorite_rounded),
  (
    name: 'collections_bookmark',
    label: 'Archive',
    icon: Icons.collections_bookmark_rounded,
  ),
];

/// Curated tint colors stored in `.readme/collections.json` as `colorHex`.
const List<({String? hex, String label, Color? color})> kShelfColorOptions = [
  (hex: null, label: 'Default', color: null),
  (hex: '#2B6CB0', label: 'Blue', color: Color(0xFF2B6CB0)),
  (hex: '#0F766E', label: 'Teal', color: Color(0xFF0F766E)),
  (hex: '#B45309', label: 'Amber', color: Color(0xFFB45309)),
  (hex: '#B91C1C', label: 'Crimson', color: Color(0xFFB91C1C)),
  (hex: '#6D28D9', label: 'Violet', color: Color(0xFF6D28D9)),
  (hex: '#3F6212', label: 'Moss', color: Color(0xFF3F6212)),
  (hex: '#BE185D', label: 'Rose', color: Color(0xFFBE185D)),
  (hex: '#475569', label: 'Slate', color: Color(0xFF475569)),
];

IconData shelfIconForName(String? iconName) {
  if (iconName == null || iconName.isEmpty) return Icons.folder_rounded;
  for (final option in kShelfIconOptions) {
    if (option.name == iconName) return option.icon;
  }
  return Icons.folder_rounded;
}

Color parseShelfColor(String? hex, Color fallback) {
  if (hex == null || hex.trim().isEmpty) return fallback;
  var cleaned = hex.trim().replaceFirst('#', '');
  if (cleaned.length == 6) {
    cleaned = 'FF$cleaned';
  }
  if (cleaned.length != 8) return fallback;
  final parsed = int.tryParse(cleaned, radix: 16);
  if (parsed == null) return fallback;
  return Color(parsed);
}

/// Compact vault status header showing name, path/URI, sync progress, and
/// an offline banner when the backing vault folder is unavailable.
class VaultStatusHeader extends StatelessWidget {
  const VaultStatusHeader({
    super.key,
    required this.vaultName,
    required this.vaultDescriptor,
    required this.bookCount,
    required this.folderCount,
    required this.syncProgress,
    required this.onRescan,
  });

  final String vaultName;
  final String vaultDescriptor;
  final int bookCount;
  final int folderCount;
  final VaultSyncProgress syncProgress;
  final VoidCallback onRescan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isOffline = syncProgress.isOffline;
    final isScanning = syncProgress.isScanning;

    final statusLabel = isOffline
        ? 'Offline'
        : isScanning
            ? (syncProgress.totalCount > 0
                ? 'Syncing ${syncProgress.scannedCount}/${syncProgress.totalCount}'
                : 'Syncing...')
            : '$bookCount ${bookCount == 1 ? 'book' : 'books'} · '
                '$folderCount ${folderCount == 1 ? 'folder' : 'folders'}';

    final statusColor = isOffline ? colors.error : colors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isOffline
                  ? colors.error.withValues(alpha: 0.45)
                  : colors.outlineVariant,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    isOffline
                        ? Icons.cloud_off_rounded
                        : Icons.folder_special_rounded,
                    size: 20,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            vaultName.trim().isEmpty
                                ? 'Vault'
                                : vaultName.trim(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isScanning) ...[
                                    SizedBox(
                                      width: 10,
                                      height: 10,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.8,
                                        color: statusColor,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                  ],
                                  Flexible(
                                    child: Text(
                                      statusLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        color: statusColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (vaultDescriptor.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          vaultDescriptor,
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
              ],
            ),
          ),
        ),
        if (isOffline) ...[
          const SizedBox(height: 8),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.errorContainer.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    size: 18,
                    color: colors.onErrorContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Vault folder is currently offline. Cached books remain visible and nothing has been removed.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onErrorContainer,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onRescan,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Horizontal interactive breadcrumb trail (`Vault > Fiction > Sci-Fi`).
class FolderBreadcrumbBar extends StatelessWidget {
  const FolderBreadcrumbBar({
    super.key,
    required this.breadcrumbs,
    required this.onSelect,
  });

  final List<({String label, String relPath})> breadcrumbs;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < breadcrumbs.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
              ),
            _BreadcrumbSegment(
              label: breadcrumbs[i].label,
              isRoot: i == 0,
              isActive: i == breadcrumbs.length - 1,
              onTap: i == breadcrumbs.length - 1
                  ? null
                  : () => onSelect(breadcrumbs[i].relPath),
            ),
          ],
        ],
      ),
    );
  }
}

class _BreadcrumbSegment extends StatelessWidget {
  const _BreadcrumbSegment({
    required this.label,
    required this.isRoot,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isRoot;
  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final foreground = isActive ? colors.onSurface : colors.primary;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: kMinInteractiveDimension,
          minHeight: kMinInteractiveDimension,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isRoot) ...[
                Icon(Icons.home_rounded, size: 16, color: foreground),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: foreground,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Overlapping miniature cover strip (up to 3 books) used on folder and
/// collection cards.
class MiniCoverStrip extends StatelessWidget {
  const MiniCoverStrip({
    super.key,
    required this.books,
    required this.coverPaths,
    this.coverWidth = 28,
    this.coverHeight = 40,
  });

  final List<BookRecord> books;
  final Map<String, String?> coverPaths;
  final double coverWidth;
  final double coverHeight;

  @override
  Widget build(BuildContext context) {
    final items = books.take(3).toList(growable: false);
    if (items.isEmpty) return const SizedBox.shrink();

    const step = 16.0;
    final totalWidth = coverWidth + (items.length - 1) * step;

    return SizedBox(
      width: totalWidth,
      height: coverHeight,
      child: Stack(
        children: [
          for (var i = items.length - 1; i >= 0; i--)
            PositionedDirectional(
              start: i * step,
              top: 0,
              child: BookCoverWidget(
                book: items[i],
                coverFilePath: coverPaths[items[i].bookId],
                width: coverWidth,
                height: coverHeight,
                borderRadius: BorderRadius.circular(5),
                showFormatBadge: false,
              ),
            ),
        ],
      ),
    );
  }
}

enum FolderMenuAction { rename, customize, delete }

/// Folder card with custom icon/color tint, mini 3-cover preview strip, book
/// count badge, and overflow actions.
class FolderCard extends StatelessWidget {
  const FolderCard({
    super.key,
    required this.shelf,
    required this.bookCount,
    required this.previewBooks,
    required this.coverPaths,
    required this.onTap,
    required this.onMenuAction,
  });

  final ShelfRecord shelf;
  final int bookCount;
  final List<BookRecord> previewBooks;
  final Map<String, String?> coverPaths;
  final VoidCallback onTap;
  final ValueChanged<FolderMenuAction> onMenuAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tint = parseShelfColor(shelf.colorHex, colors.primary);
    final iconData = shelfIconForName(shelf.iconName);

    return PressableScale(
      onPressed: onTap,
      minTouchTarget: false,
      semanticLabel:
          '${shelf.name}, $bookCount ${bookCount == 1 ? 'book' : 'books'}',
      child: Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(iconData, size: 22, color: tint),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: previewBooks.isNotEmpty
                          ? MiniCoverStrip(
                              books: previewBooks,
                              coverPaths: coverPaths,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                  PopupMenuButton<FolderMenuAction>(
                    tooltip: 'Folder options',
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: colors.onSurfaceVariant,
                      size: 20,
                    ),
                    onSelected: onMenuAction,
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: FolderMenuAction.rename,
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.edit_rounded, size: 20),
                          title: Text('Rename Folder'),
                        ),
                      ),
                      const PopupMenuItem(
                        value: FolderMenuAction.customize,
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.palette_outlined, size: 20),
                          title: Text('Customize Icon/Color'),
                        ),
                      ),
                      PopupMenuItem(
                        value: FolderMenuAction.delete,
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.delete_outline_rounded,
                            size: 20,
                            color: colors.error,
                          ),
                          title: Text(
                            'Delete Folder',
                            style: TextStyle(color: colors.error),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        shelf.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        child: Text(
                          '$bookCount',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum BookRowAction { openDetails, moveToFolder, toggleFavorite, removeFromCollection }

/// Compact book row shared across Folders, Collections, and Tags views.
class VaultBookRow extends StatelessWidget {
  const VaultBookRow({
    super.key,
    required this.book,
    required this.coverFilePath,
    required this.onOpenReader,
    required this.onOpenDetails,
    required this.onMoveToFolder,
    required this.onToggleFavorite,
    this.onRemoveFromCollection,
    this.showFolderChip = false,
  });

  final BookRecord book;
  final String? coverFilePath;
  final VoidCallback onOpenReader;
  final VoidCallback onOpenDetails;
  final VoidCallback onMoveToFolder;
  final VoidCallback onToggleFavorite;
  final VoidCallback? onRemoveFromCollection;
  final bool showFolderChip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pct = (book.progress.clamp(0.0, 1.0) * 100).round();
    final author = book.author.trim();

    return Card(
      child: InkWell(
        onTap: onOpenReader,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 4, 10),
          child: Row(
            children: [
              BookCoverWidget(
                book: book,
                coverFilePath: coverFilePath,
                width: 46,
                height: 66,
                borderRadius: BorderRadius.circular(7),
                showFormatBadge: false,
                showProgressBar: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                    if (author.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _MiniMetaPill(
                          label: book.format.label,
                          background: colors.surfaceContainerHigh,
                          foreground: colors.onSurfaceVariant,
                        ),
                        _MiniMetaPill(
                          label: pct > 0 ? '$pct%' : 'Unread',
                          background: pct > 0
                              ? colors.primaryContainer.withValues(alpha: 0.75)
                              : colors.surfaceContainerHigh,
                          foreground: pct > 0
                              ? colors.onPrimaryContainer
                              : colors.onSurfaceVariant,
                        ),
                        if (book.isFavorite)
                          Icon(
                            Icons.favorite_rounded,
                            size: 14,
                            color: colors.primary,
                          ),
                        if (showFolderChip && book.shelfRelPath.isNotEmpty)
                          _MiniMetaPill(
                            label: book.shelfRelPath,
                            background: colors.surfaceContainer,
                            foreground: colors.onSurfaceVariant,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Book details',
                onPressed: onOpenDetails,
                icon: Icon(
                  Icons.info_outline_rounded,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
              ),
              PopupMenuButton<BookRowAction>(
                tooltip: 'Book actions',
                icon: Icon(
                  Icons.more_vert_rounded,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                onSelected: (action) {
                  switch (action) {
                    case BookRowAction.openDetails:
                      onOpenDetails();
                    case BookRowAction.moveToFolder:
                      onMoveToFolder();
                    case BookRowAction.toggleFavorite:
                      onToggleFavorite();
                    case BookRowAction.removeFromCollection:
                      onRemoveFromCollection?.call();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: BookRowAction.moveToFolder,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.drive_file_move_outlined, size: 20),
                      title: Text('Move to folder'),
                    ),
                  ),
                  PopupMenuItem(
                    value: BookRowAction.toggleFavorite,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        book.isFavorite
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        size: 20,
                      ),
                      title: Text(
                        book.isFavorite
                            ? 'Remove from Favourites'
                            : 'Add to Favourites',
                      ),
                    ),
                  ),
                  const PopupMenuItem(
                    value: BookRowAction.openDetails,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.info_outline_rounded, size: 20),
                      title: Text('Book details'),
                    ),
                  ),
                  if (onRemoveFromCollection != null)
                    PopupMenuItem(
                      value: BookRowAction.removeFromCollection,
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          Icons.remove_circle_outline_rounded,
                          size: 20,
                          color: colors.error,
                        ),
                        title: Text(
                          'Remove from collection',
                          style: TextStyle(color: colors.error),
                        ),
                      ),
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

class _MiniMetaPill extends StatelessWidget {
  const _MiniMetaPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: foreground,
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            height: 1.15,
          ),
        ),
      ),
    );
  }
}
