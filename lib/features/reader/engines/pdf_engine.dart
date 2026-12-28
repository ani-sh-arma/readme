import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';

import 'pdf_crop_service.dart';
import 'pdf_reflow_service.dart';
import 'pdf_theme_filter.dart';
import 'reader_engine.dart';

/// Native PDF reader engine backed by `pdfrx 3.0.0` with true theme recoloring
/// (GLSL shader + color-matrix fallback), auto-crop margins, text-reflow mode,
/// outline TOC, full-text search, text selection, highlights, and auto-scroll.
class PdfReaderWidget extends StatefulWidget {
  const PdfReaderWidget({
    super.key,
    required this.byteSource,
    required this.initialLocation,
    required this.visuals,
    required this.highlights,
    required this.callbacks,
  });

  final BookByteSource byteSource;
  final BookLocation initialLocation;
  final ResolvedReaderVisuals visuals;
  final List<HighlightRecord> highlights;
  final ReaderCallbacks callbacks;

  @override
  State<PdfReaderWidget> createState() => _PdfReaderWidgetState();
}

class _PdfReaderWidgetState extends State<PdfReaderWidget>
    with SingleTickerProviderStateMixin {
  static const int _kMaxReflowCache = 8;
  static const int _kMaxCropCache = 24;

  final PdfViewerController _controller = PdfViewerController();
  late final PdfTextSearcher _searcher;
  final GlobalKey _viewerContainerKey = GlobalKey();
  final ScrollController _reflowScrollController = ScrollController();

  late final Ticker _autoScrollTicker;
  Duration? _lastAutoScrollElapsed;
  bool _autoScrollEnabled = false;
  double _autoScrollPxPerSecond = 30.0;

  Uint8List? _memoryBytes;
  bool _loadingBytes = false;
  String? _loadError;

  PdfDocument? _document;
  int _totalPages = 0;
  int _currentPage = 1;
  bool _engineReadySent = false;
  List<HighlightRecord> _highlights = const [];

  // Reflow mode state & bounded LRU cache.
  final LinkedHashMap<int, PdfReflowPage> _reflowCache =
      LinkedHashMap<int, PdfReflowPage>();
  PdfReflowPage? _activeReflowPage;
  bool _loadingReflowPage = false;
  String? _activeSelectionText;

  // Auto-crop bounds cache & in-flight guard.
  final LinkedHashMap<int, PdfContentRect> _cropCache =
      LinkedHashMap<int, PdfContentRect>();
  final Set<int> _pendingCropPages = <int>{};

  // Search tracking.
  Completer<void>? _searchCompleter;
  String _lastSearchQuery = '';
  bool _hasActiveSearch = false;

  late final _PdfReaderHandle _handle;

  @override
  void initState() {
    super.initState();
    _highlights = List<HighlightRecord>.from(widget.highlights);
    final initialPage = widget.initialLocation.page ?? 1;
    _currentPage = initialPage < 1 ? 1 : initialPage;
    _handle = _PdfReaderHandle(this);
    _searcher = PdfTextSearcher(_controller)..addListener(_onSearcherChanged);
    _autoScrollTicker = createTicker(_onAutoScrollTick);

    if (widget.byteSource.localFilePath == null) {
      _loadMemoryBytes();
    }
  }

  @override
  void didUpdateWidget(covariant PdfReaderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(widget.highlights, oldWidget.highlights)) {
      _highlights = List<HighlightRecord>.from(widget.highlights);
      if (_controller.isReady) {
        _controller.invalidate();
      }
    }

    final oldReflow = oldWidget.visuals.pdf.reflowMode;
    final newReflow = widget.visuals.pdf.reflowMode;
    if (newReflow && !oldReflow) {
      unawaited(_ensureReflowPageLoaded(_currentPage));
    } else if (!newReflow && oldReflow && _controller.isReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_controller.isReady) return;
        unawaited(_goToPage(_currentPage, animate: false));
      });
    }

    if (widget.visuals.pdf.autoCropMargins !=
            oldWidget.visuals.pdf.autoCropMargins &&
        !newReflow) {
      if (widget.visuals.pdf.autoCropMargins) {
        unawaited(_applyAutoCropForPage(_currentPage));
      } else {
        unawaited(_resetCropZoomForPage(_currentPage));
      }
    }

    if (widget.visuals.pdf.layoutMode != oldWidget.visuals.pdf.layoutMode &&
        _controller.isReady) {
      _controller.invalidate();
    }
  }

  @override
  void dispose() {
    _searchCompleter?.complete();
    _searchCompleter = null;
    _autoScrollTicker.dispose();
    _searcher
      ..removeListener(_onSearcherChanged)
      ..dispose();
    _reflowScrollController.dispose();
    _reflowCache.clear();
    _cropCache.clear();
    super.dispose();
  }

  Future<void> _loadMemoryBytes() async {
    setState(() {
      _loadingBytes = true;
      _loadError = null;
    });
    try {
      final bytes = await widget.byteSource.readAll();
      if (!mounted) return;
      setState(() {
        _memoryBytes = bytes;
        _loadingBytes = false;
      });
    } catch (e) {
      if (!mounted) return;
      final message = 'Failed to read PDF: $e';
      setState(() {
        _loadingBytes = false;
        _loadError = message;
      });
      widget.callbacks.onError(message);
    }
  }

  void _onSearcherChanged() {
    if (!mounted) return;
    if (!_searcher.isSearching &&
        _searchCompleter != null &&
        !_searchCompleter!.isCompleted) {
      _searchCompleter!.complete();
    }
    if (widget.visuals.pdf.reflowMode) {
      setState(() {});
    }
  }

  void _onAutoScrollTick(Duration elapsed) {
    if (!_autoScrollEnabled) return;
    final previous = _lastAutoScrollElapsed;
    _lastAutoScrollElapsed = elapsed;
    if (previous == null) return;

    final dtSeconds = (elapsed - previous).inMicroseconds / 1000000.0;
    if (dtSeconds <= 0) return;

    final deltaPx = _autoScrollPxPerSecond * dtSeconds;
    if (widget.visuals.pdf.reflowMode) {
      if (!_reflowScrollController.hasClients) return;
      final pos = _reflowScrollController.position;
      final next = (pos.pixels + deltaPx).clamp(0.0, pos.maxScrollExtent);
      if ((next - pos.pixels).abs() > 0.1) {
        _reflowScrollController.jumpTo(next);
      } else if (pos.pixels >= pos.maxScrollExtent && _currentPage < _totalPages) {
        unawaited(_goToPage(_currentPage + 1, animate: false));
        _reflowScrollController.jumpTo(0.0);
      }
      return;
    }

    if (!_controller.isReady) return;
    final zoom = _controller.currentZoom;
    if (zoom <= 0) return;
    final docDeltaY = deltaPx / zoom;
    final center = _controller.centerPosition;
    final maxY = _controller.layout.documentSize.height;
    final targetY =
        (center.dy + docDeltaY).clamp(0.0, math.max(0.0, maxY)).toDouble();
    if ((targetY - center.dy).abs() > 0.05) {
      final matrix = _controller.calcMatrixFor(
        Offset(center.dx, targetY),
        zoom: zoom,
      );
      _controller.value = matrix;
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

  PdfPageLayoutStrategy _buildLayoutStrategy() {
    return switch (widget.visuals.pdf.layoutMode) {
      PdfLayoutMode.vertical => const SequentialPagesLayout(
          scrollDirection: Axis.vertical,
          fitMode: PdfFitMode.fill,
          spacing: 8.0,
          margin: 8.0,
        ),
      PdfLayoutMode.horizontal => const SequentialPagesLayout(
          scrollDirection: Axis.horizontal,
          fitMode: PdfFitMode.fit,
          spacing: 8.0,
          margin: 8.0,
        ),
      PdfLayoutMode.facing => const FacingPagesLayout(
          fitMode: PdfFitMode.fit,
          margin: 8.0,
          coverPage: true,
        ),
    };
  }

  void _onViewerReady(PdfDocument document, PdfViewerController controller) {
    _document = document;
    _totalPages = document.pages.length;
    if (_currentPage > _totalPages && _totalPages > 0) {
      _currentPage = _totalPages;
    }

    if (!_engineReadySent) {
      _engineReadySent = true;
      widget.callbacks.onEngineReady(_handle, totalPages: _totalPages);
      unawaited(_loadOutline(document));
    }

    if (widget.visuals.pdf.reflowMode) {
      unawaited(_ensureReflowPageLoaded(_currentPage));
    } else if (widget.visuals.pdf.autoCropMargins) {
      unawaited(_applyAutoCropForPage(_currentPage));
    } else if (widget.initialLocation.fraction > 0 &&
        widget.initialLocation.page == null &&
        _totalPages > 0) {
      final target =
          (widget.initialLocation.fraction * (_totalPages - 1)).round() + 1;
      unawaited(_goToPage(target.clamp(1, _totalPages), animate: false));
    }

    _emitLocation(_currentPage);
  }

  Future<void> _loadOutline(PdfDocument document) async {
    try {
      final outline = await document.loadOutline();
      if (!mounted) return;
      final toc = outline.map(_convertOutlineNode).toList(growable: false);
      widget.callbacks.onTocLoaded(toc);
    } catch (_) {
      // Documents without readable outlines simply expose an empty TOC.
      if (mounted) widget.callbacks.onTocLoaded(const []);
    }
  }

  TocEntry _convertOutlineNode(PdfOutlineNode node) {
    return TocEntry(
      title: node.title.trim().isEmpty ? 'Untitled' : node.title.trim(),
      page: node.dest?.pageNumber,
      children:
          node.children.map(_convertOutlineNode).toList(growable: false),
    );
  }

  void _onPageChanged(int? pageNumber) {
    if (pageNumber == null || pageNumber < 1) return;
    if (_totalPages > 0 && pageNumber > _totalPages) return;
    if (_currentPage == pageNumber) return;

    _currentPage = pageNumber;
    _emitLocation(pageNumber);

    if (widget.visuals.pdf.reflowMode) {
      unawaited(_ensureReflowPageLoaded(pageNumber));
    } else if (widget.visuals.pdf.autoCropMargins) {
      unawaited(_applyAutoCropForPage(pageNumber));
    }
  }

  BookLocation _locationForPage(int page) {
    final total = _totalPages;
    final clampedPage = total > 0 ? page.clamp(1, total) : math.max(1, page);
    final fraction = total <= 1 ? 0.0 : (clampedPage - 1) / (total - 1);
    return BookLocation(
      page: clampedPage,
      totalPages: total > 0 ? total : null,
      fraction: fraction.clamp(0.0, 1.0),
    );
  }

  void _emitLocation(int page) {
    final location = _locationForPage(page);
    widget.callbacks.onLocationChanged(location, location.fraction);
  }

  Future<void> _goToPage(int pageNumber, {bool animate = true}) async {
    if (_totalPages <= 0) return;
    final target = pageNumber.clamp(1, _totalPages);
    _currentPage = target;
    _emitLocation(target);

    if (widget.visuals.pdf.reflowMode) {
      await _ensureReflowPageLoaded(target);
      if (_reflowScrollController.hasClients) {
        _reflowScrollController.jumpTo(0.0);
      }
      return;
    }

    if (!_controller.isReady) return;
    await _controller.goToPage(
      pageNumber: target,
      anchor: PdfPageAnchor.top,
      duration: animate ? const Duration(milliseconds: 220) : Duration.zero,
    );

    if (widget.visuals.pdf.autoCropMargins) {
      unawaited(_applyAutoCropForPage(target));
    }
  }

  Future<void> _nextPage() async {
    final step = widget.visuals.pdf.layoutMode == PdfLayoutMode.facing &&
            _currentPage > 1
        ? 2
        : 1;
    await _goToPage(_currentPage + step);
  }

  Future<void> _previousPage() async {
    final step = widget.visuals.pdf.layoutMode == PdfLayoutMode.facing &&
            _currentPage > 2
        ? 2
        : 1;
    await _goToPage(_currentPage - step);
  }

  Future<void> _goToLocation(BookLocation location) async {
    final targetPage = location.page;
    if (targetPage != null && targetPage >= 1) {
      await _goToPage(targetPage);
      return;
    }
    await _goToFraction(location.fraction);
  }

  Future<void> _goToFraction(double fraction) async {
    if (_totalPages <= 0) return;
    final clamped = fraction.clamp(0.0, 1.0);
    final page = _totalPages == 1 ? 1 : (clamped * (_totalPages - 1)).round() + 1;
    await _goToPage(page);
  }

  Future<void> _goToTocEntry(TocEntry entry) async {
    final page = entry.page;
    if (page != null && page >= 1) {
      await _goToPage(page);
    }
  }

  Future<List<SearchMatch>> _search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      await _clearSearch();
      return const [];
    }

    _lastSearchQuery = trimmed;
    _hasActiveSearch = true;

    _searchCompleter?.complete();
    final completer = Completer<void>();
    _searchCompleter = completer;

    _searcher.startTextSearch(
      trimmed,
      caseInsensitive: true,
      goToFirstMatch: !widget.visuals.pdf.reflowMode,
      searchImmediately: true,
    );

    // Give the asynchronous scanner a bounded window to gather initial matches.
    await Future.any<void>([
      completer.future,
      Future<void>.delayed(const Duration(milliseconds: 1500)),
    ]);

    if (!mounted) return const [];

    final results = <SearchMatch>[];
    for (final match in _searcher.matches) {
      results.add(
        SearchMatch(
          excerpt: _buildSearchExcerpt(match),
          page: match.pageNumber,
        ),
      );
      if (results.length >= 200) break;
    }

    if (widget.visuals.pdf.reflowMode && results.isNotEmpty) {
      final firstPage = results.first.page;
      if (firstPage != null) {
        await _goToPage(firstPage, animate: false);
      }
    }

    if (mounted) setState(() {});
    return results;
  }

  String _buildSearchExcerpt(PdfPageTextRange range) {
    final full = range.pageText.fullText;
    final start = math.max(0, range.start - 36);
    final end = math.min(full.length, range.end + 36);
    final snippet = full.substring(start, end).replaceAll(RegExp(r'\s+'), ' ').trim();
    final prefix = start > 0 ? '…' : '';
    final suffix = end < full.length ? '…' : '';
    return '$prefix$snippet$suffix';
  }

  Future<void> _clearSearch() async {
    _searchCompleter?.complete();
    _searchCompleter = null;
    _lastSearchQuery = '';
    _hasActiveSearch = false;
    _searcher.resetTextSearch();
    if (mounted) setState(() {});
  }

  void _syncHighlights(List<HighlightRecord> highlights) {
    if (!mounted) return;
    setState(() {
      _highlights = List<HighlightRecord>.from(highlights);
    });
    if (_controller.isReady) {
      _controller.invalidate();
    }
  }

  Future<void> _ensureReflowPageLoaded(int pageNumber) async {
    if (_totalPages <= 0) return;
    final clamped = pageNumber.clamp(1, _totalPages);

    final cached = _reflowCache.remove(clamped);
    if (cached != null) {
      _reflowCache[clamped] = cached;
      if (mounted) {
        setState(() {
          _activeReflowPage = cached;
          _loadingReflowPage = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() => _loadingReflowPage = true);
    }

    PdfReflowPage? extracted;
    if (_controller.isReady) {
      extracted = await _controller.useDocument<PdfReflowPage>((doc) async {
        final page = doc.pages[clamped - 1];
        return extractReflowPage(page);
      });
    } else if (_document != null && clamped <= _document!.pages.length) {
      try {
        extracted = await extractReflowPage(_document!.pages[clamped - 1]);
      } catch (_) {
        extracted = null;
      }
    }

    if (!mounted) return;
    if (extracted != null) {
      _reflowCache[clamped] = extracted;
      while (_reflowCache.length > _kMaxReflowCache) {
        _reflowCache.remove(_reflowCache.keys.first);
      }
    }

    if (_currentPage == clamped) {
      setState(() {
        _activeReflowPage = extracted ??
            PdfReflowPage(pageNumber: clamped, paragraphs: const []);
        _loadingReflowPage = false;
      });
    }
  }

  Future<void> _applyAutoCropForPage(int pageNumber) async {
    if (!widget.visuals.pdf.autoCropMargins ||
        widget.visuals.pdf.reflowMode ||
        !_controller.isReady ||
        _totalPages <= 0) {
      return;
    }

    final clamped = pageNumber.clamp(1, _totalPages);
    PdfContentRect? bounds = _cropCache.remove(clamped);
    if (bounds != null) {
      _cropCache[clamped] = bounds;
    } else if (!_pendingCropPages.contains(clamped)) {
      _pendingCropPages.add(clamped);
      try {
        bounds = await _controller.useDocument<PdfContentRect>((doc) async {
          final page = doc.pages[clamped - 1];
          final loaded = page.isLoaded ? page : await page.waitForLoaded();
          if (loaded == null || loaded.width <= 0 || loaded.height <= 0) {
            return PdfContentRect.full;
          }
          const targetWidth = 160.0;
          final scale = targetWidth / loaded.width;
          final w = math.max(16, (loaded.width * scale).round());
          final h = math.max(16, (loaded.height * scale).round());
          final img = await loaded.render(
            fullWidth: w.toDouble(),
            fullHeight: h.toDouble(),
            width: w,
            height: h,
            backgroundColor: 0xFFFFFFFF,
          );
          if (img == null) return PdfContentRect.full;
          try {
            return computeContentBoundsFromBgra(
              img.pixels,
              img.width,
              img.height,
            );
          } finally {
            img.dispose();
          }
        });
      } catch (_) {
        bounds = PdfContentRect.full;
      } finally {
        _pendingCropPages.remove(clamped);
      }

      if (bounds != null) {
        _cropCache[clamped] = bounds;
        while (_cropCache.length > _kMaxCropCache) {
          _cropCache.remove(_cropCache.keys.first);
        }
      }
    }

    if (!mounted ||
        bounds == null ||
        bounds.isFullPage ||
        !widget.visuals.pdf.autoCropMargins ||
        widget.visuals.pdf.reflowMode ||
        !_controller.isReady ||
        _currentPage != clamped) {
      return;
    }

    final pageLayouts = _controller.layout.pageLayouts;
    if (clamped - 1 >= pageLayouts.length) return;
    final pageRect = pageLayouts[clamped - 1];
    final viewWidth = _controller.viewSize.width;
    if (viewWidth <= 0 || pageRect.width <= 0) return;

    final contentWidth = pageRect.width * bounds.width;
    if (contentWidth <= 0) return;
    final targetZoom = (viewWidth / contentWidth)
        .clamp(_controller.minScale, math.min(_controller.maxScale, 2.2))
        .toDouble();
    final targetX = pageRect.left + pageRect.width * bounds.centerX;
    final currentCenter = _controller.centerPosition;
    final matrix = _controller.calcMatrixFor(
      Offset(targetX, currentCenter.dy),
      zoom: targetZoom,
    );
    await _controller.goTo(
      matrix,
      duration: const Duration(milliseconds: 180),
    );
  }

  Future<void> _resetCropZoomForPage(int pageNumber) async {
    if (!_controller.isReady || _totalPages <= 0) return;
    final clamped = pageNumber.clamp(1, _totalPages);
    final matrix = _controller.calcMatrixFitWidthForPage(pageNumber: clamped);
    if (matrix != null) {
      await _controller.goTo(
        matrix,
        duration: const Duration(milliseconds: 180),
      );
    }
  }

  void _handleTextSelectionChange(PdfTextSelection selection) {
    if (!selection.hasSelectedText) {
      widget.callbacks.onSelectionChanged(null);
      return;
    }
    unawaited(
      selection.getSelectedText().then((text) {
        if (!mounted) return;
        final trimmed = text.trim();
        if (trimmed.isEmpty) {
          widget.callbacks.onSelectionChanged(null);
          return;
        }
        widget.callbacks.onSelectionChanged(
          ReaderTextSelection(
            text: trimmed,
            location: _locationForPage(_currentPage),
          ),
        );
      }),
    );
  }

  bool _handleGeneralTap(
    BuildContext context,
    PdfViewerController controller,
    PdfViewerGeneralTapHandlerDetails details,
  ) {
    if (details.type != PdfViewerGeneralTapType.tap ||
        details.tapOn == PdfViewerPart.selectedText) {
      return false;
    }
    final box =
        _viewerContainerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || box.size.width <= 0 || box.size.height <= 0) {
      return false;
    }
    final nx = (details.localPosition.dx / box.size.width).clamp(0.0, 1.0);
    final ny = (details.localPosition.dy / box.size.height).clamp(0.0, 1.0);
    widget.callbacks.onTapZone(nx, ny);
    return false;
  }

  Color _highlightAccentColor(String key) {
    return switch (key) {
      'green' => const Color(0xFF4CAF50),
      'blue' => const Color(0xFF2196F3),
      'pink' => const Color(0xFFE91E63),
      'purple' => const Color(0xFF9C27B0),
      _ => const Color(0xFFFFC107),
    };
  }

  List<Widget> _buildPageOverlays(
    BuildContext context,
    Rect pageRectInViewer,
    PdfPage page,
  ) {
    final pageHighlights = _highlights
        .where((h) => !h.isDeleted && h.location.page == page.pageNumber)
        .toList(growable: false);
    final matchRange = _hasActiveSearch
        ? _searcher.getMatchesRangeForPage(page.pageNumber)
        : null;
    final matchCount =
        matchRange == null ? 0 : (matchRange.end - matchRange.start);

    if (pageHighlights.isEmpty && matchCount <= 0) {
      return const [];
    }

    return [
      if (pageHighlights.isNotEmpty)
        Positioned(
          top: 8,
          right: 8,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < math.min(pageHighlights.length, 4); i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: GestureDetector(
                    onTap: () =>
                        widget.callbacks.onHighlightTapped(pageHighlights[i]),
                    child: Container(
                      width: 10,
                      height: 22,
                      decoration: BoxDecoration(
                        color: _highlightAccentColor(pageHighlights[i].color)
                            .withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      if (matchCount > 0)
        Positioned(
          top: 8,
          left: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.amber.shade700.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$matchCount',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
    ];
  }

  PdfViewerParams _buildViewerParams() {
    final theme = widget.visuals.theme;
    final mode = widget.visuals.pdf.themeMode;
    final isFiltered = mode != PdfThemeMode.original;
    final isHorizontal =
        widget.visuals.pdf.layoutMode == PdfLayoutMode.horizontal;

    // Inside PdfThemeFilteredWidget, white maps cleanly to theme.backgroundColor.
    // Using dark/theme background directly inside the filter would invert it.
    final viewerBg = isFiltered ? Colors.white : theme.backgroundColor;

    return PdfViewerParams(
      backgroundColor: viewerBg,
      layoutStrategy: _buildLayoutStrategy(),
      paging: isHorizontal ? const PdfPaging() : null,
      pageDropShadow: isFiltered && theme.isDark
          ? null
          : const BoxShadow(
              color: Colors.black26,
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
      onViewerReady: _onViewerReady,
      onPageChanged: _onPageChanged,
      onGeneralTap: _handleGeneralTap,
      pagePaintCallbacks: [_searcher.pageTextMatchPaintCallback],
      pageOverlaysBuilder: _buildPageOverlays,
      textSelectionParams: PdfTextSelectionParams(
        enabled: true,
        onTextSelectionChange: _handleTextSelectionChange,
      ),
      loadingBannerBuilder: (context, bytesDownloaded, totalBytes) {
        return Center(
          child: CircularProgressIndicator(
            color: theme.accentColor,
            value: totalBytes != null && totalBytes > 0
                ? bytesDownloaded / totalBytes
                : null,
          ),
        );
      },
      errorBannerBuilder: (context, error, stackTrace, documentRef) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Unable to open PDF: $error',
              style: TextStyle(color: theme.foregroundColor),
              textAlign: TextAlign.center,
            ),
          ),
        );
      },
    );
  }

  Widget _buildPdfViewer() {
    final params = _buildViewerParams();
    final localPath = widget.byteSource.localFilePath;
    final initialPage = _currentPage < 1 ? 1 : _currentPage;

    final Widget viewer;
    if (localPath != null) {
      viewer = PdfViewer.file(
        localPath,
        controller: _controller,
        initialPageNumber: initialPage,
        params: params,
      );
    } else if (_memoryBytes != null) {
      viewer = PdfViewer.data(
        _memoryBytes!,
        sourceName: widget.byteSource.fileName,
        controller: _controller,
        initialPageNumber: initialPage,
        params: params,
      );
    } else {
      return Center(
        child: _loadError != null
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _loadError!,
                  style: TextStyle(color: widget.visuals.theme.foregroundColor),
                  textAlign: TextAlign.center,
                ),
              )
            : CircularProgressIndicator(
                color: widget.visuals.theme.accentColor,
              ),
      );
    }

    return KeyedSubtree(
      key: _viewerContainerKey,
      child: PdfThemeFilteredWidget(
        theme: widget.visuals.theme,
        mode: widget.visuals.pdf.themeMode,
        child: viewer,
      ),
    );
  }

  Widget _buildReflowOverlay() {
    final theme = widget.visuals.theme;
    final reflow = widget.visuals.reflowable;
    final fontSize = widget.visuals.pdf.reflowFontSize;
    final page = _activeReflowPage;

    final textAlign =
        reflow.textAlign == 'left' ? TextAlign.left : TextAlign.justify;
    final textStyle = TextStyle(
      color: theme.foregroundColor,
      fontSize: fontSize,
      height: reflow.lineHeight,
      letterSpacing: reflow.letterSpacing,
      fontFamily: reflow.fontFamily == 'System' ? null : reflow.fontFamily,
    );

    return ColoredBox(
      color: theme.backgroundColor,
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapUp: (details) {
                    if (constraints.maxWidth <= 0 ||
                        constraints.maxHeight <= 0) {
                      return;
                    }
                    final nx = (details.localPosition.dx / constraints.maxWidth)
                        .clamp(0.0, 1.0);
                    final ny =
                        (details.localPosition.dy / constraints.maxHeight)
                            .clamp(0.0, 1.0);
                    widget.callbacks.onTapZone(nx, ny);
                  },
                  child: _loadingReflowPage
                      ? Center(
                          child: CircularProgressIndicator(
                            color: theme.accentColor,
                          ),
                        )
                      : SelectionArea(
                          onSelectionChanged: (content) {
                            final text = content?.plainText.trim() ?? '';
                            if (text == (_activeSelectionText ?? '')) return;
                            _activeSelectionText = text.isEmpty ? null : text;
                            widget.callbacks.onSelectionChanged(
                              text.isEmpty
                                  ? null
                                  : ReaderTextSelection(
                                      text: text,
                                      location: _locationForPage(_currentPage),
                                    ),
                            );
                          },
                          child: ListView.builder(
                            controller: _reflowScrollController,
                            padding: EdgeInsets.symmetric(
                              horizontal: reflow.horizontalMargin,
                              vertical: reflow.verticalMargin,
                            ),
                            itemCount: (page == null || page.paragraphs.isEmpty)
                                ? 1
                                : page.paragraphs.length,
                            itemBuilder: (context, index) {
                              if (page == null || page.paragraphs.isEmpty) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 48,
                                  ),
                                  child: Text(
                                    'No selectable text on page $_currentPage.\n'
                                    'This page may be scanned or image-only.',
                                    style: textStyle.copyWith(
                                      color: theme.foregroundColor
                                          .withValues(alpha: 0.65),
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                );
                              }

                              final paragraph = page.paragraphs[index];
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: reflow.paragraphSpacing,
                                ),
                                child: _buildReflowParagraph(
                                  paragraph,
                                  textStyle,
                                  textAlign,
                                  theme.accentColor,
                                ),
                              );
                            },
                          ),
                        ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: theme.backgroundColor,
              border: Border(
                top: BorderSide(
                  color: theme.foregroundColor.withValues(alpha: 0.12),
                ),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: _currentPage > 1
                      ? () => unawaited(_goToPage(_currentPage - 1))
                      : null,
                  icon: Icon(
                    Icons.chevron_left,
                    color: _currentPage > 1
                        ? theme.accentColor
                        : theme.foregroundColor.withValues(alpha: 0.3),
                  ),
                  label: Text(
                    'Prev',
                    style: TextStyle(
                      color: _currentPage > 1
                          ? theme.accentColor
                          : theme.foregroundColor.withValues(alpha: 0.3),
                    ),
                  ),
                ),
                Text(
                  _totalPages > 0
                      ? 'Page $_currentPage of $_totalPages'
                      : 'Page $_currentPage',
                  style: TextStyle(
                    color: theme.foregroundColor.withValues(alpha: 0.8),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                TextButton.icon(
                  onPressed: (_totalPages <= 0 || _currentPage < _totalPages)
                      ? () => unawaited(_goToPage(_currentPage + 1))
                      : null,
                  iconAlignment: IconAlignment.end,
                  icon: Icon(
                    Icons.chevron_right,
                    color: (_totalPages <= 0 || _currentPage < _totalPages)
                        ? theme.accentColor
                        : theme.foregroundColor.withValues(alpha: 0.3),
                  ),
                  label: Text(
                    'Next',
                    style: TextStyle(
                      color: (_totalPages <= 0 || _currentPage < _totalPages)
                          ? theme.accentColor
                          : theme.foregroundColor.withValues(alpha: 0.3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReflowParagraph(
    String text,
    TextStyle baseStyle,
    TextAlign textAlign,
    Color accentColor,
  ) {
    final query = _lastSearchQuery;
    if (query.isEmpty) {
      return Text(text, style: baseStyle, textAlign: textAlign);
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final spans = <TextSpan>[];
    var cursor = 0;

    while (cursor < text.length) {
      final idx = lowerText.indexOf(lowerQuery, cursor);
      if (idx < 0) {
        spans.add(TextSpan(text: text.substring(cursor)));
        break;
      }
      if (idx > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, idx)));
      }
      spans.add(
        TextSpan(
          text: text.substring(idx, idx + query.length),
          style: baseStyle.copyWith(
            backgroundColor: accentColor.withValues(alpha: 0.32),
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      cursor = idx + query.length;
    }

    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
      textAlign: textAlign,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isReflow = widget.visuals.pdf.reflowMode;

    // Keep PdfViewer mounted inside Offstage during reflow mode so controller,
    // document handle, outline, and search session stay alive across toggles.
    return ColoredBox(
      color: widget.visuals.theme.backgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: isReflow,
            child: _buildPdfViewer(),
          ),
          if (isReflow) _buildReflowOverlay(),
          if (_loadingBytes && widget.byteSource.localFilePath == null)
            Center(
              child: CircularProgressIndicator(
                color: widget.visuals.theme.accentColor,
              ),
            ),
        ],
      ),
    );
  }
}

class _PdfReaderHandle implements ReaderEngineHandle {
  _PdfReaderHandle(this._state);

  final _PdfReaderWidgetState _state;

  @override
  Future<void> nextPage() => _state._nextPage();

  @override
  Future<void> previousPage() => _state._previousPage();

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
