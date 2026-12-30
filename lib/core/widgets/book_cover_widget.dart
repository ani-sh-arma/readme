import 'dart:io';

import 'package:flutter/material.dart';

import '../models/book_models.dart';

/// Displays a book's cached cover image or a deterministic editorial
/// typographic jacket derived from [BookRecord.bookId].
///
/// Never calls `File.existsSync()` inside `build()`; missing or unreadable
/// images fall back seamlessly to the editorial cover via `errorBuilder`.
class BookCoverWidget extends StatelessWidget {
  const BookCoverWidget({
    super.key,
    required this.book,
    this.coverFilePath,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
    this.showFormatBadge = true,
    this.showProgressBar = false,
  });

  final BookRecord book;
  final String? coverFilePath;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final bool showFormatBadge;
  final bool showProgressBar;

  @override
  Widget build(BuildContext context) {
    final path = coverFilePath;
    final hasPath = path != null && path.isNotEmpty;
    final fallback = _EditorialCover(
      book: book,
      showFormatBadge: showFormatBadge,
    );

    Widget content;
    if (hasPath) {
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final targetWidth = width;
      final cacheWidth = targetWidth != null && targetWidth.isFinite
          ? (targetWidth * dpr).round().clamp(120, 900)
          : 480;

      content = Image(
        image: ResizeImage.resizeIfNeeded(
          cacheWidth,
          null,
          FileImage(File(path)),
        ),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (_, _, _) => fallback,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) {
            return Stack(
              fit: StackFit.expand,
              children: [
                child,
                if (showFormatBadge)
                  PositionedDirectional(
                    top: 6,
                    end: 6,
                    child: _FormatBadge(
                      label: book.format.label,
                      background: Colors.black.withValues(alpha: 0.62),
                      foreground: Colors.white,
                    ),
                  ),
              ],
            );
          }
          return fallback;
        },
      );
    } else {
      content = fallback;
    }

    if (showProgressBar && book.progress > 0.005) {
      content = Stack(
        fit: StackFit.expand,
        children: [
          content,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _CoverProgressBar(progress: book.progress),
          ),
        ],
      );
    }

    final clipped = ClipRRect(
      borderRadius: borderRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          border: Border.all(
            color: Theme.of(context)
                .colorScheme
                .outlineVariant
                .withValues(alpha: 0.7),
            width: 0.6,
          ),
        ),
        child: content,
      ),
    );

    if (width != null || height != null) {
      return SizedBox(
        width: width,
        height: height,
        child: clipped,
      );
    }
    return clipped;
  }
}

class _CoverPalette {
  const _CoverPalette({
    required this.background,
    required this.spine,
    required this.accent,
    required this.ink,
    required this.mutedInk,
  });

  final Color background;
  final Color spine;
  final Color accent;
  final Color ink;
  final Color mutedInk;
}

const List<_CoverPalette> _kEditorialPalettes = [
  _CoverPalette(
    background: Color(0xFF2F3E46),
    spine: Color(0xFF222E34),
    accent: Color(0xFFD9B382),
    ink: Color(0xFFF5EFE6),
    mutedInk: Color(0xFFC5CFCB),
  ),
  _CoverPalette(
    background: Color(0xFF6B3F2E),
    spine: Color(0xFF4F2D20),
    accent: Color(0xFFE7CFA8),
    ink: Color(0xFFFAF3E8),
    mutedInk: Color(0xFFDCC4B5),
  ),
  _CoverPalette(
    background: Color(0xFF2D4356),
    spine: Color(0xFF1E2F3E),
    accent: Color(0xFFD9A077),
    ink: Color(0xFFF4F1EA),
    mutedInk: Color(0xFFB9C6D2),
  ),
  _CoverPalette(
    background: Color(0xFF4A4E3E),
    spine: Color(0xFF35382B),
    accent: Color(0xFFE3C899),
    ink: Color(0xFFF6F2E8),
    mutedInk: Color(0xFFCDD0C0),
  ),
  _CoverPalette(
    background: Color(0xFF5C3D4C),
    spine: Color(0xFF432B36),
    accent: Color(0xFFE8C8B0),
    ink: Color(0xFFFAF2F4),
    mutedInk: Color(0xFFD5BDC8),
  ),
  _CoverPalette(
    background: Color(0xFF7B5E3B),
    spine: Color(0xFF5B4429),
    accent: Color(0xFFF0E2C6),
    ink: Color(0xFFFCF7EE),
    mutedInk: Color(0xFFE2D1B8),
  ),
  _CoverPalette(
    background: Color(0xFF3A4F5A),
    spine: Color(0xFF28373F),
    accent: Color(0xFFCDBBA0),
    ink: Color(0xFFF4F3EE),
    mutedInk: Color(0xFFBDCAD0),
  ),
  _CoverPalette(
    background: Color(0xFF534034),
    spine: Color(0xFF3B2C23),
    accent: Color(0xFFDDB892),
    ink: Color(0xFFF8F1E7),
    mutedInk: Color(0xFFD0C0B3),
  ),
];

