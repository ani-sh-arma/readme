import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';
import 'package:readme/features/reader/engines/reader_engine.dart';
import 'package:readme/features/reader/services/loopback_book_server.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Reflowable & fixed-layout ebook reader widget powered by `foliate-js`
/// inside a `webview_flutter` WebView backed by [LoopbackBookServer].
///
/// Supports EPUB, MOBI, AZW3, FB2, FBZ, CBZ, and related formats with live
/// theme/typography/flow updates, SVG highlight overlays, full-text search,
/// text selection CFIs, tap-zone reporting, and smooth auto-scroll.
class FoliateReaderWidget extends StatefulWidget {
  const FoliateReaderWidget({
    super.key,
    required this.byteSource,
    required this.initialLocation,
    required this.visuals,
    required this.highlights,
    required this.callbacks,
    this.customFontLoader,
  });

  final BookByteSource byteSource;
  final BookLocation initialLocation;
  final ResolvedReaderVisuals visuals;
  final List<HighlightRecord> highlights;
  final ReaderCallbacks callbacks;
  final CustomFontLoader? customFontLoader;

  @override
  State<FoliateReaderWidget> createState() => _FoliateReaderWidgetState();
}

class _FoliateReaderWidgetState extends State<FoliateReaderWidget> {
  LoopbackBookServer? _server;
  WebViewController? _controller;
  _FoliateEngineHandle? _handle;

  bool _isBootstrapping = true;
  bool _isBridgeReady = false;
  bool _bookOpenIssued = false;
  bool _disposed = false;

  double _lastFraction = 0.0;
  int? _lastChapterIndex;
  String _lastChapterTitle = '';

  Map<String, HighlightRecord> _highlightsByCfi = {};
  Completer<List<SearchMatch>>? _pendingSearch;

  @override
  void initState() {
    super.initState();
    _lastFraction = widget.initialLocation.fraction;
    _lastChapterIndex = widget.initialLocation.chapterIndex;
    _lastChapterTitle = widget.initialLocation.chapterTitle ?? '';
    _indexHighlights(widget.highlights);
    _bootstrap();
  }

  @override
  void didUpdateWidget(covariant FoliateReaderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.visuals != widget.visuals) {
      _controller?.setBackgroundColor(widget.visuals.theme.backgroundColor);
      if (_isBridgeReady) {
        _pushVisuals();
      }
    }

    if (oldWidget.highlights != widget.highlights) {
      _indexHighlights(widget.highlights);
      if (_isBridgeReady) {
        _pushHighlights(widget.highlights);
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelPendingSearch();
    _handle?.dispose();
    _handle = null;
    final server = _server;
    _server = null;
    if (server != null) {
      unawaited(server.close());
    }
    super.dispose();
  }

  void _indexHighlights(List<HighlightRecord> list) {
    final next = <String, HighlightRecord>{};
    for (final h in list) {
      final cfi = h.location.cfi;
      if (!h.isDeleted && cfi != null && cfi.isNotEmpty) {
        next[cfi] = h;
      }
    }
    _highlightsByCfi = next;
  }

  Future<void> _bootstrap() async {
    try {
      final server = await LoopbackBookServer.start(
        byteSource: widget.byteSource,
        customFontLoader: widget.customFontLoader,
      );
      if (_disposed) {
        await server.close();
        return;
      }

      _server = server;
      final allowedPrefix = server.baseUri.toString();

      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(widget.visuals.theme.backgroundColor)
        ..addJavaScriptChannel(
          'ReadMeChannel',
          onMessageReceived: _onChannelMessage,
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onNavigationRequest: (NavigationRequest request) {
              final url = request.url;
              if (url.startsWith(allowedPrefix) ||
                  url == 'about:blank' ||
                  url.startsWith('blob:') ||
                  url.startsWith('data:')) {
                return NavigationDecision.navigate;
              }
              return NavigationDecision.prevent;
            },
            onPageFinished: (_) {
              if (!_bookOpenIssued && !_disposed) {
                _bookOpenIssued = true;
                unawaited(_openBookInBridge());
              }
            },
            onWebResourceError: (WebResourceError error) {
              if (error.isForMainFrame == true && !_disposed) {
                widget.callbacks.onError(
                  error.description.isNotEmpty
                      ? error.description
                      : 'Failed to load reader host page',
                );
              }
            },
          ),
        );

      _controller = controller;
      _handle = _FoliateEngineHandle(
        controller: controller,
        isScrolledMode: () =>
            widget.visuals.reflowable.flowMode == ScrollFlowMode.scrolled,
        onStartSearch: _startSearch,
        onCancelSearch: _cancelPendingSearch,
        onSyncHighlights: (highlights) {
          _indexHighlights(highlights);
          return _pushHighlights(highlights);
        },
      );

      await controller.loadRequest(server.readerHostUri);
      if (mounted) {
        setState(() => _isBootstrapping = false);
      }
    } catch (e) {
      if (!_disposed) {
        if (mounted) {
          setState(() => _isBootstrapping = false);
        }
        widget.callbacks.onError('Failed to start reader engine: $e');
      }
    }
  }

