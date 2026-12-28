import 'package:flutter/material.dart';

import 'package:readme/app/theme/motion_tokens.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reading_status.dart';
import 'package:readme/core/widgets/book_cover_widget.dart';
import 'package:readme/core/widgets/pressable_scale.dart';

import 'format_helpers.dart';

/// Standard editorial book card used in the Library grid view.
class BookGridCard extends StatelessWidget {
  const BookGridCard({
    super.key,
    required this.book,
    this.coverPath,
    required this.onTap,
    this.onLongPress,
    this.onMorePressed,
    this.isSelectionMode = false,
    this.isSelected = false,
  });

  final BookRecord book;
  final String? coverPath;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMorePressed;
  final bool isSelectionMode;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pct = (book.progress.clamp(0.0, 1.0) * 100).round();
    final readingTime = formatReadingDuration(book.totalReadingSeconds);
    final showStatusBadge = book.readingStatus != ReadingStatus.wantToRead;
    final author = book.author.trim();

    return PressableScale(
      onPressed: onTap,
      onLongPress: onLongPress,
      minTouchTarget: false,
      scaleDown: 0.97,
      haptic: true,
      alignment: Alignment.center,
      semanticLabel: _buildSemanticLabel(book, isSelected, isSelectionMode),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: isSelected
              ? Border.all(color: colors.primary, width: 2)
              : Border.all(color: Colors.transparent, width: 2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 0.68,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    BookCoverWidget(
                      book: book,
                      coverFilePath: coverPath,
                      borderRadius: const BorderRadius.all(Radius.circular(11)),
                      showFormatBadge: true,
                      showProgressBar: true,
                    ),
                    if (book.isFavorite && !isSelectionMode)
                      PositionedDirectional(
                        top: 6,
                        start: 6,
                        child: _OverlayIconBadge(
                          icon: Icons.star_rounded,
                          color: const Color(0xFFF6C453),
                          background: Colors.black.withValues(alpha: 0.58),
                        ),
                      ),
                    if (showStatusBadge && !isSelectionMode)
                      PositionedDirectional(
                        bottom: 8,
                        start: 6,
                        child: _StatusPill(
                          status: book.readingStatus,
                          onCover: true,
                        ),
                      ),
                    _SelectionOverlay(
                      visible: isSelectionMode,
                      selected: isSelected,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title.trim().isEmpty
                              ? book.fileName
                              : book.title.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            height: 1.25,
                          ),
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
                      ],
                    ),
                  ),
                  if (onMorePressed != null && !isSelectionMode)
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Book actions',
                        onPressed: onMorePressed,
                        icon: Icon(
                          Icons.more_vert_rounded,
                          size: 18,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  if (pct > 0)
                    Text(
                      '$pct%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.primary,
                      ),
                    )
                  else
                    Text(
                      book.readingStatus.label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  if (readingTime != null) ...[
                    Text(
                      ' · ',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        readingTime,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// High-density book card used in the Library compact grid view.
class BookCompactCard extends StatelessWidget {
  const BookCompactCard({
    super.key,
    required this.book,
    this.coverPath,
    required this.onTap,
    this.onLongPress,
    this.onMorePressed,
    this.isSelectionMode = false,
    this.isSelected = false,
  });

  final BookRecord book;
  final String? coverPath;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMorePressed;
  final bool isSelectionMode;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pct = (book.progress.clamp(0.0, 1.0) * 100).round();
    final readingTime = formatReadingDuration(book.totalReadingSeconds);

    return PressableScale(
      onPressed: onTap,
      onLongPress: onLongPress,
      minTouchTarget: false,
      scaleDown: 0.96,
      haptic: true,
      semanticLabel: _buildSemanticLabel(book, isSelected, isSelectionMode),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: colors.primary, width: 2)
              : Border.all(color: Colors.transparent, width: 2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 0.68,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    BookCoverWidget(
                      book: book,
                      coverFilePath: coverPath,
                      borderRadius: const BorderRadius.all(Radius.circular(9)),
                      showFormatBadge: true,
                      showProgressBar: true,
                    ),
                    if (book.isFavorite && !isSelectionMode)
                      PositionedDirectional(
                        top: 5,
                        start: 5,
                        child: _OverlayIconBadge(
                          icon: Icons.star_rounded,
                          color: const Color(0xFFF6C453),
                          background: Colors.black.withValues(alpha: 0.58),
                          size: 13,
                        ),
                      ),
                    if (onMorePressed != null && !isSelectionMode)
                      PositionedDirectional(
                        bottom: 6,
                        end: 4,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: const CircleBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: onMorePressed,
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.more_horiz_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    _SelectionOverlay(
                      visible: isSelectionMode,
                      selected: isSelected,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Text(
                book.title.trim().isEmpty ? book.fileName : book.title.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(height: 1.2),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  if (pct > 0) '$pct%',
                  ?readingTime,
                  if (pct == 0 && readingTime == null) book.format.label,
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: pct > 0 ? colors.primary : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Editorial horizontal list tile used in the Library list view.
class BookListTile extends StatelessWidget {
  const BookListTile({
    super.key,
    required this.book,
    this.coverPath,
    required this.onTap,
    this.onLongPress,
    this.onMorePressed,
    this.isSelectionMode = false,
    this.isSelected = false,
  });

  final BookRecord book;
  final String? coverPath;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onMorePressed;
  final bool isSelectionMode;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pct = (book.progress.clamp(0.0, 1.0) * 100).round();
    final readingTime = formatReadingDuration(book.totalReadingSeconds);
    final author = book.author.trim();

    return PressableScale(
      onPressed: onTap,
      onLongPress: onLongPress,
      minTouchTarget: false,
      scaleDown: 0.985,
      haptic: true,
      semanticLabel: _buildSemanticLabel(book, isSelected, isSelectionMode),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isSelected
              ? colors.primaryContainer.withValues(alpha: 0.45)
              : colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? colors.primary : colors.outlineVariant,
            width: isSelected ? 1.5 : 0.8,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (isSelectionMode) ...[
                _InlineCheckbox(selected: isSelected),
                const SizedBox(width: 8),
              ],
              BookCoverWidget(
                book: book,
                coverFilePath: coverPath,
                width: 56,
                height: 82,
                borderRadius: const BorderRadius.all(Radius.circular(7)),
                showFormatBadge: false,
                showProgressBar: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            book.title.trim().isEmpty
                                ? book.fileName
                                : book.title.trim(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (book.isFavorite) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: Color(0xFFD69E2E),
                          ),
                        ],
                      ],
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
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _FormatPill(label: book.format.label),
                        _StatusPill(
                          status: book.readingStatus,
                          onCover: false,
                        ),
                        if (readingTime != null)
                          Text(
                            readingTime,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                    if (book.progress > 0.005) ...[
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: book.progress.clamp(0.0, 1.0),
                                minHeight: 4,
                                backgroundColor:
                                    colors.surfaceContainerHighest,
                                color: colors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$pct%',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (onMorePressed != null && !isSelectionMode)
                IconButton(
                  tooltip: 'Book actions',
                  onPressed: onMorePressed,
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String _buildSemanticLabel(
  BookRecord book,
  bool isSelected,
  bool isSelectionMode,
) {
  final parts = <String>[
    book.title.trim().isEmpty ? book.fileName : book.title.trim(),
    if (book.author.trim().isNotEmpty) 'by ${book.author.trim()}',
    book.format.label,
    if (book.progress > 0.005) '${(book.progress * 100).round()}% read',
    if (isSelectionMode) isSelected ? 'selected' : 'not selected',
  ];
  return parts.join(', ');
}

class _FormatPill extends StatelessWidget {
  const _FormatPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
            fontSize: 10,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, required this.onCover});

  final ReadingStatus status;
  final bool onCover;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = readingStatusColor(status, colors);

    if (onCover) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
          child: Text(
            status.label,
            maxLines: 1,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Text(
          status.label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: accent,
            fontSize: 10,
          ),
        ),
      ),
    );
  }
}

class _OverlayIconBadge extends StatelessWidget {
  const _OverlayIconBadge({
    required this.icon,
    required this.color,
    required this.background,
    this.size = 15,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final double size;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, size: size, color: color),
      ),
    );
  }
}

class _SelectionOverlay extends StatelessWidget {
  const _SelectionOverlay({
    required this.visible,
    required this.selected,
  });

  final bool visible;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final colors = Theme.of(context).colorScheme;

    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: reduceMotion ? const Duration(milliseconds: 90) : kDurationFast,
        curve: kEaseOut,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected
                ? colors.primary.withValues(alpha: 0.22)
                : Colors.black.withValues(alpha: 0.16),
          ),
          child: Align(
            alignment: AlignmentDirectional.topEnd,
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: AnimatedScale(
                scale: visible ? (selected ? 1.0 : 0.92) : 0.85,
                duration: reduceMotion ? Duration.zero : kDurationFast,
                curve: kEaseOut,
                child: _InlineCheckbox(selected: selected),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineCheckbox extends StatelessWidget {
  const _InlineCheckbox({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: selected
            ? colors.primary
            : Colors.black.withValues(alpha: 0.48),
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? colors.primary : Colors.white.withValues(alpha: 0.9),
          width: 1.8,
        ),
      ),
      child: SizedBox(
        width: 24,
        height: 24,
        child: selected
            ? Icon(Icons.check_rounded, size: 15, color: colors.onPrimary)
            : null,
      ),
    );
  }
}