/// Deterministic FNV-1a hash so cover colors never change across runs/platforms.
int _stableHash(String input) {
  var hash = 0x811C9DC5;
  for (var i = 0; i < input.length; i++) {
    hash ^= input.codeUnitAt(i);
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash;
}

class _EditorialCover extends StatelessWidget {
  const _EditorialCover({
    required this.book,
    required this.showFormatBadge,
  });

  final BookRecord book;
  final bool showFormatBadge;

  @override
  Widget build(BuildContext context) {
    final palette =
        _kEditorialPalettes[_stableHash(book.bookId) % _kEditorialPalettes.length];
    final author = book.author.trim();

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 96 || constraints.maxHeight < 130;
        final titleSize = compact ? 11.0 : (constraints.maxWidth * 0.115).clamp(13.0, 20.0);
        final authorSize = compact ? 8.5 : (constraints.maxWidth * 0.068).clamp(9.5, 12.5);
        final padding = compact ? 8.0 : 12.0;

        return MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.25,
          child: ColoredBox(
            color: palette.background,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Subtle cloth-spine strip along the leading edge.
                PositionedDirectional(
                  top: 0,
                  bottom: 0,
                  start: 0,
                  width: compact ? 6 : 10,
                  child: ColoredBox(color: palette.spine),
                ),
                // Fine inner editorial frame.
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      compact ? 10 : 16,
                      compact ? 6 : 10,
                      compact ? 6 : 10,
                      compact ? 6 : 10,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: palette.accent.withValues(alpha: 0.28),
                          width: 0.8,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    padding + (compact ? 6 : 10),
                    padding + (compact ? 2 : 6),
                    padding + (compact ? 2 : 4),
                    padding + (compact ? 2 : 6),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (author.isNotEmpty)
                        Text(
                          author.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.mutedInk,
                            fontSize: authorSize,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.7,
                            height: 1.2,
                          ),
                        ),
                      SizedBox(height: compact ? 4 : 8),
                      Container(
                        width: compact ? 16 : 24,
                        height: 1.5,
                        color: palette.accent.withValues(alpha: 0.8),
                      ),
                      SizedBox(height: compact ? 6 : 10),
                      Expanded(
                        child: Text(
                          book.title.trim().isEmpty
                              ? book.fileName
                              : book.title.trim(),
                          maxLines: compact ? 3 : 4,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Serif',
                            color: palette.ink,
                            fontSize: titleSize,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      if (showFormatBadge)
                        Align(
                          alignment: AlignmentDirectional.bottomEnd,
                          child: _FormatBadge(
                            label: book.format.label,
                            background: palette.accent.withValues(alpha: 0.18),
                            foreground: palette.accent,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FormatBadge extends StatelessWidget {
  const _FormatBadge({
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
        borderRadius: BorderRadius.circular(5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        child: Text(
          label,
          maxLines: 1,
          style: TextStyle(
            color: foreground,
            fontSize: 9,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}

class _CoverProgressBar extends StatelessWidget {
  const _CoverProgressBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 3.5,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: Colors.black.withValues(alpha: 0.35)),
          FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: progress.clamp(0.0, 1.0),
            child: ColoredBox(color: primary),
          ),
        ],
      ),
    );
  }
}
