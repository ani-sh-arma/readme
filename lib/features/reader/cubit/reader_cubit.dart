import 'dart:async';
import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/features/reader/engines/reader_engine.dart';
import 'package:uuid/uuid.dart';

import 'reader_state.dart';

/// Unified state controller for all reader engines (Foliate, PDF, Comic, Text).
///
/// Manages reactive vault streams, debounced progress/override persistence,
/// accurate idle-aware delta session tracking, bookmarks, highlights, themes,
/// sleep timer, and auto-scroll state.
class ReaderCubit extends Cubit<ReaderState> {
  ReaderCubit(this._vaultRepo, {this.onSleepTimerExpired})
      : super(ReaderState.initial(config: _vaultRepo.currentConfig));

  static const Uuid _uuid = Uuid();
  static const Duration _progressDebounce = Duration(milliseconds: 1200);
  static const Duration _overrideDebounce = Duration(milliseconds: 250);
  static const int _minSessionSeconds = 5;

  final VaultRepository _vaultRepo;
  void Function()? onSleepTimerExpired;

  String? _bookId;
  StreamSubscription<BookRecord?>? _bookSub;
  StreamSubscription<GlobalReaderConfig>? _configSub;
  StreamSubscription<List<BookmarkRecord>>? _bookmarksSub;
  StreamSubscription<List<HighlightRecord>>? _highlightsSub;

  Timer? _sessionTimer;
  Timer? _sleepTimer;
  Timer? _progressDebounceTimer;
  Timer? _overrideDebounceTimer;

  DateTime? _sessionStartedAt;
  DateTime _lastInteractionAt = DateTime.now().toUtc();
  double _sessionStartProgress = 0.0;
  double _sessionMaxProgress = 0.0;
  int _activeSessionSeconds = 0;

  BookLocation? _pendingLocation;
  double? _pendingProgress;
  int? _pendingTotalPages;
  BookSettingsOverride? _pendingOverride;

  bool _isClosing = false;
  bool _isFlushingSession = false;

  /// Loads the book, byte source, overrides, fonts, and reactive vault streams.
  Future<void> open(String bookId, {BookLocation? jumpToLocation}) async {
    if (_isClosing || isClosed) return;

    await _cancelSubscriptionsAndTimers();
    _bookId = bookId;

    emit(
      ReaderState.initial(config: _vaultRepo.currentConfig)
          .copyWith(loading: true, error: null),
    );

    try {
      final book = await _vaultRepo.watchBook(bookId).first;
      if (_isClosing || isClosed) return;
      if (book == null) {
        emit(state.copyWith(loading: false, error: 'Book not found in vault.'));
        return;
      }

      final byteSource = await _vaultRepo.openBookByteSource(book);
      final override = await _vaultRepo.getBookSettingsOverride(bookId);
      final customFonts = await _vaultRepo.listCustomFonts();
      if (_isClosing || isClosed) return;

      final initialLocation = jumpToLocation ?? book.location;
      final initialProgress =
          (jumpToLocation?.fraction ?? book.progress).clamp(0.0, 1.0);

      // Seed delta progress strictly from the book's saved progress on open.
      _sessionStartProgress = book.progress.clamp(0.0, 1.0);
      _sessionMaxProgress = book.progress.clamp(0.0, 1.0);
      _activeSessionSeconds = 0;
      _sessionStartedAt = DateTime.now().toUtc();
      _lastInteractionAt = _sessionStartedAt!;

      emit(
        state.copyWith(
          loading: false,
          error: null,
          book: book,
          byteSource: byteSource,
          config: _vaultRepo.currentConfig,
          override: override,
          customFonts: Map.unmodifiable(customFonts),
          currentLocation: initialLocation,
          progress: initialProgress,
          activeSessionSeconds: 0,
        ),
      );

      _subscribeStreams(bookId);
      _startSessionTicker();
    } catch (e) {
      if (_isClosing || isClosed) return;
      emit(state.copyWith(loading: false, error: 'Failed to open book: $e'));
    }
  }

