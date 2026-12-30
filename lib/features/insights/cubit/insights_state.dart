import 'package:equatable/equatable.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/features/insights/utils/reading_analytics.dart';

/// Top-level sections inside the Insights screen.
enum InsightsTab {
  stats,
  annotations,
  history,
}

/// Filter applied to the Notes (Highlights & Bookmarks) tab.
enum AnnotationFilterType {
  all,
  highlights,
  bookmarks,
}

/// Unified highlight or bookmark row paired with its owning book.
class InsightsAnnotationItem extends Equatable {
  const InsightsAnnotationItem.highlight({
    required HighlightRecord this.highlight,
    required this.book,
  }) : bookmark = null;

  const InsightsAnnotationItem.bookmark({
    required BookmarkRecord this.bookmark,
    required this.book,
  }) : highlight = null;

  final HighlightRecord? highlight;
  final BookmarkRecord? bookmark;
  final BookRecord book;

  bool get isHighlight => highlight != null;

  String get id => highlight?.id ?? bookmark!.id;

  BookLocation get location => highlight?.location ?? bookmark!.location;

  String get chapterTitle {
    final h = highlight;
    if (h != null) {
      if (h.chapterTitle.trim().isNotEmpty) return h.chapterTitle.trim();
      return h.location.chapterTitle?.trim() ?? '';
    }
    final b = bookmark!;
    if (b.chapterTitle.trim().isNotEmpty) return b.chapterTitle.trim();
    return b.location.chapterTitle?.trim() ?? '';
  }

  DateTime get createdAt => highlight?.createdAt ?? bookmark!.createdAt;

  @override
  List<Object?> get props => [highlight, bookmark, book];
}

/// Immutable state rendered by [InsightsScreen].
class InsightsState extends Equatable {
  const InsightsState({
    this.activeTab = InsightsTab.stats,
    this.isLoading = true,
    this.error,
    this.stats,
    this.books = const [],
    this.allHighlights = const [],
    this.allBookmarks = const [],
    this.recentSessions = const [],
    this.coverPaths = const {},
    this.searchQuery = '',
    this.colorFilter,
    this.annotationType = AnnotationFilterType.all,
    this.bookIdFilter,
    required this.config,
  });

  final InsightsTab activeTab;
  final bool isLoading;
  final String? error;
  final ReadingStatsSnapshot? stats;
  final List<BookRecord> books;
  final List<({HighlightRecord highlight, BookRecord book})> allHighlights;
  final List<({BookmarkRecord bookmark, BookRecord book})> allBookmarks;
  final List<({ReadingSessionRecord session, BookRecord book})> recentSessions;
  final Map<String, String> coverPaths;
  final String searchQuery;
  final String? colorFilter;
  final AnnotationFilterType annotationType;
  final String? bookIdFilter;
  final GlobalReaderConfig config;

  /// Highlights matching the current search, color, type, and book filters.
  List<({HighlightRecord highlight, BookRecord book})> get filteredHighlights {
    if (annotationType == AnnotationFilterType.bookmarks) return const [];
    final q = searchQuery.trim().toLowerCase();
    final color = colorFilter;
    final bookId = bookIdFilter;

    return allHighlights.where((entry) {
      if (bookId != null && entry.book.bookId != bookId) return false;
      if (color != null && color.isNotEmpty && entry.highlight.color != color) {
        return false;
      }
      if (q.isNotEmpty) {
        final h = entry.highlight;
        final b = entry.book;
        final haystack =
            '${h.selectedText} ${h.note} ${h.chapterTitle} ${b.title} ${b.author}'
                .toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList(growable: false);
  }

  /// Bookmarks matching the current search, type, and book filters.
  List<({BookmarkRecord bookmark, BookRecord book})> get filteredBookmarks {
    if (annotationType == AnnotationFilterType.highlights) return const [];
    if (colorFilter != null && colorFilter!.isNotEmpty) return const [];
    final q = searchQuery.trim().toLowerCase();
    final bookId = bookIdFilter;

    return allBookmarks.where((entry) {
      if (bookId != null && entry.book.bookId != bookId) return false;
      if (q.isNotEmpty) {
        final bm = entry.bookmark;
        final b = entry.book;
        final haystack =
            '${bm.label} ${bm.chapterTitle} ${bm.location.displayLabel} ${b.title} ${b.author}'
                .toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList(growable: false);
  }

  /// Combined filtered highlights and bookmarks sorted newest first.
  List<InsightsAnnotationItem> get filteredAnnotations {
    final items = <InsightsAnnotationItem>[
      for (final h in filteredHighlights)
        InsightsAnnotationItem.highlight(
          highlight: h.highlight,
          book: h.book,
        ),
      for (final bm in filteredBookmarks)
        InsightsAnnotationItem.bookmark(
          bookmark: bm.bookmark,
          book: bm.book,
        ),
    ];
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  int get totalAnnotationCount => allHighlights.length + allBookmarks.length;

  InsightsState copyWith({
    InsightsTab? activeTab,
    bool? isLoading,
    String? error,
    bool clearError = false,
    ReadingStatsSnapshot? stats,
    List<BookRecord>? books,
    List<({HighlightRecord highlight, BookRecord book})>? allHighlights,
    List<({BookmarkRecord bookmark, BookRecord book})>? allBookmarks,
    List<({ReadingSessionRecord session, BookRecord book})>? recentSessions,
    Map<String, String>? coverPaths,
    String? searchQuery,
    String? colorFilter,
    bool clearColorFilter = false,
    AnnotationFilterType? annotationType,
    String? bookIdFilter,
    bool clearBookIdFilter = false,
    GlobalReaderConfig? config,
  }) {
    return InsightsState(
      activeTab: activeTab ?? this.activeTab,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      stats: stats ?? this.stats,
      books: books ?? this.books,
      allHighlights: allHighlights ?? this.allHighlights,
      allBookmarks: allBookmarks ?? this.allBookmarks,
      recentSessions: recentSessions ?? this.recentSessions,
      coverPaths: coverPaths ?? this.coverPaths,
      searchQuery: searchQuery ?? this.searchQuery,
      colorFilter:
          clearColorFilter ? null : (colorFilter ?? this.colorFilter),
      annotationType: annotationType ?? this.annotationType,
      bookIdFilter:
          clearBookIdFilter ? null : (bookIdFilter ?? this.bookIdFilter),
      config: config ?? this.config,
    );
  }

  @override
  List<Object?> get props => [
        activeTab,
        isLoading,
        error,
        stats,
        books,
        allHighlights,
        allBookmarks,
        recentSessions,
        coverPaths,
        searchQuery,
        colorFilter,
        annotationType,
        bookIdFilter,
        config,
      ];
}
