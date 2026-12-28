import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import 'package:readme/core/models/book_format.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reading_status.dart';
import 'package:readme/data/index/index_dao.dart';
import 'package:readme/data/index/index_database.dart';
import 'package:readme/data/vault/io_vault_fs.dart';
import 'package:readme/data/vault/ios_vault_fs.dart';
import 'package:readme/data/vault/saf_vault_fs.dart';
import 'package:readme/data/vault/vault_fs.dart';
import 'package:readme/data/vault/vault_handle.dart';
import 'package:readme/data/vault/vault_schema.dart';
import 'package:readme/data/vault/vault_store.dart';
import 'package:readme/data/vault/vault_sync_service.dart';
import 'package:readme/features/reader/engines/reader_engine.dart';

/// Single cohesive repository coordinating the portable `<Vault>/.readme/`
/// source of truth, platform filesystem backends, incremental sync, and the
/// local derived Drift SQLite index.
class VaultRepository {
  VaultRepository({
    IndexDatabase? database,
    DevicePrefsService? devicePrefs,
    this.enableWatcher = true,
  })  : _db = database ?? IndexDatabase(),
        _devicePrefs = devicePrefs ?? DevicePrefsService() {
    _dao = _db.indexDao;
  }

  final bool enableWatcher;

  static const Uuid _uuid = Uuid();
  static const Duration _watchDebounce = Duration(milliseconds: 800);

  final IndexDatabase _db;
  final DevicePrefsService _devicePrefs;
  late final IndexDao _dao;

  VaultHandle? _activeHandle;
  VaultFileSystem? _fs;
  VaultStore? _store;
  VaultSyncService? _syncService;
  StreamSubscription<VaultFsEvent>? _watchSub;
  StreamSubscription<VaultSyncProgress>? _syncSub;
  Timer? _watchDebounceTimer;
  String? _deviceId;

  GlobalReaderConfig _currentConfig = GlobalReaderConfig.defaults();
  VaultSyncProgress _currentSyncProgress = const VaultSyncProgress();

  final StreamController<VaultHandle?> _activeVaultController =
      StreamController<VaultHandle?>.broadcast();
  final StreamController<GlobalReaderConfig> _configController =
      StreamController<GlobalReaderConfig>.broadcast();
  final StreamController<VaultSyncProgress> _syncProgressController =
      StreamController<VaultSyncProgress>.broadcast();

  DevicePrefsService get devicePrefs => _devicePrefs;
  VaultHandle? get activeVaultHandle => _activeHandle;
  bool get hasActiveVault => _activeHandle != null && _fs != null;
  GlobalReaderConfig get currentConfig => _currentConfig;
  VaultSyncProgress get currentSyncProgress => _currentSyncProgress;
  VaultFileSystem? get activeFileSystem => _fs;
  VaultStore? get activeStore => _store;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Restores the device ID and reopens the last active vault if configured.
  Future<void> initialize() async {
    _deviceId = await _devicePrefs.getOrCreateDeviceId();
    final savedHandle = await _devicePrefs.loadActiveVaultHandle();
    if (savedHandle != null) {
      await openVault(savedHandle, persist: false, clearIndexOnSwitch: false);
    }
  }

  /// Opens a platform-appropriate folder picker and activates the chosen vault.
  Future<VaultHandle?> pickAndOpenVault({bool? preferDirectFs}) async {
    VaultHandle? picked;
    if (Platform.isAndroid) {
      final useDirect =
          preferDirectFs ?? await _devicePrefs.getUseAndroidDirectFs();
      if (useDirect) {
        final granted = await _ensureAndroidDirectFsPermission();
        if (granted) {
          final uri = await FilePicker.pickDirectory();
          if (uri != null && uri.scheme == 'file') {
            final dirPath = uri.toFilePath();
            picked = VaultHandle(
              backend: VaultBackend.io,
              uriOrPath: dirPath,
              displayName: p.basename(dirPath),
            );
          }
        }
      }
      picked ??= await SafVaultFileSystem.pickDirectory();
    } else if (Platform.isIOS) {
      picked = await IosVaultFileSystem.pickDirectory();
    } else {
      final uri = await FilePicker.pickDirectory();
      if (uri != null) {
        final dirPath =
            uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
        picked = VaultHandle(
          backend: VaultBackend.io,
          uriOrPath: dirPath,
          displayName: p.basename(dirPath),
        );
      }
    }

    if (picked == null) return null;
    await openVault(picked);
    return picked;
  }

  /// Opens [handle], wires filesystem watching and sync, and triggers an
  /// immediate incremental sync.
  Future<void> openVault(
    VaultHandle handle, {
    bool persist = true,
    bool clearIndexOnSwitch = true,
  }) async {
    final switchingVault =
        _activeHandle != null && _activeHandle!.uriOrPath != handle.uriOrPath;
    await _detachActiveVault();

    if (switchingVault || (clearIndexOnSwitch && _activeHandle == null)) {
      await _db.clearAllForVaultSwitch();
    }

    final fs = _createFileSystem(handle);
    if (fs is IosVaultFileSystem) {
      await fs.ensureResolved();
    }

    final store = VaultStore(fs: fs);
    final syncService = VaultSyncService(
      fs: fs,
      store: store,
      indexDao: _dao,
      onConfigLoaded: (config) {
        _currentConfig = config;
        if (!_configController.isClosed) {
          _configController.add(config);
        }
      },
    );

    _activeHandle = fs.handle;
    _fs = fs;
    _store = store;
    _syncService = syncService;

    if (!_activeVaultController.isClosed) {
      _activeVaultController.add(_activeHandle);
    }

    if (persist) {
      await _devicePrefs.saveActiveVaultHandle(_activeHandle);
    }

    _syncSub = syncService.progressStream.listen((progress) {
      _currentSyncProgress = progress;
      if (!_syncProgressController.isClosed) {
        _syncProgressController.add(progress);
      }
    });

    if (enableWatcher) {
      _watchSub = fs.watchChanges().listen((_) {
        _watchDebounceTimer?.cancel();
        _watchDebounceTimer = Timer(_watchDebounce, () {
          unawaited(syncNow());
        });
      });
    }

    await syncService.sync();
  }

