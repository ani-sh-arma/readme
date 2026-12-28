import 'dart:async';
import 'dart:collection';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/utils/book_hasher.dart';

import 'reader_engine.dart';

const Set<String> _kComicImageExtensions = {
  '.jpg',
  '.jpeg',
  '.png',
  '.webp',
  '.gif',
  '.bmp',
};

bool _isComicImageEntry(ArchiveFile entry) {
  if (!entry.isFile) return false;
  final name = entry.name;
  if (name.startsWith('__MACOSX/') || name.contains('/__MACOSX/')) {
    return false;
  }
  final base = p.basename(name);
  if (base.isEmpty || base.startsWith('._')) return false;
  final ext = p.extension(base).toLowerCase();
  return _kComicImageExtensions.contains(ext);
}

List<String> _listCbzEntriesFromFile(String path) {
  final input = InputFileStream(path);
  try {
    final archive = ZipDecoder().decodeStream(input);
    final names = archive.files
        .where(_isComicImageEntry)
        .map((f) => f.name)
        .toList(growable: true)
      ..sort(naturalCompare);
    return names;
  } finally {
    input.closeSync();
  }
}

List<String> _listCbzEntriesFromBytes(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final names = archive.files
      .where(_isComicImageEntry)
      .map((f) => f.name)
      .toList(growable: true)
    ..sort(naturalCompare);
  return names;
}

Uint8List? _extractEntryFromFile((String path, String entryName) args) {
  final (path, entryName) = args;
  final input = InputFileStream(path);
  try {
    final archive = ZipDecoder().decodeStream(input);
    final file = archive.findFile(entryName);
    if (file == null) return null;
    return file.readBytes();
  } finally {
    input.closeSync();
  }
}

Uint8List? _extractEntryFromBytes((Uint8List bytes, String entryName) args) {
  final (bytes, entryName) = args;
  final archive = ZipDecoder().decodeBytes(bytes);
  final file = archive.findFile(entryName);
  if (file == null) return null;
  return file.readBytes();
}