  Map<String, dynamic> _serializeVisuals() {
    final server = _server;
    final theme = widget.visuals.theme;
    final reflowable = widget.visuals.reflowable;
    final customFonts = <String, String>{};
    if (server != null) {
      widget.visuals.customFontUrls.forEach((family, fileName) {
        if (family.isNotEmpty && fileName.isNotEmpty) {
          customFonts[family] = server.fontUri(fileName).toString();
        }
      });
    }

    return {
      'theme': {
        'id': theme.id,
        'backgroundColor': ReaderTheme.hexFromColor(theme.backgroundColor),
        'foregroundColor': ReaderTheme.hexFromColor(theme.foregroundColor),
        'accentColor': ReaderTheme.hexFromColor(theme.accentColor),
        'isDark': theme.isDark,
        'imageDimming': theme.imageDimming,
      },
      'reflowable': {
        'fontFamily': reflowable.fontFamily,
        'fontSize': reflowable.fontSize,
        'fontWeight': reflowable.fontWeight,
        'lineHeight': reflowable.lineHeight,
        'letterSpacing': reflowable.letterSpacing,
        'paragraphSpacing': reflowable.paragraphSpacing,
        'horizontalMargin': reflowable.horizontalMargin,
        'verticalMargin': reflowable.verticalMargin,
        'textAlign': reflowable.textAlign,
        'hyphenation': reflowable.hyphenation,
        'overridePublisherStyles': reflowable.overridePublisherStyles,
        'flowMode': reflowable.flowMode.name,
        'columns': reflowable.columns,
      },
      'customFonts': customFonts,
    };
  }

  Future<void> _openBookInBridge() async {
    final controller = _controller;
    final server = _server;
    if (controller == null || server == null || _disposed) return;

    final payload = {
      'bookUrl': server.bookUri(widget.byteSource.fileName).toString(),
      'fileName': widget.byteSource.fileName,
      'initialCfi': widget.initialLocation.cfi,
      ..._serializeVisuals(),
    };

    try {
      await controller.runJavaScript(
        'window.ReadMeBridge?.openBook(${jsonEncode(payload)});',
      );
    } catch (e) {
      if (!_disposed) {
        widget.callbacks.onError('Failed to open book in WebView: $e');
      }
    }
  }

  Future<void> _pushVisuals() async {
    final controller = _controller;
    if (controller == null || _disposed) return;

    final payload = _serializeVisuals();
    try {
      await controller.runJavaScript(
        'window.ReadMeBridge?.applyVisuals(${jsonEncode(payload)});',
      );
    } catch (_) {
      // Ignore transient JS errors while tearing down.
    }
  }

  Future<void> _pushHighlights(List<HighlightRecord> highlights) async {
    final controller = _controller;
    if (controller == null || _disposed) return;

    final payload = highlights
        .where((h) => !h.isDeleted && (h.location.cfi?.isNotEmpty ?? false))
        .map((h) => {'cfi': h.location.cfi!, 'color': h.color})
        .toList();

    try {
      await controller.runJavaScript(
        'window.ReadMeBridge?.syncHighlights(${jsonEncode(payload)});',
      );
    } catch (_) {
      // Ignore transient JS errors while tearing down.
    }
  }