  /// Triggers an incremental sync from `<Vault>` + `.readme/` into Drift.
  Future<void> syncNow() async {
    final syncService = _syncService;
    if (syncService == null) return;
    await syncService.sync();
  }

  /// Clears the derived SQLite index and rebuilds it cleanly from the vault.
  Future<void> rebuildIndex() async {
    final syncService = _syncService;
    if (syncService == null) return;
    await _db.clearAllForVaultSwitch();
    await syncService.sync(forceRebuild: true);
  }

  /// Detaches and forgets the currently active vault (leaves files untouched).
  Future<void> closeVault() async {
    await _detachActiveVault();
    _activeHandle = null;
    await _devicePrefs.saveActiveVaultHandle(null);
    await _db.clearAllForVaultSwitch();
    if (!_activeVaultController.isClosed) {
      _activeVaultController.add(null);
    }
    _currentSyncProgress = const VaultSyncProgress();
    if (!_syncProgressController.isClosed) {
      _syncProgressController.add(_currentSyncProgress);
    }
  }

  // ---------------------------------------------------------------------------
  // Reactive streams & queries
  // ---------------------------------------------------------------------------

  Stream<VaultHandle?> watchActiveVault() => _activeVaultController.stream;

  Stream<List<BookRecord>> watchBooks() {
    return _dao.watchAllBooks().map(
          (rows) => rows.map(_mapBook).toList(growable: false),
        );
  }

  Stream<List<BookRecord>> watchContinueReading({int limit = 6}) {
    return _dao.watchContinueReading(limit: limit).map(
          (rows) => rows.map(_mapBook).toList(growable: false),
        );
  }

  Stream<BookRecord?> watchBook(String bookId) {
    return _dao.watchBookById(bookId).map(
          (row) => row == null ? null : _mapBook(row),
        );
  }

  Stream<List<ShelfRecord>> watchShelves() {
    return _dao.watchAllShelves().map(
          (rows) => rows.map(_mapShelf).toList(growable: false),
        );
  }

  Stream<List<BookRecord>> watchBooksInShelf(
    String relPath, {
    bool recursive = false,
  }) {
    return _dao.watchBooksInShelf(relPath, recursive: recursive).map(
          (rows) => rows.map(_mapBook).toList(growable: false),
        );
  }

  Stream<List<BookmarkRecord>> watchBookmarks(String bookId) {
    return _dao.watchBookmarksForBook(bookId).map(
          (rows) => rows.map(_mapBookmark).toList(growable: false),
        );
  }

  Stream<List<({BookmarkRecord bookmark, BookRecord book})>>
      watchAllBookmarks() {
    return _dao.watchAllBookmarksWithBook().map(
          (rows) => [
            for (final row in rows)
              (bookmark: _mapBookmark(row.bookmark), book: _mapBook(row.book)),
          ],
        );
  }

  Stream<List<HighlightRecord>> watchHighlights(String bookId) {
    return _dao.watchHighlightsForBook(bookId).map(
          (rows) => rows.map(_mapHighlight).toList(growable: false),
        );
  }

  Stream<List<({HighlightRecord highlight, BookRecord book})>>
      watchAllHighlights({String? color, String? query}) {
    return _dao
        .watchAllHighlightsWithBook(colorFilter: color, query: query)
        .map(
          (rows) => [
            for (final row in rows)
              (
                highlight: _mapHighlight(row.highlight),
                book: _mapBook(row.book),
              ),
          ],
        );
  }

  Stream<List<ReadingSessionRecord>> watchSessions() {
    return _dao.watchAllSessions().map(
          (rows) => rows.map(_mapSession).toList(growable: false),
        );
  }

  Stream<List<({ReadingSessionRecord session, BookRecord book})>>
      watchRecentSessions({int limit = 100}) {
    return _dao.watchRecentSessionsWithBook(limit: limit).map(
          (rows) => [
            for (final row in rows)
              (session: _mapSession(row.session), book: _mapBook(row.book)),
          ],
        );
  }

  Stream<List<CollectionRecord>> watchCollections() {
    return _dao.watchCollections().map(
          (rows) => rows.map(_mapCollection).toList(growable: false),
        );
  }

  Stream<GlobalReaderConfig> watchConfig() => _configController.stream;

  Stream<VaultSyncProgress> watchSyncProgress() =>
      _syncProgressController.stream;

  Future<List<BookRecord>> searchBooks(String query) async {
    final ids = await _dao.searchBookIdsFts(query);
    if (ids.isEmpty) return const [];
    final results = <BookRecord>[];
    for (final id in ids) {
      final row = await _dao.getBookById(id);
      if (row != null && !row.isMissing) {
        results.add(_mapBook(row));
      }
    }
    return results;
  }

