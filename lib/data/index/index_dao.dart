import 'dart:convert';

import 'package:drift/drift.dart';

import 'index_database.dart';
import 'index_tables.dart';

part 'index_dao.g.dart';

/// A highlight paired with its owning book row from a single SQL join.
class HighlightWithBook {
  const HighlightWithBook({required this.highlight, required this.book});

  final IndexHighlight highlight;
  final IndexBook book;
}

/// A bookmark paired with its owning book row from a single SQL join.
class BookmarkWithBook {
  const BookmarkWithBook({required this.bookmark, required this.book});

  final IndexBookmark bookmark;
  final IndexBook book;
}

/// A reading session paired with its owning book row from a single SQL join.
class SessionWithBook {
  const SessionWithBook({required this.session, required this.book});

  final IndexSession session;
  final IndexBook book;
}

/// Reactive data-access object for the local-only derived vault index.
@DriftAccessor(
  tables: [
    IndexBooks,
    IndexShelves,
    IndexBookmarks,
    IndexHighlights,
    IndexSessions,
    IndexCollections,
  ],
)
class IndexDao extends DatabaseAccessor<IndexDatabase> with _$IndexDaoMixin {
  IndexDao(super.attachedDatabase);

  static const int _ftsDeleteChunkSize = 500;
  static const int _ftsInsertChunkSize = 100;
  static final RegExp _ftsTokenSeparator = RegExp(
    r'[^\p{L}\p{N}_]+',
    unicode: true,
  );

  // ---------------------------------------------------------------------------
  // Books
  // ---------------------------------------------------------------------------

  Stream<List<IndexBook>> watchAllBooks({bool includeMissing = false}) {
    final query = select(indexBooks);
    if (!includeMissing) {
      query.where((t) => t.isMissing.equals(false));
    }
    query.orderBy([(t) => OrderingTerm.asc(t.title.lower())]);
    return query.watch();
  }

  Future<List<IndexBook>> getAllBooks({bool includeMissing = false}) {
    final query = select(indexBooks);
    if (!includeMissing) {
      query.where((t) => t.isMissing.equals(false));
    }
    query.orderBy([(t) => OrderingTerm.asc(t.title.lower())]);
    return query.get();
  }

  Future<IndexBook?> getBookById(String bookId) {
    return (select(indexBooks)..where((t) => t.bookId.equals(bookId)))
        .getSingleOrNull();
  }

  Stream<IndexBook?> watchBookById(String bookId) {
    return (select(indexBooks)..where((t) => t.bookId.equals(bookId)))
        .watchSingleOrNull();
  }

  Future<IndexBook?> getBookByRelativePath(String relPath) {
    return (select(indexBooks)..where((t) => t.relativePath.equals(relPath)))
        .getSingleOrNull();
  }

  Stream<List<IndexBook>> watchContinueReading({int limit = 6}) {
    final query = select(indexBooks)
      ..where(
        (t) =>
            t.isMissing.equals(false) &
            t.lastOpenedMs.isNotNull() &
            t.readingStatus.isNotValue('finished'),
      )
      ..orderBy([
        (t) => OrderingTerm.desc(t.lastOpenedMs),
        (t) => OrderingTerm.desc(t.updatedAtMs),
      ])
      ..limit(limit);
    return query.watch();
  }

