import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/features/insights/utils/reading_analytics.dart';

import 'insights_state.dart';

/// Result returned after exporting filtered annotations to Markdown.
class NotesExportResult {
  const NotesExportResult({
    required this.markdown,
    required this.savedToVault,
    this.vaultFileName = 'ReadMe_Notes.md',
    this.vaultError,
  });

  final String markdown;
  final bool savedToVault;
  final String vaultFileName;
  final String? vaultError;
}

/// Manages reactive reading analytics, annotations filtering, export, and
/// chronological reading history for [InsightsScreen].
class InsightsCubit extends Cubit<InsightsState> {
  InsightsCubit({required this._vaultRepo})
      : super(InsightsState(config: _vaultRepo.currentConfig)) {
    _startListening();
  }

  final VaultRepository _vaultRepo;

  List<ReadingSessionRecord> _sessions = const [];
  List<BookRecord> _books = const [];
  bool _sessionsLoaded = false;
  bool _booksLoaded = false;
  bool _highlightsLoaded = false;
  bool _bookmarksLoaded = false;

  StreamSubscription<List<ReadingSessionRecord>>? _sessionsSub;
  StreamSubscription<List<BookRecord>>? _booksSub;
  StreamSubscription<List<({HighlightRecord highlight, BookRecord book})>>?
      _highlightsSub;
  StreamSubscription<List<({BookmarkRecord bookmark, BookRecord book})>>?
      _bookmarksSub;
  StreamSubscription<List<({ReadingSessionRecord session, BookRecord book})>>?
      _recentSessionsSub;
  StreamSubscription<GlobalReaderConfig>? _configSub;

  void _startListening() {
    void onStreamError(Object error) {
      if (isClosed) return;
      emit(state.copyWith(isLoading: false, error: error.toString()));
    }

    _sessionsSub = _vaultRepo.watchSessions().listen(
      (sessions) {
        _sessions = sessions;
        _sessionsLoaded = true;
        _recomputeStats();
      },
      onError: onStreamError,
    );

    _booksSub = _vaultRepo.watchBooks().listen(
      (books) {
        _books = books;
        _booksLoaded = true;
        _recomputeStats();
        unawaited(_resolveCoverPaths(books));
      },
      onError: onStreamError,
    );

    _highlightsSub = _vaultRepo.watchAllHighlights().listen(
      (highlights) {
        _highlightsLoaded = true;
        if (isClosed) return;
        emit(
          state.copyWith(
            allHighlights: highlights,
            isLoading: _stillLoading(),
            clearError: true,
          ),
        );
      },
      onError: onStreamError,
    );

    _bookmarksSub = _vaultRepo.watchAllBookmarks().listen(
      (bookmarks) {
        _bookmarksLoaded = true;
        if (isClosed) return;
        emit(
          state.copyWith(
            allBookmarks: bookmarks,
            isLoading: _stillLoading(),
            clearError: true,
          ),
        );
      },
      onError: onStreamError,
    );

    _recentSessionsSub = _vaultRepo.watchRecentSessions(limit: 200).listen(
      (recent) {
        if (isClosed) return;
        emit(state.copyWith(recentSessions: recent));
      },
      onError: onStreamError,
    );

    _configSub = _vaultRepo.watchConfig().listen(
      (config) {
        if (isClosed) return;
        final stats = ReadingAnalytics.compute(
          sessions: _sessions,
          books: _books,
          goals: config.goals,
        );
        emit(state.copyWith(config: config, stats: stats));
      },
      onError: onStreamError,
    );
  }

  bool _stillLoading() =>
      !(_sessionsLoaded && _booksLoaded && _highlightsLoaded && _bookmarksLoaded);

  void _recomputeStats() {
    if (isClosed) return;
    final stats = ReadingAnalytics.compute(
      sessions: _sessions,
      books: _books,
      goals: state.config.goals,
    );
    emit(
      state.copyWith(
        books: _books,
        stats: stats,
        isLoading: _stillLoading(),
        clearError: true,
      ),
    );
  }

