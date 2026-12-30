import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:equatable/equatable.dart';

import 'package:readme/core/models/book_format.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/utils/book_hasher.dart';
import 'package:readme/data/index/index_dao.dart';
import 'package:readme/data/index/index_database.dart';

import 'metadata_extractor.dart';
import 'vault_fs.dart';
import 'vault_schema.dart';
import 'vault_store.dart';

/// Live progress snapshot emitted while scanning and reconciling a vault.
class VaultSyncProgress extends Equatable {
  const VaultSyncProgress({
    this.isScanning = false,
    this.scannedCount = 0,
    this.totalCount = 0,
    this.currentFile,
    this.isOffline = false,
    this.error,
  });

  final bool isScanning;
  final int scannedCount;
  final int totalCount;
  final String? currentFile;
  final bool isOffline;
  final String? error;

  double? get fraction =>
      totalCount > 0 ? (scannedCount / totalCount).clamp(0.0, 1.0) : null;

  @override
  List<Object?> get props => [
        isScanning,
        scannedCount,
        totalCount,
        currentFile,
        isOffline,
        error,
      ];
}

/// Incremental, non-destructive synchronizer between `<Vault>` + `.readme/`
/// and the local derived Drift SQLite index.
class VaultSyncService {
  VaultSyncService({
    required this.fs,
    required this.store,
    required this.indexDao,
    this.onConfigLoaded,
  });

  /// Maximum file size read into memory for SAF metadata/cover extraction.
  static const int _maxSafExtractBytes = 64 * 1024 * 1024;

  final VaultFileSystem fs;
  final VaultStore store;
  final IndexDao indexDao;
  final void Function(GlobalReaderConfig config)? onConfigLoaded;

  final StreamController<VaultSyncProgress> _progressController =
      StreamController<VaultSyncProgress>.broadcast();

  VaultSyncProgress _currentProgress = const VaultSyncProgress();
  bool _isRunning = false;
  bool _rerunRequested = false;
  bool _rerunForceRebuild = false;
  bool _disposed = false;

  Stream<VaultSyncProgress> get progressStream => _progressController.stream;
  VaultSyncProgress get currentProgress => _currentProgress;

  void _emit(VaultSyncProgress next) {
    _currentProgress = next;
    if (!_disposed && !_progressController.isClosed) {
      _progressController.add(next);
    }
  }

  /// Runs an incremental (or full when [forceRebuild] is `true`) vault sync.
  ///
  /// Overlapping calls coalesce into a single follow-up pass. If the vault is
  /// currently unavailable/offline, no rows or sidecars are deleted.
  Future<void> sync({bool forceRebuild = false}) async {
    if (_disposed) return;
    if (_isRunning) {
      _rerunRequested = true;
      _rerunForceRebuild = _rerunForceRebuild || forceRebuild;
      return;
    }

    _isRunning = true;
    var activeForce = forceRebuild;
    try {
      do {
        _rerunRequested = false;
        _rerunForceRebuild = false;
        await _runSingleSync(forceRebuild: activeForce);
        activeForce = _rerunForceRebuild;
      } while (_rerunRequested && !_disposed);
    } finally {
      _isRunning = false;
    }
  }

