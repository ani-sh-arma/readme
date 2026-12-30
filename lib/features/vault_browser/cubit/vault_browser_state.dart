import 'package:equatable/equatable.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reading_status.dart';
import 'package:readme/data/vault/vault_fs.dart';
import 'package:readme/data/vault/vault_sync_service.dart';

/// Top-level sections inside the Vault Browser.
enum VaultBrowserSection {
  folders,
  collections,
  tags,
}

/// Built-in smart lists shown above custom collections.
enum SmartCollectionKind {
  favourites,
  readingNow,
  wantToRead,
  finished;

  String get label => switch (this) {
        SmartCollectionKind.favourites => 'Favourites',
        SmartCollectionKind.readingNow => 'Reading Now',
        SmartCollectionKind.wantToRead => 'Want to Read',
        SmartCollectionKind.finished => 'Finished',
      };

  String get subtitle => switch (this) {
        SmartCollectionKind.favourites => 'Starred books in your vault',
        SmartCollectionKind.readingNow => 'In progress right now',
        SmartCollectionKind.wantToRead => 'Saved for later',
        SmartCollectionKind.finished => 'Completed reads',
      };
}

const Object _unset = Object();

String _safeNormalize(String raw) {
  try {
    return normalizeRelPath(raw);
  } on ArgumentError {
    return '';
  }
}

String _safeParent(String relPath) {
  try {
    return parentRelPathOf(relPath);
  } on ArgumentError {
    return '';
  }
}

/// Immutable state snapshot for the Vault Browser feature.
class VaultBrowserState extends Equatable {
  const VaultBrowserState({
    this.section = VaultBrowserSection.folders,
    this.currentFolderRelPath = '',
    this.shelves = const [],
    this.books = const [],
    this.collections = const [],
    this.coverPaths = const {},
    this.selectedTag,
    this.selectedCollectionId,
    this.selectedSmartList,
    this.syncProgress = const VaultSyncProgress(),
    this.vaultName = 'Vault',
    this.vaultDescriptor = '',
    this.isLoading = true,
    this.isBusy = false,
    this.error,
  });

  final VaultBrowserSection section;

  /// POSIX relative path of the currently opened folder (`''` = vault root).
  final String currentFolderRelPath;
  final List<ShelfRecord> shelves;
  final List<BookRecord> books;
  final List<CollectionRecord> collections;

  /// Resolved local filesystem cover paths keyed by `bookId`.
  final Map<String, String?> coverPaths;
  final String? selectedTag;
  final String? selectedCollectionId;
  final SmartCollectionKind? selectedSmartList;
  final VaultSyncProgress syncProgress;
  final String vaultName;
  final String vaultDescriptor;
  final bool isLoading;
  final bool isBusy;
  final String? error;

  /// Active (non-missing) books in the vault.
  List<BookRecord> get activeBooks =>
      books.where((b) => !b.isMissing).toList(growable: false);