  Future<void> _resolveCoverPaths(List<BookRecord> books) async {
    final nextPaths = Map<String, String>.from(state.coverPaths);
    var changed = false;
    for (final book in books) {
      if (book.coverRelPath == null || book.coverRelPath!.isEmpty) continue;
      if (nextPaths.containsKey(book.bookId)) continue;
      final resolved = await _vaultRepo.resolveCoverPath(book);
      if (isClosed) return;
      if (resolved != null && resolved.isNotEmpty) {
        nextPaths[book.bookId] = resolved;
        changed = true;
      }
    }
    if (changed && !isClosed) {
      emit(state.copyWith(coverPaths: nextPaths));
    }
  }

  void setTab(InsightsTab tab) {
    if (state.activeTab == tab) return;
    emit(state.copyWith(activeTab: tab));
  }

  void setSearchQuery(String query) {
    if (state.searchQuery == query) return;
    emit(state.copyWith(searchQuery: query));
  }

  void setColorFilter(String? color) {
    if (color == null || color.isEmpty || state.colorFilter == color) {
      emit(state.copyWith(clearColorFilter: true));
    } else {
      emit(
        state.copyWith(
          colorFilter: color,
          annotationType: state.annotationType == AnnotationFilterType.bookmarks
              ? AnnotationFilterType.highlights
              : state.annotationType,
        ),
      );
    }
  }

  void setAnnotationType(AnnotationFilterType type) {
    if (state.annotationType == type) return;
    emit(
      state.copyWith(
        annotationType: type,
        clearColorFilter: type == AnnotationFilterType.bookmarks,
      ),
    );
  }

  void setBookFilter(String? bookId) {
    if (bookId == null || bookId.isEmpty) {
      emit(state.copyWith(clearBookIdFilter: true));
    } else {
      emit(state.copyWith(bookIdFilter: bookId));
    }
  }

  void clearAnnotationFilters() {
    emit(
      state.copyWith(
        searchQuery: '',
        annotationType: AnnotationFilterType.all,
        clearColorFilter: true,
        clearBookIdFilter: true,
      ),
    );
  }

  Future<void> deleteHighlight(String bookId, String id) async {
    try {
      await _vaultRepo.deleteHighlight(bookId, id);
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(error: 'Could not delete highlight: $error'));
      }
    }
  }

  Future<void> deleteBookmark(String bookId, String id) async {
    try {
      await _vaultRepo.deleteBookmark(bookId, id);
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(error: 'Could not delete bookmark: $error'));
      }
    }
  }

  /// Exports filtered annotations as Obsidian-friendly Markdown, copies it to
  /// the system clipboard, and saves `<Vault>/ReadMe_Notes.md` when possible.
  Future<NotesExportResult> exportNotesToVault() async {
    String? filterTitle;
    final bookId = state.bookIdFilter;
    if (bookId != null) {
      for (final book in state.books) {
        if (book.bookId == bookId) {
          filterTitle = book.title;
          break;
        }
      }
    }

    final markdown = ReadingAnalytics.exportAnnotationsToMarkdown(
      highlights: state.filteredHighlights,
      bookmarks: state.filteredBookmarks,
      filterBookTitle: filterTitle,
    );

    await Clipboard.setData(ClipboardData(text: markdown));

    var savedToVault = false;
    String? vaultError;
    final fs = _vaultRepo.activeFileSystem;
    if (fs != null) {
      try {
        final bytes = Uint8List.fromList(utf8.encode(markdown));
        await fs.writeBytes('ReadMe_Notes.md', bytes);
        savedToVault = true;
      } catch (error) {
        vaultError = error.toString();
      }
    }

    return NotesExportResult(
      markdown: markdown,
      savedToVault: savedToVault,
      vaultError: vaultError,
    );
  }

  @override
  Future<void> close() async {
    await _sessionsSub?.cancel();
    await _booksSub?.cancel();
    await _highlightsSub?.cancel();
    await _bookmarksSub?.cancel();
    await _recentSessionsSub?.cancel();
    await _configSub?.cancel();
    return super.close();
  }
}