  Stream<List<IndexBook>> watchBooksInShelf(
    String shelfRelPath, {
    bool recursive = false,
  }) {
    final normalized = _normalizeShelfRelPath(shelfRelPath);
    final query = select(indexBooks);

    if (recursive) {
      if (normalized.isEmpty) {
        query.where((t) => t.isMissing.equals(false));
      } else {
        final childPattern = '${_escapeLike(normalized)}/%';
        query.where(
          (t) =>
              t.isMissing.equals(false) &
              (t.shelfRelPath.equals(normalized) |
                  t.shelfRelPath.like(childPattern, escapeChar: r'\')),
        );
      }
    } else {
      query.where(
        (t) => t.isMissing.equals(false) & t.shelfRelPath.equals(normalized),
      );
    }

    query.orderBy([(t) => OrderingTerm.asc(t.title.lower())]);
    return query.watch();
  }

  Future<void> upsertBook(IndexBooksCompanion entry) async {
    await transaction(() async {
      await into(indexBooks).insertOnConflictUpdate(entry);
      if (entry.bookId.present) {
        final row = await getBookById(entry.bookId.value);
        if (row != null) {
          await _replaceBookFtsRows([row]);
        }
      }
    });
  }

  Future<void> upsertBooksBatch(List<IndexBooksCompanion> entries) async {
    if (entries.isEmpty) return;
    await transaction(() async {
      await batch((b) {
        b.insertAllOnConflictUpdate(indexBooks, entries);
      });
      final affectedIds = <String>{
        for (final entry in entries)
          if (entry.bookId.present) entry.bookId.value,
      };
      if (affectedIds.isNotEmpty) {
        final rows = await _fetchBooksByIds(affectedIds);
        await _replaceBookFtsRows(rows);
      }
    });
  }

  Future<int> markBooksMissingExcept(Set<String> presentBookIds) {
    if (presentBookIds.isEmpty) {
      return (update(indexBooks)..where((t) => t.isMissing.equals(false)))
          .write(const IndexBooksCompanion(isMissing: Value(true)));
    }
    return (update(indexBooks)..where(
          (t) =>
              t.bookId.isNotIn(presentBookIds) & t.isMissing.equals(false),
        ))
        .write(const IndexBooksCompanion(isMissing: Value(true)));
  }

  Future<int> deleteBook(String bookId) {
    return transaction(() async {
      final deleted = await (delete(indexBooks)
            ..where((t) => t.bookId.equals(bookId)))
          .go();
      await customStatement(
        'DELETE FROM books_fts WHERE book_id = ?;',
        [bookId],
      );
      return deleted;
    });
  }

  Future<int> updateBookReadingSeconds(String bookId, int totalSeconds) {
    return (update(indexBooks)..where((t) => t.bookId.equals(bookId))).write(
      IndexBooksCompanion(totalReadingSeconds: Value(totalSeconds)),
    );
  }

  // ---------------------------------------------------------------------------
  // FTS5 Search
  // ---------------------------------------------------------------------------

  /// Searches indexed non-missing books using FTS5 prefix matching.
  ///
  /// Sanitizes special FTS5 syntax characters and falls back to an escaped
  /// `LIKE` query if the FTS5 engine rejects the expression.
  Future<List<String>> searchBookIdsFts(String rawQuery) async {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return const [];

    final tokens = trimmed
        .split(_ftsTokenSeparator)
        .where((token) => token.isNotEmpty)
        .toList(growable: false);

    if (tokens.isEmpty) {
      return _searchBookIdsLike(trimmed);
    }

    final ftsQuery = tokens.map((token) => '"$token"*').join(' ');
    try {
      final rows = await customSelect(
        'SELECT books_fts.book_id '
        'FROM books_fts '
        'INNER JOIN index_books AS b ON b.book_id = books_fts.book_id '
        'WHERE books_fts MATCH ? AND b.is_missing = 0 '
        'ORDER BY bm25(books_fts);',
        variables: [Variable.withString(ftsQuery)],
        readsFrom: {indexBooks},
      ).get();
      return [for (final row in rows) row.read<String>('book_id')];
    } catch (_) {
      return _searchBookIdsLike(trimmed);
    }
  }

  Future<List<String>> _searchBookIdsLike(String query) async {
    final pattern = '%${_escapeLike(query)}%';
    final patternVar = Variable.withString(pattern);
    final rows = await customSelect(
      'SELECT book_id FROM index_books '
      'WHERE is_missing = 0 AND ('
      r"title LIKE ? ESCAPE '\' OR "
      r"author LIKE ? ESCAPE '\' OR "
      r"COALESCE(series, '') LIKE ? ESCAPE '\' OR "
      r"tags_json LIKE ? ESCAPE '\' OR "
      r"file_name LIKE ? ESCAPE '\'"
      ') '
      'ORDER BY title COLLATE NOCASE ASC;',
      variables: [patternVar, patternVar, patternVar, patternVar, patternVar],
      readsFrom: {indexBooks},
    ).get();
    return [for (final row in rows) row.read<String>('book_id')];
  }

  // ---------------------------------------------------------------------------
  // Shelves
  // ---------------------------------------------------------------------------

  Stream<List<IndexShelf>> watchAllShelves() {
    final query = select(indexShelves)
      ..orderBy([
        (t) => OrderingTerm.asc(t.displayOrder),
        (t) => OrderingTerm.asc(t.name.lower()),
      ]);
    return query.watch();
  }

  Future<void> replaceAllShelves(List<IndexShelvesCompanion> shelves) {
    return transaction(() async {
      await delete(indexShelves).go();
      if (shelves.isEmpty) return;
      await batch((b) {
        b.insertAll(indexShelves, shelves, mode: InsertMode.insertOrReplace);
      });
    });
  }

  Future<void> upsertShelf(IndexShelvesCompanion shelf) {
    return into(indexShelves).insertOnConflictUpdate(shelf);
  }

  Future<int> deleteShelf(String relPath) {
    return (delete(indexShelves)..where((t) => t.relPath.equals(relPath))).go();
  }

  // ---------------------------------------------------------------------------
  // Bookmarks
  // ---------------------------------------------------------------------------

  Stream<List<IndexBookmark>> watchBookmarksForBook(String bookId) {
    final query = select(indexBookmarks)
      ..where((t) => t.bookId.equals(bookId) & t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAtMs)]);
    return query.watch();
  }