  Future<void> _runSingleSync({required bool forceRebuild}) async {
    _emit(const VaultSyncProgress(isScanning: true));

    try {
      final available = await fs.isAvailable();
      if (!available) {
        _emit(const VaultSyncProgress(isScanning: false, isOffline: true));
        return;
      }

      await store.ensureInitialized();

      // Reconcile config.json.
      final config = await store.readConfig();
      if (config != null) {
        onConfigLoaded?.call(config);
      }

      // Reconcile collections.json and shelf appearance metadata.
      final collectionsFile = await store.readCollections();
      final shelfMeta = collectionsFile?.shelfMeta ?? const <String, ShelfMeta>{};
      if (collectionsFile != null) {
        await indexDao.replaceAllCollections([
          for (final col in collectionsFile.collections)
            IndexCollectionsCompanion.insert(
              id: col.id,
              name: col.name,
              description: Value(col.description),
              bookIdsJson: Value(jsonEncode(col.bookIds)),
              sortOrder: Value(col.sortOrder),
              updatedAtMs: col.updatedAt.toUtc().millisecondsSinceEpoch,
              isDeleted: Value(col.isDeleted),
            ),
        ]);
      }

      // List vault entries once, skipping hidden files/dirs (including .readme).
      final allEntries = await fs.listEntries(relPath: '', recursive: true);
      final dirEntries = <VaultEntry>[];
      final bookEntries = <VaultEntry>[];

      for (final entry in allEntries) {
        if (_hasHiddenSegment(entry.relPath)) continue;
        if (entry.isDir) {
          dirEntries.add(entry);
        } else if (BookFormat.fromPath(entry.name).isSupported) {
          bookEntries.add(entry);
        }
      }

      final existingCovers = await store.listExistingCoverRelPaths();
      final existingBooksByPath = <String, IndexBook>{};
      final existingBooksById = <String, IndexBook>{};
      if (!forceRebuild) {
        for (final row in await indexDao.getAllBooks(includeMissing: true)) {
          existingBooksByPath[row.relativePath] = row;
          existingBooksById[row.bookId] = row;
        }
      }

      final totalBooks = bookEntries.length;
      final presentBookIds = <String>{};
      final booksToUpsert = <IndexBooksCompanion>[];
      final conflictingPathIdsToDelete = <String>{};
      final bookmarksByBook = <String, List<IndexBookmarksCompanion>>{};
      final highlightsByBook = <String, List<IndexHighlightsCompanion>>{};

      for (var i = 0; i < totalBooks; i++) {
        if (_disposed) return;
        final entry = bookEntries[i];
        _emit(
          VaultSyncProgress(
            isScanning: true,
            scannedCount: i,
            totalCount: totalBooks,
            currentFile: entry.name,
          ),
        );

        final format = BookFormat.fromPath(entry.name);
        final shelfRel = parentRelPathOf(entry.relPath);
        final cachedByPath = existingBooksByPath[entry.relPath];
        final isUnchanged = !forceRebuild &&
            cachedByPath != null &&
            cachedByPath.fileSize == entry.size &&
            cachedByPath.mtimeMs == entry.mtimeMs &&
            !cachedByPath.isMissing;

        // Fast path: reuse cached bookId without re-hashing unchanged files.
        if (isUnchanged) {
          final bookId = cachedByPath.bookId;
          final sidecar = await store.readBookSidecar(bookId);
          presentBookIds.add(bookId);

          if (sidecar != null &&
              sidecar.updatedAt.toUtc().millisecondsSinceEpoch >
                  cachedByPath.updatedAtMs) {
            final coverRelPath = _resolveBestCoverRelPath(
              bookId: bookId,
              sidecar: sidecar,
              existingCovers: existingCovers,
              fallback: cachedByPath.coverRelPath,
            );
            booksToUpsert.add(
              _companionFromSidecarAndEntry(
                bookId: bookId,
                entry: entry,
                format: format,
                shelfRel: shelfRel,
                sidecar: sidecar,
                extracted: null,
                coverRelPath: coverRelPath,
                fallbackTitle: cachedByPath.title,
                fallbackAuthor: cachedByPath.author,
                fallbackTotalPages: cachedByPath.totalPages,
              ),
            );
            bookmarksByBook[bookId] = _bookmarkCompanions(sidecar.bookmarks);
            highlightsByBook[bookId] = _highlightCompanions(sidecar.highlights);
          }
          continue;
        }

        // Compute content-addressed partial SHA-256 bookId.
        final bookId = await _computeEntryBookId(entry);
        if (bookId == null) continue;
        presentBookIds.add(bookId);

        if (cachedByPath != null && cachedByPath.bookId != bookId) {
          conflictingPathIdsToDelete.add(cachedByPath.bookId);
        }

        final sidecar = await store.readBookSidecar(bookId);
        final existingById = existingBooksById[bookId];
        final expectedCoverRel = '$kVaultCoversDir/$bookId.png';
        final hasCover = (sidecar?.customCoverRelPath != null &&
                existingCovers.contains(sidecar!.customCoverRelPath)) ||
            existingCovers.contains(expectedCoverRel);

        ExtractedBookMeta? extracted;
        if (!hasCover || (sidecar == null && existingById == null)) {
          extracted = await _extractForEntry(entry, format);
        }

        String? coverRelPath = _resolveBestCoverRelPath(
          bookId: bookId,
          sidecar: sidecar,
          existingCovers: existingCovers,
          fallback: existingById?.coverRelPath,
        );
        if (extracted?.coverBytes != null && extracted!.coverBytes!.isNotEmpty) {
          coverRelPath = await store.writeCoverBytes(bookId, extracted.coverBytes!);
          existingCovers.add(coverRelPath);
        }

        final fallbackParsed = parseFileNameMeta(entry.name);
        if (sidecar != null) {
          booksToUpsert.add(
            _companionFromSidecarAndEntry(
              bookId: bookId,
              entry: entry,
              format: format,
              shelfRel: shelfRel,
              sidecar: sidecar,
              extracted: extracted,
              coverRelPath: coverRelPath,
              fallbackTitle: existingById?.title ?? fallbackParsed.title,
              fallbackAuthor: existingById?.author ?? fallbackParsed.author,
              fallbackTotalPages: existingById?.totalPages ?? 0,
            ),
          );
          bookmarksByBook[bookId] = _bookmarkCompanions(sidecar.bookmarks);
          highlightsByBook[bookId] = _highlightCompanions(sidecar.highlights);
        } else {
          final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
          final title =
              extracted?.title ?? existingById?.title ?? fallbackParsed.title;
          final author =
              extracted?.author ?? existingById?.author ?? fallbackParsed.author;
          booksToUpsert.add(
            IndexBooksCompanion.insert(
              bookId: bookId,
              relativePath: entry.relPath,
              shelfRelPath: Value(shelfRel),
              fileName: entry.name,
              format: format.name,
              fileSize: Value(entry.size),
              mtimeMs: Value(entry.mtimeMs),
              title: title.isNotEmpty ? title : fallbackParsed.title,
              author: Value(author),
              series: Value(extracted?.series ?? existingById?.series),
              seriesIndex:
                  Value(extracted?.seriesIndex ?? existingById?.seriesIndex),
              genre: Value(extracted?.genre ?? existingById?.genre),
              description:
                  Value(extracted?.description ?? existingById?.description),
              tagsJson: Value(existingById?.tagsJson ?? '[]'),
              rating: Value(existingById?.rating),
              readingStatus: Value(
                existingById?.readingStatus ?? 'want_to_read',
              ),
              isFavorite: Value(existingById?.isFavorite ?? false),
              progress: Value(existingById?.progress ?? 0.0),
              locationJson: Value(existingById?.locationJson ?? '{}'),
              totalPages: Value(
                (extracted?.totalPages ?? 0) > 0
                    ? extracted!.totalPages
                    : (existingById?.totalPages ?? 0),
              ),
              coverRelPath: Value(coverRelPath),
              dateAddedMs: existingById?.dateAddedMs ?? nowMs,
              lastOpenedMs: Value(existingById?.lastOpenedMs),
              updatedAtMs: existingById?.updatedAtMs ?? nowMs,
              isMissing: const Value(false),
            ),
          );
        }
      }

      // Resolve any stale relativePath unique conflicts before batch upsert.
      for (final staleId in conflictingPathIdsToDelete) {
        if (!presentBookIds.contains(staleId)) {
          await indexDao.deleteBook(staleId);
        }
      }

      // Upsert books first so bookmark/highlight/session FK constraints hold.
      if (booksToUpsert.isNotEmpty) {
        await indexDao.upsertBooksBatch(booksToUpsert);
      }

      for (final entry in bookmarksByBook.entries) {
        await indexDao.replaceBookmarksForBook(entry.key, entry.value);
      }
      for (final entry in highlightsByBook.entries) {
        await indexDao.replaceHighlightsForBook(entry.key, entry.value);
      }

      // Mark disappeared books missing without deleting their .readme sidecars.
      await indexDao.markBooksMissingExcept(presentBookIds);

      // Rebuild folder-backed shelves with recursive book counts.
      await _rebuildShelves(dirEntries, bookEntries, shelfMeta);

      // Reconcile append-only session logs (filtering to indexed bookIds for FK safety).
      final allIndexedBookIds = {
        for (final row in await indexDao.getAllBooks(includeMissing: true))
          row.bookId,
      };
      final sessions = await store.readAllSessions();
      if (sessions.isNotEmpty) {
        await indexDao.insertSessionsBatch([
          for (final s in sessions)
            if (allIndexedBookIds.contains(s.bookId))
              IndexSessionsCompanion.insert(
                id: s.id,
                bookId: s.bookId,
                deviceId: s.deviceId,
                startedAtMs: s.startedAt.toUtc().millisecondsSinceEpoch,
                endedAtMs: s.endedAt.toUtc().millisecondsSinceEpoch,
                durationSeconds: s.durationSeconds,
                pagesDelta: Value(s.pagesDelta),
                progressDelta: Value(s.progressDelta),
              ),
        ]);
      }
      await indexDao.recomputeAllBookReadingSeconds();

      _emit(
        VaultSyncProgress(
          isScanning: false,
          scannedCount: totalBooks,
          totalCount: totalBooks,
        ),
      );
    } catch (error) {
      _emit(
        VaultSyncProgress(
          isScanning: false,
          error: error.toString(),
        ),
      );
    }
  }