/// Builds a combined color filter matrix for comic night dimming and sepia tint.
/// Returns `null` when both settings are at their neutral defaults.
ColorFilter? _buildComicColorFilter(ComicSettings settings) {
  final dim = settings.nightDimming.clamp(0.0, 0.7);
  final scale = 1.0 - dim;
  if (!settings.sepiaTint && dim <= 0.001) return null;

  if (settings.sepiaTint) {
    return ColorFilter.matrix(<double>[
      0.393 * scale, 0.769 * scale, 0.189 * scale, 0, 0, //
      0.349 * scale, 0.686 * scale, 0.168 * scale, 0, 0, //
      0.272 * scale, 0.534 * scale, 0.131 * scale, 0, 0, //
      0, 0, 0, 1, 0, //
    ]);
  }

  return ColorFilter.matrix(<double>[
    scale, 0, 0, 0, 0, //
    0, scale, 0, 0, 0, //
    0, 0, scale, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);
}

/// Lazy memory-bounded CBZ comic & manga reader supporting LTR, RTL, Webtoon
/// vertical scroll, and paired two-page Spread modes.
class ComicReaderWidget extends StatefulWidget {
  const ComicReaderWidget({
    super.key,
    required this.byteSource,
    required this.initialLocation,
    required this.visuals,
    required this.callbacks,
  });

  final BookByteSource byteSource;
  final BookLocation initialLocation;
  final ResolvedReaderVisuals visuals;
  final ReaderCallbacks callbacks;

  @override
  State<ComicReaderWidget> createState() => _ComicReaderWidgetState();
}

class _ComicReaderWidgetState extends State<ComicReaderWidget> {
  static const int _kMaxCachedPages = 6;

  late final _ComicReaderHandle _handle;
  late PageController _pageController;
  final ScrollController _webtoonController = ScrollController();

  List<String> _entryNames = const [];
  Uint8List? _archiveBytes;
  bool _loading = true;
  String? _error;

  int _currentPageIndex = 0; // 0-based logical page index.
  bool _isZoomed = false;

  // Bounded LRU cache of decoded page image bytes (max 6 pages in RAM).
  final LinkedHashMap<int, Uint8List> _pageCache =
      LinkedHashMap<int, Uint8List>();
  final Map<int, Future<Uint8List?>> _inFlightLoads =
      <int, Future<Uint8List?>>{};

  @override
  void initState() {
    super.initState();
    _handle = _ComicReaderHandle(this);
    final initial = (widget.initialLocation.page ?? 1) - 1;
    _currentPageIndex = initial < 0 ? 0 : initial;
    _pageController = PageController(initialPage: 0);
    _webtoonController.addListener(_onWebtoonScroll);
    unawaited(_loadArchiveIndex());
  }

  @override
  void didUpdateWidget(covariant ComicReaderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldMode = oldWidget.visuals.comic.readingMode;
    final newMode = widget.visuals.comic.readingMode;
    if (oldMode != newMode && _entryNames.isNotEmpty) {
      _isZoomed = false;
      final targetSlot = _slotIndexForPage(_currentPageIndex);
      if (newMode != ComicReadingMode.webtoon) {
        _pageController.dispose();
        _pageController = PageController(initialPage: targetSlot);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_webtoonController.hasClients) return;
          final fraction = _fractionForPage(_currentPageIndex);
          _webtoonController.jumpTo(
            _webtoonController.position.maxScrollExtent * fraction,
          );
        });
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _webtoonController
      ..removeListener(_onWebtoonScroll)
      ..dispose();
    _pageCache.clear();
    _inFlightLoads.clear();
    _archiveBytes = null;
    super.dispose();
  }

  Future<void> _loadArchiveIndex() async {
    try {
      final localPath = widget.byteSource.localFilePath;
      List<String> entries;
      Uint8List? bytes;

      if (localPath != null) {
        entries = await Isolate.run(() => _listCbzEntriesFromFile(localPath));
      } else {
        bytes = await widget.byteSource.readAll();
        entries = await Isolate.run(() => _listCbzEntriesFromBytes(bytes!));
      }

      if (!mounted) return;
      if (entries.isEmpty) {
        const message = 'No supported image pages found in CBZ archive.';
        setState(() {
          _loading = false;
          _error = message;
        });
        widget.callbacks.onError(message);
        return;
      }

      _archiveBytes = bytes;
      _entryNames = entries;
      if (_currentPageIndex >= _entryNames.length) {
        _currentPageIndex = _entryNames.length - 1;
      } else if (widget.initialLocation.page == null &&
          widget.initialLocation.fraction > 0) {
        _currentPageIndex =
            (widget.initialLocation.fraction * (_entryNames.length - 1))
                .round()
                .clamp(0, _entryNames.length - 1);
      }

      final initialSlot = _slotIndexForPage(_currentPageIndex);
      if (widget.visuals.comic.readingMode != ComicReadingMode.webtoon) {
        _pageController.dispose();
        _pageController = PageController(initialPage: initialSlot);
      }

      setState(() => _loading = false);

      widget.callbacks.onEngineReady(_handle, totalPages: _entryNames.length);
      _emitLocation();
      _prefetchAround(_currentPageIndex);

      if (widget.visuals.comic.readingMode == ComicReadingMode.webtoon &&
          _currentPageIndex > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_webtoonController.hasClients) return;
          final fraction = _fractionForPage(_currentPageIndex);
          _webtoonController.jumpTo(
            _webtoonController.position.maxScrollExtent * fraction,
          );
        });
      }
    } catch (e) {
      if (!mounted) return;
      final message = 'Failed to open CBZ archive: $e';
      setState(() {
        _loading = false;
        _error = message;
      });
      widget.callbacks.onError(message);
    }
  }

  /// Returns the list of page-index groups for `spread` mode:
  /// cover page `[0]` solo, then pairs `[1, 2]`, `[3, 4]`, etc.
  List<List<int>> _buildSpreads() {
    final total = _entryNames.length;
    if (total == 0) return const [];
    final spreads = <List<int>>[
      <int>[0],
    ];
    for (var i = 1; i < total; i += 2) {
      if (i + 1 < total) {
        spreads.add(<int>[i, i + 1]);
      } else {
        spreads.add(<int>[i]);
      }
    }
    return spreads;
  }

  int _slotIndexForPage(int pageIndex) {
    if (_entryNames.isEmpty) return 0;
    final clamped = pageIndex.clamp(0, _entryNames.length - 1);
    if (widget.visuals.comic.readingMode == ComicReadingMode.spread) {
      if (clamped == 0) return 0;
      return ((clamped - 1) ~/ 2) + 1;
    }
    return clamped;
  }

  double _fractionForPage(int pageIndex) {
    if (_entryNames.length <= 1) return 0.0;
    return (pageIndex / (_entryNames.length - 1)).clamp(0.0, 1.0);
  }

  void _emitLocation() {
    if (_entryNames.isEmpty) return;
    final fraction = _fractionForPage(_currentPageIndex);
    widget.callbacks.onLocationChanged(
      BookLocation(
        page: _currentPageIndex + 1,
        totalPages: _entryNames.length,
        fraction: fraction,
      ),
      fraction,
    );
  }

  Future<Uint8List?> _getPageBytes(int pageIndex) {
    if (pageIndex < 0 || pageIndex >= _entryNames.length) {
      return Future<Uint8List?>.value(null);
    }

    final cached = _pageCache.remove(pageIndex);
    if (cached != null) {
      // Promote to most-recently-used.
      _pageCache[pageIndex] = cached;
      return Future<Uint8List?>.value(cached);
    }

    final existing = _inFlightLoads[pageIndex];
    if (existing != null) return existing;

    final entryName = _entryNames[pageIndex];
    final localPath = widget.byteSource.localFilePath;
    final archiveBytes = _archiveBytes;

    final Future<Uint8List?> future;
    if (localPath != null) {
      future = Isolate.run(() => _extractEntryFromFile((localPath, entryName)));
    } else if (archiveBytes != null) {
      future =
          Isolate.run(() => _extractEntryFromBytes((archiveBytes, entryName)));
    } else {
      return Future<Uint8List?>.value(null);
    }

    _inFlightLoads[pageIndex] = future;
    future.then((bytes) {
      _inFlightLoads.remove(pageIndex);
      if (!mounted || bytes == null) return;
      _pageCache.remove(pageIndex);
      _pageCache[pageIndex] = bytes;
      while (_pageCache.length > _kMaxCachedPages) {
        _pageCache.remove(_pageCache.keys.first);
      }
    }).catchError((Object _) {
      _inFlightLoads.remove(pageIndex);
    });

    return future;
  }

  void _prefetchAround(int pageIndex) {
    // Keep cache bounded (max 6) while warming immediate neighbor pages.
    for (final delta in const [1, -1, 2]) {
      final neighbor = pageIndex + delta;
      if (neighbor >= 0 &&
          neighbor < _entryNames.length &&
          !_pageCache.containsKey(neighbor)) {
        unawaited(_getPageBytes(neighbor));
      }
    }
  }

  void _onWebtoonScroll() {
    if (!_webtoonController.hasClients || _entryNames.isEmpty) return;
    final pos = _webtoonController.position;
    final fraction = pos.maxScrollExtent <= 0
        ? 0.0
        : (pos.pixels / pos.maxScrollExtent).clamp(0.0, 1.0);
    final newIndex =
        (fraction * (_entryNames.length - 1)).round().clamp(0, _entryNames.length - 1);
    if (newIndex != _currentPageIndex) {
      _currentPageIndex = newIndex;
      _emitLocation();
      _prefetchAround(newIndex);
    }
  }

  Future<void> _goToPageIndex(int pageIndex, {bool animate = true}) async {
    if (_entryNames.isEmpty) return;
    final clamped = pageIndex.clamp(0, _entryNames.length - 1);
    _currentPageIndex = clamped;
    _isZoomed = false;
    _emitLocation();
    _prefetchAround(clamped);

    final mode = widget.visuals.comic.readingMode;
    if (mode == ComicReadingMode.webtoon) {
      if (_webtoonController.hasClients) {
        final target =
            _webtoonController.position.maxScrollExtent * _fractionForPage(clamped);
        if (animate) {
          await _webtoonController.animateTo(
            target,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
          );
        } else {
          _webtoonController.jumpTo(target);
        }
      }
      return;
    }

    final slot = _slotIndexForPage(clamped);
    if (_pageController.hasClients) {
      if (animate) {
        await _pageController.animateToPage(
          slot,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      } else {
        _pageController.jumpToPage(slot);
      }
    }
  }

  Future<void> _nextPage() async {
    if (_entryNames.isEmpty) return;
    final mode = widget.visuals.comic.readingMode;
    if (mode == ComicReadingMode.spread) {
      final step = _currentPageIndex == 0 ? 1 : 2;
      await _goToPageIndex(_currentPageIndex + step);
      return;
    }
    if (mode == ComicReadingMode.webtoon && _webtoonController.hasClients) {
      final pos = _webtoonController.position;
      final target = (pos.pixels + pos.viewportDimension * 0.88)
          .clamp(0.0, pos.maxScrollExtent);
      await _webtoonController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    await _goToPageIndex(_currentPageIndex + 1);
  }

  Future<void> _previousPage() async {
    if (_entryNames.isEmpty) return;
    final mode = widget.visuals.comic.readingMode;
    if (mode == ComicReadingMode.spread) {
      final step = _currentPageIndex <= 1 ? 1 : 2;
      await _goToPageIndex(_currentPageIndex - step);
      return;
    }
    if (mode == ComicReadingMode.webtoon && _webtoonController.hasClients) {
      final pos = _webtoonController.position;
      final target = (pos.pixels - pos.viewportDimension * 0.88)
          .clamp(0.0, pos.maxScrollExtent);
      await _webtoonController.animateTo(
        target,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    await _goToPageIndex(_currentPageIndex - 1);
  }

  Color _resolveCanvasColor() {
    final theme = widget.visuals.theme;
    if (widget.visuals.comic.sepiaTint) {
      return theme.isDark
          ? const Color(0xFF1E1912)
          : const Color(0xFFF4ECD8);
    }
    return theme.backgroundColor;
  }

  Widget _buildSingleImage(int pageIndex, {required BoxFit fit}) {
    final cached = _pageCache[pageIndex];
    if (cached != null) {
      // Promote hit in LRU order.
      _pageCache.remove(pageIndex);
      _pageCache[pageIndex] = cached;
      return Image.memory(
        cached,
        fit: fit,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        errorBuilder: (context, error, stack) => _buildPageError(pageIndex),
      );
    }

    return FutureBuilder<Uint8List?>(
      future: _getPageBytes(pageIndex),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: widget.visuals.theme.accentColor,
              ),
            ),
          );
        }
        final bytes = snapshot.data;
        if (bytes == null || bytes.isEmpty) {
          return _buildPageError(pageIndex);
        }
        return Image.memory(
          bytes,
          fit: fit,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          errorBuilder: (context, error, stack) => _buildPageError(pageIndex),
        );
      },
    );
  }

  Widget _buildPageError(int pageIndex) {
    return Center(
      child: Text(
        'Could not decode page ${pageIndex + 1}',
        style: TextStyle(
          color: widget.visuals.theme.foregroundColor.withValues(alpha: 0.7),
        ),
      ),
    );
  }

  Widget _wrapWithColorFilter(Widget child) {
    final filter = _buildComicColorFilter(widget.visuals.comic);
    if (filter == null) return child;
    return ColorFiltered(colorFilter: filter, child: child);
  }

  Widget _buildZoomablePage(Widget content, {required Key key}) {
    return _ZoomableComicPage(
      key: key,
      onZoomChanged: (zoomed) {
        if (_isZoomed != zoomed && mounted) {
          setState(() => _isZoomed = zoomed);
        }
      },
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    final canvasColor = _resolveCanvasColor();

    if (_loading) {
      return ColoredBox(
        color: canvasColor,
        child: Center(
          child: CircularProgressIndicator(
            color: widget.visuals.theme.accentColor,
          ),
        ),
      );
    }

    if (_error != null) {
      return ColoredBox(
        color: canvasColor,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _error!,
              style: TextStyle(color: widget.visuals.theme.foregroundColor),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final comic = widget.visuals.comic;
    final fit = comic.fitWidth ? BoxFit.fitWidth : BoxFit.contain;

    Widget content;
    switch (comic.readingMode) {
      case ComicReadingMode.ltr:
      case ComicReadingMode.rtl:
        final isRtl = comic.readingMode == ComicReadingMode.rtl;
        content = PageView.builder(
          controller: _pageController,
          reverse: isRtl,
          physics: _isZoomed
              ? const NeverScrollableScrollPhysics()
              : const PageScrollPhysics(),
          itemCount: _entryNames.length,
          onPageChanged: (index) {
            _currentPageIndex = index;
            _isZoomed = false;
            _emitLocation();
            _prefetchAround(index);
          },
          itemBuilder: (context, index) {
            return _buildZoomablePage(
              Center(
                child: _wrapWithColorFilter(
                  _buildSingleImage(index, fit: fit),
                ),
              ),
              key: ValueKey('comic_page_$index'),
            );
          },
        );
      case ComicReadingMode.spread:
        final spreads = _buildSpreads();
        content = PageView.builder(
          controller: _pageController,
          physics: _isZoomed
              ? const NeverScrollableScrollPhysics()
              : const PageScrollPhysics(),
          itemCount: spreads.length,
          onPageChanged: (slot) {
            final group = spreads[slot];
            _currentPageIndex = group.first;
            _isZoomed = false;
            _emitLocation();
            _prefetchAround(group.last);
          },
          itemBuilder: (context, slot) {
            final group = spreads[slot];
            return _buildZoomablePage(
              _wrapWithColorFilter(
                Center(
                  child: group.length == 1
                      ? _buildSingleImage(group.first, fit: BoxFit.contain)
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(
                              child: _buildSingleImage(
                                group[0],
                                fit: BoxFit.contain,
                              ),
                            ),
                            Expanded(
                              child: _buildSingleImage(
                                group[1],
                                fit: BoxFit.contain,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              key: ValueKey('comic_spread_$slot'),
            );
          },
        );
      case ComicReadingMode.webtoon:
        content = ListView.builder(
          controller: _webtoonController,
          padding: EdgeInsets.zero,
          itemCount: _entryNames.length,
          itemBuilder: (context, index) {
            return _wrapWithColorFilter(
              SizedBox(
                width: double.infinity,
                child: _buildSingleImage(
                  index,
                  fit: comic.fitWidth ? BoxFit.fitWidth : BoxFit.contain,
                ),
              ),
            );
          },
        );
    }

    return ColoredBox(
      color: canvasColor,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapUp: (details) {
              if (_isZoomed ||
                  constraints.maxWidth <= 0 ||
                  constraints.maxHeight <= 0) {
                return;
              }
              final nx = (details.localPosition.dx / constraints.maxWidth)
                  .clamp(0.0, 1.0);
              final ny = (details.localPosition.dy / constraints.maxHeight)
                  .clamp(0.0, 1.0);
              widget.callbacks.onTapZone(nx, ny);
            },
            child: content,
          );
        },
      ),
    );
  }
}

class _ZoomableComicPage extends StatefulWidget {
  const _ZoomableComicPage({
    super.key,
    required this.child,
    required this.onZoomChanged,
  });

  final Widget child;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomableComicPage> createState() => _ZoomableComicPageState();
}

class _ZoomableComicPageState extends State<_ZoomableComicPage> {
  final TransformationController _txController = TransformationController();
  Offset _doubleTapPosition = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _txController.addListener(_handleMatrixChange);
  }

  @override
  void dispose() {
    _txController
      ..removeListener(_handleMatrixChange)
      ..dispose();
    super.dispose();
  }

  void _handleMatrixChange() {
    final scale = _txController.value.getMaxScaleOnAxis();
    final nowZoomed = scale > 1.02;
    if (nowZoomed != _zoomed) {
      _zoomed = nowZoomed;
      widget.onZoomChanged(nowZoomed);
    }
  }

  void _handleDoubleTap() {
    if (_zoomed) {
      _txController.value = Matrix4.identity();
      return;
    }
    const targetScale = 2.5;
    final dx = -_doubleTapPosition.dx * (targetScale - 1.0);
    final dy = -_doubleTapPosition.dy * (targetScale - 1.0);
    _txController.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0.0, 1.0)
      ..scaleByDouble(targetScale, targetScale, 1.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onDoubleTapDown: (details) => _doubleTapPosition = details.localPosition,
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _txController,
        minScale: 1.0,
        maxScale: 4.0,
        panEnabled: _zoomed,
        child: widget.child,
      ),
    );
  }
}

