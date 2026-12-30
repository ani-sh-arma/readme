import 'package:equatable/equatable.dart';

import 'package:readme/core/models/book_format.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reading_status.dart';
import 'package:readme/data/vault/vault_sync_service.dart';

const Object _unset = Object();

/// Immutable state snapshot powering the main Library screen.
class LibraryState extends Equatable {
  const LibraryState({
    this.isLoading = true,
    this.books = const [],
    this.filteredBooks = const [],
    this.continueReading = const [],
    this.allTags = const [],
    this.availableFormats = const [],
    this.shelves = const [],
    this.collections = const [],
    this.coverPaths = const {},
    this.searchQuery = '',
    this.formatFilter,
    this.statusFilter,
    this.tagFilter,
    this.favoritesOnly = false,
    this.sortField = LibrarySortField.lastRead,
    this.ascending = false,
    this.viewMode = LibraryViewMode.grid,
    this.selectedBookIds = const {},
    this.syncProgress = const VaultSyncProgress(),
    this.readingSpeedWpm = 220,
    this.error,
  });

  final bool isLoading;
  final List<BookRecord> books;

  /// Precomputed filtered and sorted books ready for direct sliver rendering.
  final List<BookRecord> filteredBooks;
  final List<BookRecord> continueReading;
  final List<String> allTags;
  final List<BookFormat> availableFormats;
  final List<ShelfRecord> shelves;
  final List<CollectionRecord> collections;

  /// Pre-resolved local filesystem paths for book covers keyed by `bookId`.
  final Map<String, String?> coverPaths;
  final String searchQuery;
  final BookFormat? formatFilter;
  final ReadingStatus? statusFilter;
  final String? tagFilter;
  final bool favoritesOnly;
  final LibrarySortField sortField;
  final bool ascending;
  final LibraryViewMode viewMode;
  final Set<String> selectedBookIds;
  final VaultSyncProgress syncProgress;
  final int readingSpeedWpm;
  final String? error;

  /// Whether any facet filter (format, status, tag, favorites) is active.
  bool get hasActiveFilters =>
      formatFilter != null ||
      statusFilter != null ||
      tagFilter != null ||
      favoritesOnly;

  /// Whether multi-select mode is currently active.
  bool get isSelectionMode => selectedBookIds.isNotEmpty;

  LibraryState copyWith({
    bool? isLoading,
    List<BookRecord>? books,
    List<BookRecord>? filteredBooks,
    List<BookRecord>? continueReading,
    List<String>? allTags,
    List<BookFormat>? availableFormats,
    List<ShelfRecord>? shelves,
    List<CollectionRecord>? collections,
    Map<String, String?>? coverPaths,
    String? searchQuery,
    Object? formatFilter = _unset,
    Object? statusFilter = _unset,
    Object? tagFilter = _unset,
    bool? favoritesOnly,
    LibrarySortField? sortField,
    bool? ascending,
    LibraryViewMode? viewMode,
    Set<String>? selectedBookIds,
    VaultSyncProgress? syncProgress,
    int? readingSpeedWpm,
    Object? error = _unset,
  }) {
    return LibraryState(
      isLoading: isLoading ?? this.isLoading,
      books: books ?? this.books,
      filteredBooks: filteredBooks ?? this.filteredBooks,
      continueReading: continueReading ?? this.continueReading,
      allTags: allTags ?? this.allTags,
      availableFormats: availableFormats ?? this.availableFormats,
      shelves: shelves ?? this.shelves,
      collections: collections ?? this.collections,
      coverPaths: coverPaths ?? this.coverPaths,
      searchQuery: searchQuery ?? this.searchQuery,
      formatFilter: identical(formatFilter, _unset)
          ? this.formatFilter
          : formatFilter as BookFormat?,
      statusFilter: identical(statusFilter, _unset)
          ? this.statusFilter
          : statusFilter as ReadingStatus?,
      tagFilter:
          identical(tagFilter, _unset) ? this.tagFilter : tagFilter as String?,
      favoritesOnly: favoritesOnly ?? this.favoritesOnly,
      sortField: sortField ?? this.sortField,
      ascending: ascending ?? this.ascending,
      viewMode: viewMode ?? this.viewMode,
      selectedBookIds: selectedBookIds ?? this.selectedBookIds,
      syncProgress: syncProgress ?? this.syncProgress,
      readingSpeedWpm: readingSpeedWpm ?? this.readingSpeedWpm,
      error: identical(error, _unset) ? this.error : error as String?,
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        books,
        filteredBooks,
        continueReading,
        allTags,
        availableFormats,
        shelves,
        collections,
        coverPaths,
        searchQuery,
        formatFilter,
        statusFilter,
        tagFilter,
        favoritesOnly,
        sortField,
        ascending,
        viewMode,
        selectedBookIds,
        syncProgress,
        readingSpeedWpm,
        error,
      ];
}