  Future<String?> _computeEntryBookId(VaultEntry entry) async {
    final headLen =
        entry.size < kPartialHashWindowBytes ? entry.size : kPartialHashWindowBytes;
    final tailOffset = entry.size > kPartialHashWindowBytes
        ? entry.size - kPartialHashWindowBytes
        : 0;
    final tailLen = entry.size - tailOffset;

    final head = headLen > 0
        ? await fs.readRange(entry.relPath, 0, headLen)
        : Uint8List(0);
    if (head == null) return null;

    final tail = tailOffset == 0
        ? head
        : await fs.readRange(entry.relPath, tailOffset, tailLen);
    if (tail == null) return null;

    return computeBookId(
      fileSize: entry.size,
      headBytes: head,
      tailBytes: tail,
    );
  }

  Future<ExtractedBookMeta?> _extractForEntry(
    VaultEntry entry,
    BookFormat format,
  ) async {
    final localPath = fs.resolveLocalPath(entry.relPath);
    if (localPath != null) {
      return extractBookMetadata(
        format: format,
        fileName: entry.name,
        bytes: null,
        localPath: localPath,
      );
    }

    if (entry.size > _maxSafExtractBytes) {
      final fallback = parseFileNameMeta(entry.name);
      return ExtractedBookMeta(title: fallback.title, author: fallback.author);
    }

    final bytes = await fs.readBytes(entry.relPath);
    if (bytes == null || bytes.isEmpty) return null;
    return extractBookMetadata(
      format: format,
      fileName: entry.name,
      bytes: bytes,
      localPath: null,
    );
  }