class _ComicReaderHandle implements ReaderEngineHandle {
  _ComicReaderHandle(this._state);

  final _ComicReaderWidgetState _state;

  @override
  Future<void> nextPage() => _state._nextPage();

  @override
  Future<void> previousPage() => _state._previousPage();

  @override
  Future<void> goToLocation(BookLocation location) async {
    final page = location.page;
    if (page != null && page >= 1) {
      await _state._goToPageIndex(page - 1);
      return;
    }
    await goToFraction(location.fraction);
  }

  @override
  Future<void> goToFraction(double fraction) async {
    if (_state._entryNames.isEmpty) return;
    final clamped = fraction.clamp(0.0, 1.0);
    final index = (clamped * math.max(0, _state._entryNames.length - 1))
        .round()
        .clamp(0, _state._entryNames.length - 1);
    await _state._goToPageIndex(index);
  }

  @override
  Future<void> goToTocEntry(TocEntry entry) async {
    if (entry.page != null && entry.page! >= 1) {
      await _state._goToPageIndex(entry.page! - 1);
    }
  }

  @override
  Future<List<SearchMatch>> search(String query) async => const [];

  @override
  Future<void> clearSearch() async {}

  @override
  Future<void> syncHighlights(List<HighlightRecord> highlights) async {}

  @override
  void setAutoScroll({required bool enabled, required double pixelsPerSecond}) {}

  @override
  void dispose() {}
}
