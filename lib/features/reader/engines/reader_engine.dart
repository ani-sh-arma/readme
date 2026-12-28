import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reader_theme.dart';

/// Byte-range reader abstraction allowing reader engines (and the loopback
/// HTTP 206 server) to stream books from either direct `dart:io` files or
/// Android SAF / iOS security-scoped vaults without loading entire books into RAM.
class BookByteSource {
  const BookByteSource({
    required this.fileName,
    required this.totalLength,
    required this.readRange,
    required this.readAll,
    this.localFilePath,
  });

  final String fileName;
  final int totalLength;
  final Future<Uint8List> Function(int offset, int length) readRange;
  final Future<Uint8List> Function() readAll;

  /// Non-null when backed by a direct filesystem path (dart:io / iOS bookmark).
  final String? localFilePath;
}

/// Optional callback invoked when the user selects text inside a reader.
class ReaderTextSelection extends Equatable {
  const ReaderTextSelection({
    required this.text,
    required this.location,
    this.chapterTitle = '',
  });

  final String text;
  final BookLocation location;
  final String chapterTitle;

  @override
  List<Object?> get props => [text, location, chapterTitle];
}

/// Unified imperative handle exposed by every format-specific reader engine
/// (Foliate, PDF, Comic, Text) to the shared `ReaderScreen` HUD.
abstract class ReaderEngineHandle {
  Future<void> nextPage();
  Future<void> previousPage();
  Future<void> goToLocation(BookLocation location);
  Future<void> goToFraction(double fraction);
  Future<void> goToTocEntry(TocEntry entry);
  Future<List<SearchMatch>> search(String query);
  Future<void> clearSearch();
  Future<void> syncHighlights(List<HighlightRecord> highlights);
  void setAutoScroll({required bool enabled, required double pixelsPerSecond});
  void dispose();
}

/// Shared callbacks passed into every format reader widget so the outer
/// `ReaderScreen` manages HUD visibility, progress, sessions, TOC, search,
/// bookmarks, and highlights uniformly across all formats.
class ReaderCallbacks {
  const ReaderCallbacks({
    required this.onEngineReady,
    required this.onLocationChanged,
    required this.onTapZone,
    required this.onTocLoaded,
    required this.onSelectionChanged,
    required this.onHighlightTapped,
    required this.onError,
  });

  final void Function(ReaderEngineHandle handle, {int? totalPages})
      onEngineReady;
  final void Function(BookLocation location, double progress) onLocationChanged;

  /// Normalized tap position (x, y in 0..1) inside the reading canvas.
  final void Function(double normalizedX, double normalizedY) onTapZone;
  final void Function(List<TocEntry> toc) onTocLoaded;
  final void Function(ReaderTextSelection? selection) onSelectionChanged;
  final void Function(HighlightRecord highlight) onHighlightTapped;
  final void Function(String message) onError;
}

/// Resolved visual configuration passed down to any reader engine.
class ResolvedReaderVisuals extends Equatable {
  const ResolvedReaderVisuals({
    required this.theme,
    required this.reflowable,
    required this.pdf,
    required this.comic,
    this.customFontUrls = const {},
  });

  final ReaderTheme theme;
  final ReflowableSettings reflowable;
  final PdfSettings pdf;
  final ComicSettings comic;

  /// Map of display font family name -> filename inside `<Vault>/.readme/fonts/`.
  final Map<String, String> customFontUrls;

  @override
  List<Object?> get props => [theme, reflowable, pdf, comic, customFontUrls];
}
