import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/data/vault/vault_fs.dart';
import 'package:readme/data/vault/vault_handle.dart';
import 'package:readme/data/vault/vault_sync_service.dart';

import 'vault_browser_state.dart';

/// Coordinates real vault folder operations, user collections, tag browsing,
/// and async cover resolution for the Vault Browser screen.
class VaultBrowserCubit extends Cubit<VaultBrowserState> {
  VaultBrowserCubit({
    required VaultRepository vaultRepo,
  })  : _vaultRepo = vaultRepo,
        super(
          VaultBrowserState(
            syncProgress: vaultRepo.currentSyncProgress,
            vaultName: vaultRepo.activeVaultHandle?.displayName ?? 'Vault',
            vaultDescriptor: vaultRepo.activeVaultHandle?.uriOrPath ?? '',
          ),
        ) {
    _subscribe();
  }

  static const Uuid _uuid = Uuid();

  final VaultRepository _vaultRepo;

  StreamSubscription<List<ShelfRecord>>? _shelvesSub;
  StreamSubscription<List<BookRecord>>? _booksSub;
  StreamSubscription<List<CollectionRecord>>? _collectionsSub;
  StreamSubscription<VaultSyncProgress>? _syncSub;
  StreamSubscription<VaultHandle?>? _vaultSub;

  /// Cache keyed by `bookId` paired with the `coverRelPath` used to resolve it
  /// so updated custom covers trigger re-resolution automatically.
  final Map<String, ({String? coverRelPath, String? resolvedPath})>
      _coverCache = {};
  final Set<String> _resolvingCoverKeys = {};

  void _subscribe() {
    _shelvesSub = _vaultRepo.watchShelves().listen(
      (shelves) {
        if (isClosed) return;
        emit(state.copyWith(shelves: shelves, isLoading: false));
      },
      onError: (Object e) {
        if (isClosed) return;
        emit(state.copyWith(error: _formatError(e), isLoading: false));
      },
    );

    _booksSub = _vaultRepo.watchBooks().listen(
      (books) {
        if (isClosed) return;
        emit(state.copyWith(books: books, isLoading: false));
        unawaited(_resolveMissingCovers(books));
      },
      onError: (Object e) {
        if (isClosed) return;
        emit(state.copyWith(error: _formatError(e), isLoading: false));
      },
    );

    _collectionsSub = _vaultRepo.watchCollections().listen(
      (collections) {
        if (isClosed) return;
        final selectedId = state.selectedCollectionId;
        final stillExists = selectedId == null ||
            collections.any((c) => !c.isDeleted && c.id == selectedId);
        emit(
          state.copyWith(
            collections: collections,
            selectedCollectionId: stillExists ? selectedId : null,
            isLoading: false,
          ),
        );
      },
      onError: (Object e) {
        if (isClosed) return;
        emit(state.copyWith(error: _formatError(e), isLoading: false));
      },
    );

    _syncSub = _vaultRepo.watchSyncProgress().listen((progress) {
      if (isClosed) return;
      emit(state.copyWith(syncProgress: progress));
    });

    _vaultSub = _vaultRepo.watchActiveVault().listen((handle) {
      if (isClosed) return;
      _coverCache.clear();
      _resolvingCoverKeys.clear();
      emit(
        state.copyWith(
          vaultName: handle?.displayName ?? 'Vault',
          vaultDescriptor: handle?.uriOrPath ?? '',
          currentFolderRelPath: '',
          coverPaths: const {},
          selectedTag: null,
          selectedCollectionId: null,
          selectedSmartList: null,
        ),
      );
    });
  }