  Future<List<IndexBookmark>> getBookmarksForBook(
    String bookId, {
    bool includeDeleted = false,
  }) {
    final query = select(indexBookmarks)..where((t) => t.bookId.equals(bookId));
    if (!includeDeleted) {
      query.where((t) => t.isDeleted.equals(false));
    }
    query.orderBy([(t) => OrderingTerm.desc(t.createdAtMs)]);
    return query.get();
  }

  Stream<List<BookmarkWithBook>> watchAllBookmarksWithBook() {
    final query = select(indexBookmarks).join([
      innerJoin(indexBooks, indexBooks.bookId.equalsExp(indexBookmarks.bookId)),
    ])
      ..where(
        indexBookmarks.isDeleted.equals(false) &
            indexBooks.isMissing.equals(false),
      )
      ..orderBy([OrderingTerm.desc(indexBookmarks.createdAtMs)]);

    return query.watch().map(
      (rows) => [
        for (final row in rows)
          BookmarkWithBook(
            bookmark: row.readTable(indexBookmarks),
            book: row.readTable(indexBooks),
          ),
      ],
    );
  }

  Future<void> upsertBookmark(IndexBookmarksCompanion entry) {
    return into(indexBookmarks).insertOnConflictUpdate(entry);
  }

  Future<void> replaceBookmarksForBook(
    String bookId,
    List<IndexBookmarksCompanion> entries,
  ) {
    return transaction(() async {
      await (delete(indexBookmarks)..where((t) => t.bookId.equals(bookId)))
          .go();
      if (entries.isEmpty) return;
      await batch((b) {
        b.insertAll(indexBookmarks, entries, mode: InsertMode.insertOrReplace);
      });
    });
  }

  // ---------------------------------------------------------------------------
  // Highlights
  // ---------------------------------------------------------------------------