  Future<List<SearchMatch>> _startSearch(String query) async {
    final controller = _controller;
    if (controller == null || !_isBridgeReady || _disposed) {
      return const [];
    }

    _cancelPendingSearch();
    final completer = Completer<List<SearchMatch>>();
    _pendingSearch = completer;

    try {
      await controller.runJavaScript(
        'window.ReadMeBridge?.search(${jsonEncode(query)});',
      );
    } catch (_) {
      if (!completer.isCompleted) {
        completer.complete(const []);
      }
      if (identical(_pendingSearch, completer)) {
        _pendingSearch = null;
      }
    }

    return completer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        if (identical(_pendingSearch, completer)) {
          _pendingSearch = null;
        }
        return const [];
      },
    );
  }

  void _cancelPendingSearch() {
    final pending = _pendingSearch;
    _pendingSearch = null;
    if (pending != null && !pending.isCompleted) {
      pending.complete(const []);
    }
  }

  void _onChannelMessage(JavaScriptMessage message) {
    if (_disposed) return;
    final dynamic decoded;
    try {
      decoded = jsonDecode(message.message);
    } catch (_) {
      return;
    }
    if (decoded is! Map) return;
    final data = Map<String, dynamic>.from(decoded);
    final type = data['type'] as String?;

    switch (type) {
      case 'ready':
        _isBridgeReady = true;
        final tocRaw = data['toc'];
        final toc = <TocEntry>[];
        if (tocRaw is List) {
          for (final item in tocRaw) {
            if (item is Map) {
              toc.add(TocEntry.fromJson(Map<String, dynamic>.from(item)));
            }
          }
        }
        widget.callbacks.onTocLoaded(toc);
        final handle = _handle;
        if (handle != null) {
          widget.callbacks.onEngineReady(handle, totalPages: null);
        }
        if (widget.highlights.isNotEmpty) {
          unawaited(_pushHighlights(widget.highlights));
        }

      case 'relocate':
        final cfi = data['cfi'] as String?;
        final fractionRaw = data['fraction'];
        final fraction = fractionRaw is num
            ? fractionRaw.toDouble().clamp(0.0, 1.0)
            : _lastFraction;
        final chapterTitle = data['chapterTitle'] as String?;
        final chapterIndex = (data['chapterIndex'] as num?)?.toInt();
        final page = (data['page'] as num?)?.toInt();
        final totalPages = (data['totalPages'] as num?)?.toInt();

        _lastFraction = fraction;
        _lastChapterIndex = chapterIndex;
        _lastChapterTitle = chapterTitle ?? '';

        final location = BookLocation(
          cfi: cfi,
          page: page,
          totalPages: totalPages,
          fraction: fraction,
          chapterIndex: chapterIndex,
          chapterTitle:
              (chapterTitle != null && chapterTitle.isNotEmpty) ? chapterTitle : null,
        );
        widget.callbacks.onLocationChanged(location, fraction);

      case 'tap':
        final xRaw = data['x'];
        final yRaw = data['y'];
        final x = xRaw is num ? xRaw.toDouble().clamp(0.0, 1.0) : 0.5;
        final y = yRaw is num ? yRaw.toDouble().clamp(0.0, 1.0) : 0.5;
        widget.callbacks.onTapZone(x, y);

      case 'selection':
        final text = (data['text'] as String?)?.trim() ?? '';
        if (text.isEmpty) {
          widget.callbacks.onSelectionChanged(null);
          return;
        }
        final cfi = data['cfi'] as String?;
        final chapterTitle = (data['chapterTitle'] as String?) ?? _lastChapterTitle;
        widget.callbacks.onSelectionChanged(
          ReaderTextSelection(
            text: text,
            location: BookLocation(
              cfi: cfi,
              fraction: _lastFraction,
              chapterIndex: _lastChapterIndex,
              chapterTitle: chapterTitle.isNotEmpty ? chapterTitle : null,
            ),
            chapterTitle: chapterTitle,
          ),
        );

      case 'annotationTap':
        final cfi = data['cfi'] as String?;
        if (cfi != null) {
          final highlight = _highlightsByCfi[cfi];
          if (highlight != null) {
            widget.callbacks.onHighlightTapped(highlight);
          }
        }

      case 'searchResults':
        final resultsRaw = data['results'];
        final matches = <SearchMatch>[];
        if (resultsRaw is List) {
          for (final item in resultsRaw) {
            if (item is Map) {
              matches.add(SearchMatch.fromJson(Map<String, dynamic>.from(item)));
            }
          }
        }
        final pending = _pendingSearch;
        _pendingSearch = null;
        if (pending != null && !pending.isCompleted) {
          pending.complete(matches);
        }

      case 'error':
        final msg = data['message'] as String? ?? 'Unknown reader error';
        widget.callbacks.onError(msg);

      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.visuals.theme.backgroundColor;
    final controller = _controller;

    if (_isBootstrapping || controller == null) {
      return ColoredBox(
        color: bg,
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return ColoredBox(
      color: bg,
      child: WebViewWidget(controller: controller),
    );
  }
}

class _FoliateEngineHandle implements ReaderEngineHandle {
  _FoliateEngineHandle({
    required this._controller,
    required this._isScrolledMode,
    required this._onStartSearch,
    required this._onCancelSearch,
    required this._onSyncHighlights,
  });

  final WebViewController _controller;
  final bool Function() _isScrolledMode;
  final Future<List<SearchMatch>> Function(String query) _onStartSearch;
  final void Function() _onCancelSearch;
  final Future<void> Function(List<HighlightRecord> highlights) _onSyncHighlights;

  Timer? _autoScrollTimer;
  Stopwatch? _autoScrollStopwatch;
  double _autoScrollElapsedSec = 0.0;
  bool _disposed = false;

  Future<void> _eval(String js) async {
    if (_disposed) return;
    try {
      await _controller.runJavaScript(js);
    } catch (_) {
      // Ignore transient errors during teardown or navigation.
    }
  }

  @override
  Future<void> nextPage() => _eval('window.ReadMeBridge?.next();');

  @override
  Future<void> previousPage() => _eval('window.ReadMeBridge?.prev();');

  @override
  Future<void> goToLocation(BookLocation location) {
    final cfi = location.cfi;
    if (cfi != null && cfi.isNotEmpty) {
      return _eval('window.ReadMeBridge?.goTo(${jsonEncode(cfi)});');
    }
    return goToFraction(location.fraction);
  }

  @override
  Future<void> goToFraction(double fraction) {
    final clamped = fraction.clamp(0.0, 1.0);
    return _eval('window.ReadMeBridge?.goToFraction($clamped);');
  }

  @override
  Future<void> goToTocEntry(TocEntry entry) {
    final href = entry.href;
    if (href != null && href.isNotEmpty) {
      return _eval('window.ReadMeBridge?.goTo(${jsonEncode(href)});');
    }
    final page = entry.page;
    if (page != null && page >= 0) {
      return _eval('window.ReadMeBridge?.goTo($page);');
    }
    return Future<void>.value();
  }

  @override
  Future<List<SearchMatch>> search(String query) {
    if (_disposed) return Future.value(const []);
    return _onStartSearch(query);
  }

  @override
  Future<void> clearSearch() {
    _onCancelSearch();
    return _eval('window.ReadMeBridge?.clearSearch();');
  }

  @override
  Future<void> syncHighlights(List<HighlightRecord> highlights) {
    if (_disposed) return Future<void>.value();
    return _onSyncHighlights(highlights);
  }

  @override
  void setAutoScroll({required bool enabled, required double pixelsPerSecond}) {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    _autoScrollStopwatch?.stop();
    _autoScrollStopwatch = null;
    _autoScrollElapsedSec = 0.0;

    if (!enabled || pixelsPerSecond <= 0 || _disposed) return;

    final stopwatch = Stopwatch()..start();
    _autoScrollStopwatch = stopwatch;

    _autoScrollTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (_disposed) {
        _autoScrollTimer?.cancel();
        return;
      }
      final dt = stopwatch.elapsedMicroseconds / 1000000.0;
      stopwatch.reset();
      if (dt <= 0) return;

      if (_isScrolledMode()) {
        final px = pixelsPerSecond * dt;
        unawaited(_eval('window.ReadMeBridge?.scrollBy(${px.toStringAsFixed(3)});'));
      } else {
        _autoScrollElapsedSec += dt;
        final intervalSec = (480.0 / pixelsPerSecond).clamp(2.5, 45.0);
        if (_autoScrollElapsedSec >= intervalSec) {
          _autoScrollElapsedSec = 0.0;
          unawaited(nextPage());
        }
      }
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _autoScrollTimer?.cancel();
    _autoScrollTimer = null;
    _autoScrollStopwatch?.stop();
    _autoScrollStopwatch = null;
    _onCancelSearch();
  }
}