  Future<void> _resolveMissingCovers(List<BookRecord> books) async {
    final updates = <String, String?>{};
    final pending = <BookRecord>[];

    for (final book in books) {
      final rel = book.coverRelPath;
      final cached = _coverCache[book.bookId];
      if (cached != null && cached.coverRelPath == rel) {
        if (!state.coverPaths.containsKey(book.bookId)) {
          updates[book.bookId] = cached.resolvedPath;
        }
        continue;
      }
      if (rel == null || rel.isEmpty) {
        _coverCache[book.bookId] = (coverRelPath: rel, resolvedPath: null);
        updates[book.bookId] = null;
        continue;
      }
      final key = '${book.bookId}::$rel';
      if (_resolvingCoverKeys.add(key)) {
        pending.add(book);
      }
    }

    if (updates.isNotEmpty && !isClosed) {
      emit(state.copyWith(coverPaths: {...state.coverPaths, ...updates}));
    }
    if (pending.isEmpty) return;

    final resolvedUpdates = <String, String?>{};
    for (final book in pending) {
      final rel = book.coverRelPath;
      final key = '${book.bookId}::$rel';
      try {
        final resolved = await _vaultRepo.resolveCoverPath(book);
        _coverCache[book.bookId] = (coverRelPath: rel, resolvedPath: resolved);
        resolvedUpdates[book.bookId] = resolved;
      } catch (_) {
        _coverCache[book.bookId] = (coverRelPath: rel, resolvedPath: null);
        resolvedUpdates[book.bookId] = null;
      } finally {
        _resolvingCoverKeys.remove(key);
      }
    }

    if (resolvedUpdates.isNotEmpty && !isClosed) {
      emit(
        state.copyWith(coverPaths: {...state.coverPaths, ...resolvedUpdates}),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation & selection
  // ---------------------------------------------------------------------------

  void selectSection(VaultBrowserSection section) {
    if (state.section == section) return;
    emit(state.copyWith(section: section, error: null));
  }

  void openFolder(String relPath) {
    try {
      final normalized = normalizeRelPath(relPath);
      emit(state.copyWith(currentFolderRelPath: normalized, error: null));
    } on ArgumentError catch (e) {
      emit(state.copyWith(error: _formatError(e)));
    }
  }

  void navigateUp() {
    if (state.currentFolderRelPath.isEmpty) return;
    try {
      final parent = parentRelPathOf(state.currentFolderRelPath);
      emit(state.copyWith(currentFolderRelPath: parent, error: null));
    } on ArgumentError {
      emit(state.copyWith(currentFolderRelPath: '', error: null));
    }
  }

  void selectTag(String? tag) {
    emit(state.copyWith(selectedTag: tag, error: null));
  }

  void selectCollection(String? collectionId) {
    emit(
      state.copyWith(
        selectedCollectionId: collectionId,
        selectedSmartList: null,
        error: null,
      ),
    );
  }

  void selectSmartList(SmartCollectionKind? kind) {
    emit(
      state.copyWith(
        selectedSmartList: kind,
        selectedCollectionId: null,
        error: null,
      ),
    );
  }

  void clearError() {
    if (state.error == null) return;
    emit(state.copyWith(error: null));
  }

  // ---------------------------------------------------------------------------
  // Sync
  // ---------------------------------------------------------------------------

  Future<bool> syncNow() => _runMutation(() => _vaultRepo.syncNow());

  // ---------------------------------------------------------------------------
  // Real Vault Folder actions
  // ---------------------------------------------------------------------------

  Future<bool> createFolder(String name) async {
    final trimmed = name.trim();
    return _runMutation(
      () => _vaultRepo.createShelf(state.currentFolderRelPath, trimmed),
    );
  }

  Future<bool> renameFolder(String relPath, String newName) async {
    final trimmed = newName.trim();
    final ok = await _runMutation(
      () => _vaultRepo.renameShelf(relPath, trimmed),
    );
    if (ok && !isClosed) {
      final oldRel = normalizeRelPath(relPath);
      final current = state.currentFolderRelPath;
      if (current == oldRel || current.startsWith('$oldRel/')) {
        final newRel = joinRelPath(parentRelPathOf(oldRel), trimmed);
        final nextCurrent = '$newRel${current.substring(oldRel.length)}';
        emit(state.copyWith(currentFolderRelPath: nextCurrent));
      }
    }
    return ok;
  }

  Future<bool> deleteFolder(String relPath) async {
    final ok = await _runMutation(() => _vaultRepo.deleteShelf(relPath));
    if (ok && !isClosed) {
      final deleted = normalizeRelPath(relPath);
      final current = state.currentFolderRelPath;
      if (current == deleted || current.startsWith('$deleted/')) {
        emit(state.copyWith(currentFolderRelPath: parentRelPathOf(deleted)));
      }
    }
    return ok;
  }

  Future<bool> updateFolderAppearance(
    String relPath, {
    String? iconName,
    String? colorHex,
  }) {
    return _runMutation(
      () => _vaultRepo.updateShelfAppearance(
        relPath,
        iconName: iconName,
        colorHex: colorHex,
      ),
    );
  }

  Future<bool> moveBookToFolder(String bookId, String targetFolderRelPath) {
    return _runMutation(
      () => _vaultRepo.moveBookToShelf(bookId, targetFolderRelPath),
    );
  }

  Future<bool> toggleFavorite(String bookId) {
    return _runMutation(() => _vaultRepo.toggleFavorite(bookId));
  }

  // ---------------------------------------------------------------------------
  // Collection actions (.readme/collections.json)
  // ---------------------------------------------------------------------------

  Future<bool> createCollection(String name, {String description = ''}) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      emit(state.copyWith(error: 'Collection name cannot be empty.'));
      return false;
    }
    final nextOrder = state.activeCollections.isEmpty
        ? 0
        : state.activeCollections
                .map((c) => c.sortOrder)
                .reduce((a, b) => a > b ? a : b) +
            1;
    final record = CollectionRecord(
      id: _uuid.v4(),
      name: trimmedName,
      description: description.trim(),
      bookIds: const [],
      sortOrder: nextOrder,
      updatedAt: DateTime.now().toUtc(),
    );
    return _runMutation(() => _vaultRepo.saveCollection(record));
  }

  Future<bool> renameCollection(
    CollectionRecord collection,
    String newName, {
    String? description,
  }) async {
    final trimmedName = newName.trim();
    if (trimmedName.isEmpty) {
      emit(state.copyWith(error: 'Collection name cannot be empty.'));
      return false;
    }
    final updated = collection.copyWith(
      name: trimmedName,
      description: description?.trim() ?? collection.description,
      updatedAt: DateTime.now().toUtc(),
    );
    return _runMutation(() => _vaultRepo.saveCollection(updated));
  }

  Future<bool> deleteCollection(String id) async {
    final ok = await _runMutation(() => _vaultRepo.deleteCollection(id));
    if (ok && !isClosed && state.selectedCollectionId == id) {
      emit(state.copyWith(selectedCollectionId: null));
    }
    return ok;
  }

  Future<bool> addBookToCollection(String collectionId, String bookId) async {
    final collection = _findCollection(collectionId);
    if (collection == null) {
      emit(state.copyWith(error: 'Collection not found.'));
      return false;
    }
    if (collection.bookIds.contains(bookId)) return true;
    final updated = collection.copyWith(
      bookIds: [...collection.bookIds, bookId],
      updatedAt: DateTime.now().toUtc(),
    );
    return _runMutation(() => _vaultRepo.saveCollection(updated));
  }

  Future<bool> removeBookFromCollection(
    String collectionId,
    String bookId,
  ) async {
    final collection = _findCollection(collectionId);
    if (collection == null) {
      emit(state.copyWith(error: 'Collection not found.'));
      return false;
    }
    if (!collection.bookIds.contains(bookId)) return true;
    final updated = collection.copyWith(
      bookIds: collection.bookIds.where((id) => id != bookId).toList(),
      updatedAt: DateTime.now().toUtc(),
    );
    return _runMutation(() => _vaultRepo.saveCollection(updated));
  }

  Future<bool> setCollectionBooks(
    String collectionId,
    List<String> bookIds,
  ) async {
    final collection = _findCollection(collectionId);
    if (collection == null) {
      emit(state.copyWith(error: 'Collection not found.'));
      return false;
    }
    final deduped = <String>[];
    final seen = <String>{};
    for (final id in bookIds) {
      if (seen.add(id)) deduped.add(id);
    }
    final updated = collection.copyWith(
      bookIds: deduped,
      updatedAt: DateTime.now().toUtc(),
    );
    return _runMutation(() => _vaultRepo.saveCollection(updated));
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  CollectionRecord? _findCollection(String id) {
    for (final c in state.activeCollections) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<bool> _runMutation(Future<void> Function() action) async {
    if (!isClosed) {
      emit(state.copyWith(isBusy: true, error: null));
    }
    try {
      await action();
      if (!isClosed) {
        emit(state.copyWith(isBusy: false));
      }
      return true;
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isBusy: false, error: _formatError(e)));
      }
      return false;
    }
  }

  static String _formatError(Object error) {
    if (error is ArgumentError) {
      return error.message?.toString() ?? 'Invalid name or path.';
    }
    if (error is StateError) {
      return error.message;
    }
    final text = error.toString();
    return text.startsWith('Exception: ') ? text.substring(11) : text;
  }

  @override
  Future<void> close() async {
    await _shelvesSub?.cancel();
    await _booksSub?.cancel();
    await _collectionsSub?.cancel();
    await _syncSub?.cancel();
    await _vaultSub?.cancel();
    return super.close();
  }
}
