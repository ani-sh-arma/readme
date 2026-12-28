import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:readme/core/models/book_format.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/utils/book_hasher.dart';

import 'reader_engine.dart';

class _TextBlock {
  const _TextBlock({
    required this.content,
    required this.chapterTitle,
    required this.chapterIndex,
    this.isHeading = false,
  });

  final String content;
  final String chapterTitle;
  final int chapterIndex;
  final bool isHeading;
}

final RegExp _mdHeadingRegex = RegExp(r'^(#{1,3})\s+(.+?)\s*#*$');
final RegExp _txtChapterRegex = RegExp(
  r'^(?:chapter|part|book|prologue|epilogue|section)\b.*$',
  caseSensitive: false,
);
final RegExp _mdFenceRegex = RegExp(r'^(`{3,}|~{3,})');

/// Native virtualized reader engine for plain-text (`.txt`) and Markdown
/// (`.md` / `.markdown`) books with automatic chapter detection, TOC,
/// in-book search, highlight rendering, text selection, auto-scroll, and
/// font-size-resilient scroll fraction restoration.
class TextReaderWidget extends StatefulWidget {
  const TextReaderWidget({
    super.key,
    required this.byteSource,
    required this.format,
    required this.initialLocation,
    required this.visuals,
    required this.highlights,
    required this.callbacks,
  });

  final BookByteSource byteSource;
  final BookFormat format;
  final BookLocation initialLocation;
  final ResolvedReaderVisuals visuals;
  final List<HighlightRecord> highlights;
  final ReaderCallbacks callbacks;

  @override
  State<TextReaderWidget> createState() => _TextReaderWidgetState();
}