  void _subscribeStreams(String bookId) {
    _bookSub = _vaultRepo.watchBook(bookId).listen(
      (book) {
        if (_isClosing || isClosed || book == null) return;
        emit(state.copyWith(book: book));
      },
      onError: (_) {},
    );

    _configSub = _vaultRepo.watchConfig().listen(
      (config) {
        if (_isClosing || isClosed) return;
        emit(state.copyWith(config: config));
      },
      onError: (_) {},
    );

    _bookmarksSub = _vaultRepo.watchBookmarks(bookId).listen(
      (bookmarks) {
        if (_isClosing || isClosed) return;
        final active = bookmarks
            .where((b) => !b.isDeleted)
            .toList(growable: false);
        emit(
          state.copyWith(
            bookmarks: active,
            isCurrentLocationBookmarked: _isLocationBookmarked(
              state.currentLocation,
              active,
            ),
          ),
        );
      },
      onError: (_) {},
    );

    _highlightsSub = _vaultRepo.watchHighlights(bookId).listen(
      (highlights) {
        if (_isClosing || isClosed) return;
        final active = highlights
            .where((h) => !h.isDeleted)
            .toList(growable: false);
        emit(state.copyWith(highlights: active));
      },
      onError: (_) {},
    );
  }

  void _startSessionTicker() {
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isClosing || isClosed || state.book == null) return;
      final now = DateTime.now().toUtc();
      final idleSeconds = now.difference(_lastInteractionAt).inSeconds;
      final timeout = state.config.idleTimeoutSeconds.clamp(15, 3600);
      if (idleSeconds <= timeout || state.autoScrollActive) {
        _activeSessionSeconds++;
        emit(state.copyWith(activeSessionSeconds: _activeSessionSeconds));
      }
    });
  }

  /// Marks user activity so the idle-aware reading session timer keeps ticking.
  void markActivity() {
    _lastInteractionAt = DateTime.now().toUtc();
  }

  /// Records the current reading session if at least 5 active seconds accrued.
  ///
  /// Safe to call from both lifecycle pause callbacks and [close]; resets the
  /// accumulator before awaiting I/O so sessions are never double-logged.
  Future<void> flushSession() async {
    final bookId = _bookId;
    if (_isFlushingSession || bookId == null) return;
    if (_activeSessionSeconds < _minSessionSeconds) return;

    _isFlushingSession = true;
    final now = DateTime.now().toUtc();
    final durationSeconds = _activeSessionSeconds;
    final startedAt = _sessionStartedAt ?? now;
    final progressDelta =
        (_sessionMaxProgress - _sessionStartProgress).clamp(0.0, 1.0);
    final totalPages =
        state.book?.totalPages ?? state.currentLocation.totalPages ?? 0;
    final pagesDelta =
        totalPages > 0 ? (progressDelta * totalPages).round() : 0;

    // Reset accumulator eagerly before async persistence to prevent double logs.
    _activeSessionSeconds = 0;
    _sessionStartProgress = _sessionMaxProgress;
    _sessionStartedAt = now;
    if (!_isClosing && !isClosed) {
      emit(state.copyWith(activeSessionSeconds: 0));
    }

    try {
      await _vaultRepo.recordSession(
        bookId: bookId,
        startedAt: startedAt,
        endedAt: now,
        durationSeconds: durationSeconds,
        pagesDelta: pagesDelta,
        progressDelta: progressDelta,
      );
    } catch (_) {
      // Ignore transient write failures during background/shutdown flush.
    } finally {
      _isFlushingSession = false;
    }
  }

  /// Flushes any debounced reading position or per-book override writes now.
  Future<void> flushPendingWrites() async {
    final bookId = _bookId;
    if (bookId == null) return;

    _progressDebounceTimer?.cancel();
    _progressDebounceTimer = null;
    final loc = _pendingLocation;
    final prog = _pendingProgress;
    final total = _pendingTotalPages;
    _pendingLocation = null;
    _pendingProgress = null;
    _pendingTotalPages = null;

    _overrideDebounceTimer?.cancel();
    _overrideDebounceTimer = null;
    final override = _pendingOverride;
    _pendingOverride = null;

    if (loc != null && prog != null) {
      try {
        await _vaultRepo.updateReadingProgress(
          bookId,
          loc,
          prog,
          totalPages: total,
        );
      } catch (_) {}
    }
    if (override != null) {
      try {
        await _vaultRepo.saveBookSettingsOverride(bookId, override);
      } catch (_) {}
    }
  }

  /// Updates the active reader location and debounces persistence to the vault.
  ///
  /// VaultRepository preserves [ReadingStatus.finished] so revisiting earlier
  /// pages never regresses a completed book backwards.
  void onLocationChanged(
    BookLocation location,
    double progress, {
    int? totalPages,
  }) {
    if (_isClosing || isClosed) return;
    markActivity();

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > _sessionMaxProgress) {
      _sessionMaxProgress = clamped;
    }

    final resolvedTotal =
        (totalPages != null && totalPages > 0) ? totalPages : location.totalPages;
    final normalizedLocation =
        (resolvedTotal != null && location.totalPages == null)
            ? location.copyWith(totalPages: resolvedTotal)
            : location;

    final isBookmarked =
        _isLocationBookmarked(normalizedLocation, state.bookmarks);

    emit(
      state.copyWith(
        currentLocation: normalizedLocation,
        progress: clamped,
        isCurrentLocationBookmarked: isBookmarked,
      ),
    );

    _pendingLocation = normalizedLocation;
    _pendingProgress = clamped;
    if (resolvedTotal != null && resolvedTotal > 0) {
      _pendingTotalPages = resolvedTotal;
    }

    _progressDebounceTimer?.cancel();
    _progressDebounceTimer = Timer(_progressDebounce, () {
      final bookId = _bookId;
      final loc = _pendingLocation;
      final prog = _pendingProgress;
      final total = _pendingTotalPages;
      _pendingLocation = null;
      _pendingProgress = null;
      _pendingTotalPages = null;
      if (bookId == null || loc == null || prog == null) return;
      unawaited(
        _vaultRepo
            .updateReadingProgress(bookId, loc, prog, totalPages: total)
            .catchError((_) {}),
      );
    });
  }

  /// Records the known page count once an engine finishes opening the document.
  void setTotalPages(int totalPages) {
    if (_isClosing || isClosed || totalPages <= 0) return;
    _pendingTotalPages = totalPages;
    final book = state.book;
    if (book != null && book.totalPages != totalPages) {
      emit(state.copyWith(book: book.copyWith(totalPages: totalPages)));
    }
  }

  void toggleHud() {
    if (_isClosing || isClosed) return;
    markActivity();
    emit(state.copyWith(showHud: !state.showHud));
  }

  void setShowHud(bool show) {
    if (_isClosing || isClosed || state.showHud == show) return;
    markActivity();
    emit(state.copyWith(showHud: show));
  }

  void onTocLoaded(List<TocEntry> toc) {
    if (_isClosing || isClosed) return;
    emit(state.copyWith(toc: List.unmodifiable(toc)));
  }

  void onSelectionChanged(ReaderTextSelection? selection) {
    if (_isClosing || isClosed) return;
    markActivity();
    emit(state.copyWith(selection: selection));
  }

  void clearError() {
    if (_isClosing || isClosed || state.error == null) return;
    emit(state.copyWith(error: null));
  }

  void reportError(String message) {
    if (_isClosing || isClosed) return;
    emit(state.copyWith(error: message));
  }

  // ---------------------------------------------------------------------------
  // Bookmarks
  // ---------------------------------------------------------------------------

  bool _isLocationBookmarked(
    BookLocation location,
    List<BookmarkRecord> bookmarks,
  ) {
    return _findBookmarkAt(location, bookmarks) != null;
  }

  BookmarkRecord? _findBookmarkAt(
    BookLocation location,
    List<BookmarkRecord> bookmarks,
  ) {
    for (final bm in bookmarks) {
      if (bm.isDeleted) continue;
      if (location.cfi != null &&
          location.cfi!.isNotEmpty &&
          bm.location.cfi == location.cfi) {
        return bm;
      }
      if (location.page != null &&
          location.page! > 0 &&
          bm.location.page == location.page) {
        return bm;
      }
      if ((location.cfi == null || location.cfi!.isEmpty) &&
          (location.page == null || location.page! <= 0) &&
          (bm.location.cfi == null || bm.location.cfi!.isEmpty) &&
          (bm.location.page == null || bm.location.page! <= 0)) {
        if ((bm.location.fraction - location.fraction).abs() < 0.005) {
          return bm;
        }
      }
    }
    return null;
  }

  Future<void> toggleBookmark({String label = ''}) async {
    markActivity();
    final existing = _findBookmarkAt(state.currentLocation, state.bookmarks);
    if (existing != null) {
      await deleteBookmark(existing.id);
    } else {
      await addBookmark(label);
    }
  }

  Future<void> addBookmark(String label) async {
    final bookId = _bookId;
    if (bookId == null) return;
    markActivity();
    final now = DateTime.now().toUtc();
    final loc = state.currentLocation.copyWith(fraction: state.progress);
    final bookmark = BookmarkRecord(
      id: _uuid.v4(),
      bookId: bookId,
      location: loc,
      chapterTitle: loc.chapterTitle ?? '',
      label: label.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await _vaultRepo.saveBookmark(bookmark);
  }

  Future<void> deleteBookmark(String id) async {
    final bookId = _bookId;
    if (bookId == null) return;
    markActivity();
    await _vaultRepo.deleteBookmark(bookId, id);
  }

  // ---------------------------------------------------------------------------
  // Highlights
  // ---------------------------------------------------------------------------

  Future<HighlightRecord?> addHighlight({
    required String color,
    String note = '',
  }) async {
    final bookId = _bookId;
    final selection = state.selection;
    if (bookId == null || selection == null || selection.text.trim().isEmpty) {
      return null;
    }
    markActivity();
    final now = DateTime.now().toUtc();
    final highlight = HighlightRecord(
      id: _uuid.v4(),
      bookId: bookId,
      location: selection.location.copyWith(fraction: state.progress),
      chapterTitle: selection.chapterTitle.isNotEmpty
          ? selection.chapterTitle
          : (selection.location.chapterTitle ?? ''),
      selectedText: selection.text.trim(),
      note: note.trim(),
      color: color,
      createdAt: now,
      updatedAt: now,
    );
    emit(state.copyWith(selection: null));
    await _vaultRepo.saveHighlight(highlight);
    return highlight;
  }

  Future<void> updateHighlight(HighlightRecord highlight) async {
    markActivity();
    await _vaultRepo.saveHighlight(
      highlight.copyWith(updatedAt: DateTime.now().toUtc()),
    );
  }

  Future<void> deleteHighlight(String id) async {
    final bookId = _bookId;
    if (bookId == null) return;
    markActivity();
    await _vaultRepo.deleteHighlight(bookId, id);
  }

  // ---------------------------------------------------------------------------
  // Settings, Themes & Controls
  // ---------------------------------------------------------------------------

  /// Updates per-book settings overrides immediately in state and debounces
  /// persistence to `<Vault>/.readme/books/<id>.json` (250ms).
  void updateBookOverride(BookSettingsOverride override) {
    if (_isClosing || isClosed) return;
    markActivity();
    emit(state.copyWith(override: override));

    _pendingOverride = override;
    _overrideDebounceTimer?.cancel();
    _overrideDebounceTimer = Timer(_overrideDebounce, () {
      final bookId = _bookId;
      final pending = _pendingOverride;
      _pendingOverride = null;
      if (bookId == null || pending == null) return;
      unawaited(
        _vaultRepo
            .saveBookSettingsOverride(bookId, pending)
            .catchError((_) {}),
      );
    });
  }

  /// Clears all per-book overrides back to global defaults without disturbing
  /// an active sleep timer countdown.
  Future<void> resetBookOverrides() async {
    final bookId = _bookId;
    if (_isClosing || isClosed) return;
    markActivity();

    _overrideDebounceTimer?.cancel();
    _overrideDebounceTimer = null;
    _pendingOverride = null;

    const cleared = BookSettingsOverride();
    emit(state.copyWith(override: cleared));
    if (bookId != null) {
      await _vaultRepo.saveBookSettingsOverride(bookId, cleared);
    }
  }

  /// Cycles between Light and Dark/OLED themes cleanly for any format,
  /// including PDF documents.
  void quickToggleTheme(Brightness platformBrightness) {
    if (_isClosing || isClosed) return;
    final current = state.resolveVisuals(platformBrightness).theme;
    final customThemes = state.config.customThemes;

    String targetId;
    if (current.isDark) {
      final dayTheme = ReaderTheme.resolveById(
        state.config.dayThemeId,
        customThemes,
      );
      targetId = dayTheme.isDark ? ReaderTheme.paperLight.id : dayTheme.id;
    } else {
      final nightTheme = ReaderTheme.resolveById(
        state.config.nightThemeId,
        customThemes,
      );
      targetId = nightTheme.isDark ? nightTheme.id : ReaderTheme.slateDark.id;
    }

    updateBookOverride(state.override.copyWith(themeId: targetId));
  }

  /// Saves a custom [ReaderTheme] into global config and selects it for this book.
  Future<void> saveCustomTheme(ReaderTheme theme) async {
    if (_isClosing || isClosed) return;
    markActivity();

    final normalized = theme.copyWith(isCustom: true);
    final updatedThemes = <ReaderTheme>[
      for (final existing in state.config.customThemes)
        if (existing.id != normalized.id) existing,
      normalized,
    ];
    final nextConfig = state.config.copyWith(
      customThemes: List.unmodifiable(updatedThemes),
      updatedAt: DateTime.now().toUtc(),
    );
    emit(state.copyWith(config: nextConfig));
    await _vaultRepo.updateConfig(nextConfig);
    updateBookOverride(state.override.copyWith(themeId: normalized.id));
  }

  /// Updates global reader controls and persists them to the vault config.
  Future<void> updateGlobalControls({
    TapZoneMode? tapZoneMode,
    bool? volumeKeysEnabled,
    bool? keepScreenAwake,
    bool? showHeaderFooter,
    bool? readingRulerEnabled,
    double? autoScrollSpeed,
  }) async {
    if (_isClosing || isClosed) return;
    markActivity();

    final current = state.config;
    final nextConfig = current.copyWith(
      tapZoneMode: tapZoneMode ?? current.tapZoneMode,
      volumeKeysEnabled: volumeKeysEnabled ?? current.volumeKeysEnabled,
      keepScreenAwake: keepScreenAwake ?? current.keepScreenAwake,
      showHeaderFooter: showHeaderFooter ?? current.showHeaderFooter,
      readingRulerEnabled: readingRulerEnabled ?? current.readingRulerEnabled,
      reflowable: autoScrollSpeed != null
          ? current.reflowable.copyWith(
              autoScrollSpeed: autoScrollSpeed.clamp(10.0, 120.0),
            )
          : current.reflowable,
      updatedAt: DateTime.now().toUtc(),
    );
    emit(state.copyWith(config: nextConfig));
    await _vaultRepo.updateConfig(nextConfig);
  }

  /// Updates global reflowable column preference (`0` auto, `1` single, `2` two).
  Future<void> updateReflowableColumns(int columns) async {
    if (_isClosing || isClosed) return;
    markActivity();
    final nextConfig = state.config.copyWith(
      reflowable: state.config.reflowable.copyWith(columns: columns.clamp(0, 2)),
      updatedAt: DateTime.now().toUtc(),
    );
    emit(state.copyWith(config: nextConfig));
    await _vaultRepo.updateConfig(nextConfig);
  }

  /// Updates global PDF reflow font size.
  Future<void> updatePdfReflowFontSize(double fontSize) async {
    if (_isClosing || isClosed) return;
    markActivity();
    final nextConfig = state.config.copyWith(
      pdf: state.config.pdf.copyWith(reflowFontSize: fontSize.clamp(12.0, 34.0)),
      updatedAt: DateTime.now().toUtc(),
    );
    emit(state.copyWith(config: nextConfig));
    await _vaultRepo.updateConfig(nextConfig);
  }

  /// Updates global comic sepia tint toggle.
  Future<void> updateComicSepiaTint(bool enabled) async {
    if (_isClosing || isClosed) return;
    markActivity();
    final nextConfig = state.config.copyWith(
      comic: state.config.comic.copyWith(sepiaTint: enabled),
      updatedAt: DateTime.now().toUtc(),
    );
    emit(state.copyWith(config: nextConfig));
    await _vaultRepo.updateConfig(nextConfig);
  }

  // ---------------------------------------------------------------------------
  // Sleep Timer & Auto-Scroll
  // ---------------------------------------------------------------------------

  /// Sets or cancels the sleep timer. Never reset by font or theme changes.
  void setSleepTimer(int minutes) {
    if (_isClosing || isClosed) return;
    markActivity();
    _sleepTimer?.cancel();
    _sleepTimer = null;

    if (minutes <= 0) {
      emit(state.copyWith(sleepTimerRemaining: null));
      return;
    }

    var remaining = Duration(minutes: minutes);
    emit(state.copyWith(sleepTimerRemaining: remaining));

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isClosing || isClosed) {
        timer.cancel();
        return;
      }
      remaining -= const Duration(seconds: 1);
      if (remaining <= Duration.zero) {
        timer.cancel();
        _sleepTimer = null;
        emit(
          state.copyWith(
            autoScrollActive: false,
            sleepTimerRemaining: null,
            sleepTimerExpiredNonce: state.sleepTimerExpiredNonce + 1,
          ),
        );
        onSleepTimerExpired?.call();
      } else {
        emit(state.copyWith(sleepTimerRemaining: remaining));
      }
    });
  }

  void toggleAutoScroll() {
    if (_isClosing || isClosed) return;
    markActivity();
    emit(state.copyWith(autoScrollActive: !state.autoScrollActive));
  }

  void setAutoScroll(bool active) {
    if (_isClosing || isClosed || state.autoScrollActive == active) return;
    markActivity();
    emit(state.copyWith(autoScrollActive: active));
  }

  // ---------------------------------------------------------------------------
  // Teardown
  // ---------------------------------------------------------------------------

  Future<void> _cancelSubscriptionsAndTimers() async {
    _sessionTimer?.cancel();
    _sessionTimer = null;
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _progressDebounceTimer?.cancel();
    _progressDebounceTimer = null;
    _overrideDebounceTimer?.cancel();
    _overrideDebounceTimer = null;

    await _bookSub?.cancel();
    _bookSub = null;
    await _configSub?.cancel();
    _configSub = null;
    await _bookmarksSub?.cancel();
    _bookmarksSub = null;
    await _highlightsSub?.cancel();
    _highlightsSub = null;
  }

  @override
  Future<void> close() async {
    if (_isClosing) return;
    _isClosing = true;

    _sessionTimer?.cancel();
    _sessionTimer = null;
    _sleepTimer?.cancel();
    _sleepTimer = null;

    await _bookSub?.cancel();
    _bookSub = null;
    await _configSub?.cancel();
    _configSub = null;
    await _bookmarksSub?.cancel();
    _bookmarksSub = null;
    await _highlightsSub?.cancel();
    _highlightsSub = null;

    await flushPendingWrites();
    await flushSession();
    await super.close();
  }
}