  // ---------------------------------------------------------------------------
  // Reader assets & byte sources
  // ---------------------------------------------------------------------------

  /// Opens a byte-range source for any reader engine (direct path on `dart:io`
  /// / iOS bookmark, streamed range reads on Android SAF).
  Future<BookByteSource> openBookByteSource(BookRecord book) async {
    final fs = _requireFs();
    final stat = await fs.stat(book.relativePath);
    final totalLength = stat?.size ?? book.fileSize;
    final localPath = fs.resolveLocalPath(book.relativePath);

    return BookByteSource(
      fileName: book.fileName,
      totalLength: totalLength,
      localFilePath: localPath,
      readRange: (offset, length) async {
        final chunk = await fs.readRange(book.relativePath, offset, length);
        return chunk ?? Uint8List(0);
      },
      readAll: () async {
        final bytes = await fs.readBytes(book.relativePath);
        if (bytes == null) {
          throw StateError('Book file not found: ${book.relativePath}');
        }
        return bytes;
      },
    );
  }

  Future<String?> resolveCoverPath(BookRecord book) async {
    final store = _store;
    if (store == null) return null;
    return store.resolveLocalCoverPath(book.coverRelPath);
  }

  Future<Map<String, String>> listCustomFonts() async {
    final store = _store;
    if (store == null) return const {};
    return store.listCustomFonts();
  }

  Future<Uint8List?> readCustomFontBytes(String fileName) async {
    final store = _store;
    if (store == null) return null;
    return store.readCustomFontBytes(fileName);
  }

  // ---------------------------------------------------------------------------
  // Book mutations (persisted to BOTH .readme/ and IndexDao)
  // ---------------------------------------------------------------------------

  Future<void> updateBookMetadata(
    String bookId, {
    String? title,
    String? author,
    String? series,
    double? seriesIndex,
    String? genre,
    String? description,
    List<String>? tags,
    int? rating,
    ReadingStatus? readingStatus,
    bool? isFavorite,
    bool clearSeries = false,
    bool clearSeriesIndex = false,
    bool clearGenre = false,
    bool clearDescription = false,
    bool clearRating = false,
  }) async {
    final store = _requireStore();
    final row = await _requireBookRow(bookId);
    final sidecar = await _loadOrSeedSidecar(row);
    final now = DateTime.now().toUtc();

    final updated = sidecar.copyWith(
      customTitle: title ?? sidecar.customTitle,
      customAuthor: author ?? sidecar.customAuthor,
      series: clearSeries ? null : (series ?? sidecar.series),
      seriesIndex:
          clearSeriesIndex ? null : (seriesIndex ?? sidecar.seriesIndex),
      genre: clearGenre ? null : (genre ?? sidecar.genre),
      description:
          clearDescription ? null : (description ?? sidecar.description),
      tags: tags ?? sidecar.tags,
      rating: clearRating ? null : (rating ?? sidecar.rating),
      readingStatus: readingStatus ?? sidecar.readingStatus,
      isFavorite: isFavorite ?? sidecar.isFavorite,
      updatedAt: now,
    );

    await store.writeBookSidecar(updated);
    await _dao.upsertBook(
      _indexCompanionFromRowAndSidecar(row: row, sidecar: updated),
    );
  }

  Future<void> setCustomCover(String bookId, Uint8List bytes) async {
    final store = _requireStore();
    final row = await _requireBookRow(bookId);
    final sidecar = await _loadOrSeedSidecar(row);
    final coverRelPath = await store.writeCoverBytes(bookId, bytes);
    final now = DateTime.now().toUtc();

    final updated = sidecar.copyWith(
      customCoverRelPath: coverRelPath,
      updatedAt: now,
    );
    await store.writeBookSidecar(updated);
    await _dao.upsertBook(
      _indexCompanionFromRowAndSidecar(row: row, sidecar: updated),
    );
  }

  Future<void> updateReadingProgress(
    String bookId,
    BookLocation location,
    double progress, {
    int? totalPages,
  }) async {
    final store = _requireStore();
    final row = await _requireBookRow(bookId);
    final sidecar = await _loadOrSeedSidecar(row);
    final now = DateTime.now().toUtc();
    final clamped = progress.clamp(0.0, 1.0);

    final nextStatus = switch (sidecar.readingStatus) {
      ReadingStatus.wantToRead when clamped > 0.005 => ReadingStatus.reading,
      _ when clamped >= 0.995 => ReadingStatus.finished,
      _ => sidecar.readingStatus,
    };

    final updated = sidecar.copyWith(
      location: location,
      progress: clamped,
      totalPages:
          (totalPages != null && totalPages > 0) ? totalPages : sidecar.totalPages,
      readingStatus: nextStatus,
      lastOpenedAt: now,
      updatedAt: now,
    );

    await store.writeBookSidecar(updated);
    await _dao.upsertBook(
      _indexCompanionFromRowAndSidecar(row: row, sidecar: updated),
    );
  }

  Future<void> setReadingStatus(String bookId, ReadingStatus status) async {
    await updateBookMetadata(bookId, readingStatus: status);
  }

  Future<void> toggleFavorite(String bookId) async {
    final row = await _requireBookRow(bookId);
    await updateBookMetadata(bookId, isFavorite: !row.isFavorite);
  }

