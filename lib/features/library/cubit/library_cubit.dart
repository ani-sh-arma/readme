import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:readme/core/models/book_format.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reading_status.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/data/vault/vault_sync_service.dart';

import 'library_state.dart';

/// Coordinates reactive vault streams, debounced FTS5 search, precomputed
/// filtering/sorting, async cover resolution, bulk actions, and persisted
/// library preferences.
class LibraryCubit extends Cubit<LibraryState> {
  LibraryCubit(this._vaultRepo)
      : super(
          LibraryState(
            sortField: _vaultRepo.currentConfig.libraryPrefs.sortField,
            ascending: _vaultRepo.currentConfig.libraryPrefs.ascending,
            viewMode: _vaultRepo.currentConfig.libraryPrefs.viewMode,
            syncProgress: _vaultRepo.currentSyncProgress,
            readingSpeedWpm: _vaultRepo.currentConfig.goals.readingSpeedWpm,
          ),
        ) {
    _subscribe();
  }

  static const Duration _searchDebounceDuration = Duration(milliseconds: 250);

  final VaultRepository _vaultRepo;

  final Map<String, String?> _coverCache = {};
  final Map<String, String?> _coverRelKeys = {};

  StreamSubscription<List<BookRecord>>? _booksSub;
  StreamSubscription<List<BookRecord>>? _continueSub;
  StreamSubscription<List<ShelfRecord>>? _shelvesSub;
  StreamSubscription<List<CollectionRecord>>? _collectionsSub;
  StreamSubscription<GlobalReaderConfig>? _configSub;
  StreamSubscription<VaultSyncProgress>? _syncSub;

  Timer? _searchDebounce;
  Set<String>? _searchMatchedIds;
  int _searchGeneration = 0;

  void _subscribe() {
    _booksSub = _vaultRepo.watchBooks().listen(
      _onBooksUpdated,
      onError: (Object error) {
        if (!isClosed) {
          emit(state.copyWith(isLoading: false, error: '$error'));
        }
      },
    );

    _continueSub = _vaultRepo.watchContinueReading(limit: 5).listen(
      (books) {
        if (!isClosed) {
          emit(state.copyWith(continueReading: books));
        }
      },
      onError: (_) {},
    );

    _shelvesSub = _vaultRepo.watchShelves().listen(
      (shelves) {
        if (!isClosed) {
          emit(state.copyWith(shelves: shelves));
        }
      },
      onError: (_) {},
    );

    _collectionsSub = _vaultRepo.watchCollections().listen(
      (collections) {
        if (!isClosed) {
          emit(state.copyWith(collections: collections));
        }
      },
      onError: (_) {},
    );

    _configSub = _vaultRepo.watchConfig().listen(
      (config) {
        if (isClosed) return;
        final prefs = config.libraryPrefs;
        final sortChanged =
            prefs.sortField != state.sortField || prefs.ascending != state.ascending;
        final nextFiltered = sortChanged
            ? _computeFilteredBooks(
                books: state.books,
                searchMatchedIds: _searchMatchedIds,
                formatFilter: state.formatFilter,
                statusFilter: state.statusFilter,
                tagFilter: state.tagFilter,
                favoritesOnly: state.favoritesOnly,
                sortField: prefs.sortField,
                ascending: prefs.ascending,
              )
            : state.filteredBooks;
        emit(
          state.copyWith(
            sortField: prefs.sortField,
            ascending: prefs.ascending,
            viewMode: prefs.viewMode,
            readingSpeedWpm: config.goals.readingSpeedWpm,
            filteredBooks: nextFiltered,
          ),
        );
      },
      onError: (_) {},
    );

    _syncSub = _vaultRepo.watchSyncProgress().listen(
      (progress) {
        if (!isClosed) {
          emit(state.copyWith(syncProgress: progress));
        }
      },
      onError: (_) {},
    );
  }