  /// Direct child shelves of [currentFolderRelPath], sorted by display order
  /// then case-insensitive name.
  List<ShelfRecord> get childShelves {
    final current = _safeNormalize(currentFolderRelPath);
    final result = <ShelfRecord>[];
    for (final shelf in shelves) {
      final rel = _safeNormalize(shelf.relPath);
      if (rel.isEmpty) continue;
      final parentRaw = shelf.parentRelPath;
      final parent = (parentRaw != null && parentRaw.trim().isNotEmpty)
          ? _safeNormalize(parentRaw)
          : _safeParent(rel);
      if (parent == current) {
        result.add(shelf);
      }
    }
    result.sort((a, b) {
      final orderCmp = a.displayOrder.compareTo(b.displayOrder);
      if (orderCmp != 0) return orderCmp;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return result;
  }

  /// Books stored directly inside [currentFolderRelPath].
  List<BookRecord> get booksInCurrentFolder {
    final current = _safeNormalize(currentFolderRelPath);
    final result = books
        .where((b) => !b.isMissing && _safeNormalize(b.shelfRelPath) == current)
        .toList();
    result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return result;
  }

  /// Breadcrumb trail from vault root down to [currentFolderRelPath].
  List<({String label, String relPath})> get breadcrumbs {
    final rootLabel = vaultName.trim().isEmpty ? 'Vault' : vaultName.trim();
    final crumbs = <({String label, String relPath})>[
      (label: rootLabel, relPath: ''),
    ];
    final current = _safeNormalize(currentFolderRelPath);
    if (current.isEmpty) return crumbs;

    final segments = current.split('/');
    var running = '';
    for (final segment in segments) {
      running = running.isEmpty ? segment : '$running/$segment';
      crumbs.add((label: segment, relPath: running));
    }
    return crumbs;
  }

  /// Case-insensitively grouped tag counts, sorted descending by count then name.
  Map<String, int> get tagCounts {
    final displayByKey = <String, String>{};
    final countByKey = <String, int>{};

    for (final book in books) {
      if (book.isMissing) continue;
      final seenInBook = <String>{};
      for (final rawTag in book.tags) {
        final trimmed = rawTag.trim();
        if (trimmed.isEmpty) continue;
        final key = trimmed.toLowerCase();
        if (!seenInBook.add(key)) continue;
        displayByKey.putIfAbsent(key, () => trimmed);
        countByKey[key] = (countByKey[key] ?? 0) + 1;
      }
    }

    final keys = countByKey.keys.toList()
      ..sort((a, b) {
        final countCmp = countByKey[b]!.compareTo(countByKey[a]!);
        if (countCmp != 0) return countCmp;
        return displayByKey[a]!
            .toLowerCase()
            .compareTo(displayByKey[b]!.toLowerCase());
      });

    return {
      for (final key in keys) displayByKey[key]!: countByKey[key]!,
    };
  }

  /// Books matching [selectedTag] (case-insensitive), sorted by title.
  List<BookRecord> get booksForSelectedTag {
    final tag = selectedTag?.trim();
    if (tag == null || tag.isEmpty) return const [];
    final key = tag.toLowerCase();
    final result = books
        .where(
          (b) =>
              !b.isMissing &&
              b.tags.any((t) => t.trim().toLowerCase() == key),
        )
        .toList();
    result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    return result;
  }

  /// Non-deleted user collections ordered by `sortOrder` then name.
  List<CollectionRecord> get activeCollections {
    final result = collections.where((c) => !c.isDeleted).toList()
      ..sort((a, b) {
        final orderCmp = a.sortOrder.compareTo(b.sortOrder);
        if (orderCmp != 0) return orderCmp;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return result;
  }

  /// Currently opened custom collection, if any.
  CollectionRecord? get selectedCollection {
    final id = selectedCollectionId;
    if (id == null) return null;
    for (final c in activeCollections) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Books belonging to [selectedCollection], preserving collection order.
  List<BookRecord> get booksForSelectedCollection {
    final collection = selectedCollection;
    if (collection == null) return const [];
    return booksForCollection(collection);
  }

  /// Books belonging to [collection], preserving the order of `bookIds`.
  List<BookRecord> booksForCollection(CollectionRecord collection) {
    final byId = <String, BookRecord>{
      for (final b in books)
        if (!b.isMissing) b.bookId: b,
    };
    final result = <BookRecord>[];
    final seen = <String>{};
    for (final id in collection.bookIds) {
      if (!seen.add(id)) continue;
      final book = byId[id];
      if (book != null) result.add(book);
    }
    return result;
  }

  /// Books matching a built-in [SmartCollectionKind].
  List<BookRecord> booksForSmartList(SmartCollectionKind kind) {
    final result = books.where((b) {
      if (b.isMissing) return false;
      return switch (kind) {
        SmartCollectionKind.favourites => b.isFavorite,
        SmartCollectionKind.readingNow =>
          b.readingStatus == ReadingStatus.reading,
        SmartCollectionKind.wantToRead =>
          b.readingStatus == ReadingStatus.wantToRead,
        SmartCollectionKind.finished =>
          b.readingStatus == ReadingStatus.finished,
      };
    }).toList();

    result.sort((a, b) {
      if (kind == SmartCollectionKind.readingNow) {
        final aTime = a.lastOpenedAt?.millisecondsSinceEpoch ?? 0;
        final bTime = b.lastOpenedAt?.millisecondsSinceEpoch ?? 0;
        final cmp = bTime.compareTo(aTime);
        if (cmp != 0) return cmp;
      }
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return result;
  }

  /// Recursive count of active books inside [folderRelPath].
  int bookCountInFolder(String folderRelPath) {
    final target = _safeNormalize(folderRelPath);
    if (target.isEmpty) {
      return books.where((b) => !b.isMissing).length;
    }
    final prefix = '$target/';
    var count = 0;
    for (final b in books) {
      if (b.isMissing) continue;
      final shelf = _safeNormalize(b.shelfRelPath);
      if (shelf == target || shelf.startsWith(prefix)) count++;
    }
    return count;
  }

  /// Up to [limit] preview books inside [folderRelPath] (including nested
  /// subfolders), preferring books that have cached covers.
  List<BookRecord> previewBooksForFolder(
    String folderRelPath, {
    int limit = 3,
  }) {
    final target = _safeNormalize(folderRelPath);
    final prefix = target.isEmpty ? '' : '$target/';
    final matching = books.where((b) {
      if (b.isMissing) return false;
      if (target.isEmpty) return true;
      final shelf = _safeNormalize(b.shelfRelPath);
      return shelf == target || shelf.startsWith(prefix);
    }).toList();

    matching.sort((a, b) {
      final aHasCover = (coverPaths[a.bookId]?.isNotEmpty ?? false) ? 0 : 1;
      final bHasCover = (coverPaths[b.bookId]?.isNotEmpty ?? false) ? 0 : 1;
      if (aHasCover != bHasCover) return aHasCover.compareTo(bHasCover);
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });

    return matching.take(limit).toList(growable: false);
  }

  /// Sorted list of all folder destinations including Vault root.
  List<({String label, String relPath})> get allFolderDestinations {
    final rootLabel = vaultName.trim().isEmpty ? 'Vault' : vaultName.trim();
    final seen = <String>{''};
    final result = <({String label, String relPath})>[
      (label: rootLabel, relPath: ''),
    ];
    final sorted = List<ShelfRecord>.from(shelves)
      ..sort((a, b) => a.relPath.toLowerCase().compareTo(b.relPath.toLowerCase()));
    for (final shelf in sorted) {
      final rel = _safeNormalize(shelf.relPath);
      if (rel.isEmpty || !seen.add(rel)) continue;
      result.add((label: rel, relPath: rel));
    }
    return result;
  }

  VaultBrowserState copyWith({
    VaultBrowserSection? section,
    String? currentFolderRelPath,
    List<ShelfRecord>? shelves,
    List<BookRecord>? books,
    List<CollectionRecord>? collections,
    Map<String, String?>? coverPaths,
    Object? selectedTag = _unset,
    Object? selectedCollectionId = _unset,
    Object? selectedSmartList = _unset,
    VaultSyncProgress? syncProgress,
    String? vaultName,
    String? vaultDescriptor,
    bool? isLoading,
    bool? isBusy,
    Object? error = _unset,
  }) {
    return VaultBrowserState(
      section: section ?? this.section,
      currentFolderRelPath: currentFolderRelPath ?? this.currentFolderRelPath,
      shelves: shelves ?? this.shelves,
      books: books ?? this.books,
      collections: collections ?? this.collections,
      coverPaths: coverPaths ?? this.coverPaths,
      selectedTag: identical(selectedTag, _unset)
          ? this.selectedTag
          : selectedTag as String?,
      selectedCollectionId: identical(selectedCollectionId, _unset)
          ? this.selectedCollectionId
          : selectedCollectionId as String?,
      selectedSmartList: identical(selectedSmartList, _unset)
          ? this.selectedSmartList
          : selectedSmartList as SmartCollectionKind?,
      syncProgress: syncProgress ?? this.syncProgress,
      vaultName: vaultName ?? this.vaultName,
      vaultDescriptor: vaultDescriptor ?? this.vaultDescriptor,
      isLoading: isLoading ?? this.isLoading,
      isBusy: isBusy ?? this.isBusy,
      error: identical(error, _unset) ? this.error : error as String?,
    );
  }

  @override
  List<Object?> get props => [
        section,
        currentFolderRelPath,
        shelves,
        books,
        collections,
        coverPaths,
        selectedTag,
        selectedCollectionId,
        selectedSmartList,
        syncProgress,
        vaultName,
        vaultDescriptor,
        isLoading,
        isBusy,
        error,
      ];
}
