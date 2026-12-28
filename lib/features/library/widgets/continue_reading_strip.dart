import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/widgets/book_cover_widget.dart';
import 'package:readme/core/widgets/pressable_scale.dart';

import 'format_helpers.dart';

/// Editorial horizontal hero strip displaying up to 5 active books for 1-tap resume.
class ContinueReadingStrip extends StatelessWidget {
  const ContinueReadingStrip({
    super.key,
    required this.books,
    required this.coverPaths,
    required this.readingSpeedWpm,
    required this.onResumeBook,
    this.onOpenDetails,
  });

  final List<BookRecord> books;
  final Map<String, String?> coverPaths;
  final int readingSpeedWpm;
  final ValueChanged<BookRecord> onResumeBook;
  final ValueChanged<BookRecord>? onOpenDetails;

  @override
  Widget build(BuildContext context) {
    final visible = books.take(5).toList(growable: false);
    if (visible.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cardWidth = math.min(screenWidth - 40, 340.0).clamp(276.0, 340.0);
    final cardHeight = (158.0 * textScale.clamp(1.0, 1.55)).roundToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Text(
                'Continue Reading',
                style: theme.textTheme.titleMedium,
              ),
              const Spacer(),
              Text(
                '${visible.length} active',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: cardHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: visible.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final book = visible[index];
              return SizedBox(
                width: cardWidth,
                child: _ContinueReadingCard(
                  book: book,
                  coverPath: coverPaths[book.bookId],
                  readingSpeedWpm: readingSpeedWpm,
                  onResume: () => onResumeBook(book),
                  onLongPress:
                      onOpenDetails == null ? null : () => onOpenDetails!(book),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  const _ContinueReadingCard({
    required this.book,
    required this.coverPath,
    required this.readingSpeedWpm,
    required this.onResume,
    this.onLongPress,
  });

  final BookRecord book;
  final String? coverPath;
  final int readingSpeedWpm;
  final VoidCallback onResume;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final pct = (book.progress.clamp(0.0, 1.0) * 100).round();
    final eta = book.estimatedTimeRemaining(readingSpeedWpm);
    final chapter = book.location.chapterTitle?.trim();
    final author = book.author.trim();

    final progressMeta = [
      '$pct% complete',
      if (eta != null) formatDurationEta(eta),
    ].join(' • ');

    return PressableScale(
      onPressed: onResume,
      onLongPress: onLongPress,
      minTouchTarget: false,
      scaleDown: 0.98,
      haptic: true,
      semanticLabel: 'Resume ${book.title}, $progressMeta',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 0.68,
                child: BookCoverWidget(
                  book: book,
                  coverFilePath: coverPath,
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                  showFormatBadge: true,
                  showProgressBar: false,
                ),
              ),
              const SizedBox(width: 14),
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
                    if (chapter != null && chapter.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        chapter,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const Spacer(),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: book.progress.clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: colors.surfaceContainerHighest,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      progressMeta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 34),
                        child: FilledButton.tonalIcon(
                          onPressed: onResume,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            visualDensity: VisualDensity.compact,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 17),
                          label: const Text('Resume'),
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