  Future<void> _rebuildShelves(
    List<VaultEntry> dirEntries,
    List<VaultEntry> bookEntries,
    Map<String, ShelfMeta> shelfMeta,
  ) async {
    final directCounts = <String, int>{};
    for (final book in bookEntries) {
      var dir = parentRelPathOf(book.relPath);
      while (dir.isNotEmpty) {
        directCounts[dir] = (directCounts[dir] ?? 0) + 1;
        dir = parentRelPathOf(dir);
      }
    }

    final sortedDirs = [...dirEntries]
      ..sort((a, b) => naturalCompare(a.relPath, b.relPath));

    final companions = <IndexShelvesCompanion>[];
    for (var i = 0; i < sortedDirs.length; i++) {
      final dir = sortedDirs[i];
      final parent = parentRelPathOf(dir.relPath);
      final meta = shelfMeta[dir.relPath];
      companions.add(
        IndexShelvesCompanion.insert(
          relPath: dir.relPath,
          name: dir.name,
          parentRelPath: Value(parent.isEmpty ? null : parent),
          bookCount: Value(directCounts[dir.relPath] ?? 0),
          displayOrder: Value(meta?.displayOrder ?? i),
          iconName: Value(meta?.iconName),
          colorHex: Value(meta?.colorHex),
        ),
      );
    }

    await indexDao.replaceAllShelves(companions);
  }

  String? _resolveBestCoverRelPath({
    required String bookId,
    required VaultBookSidecar? sidecar,
    required Set<String> existingCovers,
    required String? fallback,
  }) {
    final custom = sidecar?.customCoverRelPath;
    if (custom != null && existingCovers.contains(custom)) return custom;
    final defaultCover = '$kVaultCoversDir/$bookId.png';
    if (existingCovers.contains(defaultCover)) return defaultCover;
    if (fallback != null && existingCovers.contains(fallback)) return fallback;
    return null;
  }