  Stream<List<IndexHighlight>> watchHighlightsForBook(String bookId) {
    final query = select(indexHighlights)
      ..where((t) => t.bookId.equals(bookId) & t.isDeleted.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAtMs)]);
    return query.watch();
  }

  Future<List<IndexHighlight>> getHighlightsForBook(
    String bookId, {
    bool includeDeleted = false,
  }) {
    final query = select(indexHighlights)
      ..where((t) => t.bookId.equals(bookId));
    if (!includeDeleted) {
      query.where((t) => t.isDeleted.equals(false));
    }
    query.orderBy([(t) => OrderingTerm.desc(t.createdAtMs)]);
    return query.get();
  }

  Stream<List<HighlightWithBook>> watchAllHighlightsWithBook({
    String? colorFilter,
    String? query,
  }) {
    Expression<bool> predicate =
        indexHighlights.isDeleted.equals(false) &
        indexBooks.isMissing.equals(false);

    if (colorFilter != null && colorFilter.isNotEmpty) {
      predicate = predicate & indexHighlights.color.equals(colorFilter);
    }

    final trimmed = query?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      final pattern = '%${_escapeLike(trimmed)}%';
      predicate =
          predicate &
          (indexHighlights.selectedText.like(pattern, escapeChar: r'\') |
              indexHighlights.note.like(pattern, escapeChar: r'\') |
              indexHighlights.chapterTitle.like(pattern, escapeChar: r'\') |
              indexBooks.title.like(pattern, escapeChar: r'\') |
              indexBooks.author.like(pattern, escapeChar: r'\'));
    }

    final joined = select(indexHighlights).join([
      innerJoin(
        indexBooks,
        indexBooks.bookId.equalsExp(indexHighlights.bookId),
      ),
    ])
      ..where(predicate)
      ..orderBy([OrderingTerm.desc(indexHighlights.createdAtMs)]);

    return joined.watch().map(
      (rows) => [
        for (final row in rows)
          HighlightWithBook(
            highlight: row.readTable(indexHighlights),
            book: row.readTable(indexBooks),
          ),
      ],
    );
  }

  Future<void> upsertHighlight(IndexHighlightsCompanion entry) {
    return into(indexHighlights).insertOnConflictUpdate(entry);
  }

  Future<void> replaceHighlightsForBook(
    String bookId,
    List<IndexHighlightsCompanion> entries,
  ) {
    return transaction(() async {
      await (delete(indexHighlights)..where((t) => t.bookId.equals(bookId)))
          .go();
      if (entries.isEmpty) return;
      await batch((b) {
        b.insertAll(indexHighlights, entries, mode: InsertMode.insertOrReplace);
      });
    });
  }

  // ---------------------------------------------------------------------------
  // Sessions
  // ---------------------------------------------------------------------------

  Future<int> insertSessionIgnoreDuplicate(IndexSessionsCompanion entry) {
    return into(indexSessions).insert(entry, mode: InsertMode.insertOrIgnore);
  }

  Future<void> insertSessionsBatch(List<IndexSessionsCompanion> entries) {
    if (entries.isEmpty) return Future.value();
    return batch((b) {
      b.insertAll(indexSessions, entries, mode: InsertMode.insertOrIgnore);
    });
  }

  Stream<List<IndexSession>> watchAllSessions() {
    final query = select(indexSessions)
      ..orderBy([(t) => OrderingTerm.desc(t.startedAtMs)]);
    return query.watch();
  }

  Stream<List<SessionWithBook>> watchRecentSessionsWithBook({int limit = 100}) {
    final query = select(indexSessions).join([
      innerJoin(indexBooks, indexBooks.bookId.equalsExp(indexSessions.bookId)),
    ])
      ..orderBy([OrderingTerm.desc(indexSessions.startedAtMs)])
      ..limit(limit);

    return query.watch().map(
      (rows) => [
        for (final row in rows)
          SessionWithBook(
            session: row.readTable(indexSessions),
            book: row.readTable(indexBooks),
          ),
      ],
    );
  }

  Future<int> getTotalReadingSecondsForBook(String bookId) async {
    final totalExpr = indexSessions.durationSeconds.sum();
    final query = selectOnly(indexSessions)
      ..addColumns([totalExpr])
      ..where(indexSessions.bookId.equals(bookId));
    final row = await query.getSingle();
    return row.read(totalExpr) ?? 0;
  }

  Future<int> recomputeAllBookReadingSeconds() {
    return customUpdate(
      'UPDATE index_books '
      'SET total_reading_seconds = COALESCE('
      '  (SELECT SUM(duration_seconds) '
      '   FROM index_sessions '
      '   WHERE index_sessions.book_id = index_books.book_id), '
      '  0'
      ');',
      updates: {indexBooks},
      updateKind: UpdateKind.update,
    );
  }

  // ---------------------------------------------------------------------------
  // Collections
  // ---------------------------------------------------------------------------

  Stream<List<IndexCollection>> watchCollections() {
    final query = select(indexCollections)
      ..where((t) => t.isDeleted.equals(false))
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.name.lower()),
      ]);
    return query.watch();
  }

  Future<void> replaceAllCollections(List<IndexCollectionsCompanion> entries) {
    return transaction(() async {
      await delete(indexCollections).go();
      if (entries.isEmpty) return;
      await batch((b) {
        b.insertAll(
          indexCollections,
          entries,
          mode: InsertMode.insertOrReplace,
        );
      });
    });
  }

  Future<void> upsertCollection(IndexCollectionsCompanion entry) {
    return into(indexCollections).insertOnConflictUpdate(entry);
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  Future<List<IndexBook>> _fetchBooksByIds(Set<String> bookIds) async {
    final idList = bookIds.toList(growable: false);
    final results = <IndexBook>[];
    for (var i = 0; i < idList.length; i += _ftsDeleteChunkSize) {
      final end = (i + _ftsDeleteChunkSize).clamp(0, idList.length);
      final chunk = idList.sublist(i, end);
      final rows = await (select(indexBooks)
            ..where((t) => t.bookId.isIn(chunk)))
          .get();
      results.addAll(rows);
    }
    return results;
  }

  Future<void> _replaceBookFtsRows(List<IndexBook> books) async {
    if (books.isEmpty) return;

    for (var i = 0; i < books.length; i += _ftsDeleteChunkSize) {
      final end = (i + _ftsDeleteChunkSize).clamp(0, books.length);
      final chunk = books.sublist(i, end);
      final placeholders = List.filled(chunk.length, '?').join(', ');
      await customStatement(
        'DELETE FROM books_fts WHERE book_id IN ($placeholders);',
        [for (final book in chunk) book.bookId],
      );
    }

    for (var i = 0; i < books.length; i += _ftsInsertChunkSize) {
      final end = (i + _ftsInsertChunkSize).clamp(0, books.length);
      final chunk = books.sublist(i, end);
      final valueGroups = List.filled(
        chunk.length,
        '(?, ?, ?, ?, ?, ?)',
      ).join(', ');
      final args = <Object?>[
        for (final book in chunk) ...[
          book.bookId,
          book.title,
          book.author,
          book.series ?? '',
          _tagsForFts(book.tagsJson),
          book.fileName,
        ],
      ];
      await customStatement(
        'INSERT INTO books_fts (book_id, title, author, series, tags, file_name) '
        'VALUES $valueGroups;',
        args,
      );
    }
  }

  String _tagsForFts(String tagsJson) {
    if (tagsJson.isEmpty || tagsJson == '[]') return '';
    try {
      final decoded = jsonDecode(tagsJson);
      if (decoded is List) {
        return decoded.map((item) => item.toString()).join(' ');
      }
    } on FormatException {
      // Keep raw string when tagsJson isn't valid JSON.
    }
    return tagsJson;
  }

  String _normalizeShelfRelPath(String raw) {
    var result = raw.trim().replaceAll(r'\', '/');
    while (result.startsWith('/')) {
      result = result.substring(1);
    }
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  String _escapeLike(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }
}
