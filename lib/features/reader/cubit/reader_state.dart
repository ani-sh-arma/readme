import 'dart:core' as core;
import 'dart:core' hide override;
import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';
import 'package:readme/features/reader/engines/reader_engine.dart';

const Object _unset = Object();

/// Immutable view state for [ReaderCubit] shared across all reader engines.
class ReaderState extends Equatable {
  const ReaderState({
    this.loading = true,
    this.error,
    this.book,
    this.byteSource,
    required this.config,
    this.override = const BookSettingsOverride(),
    this.customFonts = const {},
    this.bookmarks = const [],
    this.highlights = const [],
    this.toc = const [],
    this.currentLocation = const BookLocation(),
    this.progress = 0.0,
    this.showHud = false,
    this.selection,
    this.autoScrollActive = false,
    this.sleepTimerRemaining,
    this.sleepTimerExpiredNonce = 0,
    this.isCurrentLocationBookmarked = false,
    this.activeSessionSeconds = 0,
  });

  factory ReaderState.initial({GlobalReaderConfig? config}) {
    return ReaderState(
      config: config ?? GlobalReaderConfig.defaults(),
    );
  }

  final bool loading;
  final String? error;
  final BookRecord? book;
  final BookByteSource? byteSource;
  final GlobalReaderConfig config;
  final BookSettingsOverride override;

  /// Map of custom display font family name -> filename inside `.readme/fonts/`.
  final Map<String, String> customFonts;

  final List<BookmarkRecord> bookmarks;
  final List<HighlightRecord> highlights;
  final List<TocEntry> toc;
  final BookLocation currentLocation;
  final double progress;
  final bool showHud;
  final ReaderTextSelection? selection;
  final bool autoScrollActive;
  final Duration? sleepTimerRemaining;

  /// Incremented each time the sleep timer completes so listeners react once.
  final int sleepTimerExpiredNonce;

  final bool isCurrentLocationBookmarked;
  final int activeSessionSeconds;

  /// Resolves effective theme and format settings layered over [config].
  ResolvedReaderVisuals resolveVisuals(Brightness platformBrightness) {
    final isPdf = book?.format.isPdf ?? false;
    final reflowable = override.resolveReflowable(
      config,
      platformBrightness: platformBrightness,
    );
    final pdf = override.resolvePdf(
      config,
      platformBrightness: platformBrightness,
    );
    final comic = override.resolveComic(config);
    final themeId = isPdf ? pdf.themeId : reflowable.themeId;
    final theme = ReaderTheme.resolveById(themeId, config.customThemes);

    return ResolvedReaderVisuals(
      theme: theme,
      reflowable: reflowable,
      pdf: pdf,
      comic: comic,
      customFontUrls: customFonts,
    );
  }

  ReaderState copyWith({
    bool? loading,
    Object? error = _unset,
    Object? book = _unset,
    Object? byteSource = _unset,
    GlobalReaderConfig? config,
    BookSettingsOverride? override,
    Map<String, String>? customFonts,
    List<BookmarkRecord>? bookmarks,
    List<HighlightRecord>? highlights,
    List<TocEntry>? toc,
    BookLocation? currentLocation,
    double? progress,
    bool? showHud,
    Object? selection = _unset,
    bool? autoScrollActive,
    Object? sleepTimerRemaining = _unset,
    int? sleepTimerExpiredNonce,
    bool? isCurrentLocationBookmarked,
    int? activeSessionSeconds,
  }) {
    return ReaderState(
      loading: loading ?? this.loading,
      error: identical(error, _unset) ? this.error : error as String?,
      book: identical(book, _unset) ? this.book : book as BookRecord?,
      byteSource: identical(byteSource, _unset)
          ? this.byteSource
          : byteSource as BookByteSource?,
      config: config ?? this.config,
      override: override ?? this.override,
      customFonts: customFonts ?? this.customFonts,
      bookmarks: bookmarks ?? this.bookmarks,
      highlights: highlights ?? this.highlights,
      toc: toc ?? this.toc,
      currentLocation: currentLocation ?? this.currentLocation,
      progress: (progress ?? this.progress).clamp(0.0, 1.0),
      showHud: showHud ?? this.showHud,
      selection: identical(selection, _unset)
          ? this.selection
          : selection as ReaderTextSelection?,
      autoScrollActive: autoScrollActive ?? this.autoScrollActive,
      sleepTimerRemaining: identical(sleepTimerRemaining, _unset)
          ? this.sleepTimerRemaining
          : sleepTimerRemaining as Duration?,
      sleepTimerExpiredNonce:
          sleepTimerExpiredNonce ?? this.sleepTimerExpiredNonce,
      isCurrentLocationBookmarked:
          isCurrentLocationBookmarked ?? this.isCurrentLocationBookmarked,
      activeSessionSeconds: activeSessionSeconds ?? this.activeSessionSeconds,
    );
  }

  @core.override
  List<Object?> get props => [
        loading,
        error,
        book,
        byteSource,
        config,
        override,
        customFonts,
        bookmarks,
        highlights,
        toc,
        currentLocation,
        progress,
        showHud,
        selection,
        autoScrollActive,
        sleepTimerRemaining,
        sleepTimerExpiredNonce,
        isCurrentLocationBookmarked,
        activeSessionSeconds,
      ];
}