  Future<BookSettingsOverride> getBookSettingsOverride(String bookId) async {
    final store = _store;
    if (store == null) return const BookSettingsOverride();
    final sidecar = await store.readBookSidecar(bookId);
    return sidecar?.settingsOverride ?? const BookSettingsOverride();
  }

  Future<void> saveBookSettingsOverride(
    String bookId,
    BookSettingsOverride override,
  ) async {
    final store = _requireStore();
    final row = await _requireBookRow(bookId);
    final sidecar = await _loadOrSeedSidecar(row);
    final updated = sidecar.copyWith(
      settingsOverride: override,
      updatedAt: DateTime.now().toUtc(),
    );
    await store.writeBookSidecar(updated);
  }

  Future<PdfCropBox?> getPdfCropBox(String bookId) async {
    final store = _store;
    if (store == null) return null;
    final sidecar = await store.readBookSidecar(bookId);
    return sidecar?.pdfCropBox;
  }

  Future<void> savePdfCropBox(String bookId, PdfCropBox? cropBox) async {
    final store = _requireStore();
    final row = await _requireBookRow(bookId);
    final sidecar = await _loadOrSeedSidecar(row);
    final updated = sidecar.copyWith(
      pdfCropBox: cropBox,
      updatedAt: DateTime.now().toUtc(),
    );
    await store.writeBookSidecar(updated);
  }

  Future<void> moveBookToShelf(String bookId, String targetShelfRelPath) async {
    final fs = _requireFs();
    final store = _requireStore();
    final row = await _requireBookRow(bookId);
    final targetShelf = normalizeRelPath(targetShelfRelPath);
    if (targetShelf.isNotEmpty) {
      await fs.createDir(targetShelf);
    }
    final toRelPath = joinRelPath(targetShelf, row.fileName);
    if (toRelPath == row.relativePath) return;

    await fs.move(row.relativePath, toRelPath);

    final sidecar = await _loadOrSeedSidecar(row);
    final updated = sidecar.copyWith(
      lastKnownRelPath: toRelPath,
      updatedAt: DateTime.now().toUtc(),
    );
    await store.writeBookSidecar(updated);
    await _dao.upsertBook(
      _indexCompanionFromRowAndSidecar(
        row: row,
        sidecar: updated,
        overrideRelPath: toRelPath,
        overrideFileName: row.fileName,
      ),
    );
    unawaited(syncNow());
  }

  Future<void> renameBookFile(String bookId, String newFileName) async {
    final fs = _requireFs();
    final store = _requireStore();
    final row = await _requireBookRow(bookId);

    var targetName = newFileName.trim();
    validateEntryName(targetName);
    final originalExt = p.extension(row.fileName);
    if (p.extension(targetName).isEmpty && originalExt.isNotEmpty) {
      targetName = '$targetName$originalExt';
    }

    final toRelPath = joinRelPath(parentRelPathOf(row.relativePath), targetName);
    if (toRelPath == row.relativePath) return;

    await fs.rename(row.relativePath, targetName);

    final sidecar = await _loadOrSeedSidecar(row);
    final updated = sidecar.copyWith(
      lastKnownRelPath: toRelPath,
      updatedAt: DateTime.now().toUtc(),
    );
    await store.writeBookSidecar(updated);
    await _dao.upsertBook(
      _indexCompanionFromRowAndSidecar(
        row: row,
        sidecar: updated,
        overrideRelPath: toRelPath,
        overrideFileName: targetName,
      ),
    );
  }

  Future<void> deleteBook(String bookId) async {
    final fs = _requireFs();
    final row = await _requireBookRow(bookId);
    await fs.delete(row.relativePath);
    await _dao.deleteBook(bookId);
    unawaited(syncNow());
  }

  // ---------------------------------------------------------------------------
  // Shelves (real vault directories)
  // ---------------------------------------------------------------------------

  Future<void> createShelf(String parentRelPath, String name) async {
    final fs = _requireFs();
    validateEntryName(name);
    final relPath = joinRelPath(parentRelPath, name.trim());
    await fs.createDir(relPath);
    final parent = parentRelPathOf(relPath);
    await _dao.upsertShelf(
      IndexShelvesCompanion.insert(
        relPath: relPath,
        name: name.trim(),
        parentRelPath: Value(parent.isEmpty ? null : parent),
      ),
    );
    unawaited(syncNow());
  }