  IndexBooksCompanion _companionFromSidecarAndEntry({
    required String bookId,
    required VaultEntry entry,
    required BookFormat format,
    required String shelfRel,
    required VaultBookSidecar sidecar,
    required ExtractedBookMeta? extracted,
    required String? coverRelPath,
    required String fallbackTitle,
    required String fallbackAuthor,
    required int fallbackTotalPages,
  }) {
    final title = (sidecar.customTitle?.trim().isNotEmpty ?? false)
        ? sidecar.customTitle!.trim()
        : (extracted?.title.trim().isNotEmpty ?? false)
            ? extracted!.title.trim()
            : fallbackTitle;
    final author = (sidecar.customAuthor?.trim().isNotEmpty ?? false)
        ? sidecar.customAuthor!.trim()
        : (extracted?.author.trim().isNotEmpty ?? false)
            ? extracted!.author.trim()
            : fallbackAuthor;
    final totalPages = sidecar.totalPages > 0
        ? sidecar.totalPages
        : ((extracted?.totalPages ?? 0) > 0
            ? extracted!.totalPages
            : fallbackTotalPages);

    return IndexBooksCompanion.insert(
      bookId: bookId,
      relativePath: entry.relPath,
      shelfRelPath: Value(shelfRel),
      fileName: entry.name,
      format: format.name,
      fileSize: Value(entry.size),
      mtimeMs: Value(entry.mtimeMs),
      title: title.isNotEmpty ? title : entry.name,
      author: Value(author),
      series: Value(sidecar.series ?? extracted?.series),
      seriesIndex: Value(sidecar.seriesIndex ?? extracted?.seriesIndex),
      genre: Value(sidecar.genre ?? extracted?.genre),
      description: Value(sidecar.description ?? extracted?.description),
      tagsJson: Value(jsonEncode(sidecar.tags)),
      rating: Value(sidecar.rating),
      readingStatus: Value(sidecar.readingStatus.key),
      isFavorite: Value(sidecar.isFavorite),
      progress: Value(sidecar.progress.clamp(0.0, 1.0)),
      locationJson: Value(jsonEncode(sidecar.location.toJson())),
      totalPages: Value(totalPages),
      coverRelPath: Value(coverRelPath),
      dateAddedMs: sidecar.dateAdded.toUtc().millisecondsSinceEpoch,
      lastOpenedMs: Value(sidecar.lastOpenedAt?.toUtc().millisecondsSinceEpoch),
      updatedAtMs: sidecar.updatedAt.toUtc().millisecondsSinceEpoch,
      isMissing: const Value(false),
    );
  }

  List<IndexBookmarksCompanion> _bookmarkCompanions(
    List<BookmarkRecord> records,
  ) {
    return [
      for (final b in records)
        IndexBookmarksCompanion.insert(
          id: b.id,
          bookId: b.bookId,
          locationJson: jsonEncode(b.location.toJson()),
          chapterTitle: Value(b.chapterTitle),
          label: Value(b.label),
          createdAtMs: b.createdAt.toUtc().millisecondsSinceEpoch,
          updatedAtMs: b.updatedAt.toUtc().millisecondsSinceEpoch,
          isDeleted: Value(b.isDeleted),
        ),
    ];
  }

  List<IndexHighlightsCompanion> _highlightCompanions(
    List<HighlightRecord> records,
  ) {
    return [
      for (final h in records)
        IndexHighlightsCompanion.insert(
          id: h.id,
          bookId: h.bookId,
          locationJson: jsonEncode(h.location.toJson()),
          chapterTitle: Value(h.chapterTitle),
          selectedText: h.selectedText,
          note: Value(h.note),
          color: Value(h.color),
          createdAtMs: h.createdAt.toUtc().millisecondsSinceEpoch,
          updatedAtMs: h.updatedAt.toUtc().millisecondsSinceEpoch,
          isDeleted: Value(h.isDeleted),
        ),
    ];
  }

  static bool _hasHiddenSegment(String relPath) {
    for (final segment in relPath.split('/')) {
      if (segment.startsWith('.')) return true;
    }
    return false;
  }

  Future<void> dispose() async {
    _disposed = true;
    await _progressController.close();
  }
}