  void _onBooksUpdated(List<BookRecord> books) {
    if (isClosed) return;

    final tagSet = <String>{};
    final formatSet = <BookFormat>{};
    final liveIds = <String>{};

    for (final book in books) {
      liveIds.add(book.bookId);
      formatSet.add(book.format);
      for (final tag in book.tags) {
        final trimmed = tag.trim();
        if (trimmed.isNotEmpty) {
          tagSet.add(trimmed);
        }
      }
    }

    final allTags = tagSet.toList(growable: false)
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final availableFormats = formatSet.toList(growable: false)
      ..sort((a, b) => a.label.compareTo(b.label));

    final prunedSelection =
        state.selectedBookIds.where(liveIds.contains).toSet();
    final nextTagFilter =
        state.tagFilter != null && tagSet.contains(state.tagFilter)
            ? state.tagFilter
            : null;
    final nextFormatFilter =
        state.formatFilter != null && formatSet.contains(state.formatFilter)
            ? state.formatFilter
            : null;

    final filtered = _computeFilteredBooks(
      books: books,
      searchMatchedIds: _searchMatchedIds,
      formatFilter: nextFormatFilter,
      statusFilter: state.statusFilter,
      tagFilter: nextTagFilter,
      favoritesOnly: state.favoritesOnly,
      sortField: state.sortField,
      ascending: state.ascending,
    );

    emit(
      state.copyWith(
        isLoading: false,
        books: books,
        filteredBooks: filtered,
        allTags: allTags,
        availableFormats: availableFormats,
        tagFilter: nextTagFilter,
        formatFilter: nextFormatFilter,
        selectedBookIds: prunedSelection,
        coverPaths: Map<String, String?>.unmodifiable(_coverCache),
        error: null,
      ),
    );

    unawaited(_resolveCovers(books));
  }