  Future<void> renameShelf(String relPath, String newName) async {
    final fs = _requireFs();
    final store = _requireStore();
    validateEntryName(newName);
    final oldRel = normalizeRelPath(relPath);
    if (oldRel.isEmpty) {
      throw ArgumentError('Cannot rename the vault root shelf.');
    }
    final newRel = joinRelPath(parentRelPathOf(oldRel), newName.trim());
    if (newRel == oldRel) return;

    await fs.rename(oldRel, newName.trim());

    // Migrate shelf appearance metadata key if present.
    final collectionsFile =
        await store.readCollections() ?? VaultCollectionsFile.empty();
    final updatedMeta = <String, ShelfMeta>{};
    var metaChanged = false;
    for (final entry in collectionsFile.shelfMeta.entries) {
      if (entry.key == oldRel) {
        updatedMeta[newRel] = entry.value;
        metaChanged = true;
      } else if (entry.key.startsWith('$oldRel/')) {
        updatedMeta['$newRel${entry.key.substring(oldRel.length)}'] =
            entry.value;
        metaChanged = true;
      } else {
        updatedMeta[entry.key] = entry.value;
      }
    }
    if (metaChanged) {
      await store.writeCollections(
        collectionsFile.copyWith(
          shelfMeta: updatedMeta,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
    }

    // Update affected book sidecar lastKnownRelPath values eagerly.
    final allBooks = await _dao.getAllBooks(includeMissing: true);
    for (final book in allBooks) {
      if (book.shelfRelPath == oldRel ||
          book.shelfRelPath.startsWith('$oldRel/')) {
        final nextRel =
            '$newRel${book.relativePath.substring(oldRel.length)}';
        final sidecar = await store.readBookSidecar(book.bookId);
        if (sidecar != null) {
          await store.writeBookSidecar(
            sidecar.copyWith(
              lastKnownRelPath: nextRel,
              updatedAt: DateTime.now().toUtc(),
            ),
          );
        }
      }
    }

    await syncNow();
  }

  Future<void> deleteShelf(String relPath) async {
    final fs = _requireFs();
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) {
      throw ArgumentError('Cannot delete the vault root shelf.');
    }
    await fs.delete(normalized);
    await _dao.deleteShelf(normalized);
    await syncNow();
  }

  Future<void> updateShelfAppearance(
    String relPath, {
    String? iconName,
    String? colorHex,
  }) async {
    final store = _requireStore();
    final normalized = normalizeRelPath(relPath);
    final file = await store.readCollections() ?? VaultCollectionsFile.empty();
    final existing = file.shelfMeta[normalized] ?? const ShelfMeta();
    final nextMeta = existing.copyWith(
      iconName: iconName,
      colorHex: colorHex,
    );
    final updatedMap = Map<String, ShelfMeta>.from(file.shelfMeta)
      ..[normalized] = nextMeta;

    await store.writeCollections(
      file.copyWith(
        shelfMeta: updatedMap,
        updatedAt: DateTime.now().toUtc(),
      ),
    );

    final existingShelves = await _dao.watchAllShelves().first;
    IndexShelf? existingShelf;
    for (final s in existingShelves) {
      if (s.relPath == normalized) {
        existingShelf = s;
        break;
      }
    }

    await _dao.upsertShelf(
      IndexShelvesCompanion.insert(
        relPath: normalized,
        name: existingShelf?.name ?? baseNameOf(normalized),
        parentRelPath: Value(
          parentRelPathOf(normalized).isEmpty
              ? null
              : parentRelPathOf(normalized),
        ),
        bookCount: Value(existingShelf?.bookCount ?? 0),
        displayOrder: Value(nextMeta.displayOrder),
        iconName: Value(nextMeta.iconName),
        colorHex: Value(nextMeta.colorHex),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Bookmarks, Highlights & Sessions
  // ---------------------------------------------------------------------------

  Future<void> saveBookmark(BookmarkRecord bookmark) async {
    final store = _requireStore();
    final row = await _requireBookRow(bookmark.bookId);
    final sidecar = await _loadOrSeedSidecar(row);
    final now = DateTime.now().toUtc();
    final normalized = bookmark.copyWith(updatedAt: now, isDeleted: false);

    final nextBookmarks = <BookmarkRecord>[
      for (final existing in sidecar.bookmarks)
        if (existing.id != normalized.id) existing,
      normalized,
    ];
    final updated = sidecar.copyWith(bookmarks: nextBookmarks, updatedAt: now);

    await store.writeBookSidecar(updated);
    await _dao.upsertBookmark(
      IndexBookmarksCompanion.insert(
        id: normalized.id,
        bookId: normalized.bookId,
        locationJson: jsonEncode(normalized.location.toJson()),
        chapterTitle: Value(normalized.chapterTitle),
        label: Value(normalized.label),
        createdAtMs: normalized.createdAt.toUtc().millisecondsSinceEpoch,
        updatedAtMs: normalized.updatedAt.toUtc().millisecondsSinceEpoch,
        isDeleted: const Value(false),
      ),
    );
  }

  Future<void> deleteBookmark(String bookId, String id) async {
    final store = _requireStore();
    final row = await _requireBookRow(bookId);
    final sidecar = await _loadOrSeedSidecar(row);
    final now = DateTime.now().toUtc();

    BookmarkRecord? tombstone;
    final nextBookmarks = <BookmarkRecord>[];
    for (final existing in sidecar.bookmarks) {
      if (existing.id == id) {
        tombstone = existing.copyWith(updatedAt: now, isDeleted: true);
        nextBookmarks.add(tombstone);
      } else {
        nextBookmarks.add(existing);
      }
    }
    if (tombstone == null) return;

    await store.writeBookSidecar(
      sidecar.copyWith(bookmarks: nextBookmarks, updatedAt: now),
    );
    await _dao.upsertBookmark(
      IndexBookmarksCompanion.insert(
        id: tombstone.id,
        bookId: tombstone.bookId,
        locationJson: jsonEncode(tombstone.location.toJson()),
        chapterTitle: Value(tombstone.chapterTitle),
        label: Value(tombstone.label),
        createdAtMs: tombstone.createdAt.toUtc().millisecondsSinceEpoch,
        updatedAtMs: now.millisecondsSinceEpoch,
        isDeleted: const Value(true),
      ),
    );
  }

  Future<void> saveHighlight(HighlightRecord highlight) async {
    final store = _requireStore();
    final row = await _requireBookRow(highlight.bookId);
    final sidecar = await _loadOrSeedSidecar(row);
    final now = DateTime.now().toUtc();
    final normalized = highlight.copyWith(updatedAt: now, isDeleted: false);

    final nextHighlights = <HighlightRecord>[
      for (final existing in sidecar.highlights)
        if (existing.id != normalized.id) existing,
      normalized,
    ];
    final updated = sidecar.copyWith(
      highlights: nextHighlights,
      updatedAt: now,
    );

    await store.writeBookSidecar(updated);
    await _dao.upsertHighlight(
      IndexHighlightsCompanion.insert(
        id: normalized.id,
        bookId: normalized.bookId,
        locationJson: jsonEncode(normalized.location.toJson()),
        chapterTitle: Value(normalized.chapterTitle),
        selectedText: normalized.selectedText,
        note: Value(normalized.note),
        color: Value(normalized.color),
        createdAtMs: normalized.createdAt.toUtc().millisecondsSinceEpoch,
        updatedAtMs: normalized.updatedAt.toUtc().millisecondsSinceEpoch,
        isDeleted: const Value(false),
      ),
    );
  }

  Future<void> deleteHighlight(String bookId, String id) async {
    final store = _requireStore();
    final row = await _requireBookRow(bookId);
    final sidecar = await _loadOrSeedSidecar(row);
    final now = DateTime.now().toUtc();

    HighlightRecord? tombstone;
    final nextHighlights = <HighlightRecord>[];
    for (final existing in sidecar.highlights) {
      if (existing.id == id) {
        tombstone = existing.copyWith(updatedAt: now, isDeleted: true);
        nextHighlights.add(tombstone);
      } else {
        nextHighlights.add(existing);
      }
    }
    if (tombstone == null) return;

    await store.writeBookSidecar(
      sidecar.copyWith(highlights: nextHighlights, updatedAt: now),
    );
    await _dao.upsertHighlight(
      IndexHighlightsCompanion.insert(
        id: tombstone.id,
        bookId: tombstone.bookId,
        locationJson: jsonEncode(tombstone.location.toJson()),
        chapterTitle: Value(tombstone.chapterTitle),
        selectedText: tombstone.selectedText,
        note: Value(tombstone.note),
        color: Value(tombstone.color),
        createdAtMs: tombstone.createdAt.toUtc().millisecondsSinceEpoch,
        updatedAtMs: now.millisecondsSinceEpoch,
        isDeleted: const Value(true),
      ),
    );
  }

  Future<ReadingSessionRecord> recordSession({
    required String bookId,
    required DateTime startedAt,
    required DateTime endedAt,
    required int durationSeconds,
    required int pagesDelta,
    required double progressDelta,
  }) async {
    final store = _requireStore();
    final deviceId = _deviceId ??= await _devicePrefs.getOrCreateDeviceId();
    final session = ReadingSessionRecord(
      id: _uuid.v4(),
      bookId: bookId,
      deviceId: deviceId,
      startedAt: startedAt.toUtc(),
      endedAt: endedAt.toUtc(),
      durationSeconds: durationSeconds < 0 ? 0 : durationSeconds,
      pagesDelta: pagesDelta < 0 ? 0 : pagesDelta,
      progressDelta: progressDelta,
    );

    await store.appendSession(deviceId, session);
    await _dao.insertSessionIgnoreDuplicate(
      IndexSessionsCompanion.insert(
        id: session.id,
        bookId: session.bookId,
        deviceId: session.deviceId,
        startedAtMs: session.startedAt.millisecondsSinceEpoch,
        endedAtMs: session.endedAt.millisecondsSinceEpoch,
        durationSeconds: session.durationSeconds,
        pagesDelta: Value(session.pagesDelta),
        progressDelta: Value(session.progressDelta),
      ),
    );
    final totalSeconds = await _dao.getTotalReadingSecondsForBook(bookId);
    await _dao.updateBookReadingSeconds(bookId, totalSeconds);
    return session;
  }

  // ---------------------------------------------------------------------------
  // Collections & Config
  // ---------------------------------------------------------------------------

  Future<void> saveCollection(CollectionRecord collection) async {
    final store = _requireStore();
    final file = await store.readCollections() ?? VaultCollectionsFile.empty();
    final now = DateTime.now().toUtc();
    final normalized = collection.copyWith(updatedAt: now, isDeleted: false);

    final nextCollections = <CollectionRecord>[
      for (final existing in file.collections)
        if (existing.id != normalized.id) existing,
      normalized,
    ];
    await store.writeCollections(
      file.copyWith(collections: nextCollections, updatedAt: now),
    );

    await _dao.upsertCollection(
      IndexCollectionsCompanion.insert(
        id: normalized.id,
        name: normalized.name,
        description: Value(normalized.description),
        bookIdsJson: Value(jsonEncode(normalized.bookIds)),
        sortOrder: Value(normalized.sortOrder),
        updatedAtMs: normalized.updatedAt.millisecondsSinceEpoch,
        isDeleted: const Value(false),
      ),
    );
  }

  Future<void> deleteCollection(String id) async {
    final store = _requireStore();
    final file = await store.readCollections() ?? VaultCollectionsFile.empty();
    final now = DateTime.now().toUtc();

    CollectionRecord? tombstone;
    final nextCollections = <CollectionRecord>[];
    for (final existing in file.collections) {
      if (existing.id == id) {
        tombstone = existing.copyWith(updatedAt: now, isDeleted: true);
        nextCollections.add(tombstone);
      } else {
        nextCollections.add(existing);
      }
    }
    if (tombstone == null) return;

    await store.writeCollections(
      file.copyWith(collections: nextCollections, updatedAt: now),
    );
    await _dao.upsertCollection(
      IndexCollectionsCompanion.insert(
        id: tombstone.id,
        name: tombstone.name,
        description: Value(tombstone.description),
        bookIdsJson: Value(jsonEncode(tombstone.bookIds)),
        sortOrder: Value(tombstone.sortOrder),
        updatedAtMs: now.millisecondsSinceEpoch,
        isDeleted: const Value(true),
      ),
    );
  }

  Future<void> updateConfig(GlobalReaderConfig config) async {
    final updated = config.copyWith(updatedAt: DateTime.now().toUtc());
    _currentConfig = updated;
    if (!_configController.isClosed) {
      _configController.add(updated);
    }
    final store = _store;
    if (store != null) {
      await store.writeConfig(updated);
    }
  }

  Future<void> dispose() async {
    await _detachActiveVault();
    await _activeVaultController.close();
    await _configController.close();
    await _syncProgressController.close();
    await _db.close();
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  VaultFileSystem _createFileSystem(VaultHandle handle) {
    return switch (handle.backend) {
      VaultBackend.io => IoVaultFileSystem(handle: handle),
      VaultBackend.saf => SafVaultFileSystem(handle: handle),
      VaultBackend.iosBookmark => IosVaultFileSystem(
          handle: handle,
          onHandleRefreshed: (refreshed) async {
            _activeHandle = refreshed;
            await _devicePrefs.saveActiveVaultHandle(refreshed);
            if (!_activeVaultController.isClosed) {
              _activeVaultController.add(refreshed);
            }
          },
        ),
    };
  }

  Future<void> _detachActiveVault() async {
    _watchDebounceTimer?.cancel();
    _watchDebounceTimer = null;
    await _watchSub?.cancel();
    _watchSub = null;
    await _syncSub?.cancel();
    _syncSub = null;
    await _syncService?.dispose();
    _syncService = null;
    _store = null;
    await _fs?.dispose();
    _fs = null;
  }

  Future<bool> _ensureAndroidDirectFsPermission() async {
    final status = await Permission.manageExternalStorage.status;
    if (status.isGranted) return true;
    final requested = await Permission.manageExternalStorage.request();
    return requested.isGranted;
  }

  VaultFileSystem _requireFs() {
    final fs = _fs;
    if (fs == null) {
      throw StateError('No vault is currently open.');
    }
    return fs;
  }

  VaultStore _requireStore() {
    final store = _store;
    if (store == null) {
      throw StateError('No vault is currently open.');
    }
    return store;
  }

  Future<IndexBook> _requireBookRow(String bookId) async {
    final row = await _dao.getBookById(bookId);
    if (row == null) {
      throw StateError('Book not found in index: $bookId');
    }
    return row;
  }

  Future<VaultBookSidecar> _loadOrSeedSidecar(IndexBook row) async {
    final existing = await _store?.readBookSidecar(row.bookId);
    if (existing != null) return existing;

    final existingBookmarks =
        await _dao.getBookmarksForBook(row.bookId, includeDeleted: true);
    final existingHighlights =
        await _dao.getHighlightsForBook(row.bookId, includeDeleted: true);

    return VaultBookSidecar(
      bookId: row.bookId,
      lastKnownRelPath: row.relativePath,
      customTitle: row.title,
      customAuthor: row.author,
      series: row.series,
      seriesIndex: row.seriesIndex,
      genre: row.genre,
      description: row.description,
      tags: _decodeTags(row.tagsJson),
      rating: row.rating,
      readingStatus: ReadingStatus.fromKey(row.readingStatus),
      isFavorite: row.isFavorite,
      progress: row.progress,
      location: _decodeLocation(row.locationJson),
      totalPages: row.totalPages,
      customCoverRelPath: row.coverRelPath,
      bookmarks: existingBookmarks.map(_mapBookmark).toList(growable: false),
      highlights: existingHighlights.map(_mapHighlight).toList(growable: false),
      dateAdded:
          DateTime.fromMillisecondsSinceEpoch(row.dateAddedMs, isUtc: true),
      lastOpenedAt: row.lastOpenedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.lastOpenedMs!, isUtc: true),
      updatedAt:
          DateTime.fromMillisecondsSinceEpoch(row.updatedAtMs, isUtc: true),
    );
  }

  IndexBooksCompanion _indexCompanionFromRowAndSidecar({
    required IndexBook row,
    required VaultBookSidecar sidecar,
    String? overrideRelPath,
    String? overrideFileName,
  }) {
    final relPath = overrideRelPath ?? row.relativePath;
    final fileName = overrideFileName ?? row.fileName;
    final shelfRel = parentRelPathOf(relPath);
    return IndexBooksCompanion.insert(
      bookId: row.bookId,
      relativePath: relPath,
      shelfRelPath: Value(shelfRel),
      fileName: fileName,
      format: row.format,
      fileSize: Value(row.fileSize),
      mtimeMs: Value(row.mtimeMs),
      title: (sidecar.customTitle?.trim().isNotEmpty ?? false)
          ? sidecar.customTitle!.trim()
          : row.title,
      author: Value(sidecar.customAuthor ?? row.author),
      series: Value(sidecar.series),
      seriesIndex: Value(sidecar.seriesIndex),
      genre: Value(sidecar.genre),
      description: Value(sidecar.description),
      tagsJson: Value(jsonEncode(sidecar.tags)),
      rating: Value(sidecar.rating),
      readingStatus: Value(sidecar.readingStatus.key),
      isFavorite: Value(sidecar.isFavorite),
      progress: Value(sidecar.progress.clamp(0.0, 1.0)),
      locationJson: Value(jsonEncode(sidecar.location.toJson())),
      totalPages: Value(sidecar.totalPages),
      coverRelPath: Value(sidecar.customCoverRelPath ?? row.coverRelPath),
      totalReadingSeconds: Value(row.totalReadingSeconds),
      dateAddedMs: sidecar.dateAdded.toUtc().millisecondsSinceEpoch,
      lastOpenedMs: Value(sidecar.lastOpenedAt?.toUtc().millisecondsSinceEpoch),
      updatedAtMs: sidecar.updatedAt.toUtc().millisecondsSinceEpoch,
      isMissing: Value(row.isMissing),
    );
  }

  // ---------------------------------------------------------------------------
  // Drift -> Domain mappers
  // ---------------------------------------------------------------------------

  BookRecord _mapBook(IndexBook row) {
    final format = BookFormat.values.firstWhere(
      (f) => f.name == row.format,
      orElse: () => BookFormat.fromExtension(row.format),
    );
    return BookRecord(
      bookId: row.bookId,
      relativePath: row.relativePath,
      shelfRelPath: row.shelfRelPath,
      fileName: row.fileName,
      format: format,
      fileSize: row.fileSize,
      mtimeMs: row.mtimeMs,
      title: row.title,
      author: row.author,
      series: row.series,
      seriesIndex: row.seriesIndex,
      genre: row.genre,
      description: row.description,
      tags: _decodeTags(row.tagsJson),
      rating: row.rating,
      readingStatus: ReadingStatus.fromKey(row.readingStatus),
      isFavorite: row.isFavorite,
      progress: row.progress,
      location: _decodeLocation(row.locationJson),
      totalPages: row.totalPages,
      coverRelPath: row.coverRelPath,
      totalReadingSeconds: row.totalReadingSeconds,
      dateAdded:
          DateTime.fromMillisecondsSinceEpoch(row.dateAddedMs, isUtc: true),
      lastOpenedAt: row.lastOpenedMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.lastOpenedMs!, isUtc: true),
      updatedAt:
          DateTime.fromMillisecondsSinceEpoch(row.updatedAtMs, isUtc: true),
      isMissing: row.isMissing,
    );
  }

  ShelfRecord _mapShelf(IndexShelf row) {
    return ShelfRecord(
      relPath: row.relPath,
      name: row.name,
      parentRelPath: row.parentRelPath,
      bookCount: row.bookCount,
      displayOrder: row.displayOrder,
      iconName: row.iconName,
      colorHex: row.colorHex,
    );
  }

  BookmarkRecord _mapBookmark(IndexBookmark row) {
    return BookmarkRecord(
      id: row.id,
      bookId: row.bookId,
      location: _decodeLocation(row.locationJson),
      chapterTitle: row.chapterTitle,
      label: row.label,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(row.createdAtMs, isUtc: true),
      updatedAt:
          DateTime.fromMillisecondsSinceEpoch(row.updatedAtMs, isUtc: true),
      isDeleted: row.isDeleted,
    );
  }

  HighlightRecord _mapHighlight(IndexHighlight row) {
    return HighlightRecord(
      id: row.id,
      bookId: row.bookId,
      location: _decodeLocation(row.locationJson),
      chapterTitle: row.chapterTitle,
      selectedText: row.selectedText,
      note: row.note,
      color: row.color,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(row.createdAtMs, isUtc: true),
      updatedAt:
          DateTime.fromMillisecondsSinceEpoch(row.updatedAtMs, isUtc: true),
      isDeleted: row.isDeleted,
    );
  }

  ReadingSessionRecord _mapSession(IndexSession row) {
    return ReadingSessionRecord(
      id: row.id,
      bookId: row.bookId,
      deviceId: row.deviceId,
      startedAt:
          DateTime.fromMillisecondsSinceEpoch(row.startedAtMs, isUtc: true),
      endedAt: DateTime.fromMillisecondsSinceEpoch(row.endedAtMs, isUtc: true),
      durationSeconds: row.durationSeconds,
      pagesDelta: row.pagesDelta,
      progressDelta: row.progressDelta,
    );
  }

  CollectionRecord _mapCollection(IndexCollection row) {
    return CollectionRecord(
      id: row.id,
      name: row.name,
      description: row.description,
      bookIds: _decodeTags(row.bookIdsJson),
      sortOrder: row.sortOrder,
      updatedAt:
          DateTime.fromMillisecondsSinceEpoch(row.updatedAtMs, isUtc: true),
      isDeleted: row.isDeleted,
    );
  }

  static List<String> _decodeTags(String raw) {
    if (raw.isEmpty || raw == '[]') return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return List.unmodifiable(decoded.whereType<String>());
      }
    } on FormatException {
      // Ignore malformed JSON list.
    }
    return const [];
  }

  static BookLocation _decodeLocation(String raw) {
    if (raw.isEmpty || raw == '{}') return const BookLocation();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return BookLocation.fromJson(Map<String, dynamic>.from(decoded));
      }
    } on FormatException {
      // Ignore malformed location JSON.
    }
    return const BookLocation();
  }
}