class _TextReaderWidgetState extends State<TextReaderWidget>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late final Ticker _autoScrollTicker;
  Duration? _lastAutoScrollElapsed;
  bool _autoScrollEnabled = false;
  double _autoScrollPxPerSecond = 30.0;

  late final _TextReaderHandle _handle;

  bool _loading = true;
  String? _error;

  List<_TextBlock> _blocks = const [];
  List<TocEntry> _toc = const [];
  List<HighlightRecord> _highlights = const [];

  String _searchQuery = '';
  String? _selectedText;
  double _currentFraction = 0.0;
  int _currentBlockIndex = 0;
  bool _restoringFraction = false;

  @override
  void initState() {
    super.initState();
    _highlights = List<HighlightRecord>.from(widget.highlights);
    _currentFraction = widget.initialLocation.fraction.clamp(0.0, 1.0);
    _handle = _TextReaderHandle(this);
    _autoScrollTicker = createTicker(_onAutoScrollTick);
    _scrollController.addListener(_onScrollChanged);
    unawaited(_loadAndParse());
  }

  @override
  void didUpdateWidget(covariant TextReaderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(widget.highlights, oldWidget.highlights)) {
      _highlights = List<HighlightRecord>.from(widget.highlights);
    }

    final oldRef = oldWidget.visuals.reflowable;
    final newRef = widget.visuals.reflowable;
    final layoutChanged = oldRef.fontSize != newRef.fontSize ||
        oldRef.lineHeight != newRef.lineHeight ||
        oldRef.horizontalMargin != newRef.horizontalMargin ||
        oldRef.verticalMargin != newRef.verticalMargin ||
        oldRef.paragraphSpacing != newRef.paragraphSpacing ||
        oldRef.fontFamily != newRef.fontFamily;

    if (layoutChanged && _blocks.isNotEmpty) {
      final preservedFraction = _currentFraction;
      _restoreFractionAfterFrame(preservedFraction);
    }
  }

  @override
  void dispose() {
    _autoScrollTicker.dispose();
    _scrollController
      ..removeListener(_onScrollChanged)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadAndParse() async {
    try {
      final bytes = await widget.byteSource.readAll();
      final decoded = decodeTextBytes(bytes);
      final parsed = widget.format == BookFormat.markdown
          ? _parseMarkdown(decoded)
          : _parsePlainText(decoded);

      if (!mounted) return;
      setState(() {
        _blocks = parsed.blocks;
        _toc = parsed.toc;
        _loading = false;
      });

      widget.callbacks.onEngineReady(
        _handle,
        totalPages: math.max(1, _blocks.length),
      );
      widget.callbacks.onTocLoaded(_toc);

      final initialChapter = widget.initialLocation.chapterIndex;
      if (initialChapter != null &&
          initialChapter >= 0 &&
          initialChapter < _blocks.length &&
          widget.initialLocation.fraction <= 0.001) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(_jumpToBlock(initialChapter));
        });
      } else {
        _restoreFractionAfterFrame(_currentFraction);
      }

      _emitCurrentLocation();
    } catch (e) {
      if (!mounted) return;
      final message = 'Failed to load text file: $e';
      setState(() {
        _loading = false;
        _error = message;
      });
      widget.callbacks.onError(message);
    }
  }

  ({List<_TextBlock> blocks, List<TocEntry> toc}) _parsePlainText(
    String rawText,
  ) {
    final normalized = rawText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = normalized.split('\n');

    final blocks = <_TextBlock>[];
    final toc = <TocEntry>[];
    final paragraphBuffer = StringBuffer();

    var currentChapterTitle = '';
    var currentChapterIndex = -1;

    void flushParagraph() {
      final text = paragraphBuffer.toString().trim();
      paragraphBuffer.clear();
      if (text.isEmpty) return;
      blocks.add(
        _TextBlock(
          content: text,
          chapterTitle: currentChapterTitle,
          chapterIndex: currentChapterIndex < 0 ? 0 : currentChapterIndex,
        ),
      );
    }

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) {
        flushParagraph();
        continue;
      }

      final isHeading =
          trimmed.length <= 120 && _txtChapterRegex.hasMatch(trimmed);
      if (isHeading) {
        flushParagraph();
        currentChapterIndex++;
        currentChapterTitle = trimmed;
        final blockIndex = blocks.length;
        toc.add(
          TocEntry(
            title: trimmed,
            href: 'section:$blockIndex',
            page: blockIndex + 1,
          ),
        );
        blocks.add(
          _TextBlock(
            content: trimmed,
            chapterTitle: currentChapterTitle,
            chapterIndex: currentChapterIndex,
            isHeading: true,
          ),
        );
        continue;
      }

      if (paragraphBuffer.isNotEmpty) {
        paragraphBuffer.write(' ');
      }
      paragraphBuffer.write(trimmed);
    }

    flushParagraph();
    if (blocks.isEmpty) {
      blocks.add(
        const _TextBlock(
          content: '',
          chapterTitle: '',
          chapterIndex: 0,
        ),
      );
    }
    return (blocks: blocks, toc: toc);
  }

  ({List<_TextBlock> blocks, List<TocEntry> toc}) _parseMarkdown(
    String rawText,
  ) {
    final normalized = rawText.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = normalized.split('\n');

    final blocks = <_TextBlock>[];
    final toc = <TocEntry>[];
    final chunkLines = <String>[];

    var currentChapterTitle = '';
    var currentChapterIndex = -1;
    var inFence = false;
    String fenceMarker = '';

    void flushChunk() {
      if (chunkLines.isEmpty) return;
      final text = chunkLines.join('\n').trim();
      chunkLines.clear();
      if (text.isEmpty) return;
      blocks.add(
        _TextBlock(
          content: text,
          chapterTitle: currentChapterTitle,
          chapterIndex: currentChapterIndex < 0 ? 0 : currentChapterIndex,
        ),
      );
    }

    for (final line in lines) {
      final fenceMatch = _mdFenceRegex.firstMatch(line.trimLeft());
      if (fenceMatch != null) {
        final marker = fenceMatch.group(1)!;
        if (!inFence) {
          inFence = true;
          fenceMarker = marker[0];
        } else if (marker[0] == fenceMarker) {
          inFence = false;
          fenceMarker = '';
        }
        chunkLines.add(line);
        continue;
      }

      if (!inFence) {
        final headingMatch = _mdHeadingRegex.firstMatch(line.trim());
        if (headingMatch != null) {
          flushChunk();
          final title = headingMatch.group(2)!.trim();
          currentChapterIndex++;
          currentChapterTitle = title;
          final blockIndex = blocks.length;
          toc.add(
            TocEntry(
              title: title,
              href: 'section:$blockIndex',
              page: blockIndex + 1,
            ),
          );
          chunkLines.add(line);
          continue;
        }

        // Split oversized sections on blank lines so ListView stays lazy.
        if (line.trim().isEmpty && chunkLines.length >= 60) {
          flushChunk();
          continue;
        }
      }

      chunkLines.add(line);
    }

    flushChunk();
    if (blocks.isEmpty) {
      blocks.add(
        const _TextBlock(
          content: '',
          chapterTitle: '',
          chapterIndex: 0,
        ),
      );
    }
    return (blocks: blocks, toc: toc);
  }

  void _onScrollChanged() {
    if (_restoringFraction || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final maxExtent = pos.maxScrollExtent;
    final fraction =
        maxExtent <= 0 ? 0.0 : (pos.pixels / maxExtent).clamp(0.0, 1.0);
    _currentFraction = fraction;
    if (_blocks.isNotEmpty) {
      _currentBlockIndex =
          (fraction * (_blocks.length - 1)).round().clamp(0, _blocks.length - 1);
    }
    _emitCurrentLocation();
  }

  void _emitCurrentLocation() {
    if (_blocks.isEmpty) return;
    final block = _blocks[_currentBlockIndex.clamp(0, _blocks.length - 1)];
    final location = BookLocation(
      page: _currentBlockIndex + 1,
      totalPages: _blocks.length,
      fraction: _currentFraction,
      chapterIndex: block.chapterIndex,
      chapterTitle: block.chapterTitle.isEmpty ? null : block.chapterTitle,
      scrollOffset:
          _scrollController.hasClients ? _scrollController.offset : 0.0,
    );
    widget.callbacks.onLocationChanged(location, _currentFraction);
  }

  void _restoreFractionAfterFrame(double fraction) {
    final target = fraction.clamp(0.0, 1.0);
    _restoringFraction = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        _restoringFraction = false;
        return;
      }
      final maxExtent = _scrollController.position.maxScrollExtent;
      _scrollController.jumpTo(maxExtent * target);
      _currentFraction = target;
      _restoringFraction = false;
    });
  }

  void _onAutoScrollTick(Duration elapsed) {
    if (!_autoScrollEnabled || !_scrollController.hasClients) return;
    final prev = _lastAutoScrollElapsed;
    _lastAutoScrollElapsed = elapsed;
    if (prev == null) return;

    final dtSeconds = (elapsed - prev).inMicroseconds / 1000000.0;
    if (dtSeconds <= 0) return;
    final pos = _scrollController.position;
    final next = (pos.pixels + _autoScrollPxPerSecond * dtSeconds)
        .clamp(0.0, pos.maxScrollExtent);
    if ((next - pos.pixels).abs() > 0.1) {
      _scrollController.jumpTo(next);
    } else if (pos.pixels >= pos.maxScrollExtent) {
      _setAutoScroll(enabled: false, pixelsPerSecond: 0);
    }
  }

  void _setAutoScroll({
    required bool enabled,
    required double pixelsPerSecond,
  }) {
    _autoScrollEnabled = enabled;
    _autoScrollPxPerSecond = pixelsPerSecond;
    _lastAutoScrollElapsed = null;
    if (enabled) {
      if (!_autoScrollTicker.isActive) {
        _autoScrollTicker.start();
      }
    } else if (_autoScrollTicker.isActive) {
      _autoScrollTicker.stop();
    }
  }

  Future<void> _scrollByViewport(double direction) async {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final delta = pos.viewportDimension * 0.88 * direction;
    final target = (pos.pixels + delta).clamp(0.0, pos.maxScrollExtent);
    await _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _jumpToBlock(int blockIndex) async {
    if (_blocks.isEmpty) return;
    final clamped = blockIndex.clamp(0, _blocks.length - 1);
    final fraction = _blocks.length <= 1 ? 0.0 : clamped / (_blocks.length - 1);
    _currentBlockIndex = clamped;
    _currentFraction = fraction;
    if (_scrollController.hasClients) {
      final maxExtent = _scrollController.position.maxScrollExtent;
      await _scrollController.animateTo(
        maxExtent * fraction,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
    _emitCurrentLocation();
  }

  Future<void> _goToLocation(BookLocation location) async {
    if (location.page != null && location.page! >= 1) {
      await _jumpToBlock(location.page! - 1);
      return;
    }
    await _goToFraction(location.fraction);
  }

  Future<void> _goToFraction(double fraction) async {
    final clamped = fraction.clamp(0.0, 1.0);
    _currentFraction = clamped;
    if (_blocks.isNotEmpty) {
      _currentBlockIndex =
          (clamped * (_blocks.length - 1)).round().clamp(0, _blocks.length - 1);
    }
    if (_scrollController.hasClients) {
      final maxExtent = _scrollController.position.maxScrollExtent;
      _scrollController.jumpTo(maxExtent * clamped);
    }
    _emitCurrentLocation();
  }

  Future<void> _goToTocEntry(TocEntry entry) async {
    if (entry.href != null && entry.href!.startsWith('section:')) {
      final idx = int.tryParse(entry.href!.substring('section:'.length));
      if (idx != null) {
        await _jumpToBlock(idx);
        return;
      }
    }
    if (entry.page != null && entry.page! >= 1) {
      await _jumpToBlock(entry.page! - 1);
    }
  }

  Future<List<SearchMatch>> _search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      await _clearSearch();
      return const [];
    }

    final lowerQuery = trimmed.toLowerCase();
    final matches = <SearchMatch>[];
    int? firstBlock;

    for (var i = 0; i < _blocks.length; i++) {
      final block = _blocks[i];
      final lowerText = block.content.toLowerCase();
      var searchFrom = 0;

      while (searchFrom < lowerText.length) {
        final idx = lowerText.indexOf(lowerQuery, searchFrom);
        if (idx < 0) break;

        firstBlock ??= i;
        final start = math.max(0, idx - 36);
        final end = math.min(block.content.length, idx + trimmed.length + 36);
        final excerpt = block.content
            .substring(start, end)
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        matches.add(
          SearchMatch(
            excerpt: '${start > 0 ? '…' : ''}$excerpt'
                '${end < block.content.length ? '…' : ''}',
            page: i + 1,
            chapterTitle:
                block.chapterTitle.isEmpty ? null : block.chapterTitle,
          ),
        );
        if (matches.length >= 200) break;
        searchFrom = idx + trimmed.length;
      }
      if (matches.length >= 200) break;
    }

    setState(() => _searchQuery = trimmed);
    if (firstBlock != null) {
      await _jumpToBlock(firstBlock);
    }
    return matches;
  }

  Future<void> _clearSearch() async {
    if (!mounted) return;
    setState(() => _searchQuery = '');
  }

  void _syncHighlights(List<HighlightRecord> highlights) {
    if (!mounted) return;
    setState(() {
      _highlights = List<HighlightRecord>.from(highlights);
    });
  }

  Color _highlightColor(String colorKey) {
    return switch (colorKey) {
      'green' => const Color(0xFF4CAF50).withValues(alpha: 0.28),
      'blue' => const Color(0xFF2196F3).withValues(alpha: 0.28),
      'pink' => const Color(0xFFE91E63).withValues(alpha: 0.28),
      'purple' => const Color(0xFF9C27B0).withValues(alpha: 0.28),
      _ => const Color(0xFFFFC107).withValues(alpha: 0.34),
    };
  }

  FontWeight _fontWeight(int weight) {
    return switch (weight) {
      <= 200 => FontWeight.w200,
      <= 300 => FontWeight.w300,
      <= 400 => FontWeight.w400,
      <= 500 => FontWeight.w500,
      <= 600 => FontWeight.w600,
      <= 700 => FontWeight.w700,
      _ => FontWeight.w800,
    };
  }

  MarkdownStyleSheet _buildMarkdownStyleSheet() {
    final theme = widget.visuals.theme;
    final ref = widget.visuals.reflowable;
    final family = ref.fontFamily == 'System' ? null : ref.fontFamily;
    final baseWeight = _fontWeight(ref.fontWeight);
    final align =
        ref.textAlign == 'left' ? WrapAlignment.start : WrapAlignment.spaceBetween;

    final body = TextStyle(
      color: theme.foregroundColor,
      fontSize: ref.fontSize,
      fontWeight: baseWeight,
      height: ref.lineHeight,
      letterSpacing: ref.letterSpacing,
      fontFamily: family,
    );

    final codeBg = theme.isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.05);

    return MarkdownStyleSheet(
      p: body,
      pPadding: EdgeInsets.only(bottom: ref.paragraphSpacing),
      textAlign: align,
      h1: body.copyWith(
        fontSize: ref.fontSize * 1.65,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      h1Padding: const EdgeInsets.only(top: 18, bottom: 10),
      h2: body.copyWith(
        fontSize: ref.fontSize * 1.38,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      h2Padding: const EdgeInsets.only(top: 14, bottom: 8),
      h3: body.copyWith(
        fontSize: ref.fontSize * 1.18,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
      h3Padding: const EdgeInsets.only(top: 12, bottom: 6),
      a: body.copyWith(
        color: theme.accentColor,
        decoration: TextDecoration.underline,
        decorationColor: theme.accentColor,
      ),
      blockquote: body.copyWith(
        color: theme.foregroundColor.withValues(alpha: 0.85),
        fontStyle: FontStyle.italic,
      ),
      blockquotePadding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      blockquoteDecoration: BoxDecoration(
        color: theme.accentColor.withValues(alpha: 0.07),
        border: Border(
          left: BorderSide(color: theme.accentColor, width: 3),
        ),
      ),
      code: TextStyle(
        color: theme.foregroundColor,
        backgroundColor: codeBg,
        fontFamily: 'monospace',
        fontSize: ref.fontSize * 0.88,
      ),
      codeblockPadding: const EdgeInsets.all(12),
      codeblockDecoration: BoxDecoration(
        color: codeBg,
        borderRadius: BorderRadius.circular(8),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: theme.foregroundColor.withValues(alpha: 0.18),
            width: 1,
          ),
        ),
      ),
      listBullet: body.copyWith(color: theme.accentColor),
      blockSpacing: ref.paragraphSpacing,
      tableBorder: TableBorder.all(
        color: theme.foregroundColor.withValues(alpha: 0.2),
      ),
      tableHead: body.copyWith(fontWeight: FontWeight.w600),
      tableBody: body,
    );
  }

  Widget _buildPlainTextBlock(_TextBlock block, TextStyle baseStyle) {
    final ref = widget.visuals.reflowable;
    final align =
        ref.textAlign == 'left' ? TextAlign.left : TextAlign.justify;
    final style = block.isHeading
        ? baseStyle.copyWith(
            fontSize: baseStyle.fontSize! * 1.32,
            fontWeight: FontWeight.w700,
            height: 1.3,
          )
        : baseStyle;

    final text = block.content;
    if (text.isEmpty) return const SizedBox.shrink();

    final ranges = <({int start, int end, Color color, HighlightRecord? hl})>[];

    // Overlay saved highlight ranges matching this block's text.
    for (final hl in _highlights) {
      if (hl.isDeleted || hl.selectedText.trim().isEmpty) continue;
      final needle = hl.selectedText.trim();
      final idx = text.indexOf(needle);
      if (idx >= 0) {
        ranges.add((
          start: idx,
          end: idx + needle.length,
          color: _highlightColor(hl.color),
          hl: hl,
        ));
      }
    }

    // Overlay search match highlights.
    if (_searchQuery.isNotEmpty) {
      final lowerText = text.toLowerCase();
      final lowerQuery = _searchQuery.toLowerCase();
      final searchTint =
          widget.visuals.theme.accentColor.withValues(alpha: 0.35);
      var from = 0;
      while (from < lowerText.length) {
        final idx = lowerText.indexOf(lowerQuery, from);
        if (idx < 0) break;
        ranges.add((
          start: idx,
          end: idx + _searchQuery.length,
          color: searchTint,
          hl: null,
        ));
        from = idx + _searchQuery.length;
      }
    }

    if (ranges.isEmpty) {
      return Text(
        text,
        style: style,
        textAlign: block.isHeading ? TextAlign.left : align,
      );
    }

    ranges.sort((a, b) => a.start.compareTo(b.start));
    final spans = <TextSpan>[];
    var cursor = 0;

    for (final range in ranges) {
      if (range.start < cursor) continue;
      if (range.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, range.start)));
      }
      spans.add(
        TextSpan(
          text: text.substring(range.start, range.end),
          style: style.copyWith(backgroundColor: range.color),
        ),
      );
      cursor = range.end;
    }

    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: style, children: spans),
      textAlign: block.isHeading ? TextAlign.left : align,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.visuals.theme;
    final ref = widget.visuals.reflowable;
    final isMarkdown = widget.format == BookFormat.markdown;

    if (_loading) {
      return ColoredBox(
        color: theme.backgroundColor,
        child: Center(
          child: CircularProgressIndicator(color: theme.accentColor),
        ),
      );
    }

    if (_error != null) {
      return ColoredBox(
        color: theme.backgroundColor,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _error!,
              style: TextStyle(color: theme.foregroundColor),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final family = ref.fontFamily == 'System' ? null : ref.fontFamily;
    final baseStyle = TextStyle(
      color: theme.foregroundColor,
      fontSize: ref.fontSize,
      fontWeight: _fontWeight(ref.fontWeight),
      height: ref.lineHeight,
      letterSpacing: ref.letterSpacing,
      fontFamily: family,
    );
    final markdownStyle = isMarkdown ? _buildMarkdownStyleSheet() : null;

    return ColoredBox(
      color: theme.backgroundColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapUp: (details) {
              if (constraints.maxWidth <= 0 || constraints.maxHeight <= 0) {
                return;
              }
              final nx = (details.localPosition.dx / constraints.maxWidth)
                  .clamp(0.0, 1.0);
              final ny = (details.localPosition.dy / constraints.maxHeight)
                  .clamp(0.0, 1.0);
              widget.callbacks.onTapZone(nx, ny);
            },
            child: SelectionArea(
              onSelectionChanged: (content) {
                final text = content?.plainText.trim() ?? '';
                if (text == (_selectedText ?? '')) return;
                _selectedText = text.isEmpty ? null : text;
                if (text.isEmpty) {
                  widget.callbacks.onSelectionChanged(null);
                  return;
                }
                final block = _blocks.isEmpty
                    ? null
                    : _blocks[_currentBlockIndex.clamp(0, _blocks.length - 1)];
                widget.callbacks.onSelectionChanged(
                  ReaderTextSelection(
                    text: text,
                    chapterTitle: block?.chapterTitle ?? '',
                    location: BookLocation(
                      page: _currentBlockIndex + 1,
                      totalPages: _blocks.length,
                      fraction: _currentFraction,
                      chapterIndex: block?.chapterIndex,
                      chapterTitle:
                          (block != null && block.chapterTitle.isNotEmpty)
                              ? block.chapterTitle
                              : null,
                    ),
                  ),
                );
              },
              child: ListView.builder(
                controller: _scrollController,
                padding: EdgeInsets.symmetric(
                  horizontal: ref.horizontalMargin,
                  vertical: ref.verticalMargin,
                ),
                itemCount: _blocks.length,
                itemBuilder: (context, index) {
                  final block = _blocks[index];
                  if (isMarkdown) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: ref.paragraphSpacing),
                      child: MarkdownBody(
                        data: block.content,
                        styleSheet: markdownStyle,
                        fitContent: false,
                        softLineBreak: true,
                      ),
                    );
                  }
                  return Padding(
                    padding: EdgeInsets.only(
                      top: block.isHeading && index > 0
                          ? ref.paragraphSpacing * 1.2
                          : 0,
                      bottom: ref.paragraphSpacing,
                    ),
                    child: _buildPlainTextBlock(block, baseStyle),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TextReaderHandle implements ReaderEngineHandle {
  _TextReaderHandle(this._state);

  final _TextReaderWidgetState _state;

  @override
  Future<void> nextPage() => _state._scrollByViewport(1.0);

  @override
  Future<void> previousPage() => _state._scrollByViewport(-1.0);

  @override
  Future<void> goToLocation(BookLocation location) =>
      _state._goToLocation(location);

  @override
  Future<void> goToFraction(double fraction) => _state._goToFraction(fraction);

  @override
  Future<void> goToTocEntry(TocEntry entry) => _state._goToTocEntry(entry);

  @override
  Future<List<SearchMatch>> search(String query) => _state._search(query);

  @override
  Future<void> clearSearch() => _state._clearSearch();

  @override
  Future<void> syncHighlights(List<HighlightRecord> highlights) async {
    _state._syncHighlights(highlights);
  }

  @override
  void setAutoScroll({required bool enabled, required double pixelsPerSecond}) {
    _state._setAutoScroll(enabled: enabled, pixelsPerSecond: pixelsPerSecond);
  }

  @override
  void dispose() {
    _state._setAutoScroll(enabled: false, pixelsPerSecond: 0);
  }
}