  Future<void> _resolveCovers(List<BookRecord> books) async {
    final pending = <BookRecord>[];
    final liveIds = <String>{};
    var changed = false;

    for (final book in books) {
      liveIds.add(book.bookId);
      final cachedKey = _coverRelKeys[book.bookId];
      if (!_coverCache.containsKey(book.bookId) ||
          cachedKey != book.coverRelPath) {
        if (book.coverRelPath == null || book.coverRelPath!.isEmpty) {
          _coverCache[book.bookId] = null;
          _coverRelKeys[book.bookId] = book.coverRelPath;
          changed = true;
        } else {
          pending.add(book);
        }
      }
    }

    final staleIds =
        _coverCache.keys.where((id) => !liveIds.contains(id)).toList();
    for (final id in staleIds) {
      _coverCache.remove(id);
      _coverRelKeys.remove(id);
      changed = true;
    }

    if (pending.isNotEmpty) {
      await Future.wait(
        pending.map((book) async {
          try {
            final resolved = await _vaultRepo.resolveCoverPath(book);
            _coverCache[book.bookId] = resolved;
            _coverRelKeys[book.bookId] = book.coverRelPath;
            changed = true;
          } catch (_) {
            _coverCache[book.bookId] = null;
            _coverRelKeys[book.bookId] = book.coverRelPath;
          }
        }),
      );
    }

    if (changed && !isClosed) {
      emit(
        state.copyWith(
          coverPaths: Map<String, String?>.unmodifiable(_coverCache),
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Search & filters
  // ---------------------------------------------------------------------------

  void setSearchQuery(String query) {
    _searchDebounce?.cancel();
    final trimmed = query.trim();

    if (trimmed.isEmpty) {
      _searchGeneration++;
      _searchMatchedIds = null;
      _emitFiltered(searchQuery: '');
      return;
    }

    emit(state.copyWith(searchQuery: query));
    final generation = ++_searchGeneration;

    _searchDebounce = Timer(_searchDebounceDuration, () async {
      try {
        final hits = await _vaultRepo.searchBooks(trimmed);
        if (isClosed || generation != _searchGeneration) return;
        _searchMatchedIds = hits.map((b) => b.bookId).toSet();
        _emitFiltered(searchQuery: query);
      } catch (_) {
        if (isClosed || generation != _searchGeneration) return;
        final lower = trimmed.toLowerCase();
        _searchMatchedIds = state.books
            .where(
              (b) =>
                  b.title.toLowerCase().contains(lower) ||
                  b.author.toLowerCase().contains(lower) ||
                  (b.series?.toLowerCase().contains(lower) ?? false) ||
                  b.tags.any((t) => t.toLowerCase().contains(lower)),
            )
            .map((b) => b.bookId)
            .toSet();
        _emitFiltered(searchQuery: query);
      }
    });
  }

  void setFormatFilter(BookFormat? format) {
    final next = state.formatFilter == format ? null : format;
    _emitFiltered(formatFilter: next);
  }

  void setStatusFilter(ReadingStatus? status) {
    final next = state.statusFilter == status ? null : status;
    _emitFiltered(statusFilter: next);
  }

  void setTagFilter(String? tag) {
    final next = state.tagFilter == tag ? null : tag;
    _emitFiltered(tagFilter: next);
  }

  void toggleFavoritesOnly() {
    _emitFiltered(favoritesOnly: !state.favoritesOnly);
  }

  void clearFilters() {
    _emitFiltered(
      formatFilter: null,
      statusFilter: null,
      tagFilter: null,
      favoritesOnly: false,
    );
  }

  void clearSearchAndFilters() {
    _searchDebounce?.cancel();
    _searchGeneration++;
    _searchMatchedIds = null;
    _emitFiltered(
      searchQuery: '',
      formatFilter: null,
      statusFilter: null,
      tagFilter: null,
      favoritesOnly: false,
    );
  }

  // ---------------------------------------------------------------------------
  // Sort & view preferences (persisted to vault config.json)
  // ---------------------------------------------------------------------------

  void setSortField(LibrarySortField field) {
    final bool nextAscending;
    if (field == state.sortField) {
      nextAscending = !state.ascending;
    } else {
      nextAscending = switch (field) {
        LibrarySortField.title || LibrarySortField.author => true,
        LibrarySortField.lastRead ||
        LibrarySortField.dateAdded ||
        LibrarySortField.progress ||
        LibrarySortField.fileSize ||
        LibrarySortField.rating =>
          false,
      };
    }

    _emitFiltered(sortField: field, ascending: nextAscending);
    unawaited(_persistLibraryPrefs(sortField: field, ascending: nextAscending));
  }

  void setAscending(bool ascending) {
    if (ascending == state.ascending) return;
    _emitFiltered(ascending: ascending);
    unawaited(_persistLibraryPrefs(ascending: ascending));
  }

  void toggleAscending() => setAscending(!state.ascending);

  void setViewMode(LibraryViewMode mode) {
    if (mode == state.viewMode) return;
    emit(state.copyWith(viewMode: mode));
    unawaited(_persistLibraryPrefs(viewMode: mode));
  }

  void cycleViewMode() {
    final next = switch (state.viewMode) {
      LibraryViewMode.grid => LibraryViewMode.compactGrid,
      LibraryViewMode.compactGrid => LibraryViewMode.list,
      LibraryViewMode.list => LibraryViewMode.grid,
    };
    setViewMode(next);
  }

  Future<void> _persistLibraryPrefs({
    LibrarySortField? sortField,
    bool? ascending,
    LibraryViewMode? viewMode,
  }) async {
    final current = _vaultRepo.currentConfig;
    final nextPrefs = current.libraryPrefs.copyWith(
      sortField: sortField ?? state.sortField,
      ascending: ascending ?? state.ascending,
      viewMode: viewMode ?? state.viewMode,
    );
    await _vaultRepo.updateConfig(current.copyWith(libraryPrefs: nextPrefs));
  }

  // ---------------------------------------------------------------------------
  // Refresh & single-book quick actions
  // ---------------------------------------------------------------------------

  Future<void> refresh() async {
    try {
      await _vaultRepo.syncNow();
    } catch (error) {
      if (!isClosed) {
        emit(state.copyWith(error: '$error'));
      }
    }
  }

  Future<void> toggleFavorite(String bookId) async {
    await _vaultRepo.toggleFavorite(bookId);
  }

  Future<void> setBookStatus(String bookId, ReadingStatus status) async {
    await _vaultRepo.setReadingStatus(bookId, status);
  }

  Future<void> moveBookToShelf(
    String bookId,
    String targetShelfRelPath,
  ) async {
    await _vaultRepo.moveBookToShelf(bookId, targetShelfRelPath);
  }

  Future<void> deleteBook(String bookId) async {
    await _vaultRepo.deleteBook(bookId);
  }

  // ---------------------------------------------------------------------------
  // Multi-select & bulk actions
  // ---------------------------------------------------------------------------

  void toggleSelectBook(String bookId) {
    final next = Set<String>.from(state.selectedBookIds);
    if (!next.remove(bookId)) {
      next.add(bookId);
    }
    emit(state.copyWith(selectedBookIds: next));
  }

  void selectAllFiltered() {
    final allIds = state.filteredBooks.map((b) => b.bookId).toSet();
    emit(state.copyWith(selectedBookIds: allIds));
  }

  void clearSelection() {
    if (state.selectedBookIds.isEmpty) return;
    emit(state.copyWith(selectedBookIds: const {}));
  }

  Future<int> bulkSetStatus(ReadingStatus status) async {
    final ids = List<String>.from(state.selectedBookIds);
    for (final id in ids) {
      await _vaultRepo.setReadingStatus(id, status);
    }
    if (!isClosed) clearSelection();
    return ids.length;
  }

  Future<int> bulkAddTag(String rawTag) async {
    final tag = rawTag.trim();
    if (tag.isEmpty) return 0;
    final ids = Set<String>.from(state.selectedBookIds);
    final byId = {for (final b in state.books) b.bookId: b};
    var count = 0;
    for (final id in ids) {
      final book = byId[id];
      if (book == null) continue;
      final lowerExisting = book.tags.map((t) => t.toLowerCase()).toSet();
      if (!lowerExisting.contains(tag.toLowerCase())) {
        await _vaultRepo.updateBookMetadata(
          id,
          tags: [...book.tags, tag],
        );
      }
      count++;
    }
    if (!isClosed) clearSelection();
    return count;
  }

  Future<int> bulkMoveToShelf(String targetShelfRelPath) async {
    final ids = List<String>.from(state.selectedBookIds);
    for (final id in ids) {
      await _vaultRepo.moveBookToShelf(id, targetShelfRelPath);
    }
    if (!isClosed) clearSelection();
    return ids.length;
  }

  Future<int> bulkAddToCollection(String collectionId) async {
    final ids = List<String>.from(state.selectedBookIds);
    CollectionRecord? target;
    for (final col in state.collections) {
      if (col.id == collectionId) {
        target = col;
        break;
      }
    }
    if (target == null) return 0;
    final mergedIds = <String>[
      ...target.bookIds,
      for (final id in ids)
        if (!target.bookIds.contains(id)) id,
    ];
    await _vaultRepo.saveCollection(target.copyWith(bookIds: mergedIds));
    if (!isClosed) clearSelection();
    return ids.length;
  }

  // ---------------------------------------------------------------------------
  // Internal filtering & sorting
  // ---------------------------------------------------------------------------

  static const Object _keep = Object();

  void _emitFiltered({
    String? searchQuery,
    Object? formatFilter = _keep,
    Object? statusFilter = _keep,
    Object? tagFilter = _keep,
    bool? favoritesOnly,
    LibrarySortField? sortField,
    bool? ascending,
  }) {
    final nextFormat = identical(formatFilter, _keep)
        ? state.formatFilter
        : formatFilter as BookFormat?;
    final nextStatus = identical(statusFilter, _keep)
        ? state.statusFilter
        : statusFilter as ReadingStatus?;
    final nextTag =
        identical(tagFilter, _keep) ? state.tagFilter : tagFilter as String?;
    final nextFavorites = favoritesOnly ?? state.favoritesOnly;
    final nextSort = sortField ?? state.sortField;
    final nextAscending = ascending ?? state.ascending;

    final filtered = _computeFilteredBooks(
      books: state.books,
      searchMatchedIds: _searchMatchedIds,
      formatFilter: nextFormat,
      statusFilter: nextStatus,
      tagFilter: nextTag,
      favoritesOnly: nextFavorites,
      sortField: nextSort,
      ascending: nextAscending,
    );

    emit(
      state.copyWith(
        searchQuery: searchQuery ?? state.searchQuery,
        formatFilter: nextFormat,
        statusFilter: nextStatus,
        tagFilter: nextTag,
        favoritesOnly: nextFavorites,
        sortField: nextSort,
        ascending: nextAscending,
        filteredBooks: filtered,
      ),
    );
  }

  static List<BookRecord> _computeFilteredBooks({
    required List<BookRecord> books,
    required Set<String>? searchMatchedIds,
    required BookFormat? formatFilter,
    required ReadingStatus? statusFilter,
    required String? tagFilter,
    required bool favoritesOnly,
    required LibrarySortField sortField,
    required bool ascending,
  }) {
    final result = <BookRecord>[];
    for (final book in books) {
      if (book.isMissing) continue;
      if (searchMatchedIds != null && !searchMatchedIds.contains(book.bookId)) {
        continue;
      }
      if (formatFilter != null && book.format != formatFilter) continue;
      if (statusFilter != null && book.readingStatus != statusFilter) continue;
      if (favoritesOnly && !book.isFavorite) continue;
      if (tagFilter != null && !book.tags.contains(tagFilter)) continue;
      result.add(book);
    }

    int compareTitle(BookRecord a, BookRecord b) =>
        a.title.toLowerCase().compareTo(b.title.toLowerCase());

    result.sort((a, b) {
      final int cmp;
      switch (sortField) {
        case LibrarySortField.lastRead:
          final aTime = a.lastOpenedAt;
          final bTime = b.lastOpenedAt;
          if (aTime == null && bTime == null) {
            cmp = compareTitle(a, b);
          } else if (aTime == null) {
            return 1;
          } else if (bTime == null) {
            return -1;
          } else {
            final diff = aTime.compareTo(bTime);
            cmp = ascending ? diff : -diff;
          }
        case LibrarySortField.dateAdded:
          final diff = a.dateAdded.compareTo(b.dateAdded);
          cmp = ascending ? diff : -diff;
        case LibrarySortField.title:
          final diff = compareTitle(a, b);
          cmp = ascending ? diff : -diff;
        case LibrarySortField.author:
          final aAuthor = a.author.trim().toLowerCase();
          final bAuthor = b.author.trim().toLowerCase();
          if (aAuthor.isEmpty && bAuthor.isNotEmpty) return 1;
          if (bAuthor.isEmpty && aAuthor.isNotEmpty) return -1;
          final diff = aAuthor.compareTo(bAuthor);
          cmp = ascending ? diff : -diff;
        case LibrarySortField.progress:
          final diff = a.progress.compareTo(b.progress);
          cmp = ascending ? diff : -diff;
        case LibrarySortField.fileSize:
          final diff = a.fileSize.compareTo(b.fileSize);
          cmp = ascending ? diff : -diff;
        case LibrarySortField.rating:
          final diff = (a.rating ?? 0).compareTo(b.rating ?? 0);
          cmp = ascending ? diff : -diff;
      }

      if (cmp != 0) return cmp;
      final titleTie = compareTitle(a, b);
      if (titleTie != 0) return titleTie;
      return a.bookId.compareTo(b.bookId);
    });

    return List.unmodifiable(result);
  }

  @override
  Future<void> close() async {
    _searchDebounce?.cancel();
    await _booksSub?.cancel();
    await _continueSub?.cancel();
    await _shelvesSub?.cancel();
    await _collectionsSub?.cancel();
    await _configSub?.cancel();
    await _syncSub?.cancel();
    await super.close();
  }
}
