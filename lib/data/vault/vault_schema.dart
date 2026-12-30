import 'package:equatable/equatable.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reading_status.dart';

/// Root metadata directory stored inside every portable ReadMe vault.
const String kVaultMetaDir = '.readme';
const String kVaultManifestPath = '.readme/vault.json';
const String kVaultConfigPath = '.readme/config.json';
const String kVaultCollectionsPath = '.readme/collections.json';
const String kVaultBooksDir = '.readme/books';
const String kVaultCoversDir = '.readme/covers';
const String kVaultSessionsDir = '.readme/sessions';
const String kVaultFontsDir = '.readme/fonts';

const Object _unset = Object();

DateTime _parseUtc(Object? raw, {DateTime? fallback}) {
  if (raw is String) {
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) return parsed.toUtc();
  }
  return fallback ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

DateTime? _parseNullableUtc(Object? raw) {
  if (raw is String) return DateTime.tryParse(raw)?.toUtc();
  return null;
}

/// Vault identity manifest persisted at `.readme/vault.json`.
class VaultManifest extends Equatable {
  const VaultManifest({
    this.schemaVersion = 1,
    required this.vaultId,
    required this.createdAt,
  });

  final int schemaVersion;
  final String vaultId;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'vaultId': vaultId,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory VaultManifest.fromJson(Map<String, dynamic> json) {
    return VaultManifest(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      vaultId: json['vaultId'] as String? ?? '',
      createdAt: _parseUtc(json['createdAt']),
    );
  }

  @override
  List<Object?> get props => [schemaVersion, vaultId, createdAt];
}

/// Visual customization metadata attached to a folder-backed shelf.
class ShelfMeta extends Equatable {
  const ShelfMeta({
    this.iconName,
    this.colorHex,
    this.displayOrder = 0,
  });

  final String? iconName;
  final String? colorHex;
  final int displayOrder;

  ShelfMeta copyWith({
    Object? iconName = _unset,
    Object? colorHex = _unset,
    int? displayOrder,
  }) {
    return ShelfMeta(
      iconName:
          identical(iconName, _unset) ? this.iconName : iconName as String?,
      colorHex:
          identical(colorHex, _unset) ? this.colorHex : colorHex as String?,
      displayOrder: displayOrder ?? this.displayOrder,
    );
  }

  Map<String, dynamic> toJson() => {
        if (iconName != null) 'iconName': iconName,
        if (colorHex != null) 'colorHex': colorHex,
        'displayOrder': displayOrder,
      };

  factory ShelfMeta.fromJson(Map<String, dynamic> json) {
    return ShelfMeta(
      iconName: json['iconName'] as String?,
      colorHex: json['colorHex'] as String?,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [iconName, colorHex, displayOrder];
}

/// Portable collections and shelf appearance file stored at
/// `.readme/collections.json`.
class VaultCollectionsFile extends Equatable {
  const VaultCollectionsFile({
    this.collections = const [],
    this.shelfMeta = const {},
    required this.updatedAt,
  });

  factory VaultCollectionsFile.empty({DateTime? updatedAt}) {
    return VaultCollectionsFile(
      updatedAt: (updatedAt ?? DateTime.now()).toUtc(),
    );
  }

  final List<CollectionRecord> collections;
  final Map<String, ShelfMeta> shelfMeta;
  final DateTime updatedAt;

  VaultCollectionsFile copyWith({
    List<CollectionRecord>? collections,
    Map<String, ShelfMeta>? shelfMeta,
    DateTime? updatedAt,
  }) {
    return VaultCollectionsFile(
      collections: collections ?? this.collections,
      shelfMeta: shelfMeta ?? this.shelfMeta,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Merges two [VaultCollectionsFile] snapshots using collection UUID + LWW
  /// timestamps and tombstones, and LWW for `shelfMeta`.
  VaultCollectionsFile mergeWith(VaultCollectionsFile other) {
    final mergedCollections = <String, CollectionRecord>{
      for (final c in collections) c.id: c,
    };
    for (final c in other.collections) {
      final existing = mergedCollections[c.id];
      if (existing == null ||
          c.updatedAt.isAfter(existing.updatedAt) ||
          (c.updatedAt.isAtSameMomentAs(existing.updatedAt) &&
              c.isDeleted &&
              !existing.isDeleted)) {
        mergedCollections[c.id] = c;
      }
    }

    final mergedShelfMeta = other.updatedAt.isAfter(updatedAt)
        ? <String, ShelfMeta>{...shelfMeta, ...other.shelfMeta}
        : <String, ShelfMeta>{...other.shelfMeta, ...shelfMeta};

    final latest =
        other.updatedAt.isAfter(updatedAt) ? other.updatedAt : updatedAt;

    return VaultCollectionsFile(
      collections: List.unmodifiable(mergedCollections.values),
      shelfMeta: Map.unmodifiable(mergedShelfMeta),
      updatedAt: latest,
    );
  }

  Map<String, dynamic> toJson() => {
        'collections': collections.map((c) => c.toJson()).toList(),
        'shelfMeta': {
          for (final entry in shelfMeta.entries)
            entry.key: entry.value.toJson(),
        },
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory VaultCollectionsFile.fromJson(Map<String, dynamic> json) {
    final rawCollections = json['collections'];
    final collections = <CollectionRecord>[];
    if (rawCollections is List) {
      for (final item in rawCollections) {
        if (item is Map) {
          collections.add(
            CollectionRecord.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final rawShelfMeta = json['shelfMeta'];
    final shelfMeta = <String, ShelfMeta>{};
    if (rawShelfMeta is Map) {
      for (final entry in rawShelfMeta.entries) {
        if (entry.key is String && entry.value is Map) {
          shelfMeta[entry.key as String] = ShelfMeta.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      }
    }

    return VaultCollectionsFile(
      collections: List.unmodifiable(collections),
      shelfMeta: Map.unmodifiable(shelfMeta),
      updatedAt: _parseUtc(json['updatedAt']),
    );
  }

  @override
  List<Object?> get props => [collections, shelfMeta, updatedAt];
}

/// Normalized PDF page crop margins (`0.0..1.0` from each page edge).
class PdfCropBox extends Equatable {
  const PdfCropBox({
    this.left = 0.0,
    this.top = 0.0,
    this.right = 1.0,
    this.bottom = 1.0,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  bool get isDefault =>
      left <= 0.001 && top <= 0.001 && right >= 0.999 && bottom >= 0.999;

  Map<String, dynamic> toJson() => {
        'left': left.clamp(0.0, 0.45),
        'top': top.clamp(0.0, 0.45),
        'right': right.clamp(0.55, 1.0),
        'bottom': bottom.clamp(0.55, 1.0),
      };

  factory PdfCropBox.fromJson(Map<String, dynamic> json) {
    final left = ((json['left'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.45);
    final top = ((json['top'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.45);
    final right =
        ((json['right'] as num?)?.toDouble() ?? 1.0).clamp(0.55, 1.0);
    final bottom =
        ((json['bottom'] as num?)?.toDouble() ?? 1.0).clamp(0.55, 1.0);
    return PdfCropBox(left: left, top: top, right: right, bottom: bottom);
  }

  @override
  List<Object?> get props => [left, top, right, bottom];
}

/// Canonical per-book portable state stored at `.readme/books/<bookId>.json`.
class VaultBookSidecar extends Equatable {
  const VaultBookSidecar({
    required this.bookId,
    required this.lastKnownRelPath,
    this.customTitle,
    this.customAuthor,
    this.series,
    this.seriesIndex,
    this.genre,
    this.description,
    this.tags = const [],
    this.rating,
    this.readingStatus = ReadingStatus.wantToRead,
    this.isFavorite = false,
    this.progress = 0.0,
    this.location = const BookLocation(),
    this.totalPages = 0,
    this.customCoverRelPath,
    this.settingsOverride = const BookSettingsOverride(),
    this.pdfCropBox,
    this.bookmarks = const [],
    this.highlights = const [],
    required this.dateAdded,
    this.lastOpenedAt,
    required this.updatedAt,
  });

  final String bookId;
  final String lastKnownRelPath;
  final String? customTitle;
  final String? customAuthor;
  final String? series;
  final double? seriesIndex;
  final String? genre;
  final String? description;
  final List<String> tags;
  final int? rating;
  final ReadingStatus readingStatus;
  final bool isFavorite;
  final double progress;
  final BookLocation location;
  final int totalPages;
  final String? customCoverRelPath;
  final BookSettingsOverride settingsOverride;
  final PdfCropBox? pdfCropBox;
  final List<BookmarkRecord> bookmarks;
  final List<HighlightRecord> highlights;
  final DateTime dateAdded;
  final DateTime? lastOpenedAt;
  final DateTime updatedAt;

  /// Creates a merged sidecar using Last-Write-Wins (`updatedAt`) for scalar
  /// fields and UUID + `updatedAt` + tombstone set-union merge for bookmarks
  /// and highlights.
  VaultBookSidecar mergeWith(VaultBookSidecar other) {
    assert(bookId == other.bookId);

    final otherWins = other.updatedAt.isAfter(updatedAt);
    final winner = otherWins ? other : this;
    final loser = otherWins ? this : other;

    final mergedDateAdded =
        _earlierNonEpochDate(dateAdded, other.dateAdded);
    final mergedLastOpened = _laterNullableDate(lastOpenedAt, other.lastOpenedAt);

    final bookmarkMap = <String, BookmarkRecord>{
      for (final b in bookmarks) b.id: b,
    };
    for (final b in other.bookmarks) {
      final existing = bookmarkMap[b.id];
      if (existing == null ||
          b.updatedAt.isAfter(existing.updatedAt) ||
          (b.updatedAt.isAtSameMomentAs(existing.updatedAt) &&
              b.isDeleted &&
              !existing.isDeleted)) {
        bookmarkMap[b.id] = b;
      }
    }

    final highlightMap = <String, HighlightRecord>{
      for (final h in highlights) h.id: h,
    };
    for (final h in other.highlights) {
      final existing = highlightMap[h.id];
      if (existing == null ||
          h.updatedAt.isAfter(existing.updatedAt) ||
          (h.updatedAt.isAtSameMomentAs(existing.updatedAt) &&
              h.isDeleted &&
              !existing.isDeleted)) {
        highlightMap[h.id] = h;
      }
    }

    return VaultBookSidecar(
      bookId: bookId,
      lastKnownRelPath: winner.lastKnownRelPath.isNotEmpty
          ? winner.lastKnownRelPath
          : loser.lastKnownRelPath,
      customTitle: winner.customTitle,
      customAuthor: winner.customAuthor,
      series: winner.series,
      seriesIndex: winner.seriesIndex,
      genre: winner.genre,
      description: winner.description,
      tags: winner.tags,
      rating: winner.rating,
      readingStatus: winner.readingStatus,
      isFavorite: winner.isFavorite,
      progress: winner.progress,
      location: winner.location,
      totalPages: winner.totalPages > 0 ? winner.totalPages : loser.totalPages,
      customCoverRelPath:
          winner.customCoverRelPath ?? loser.customCoverRelPath,
      settingsOverride: winner.settingsOverride,
      pdfCropBox: winner.pdfCropBox,
      bookmarks: List.unmodifiable(bookmarkMap.values),
      highlights: List.unmodifiable(highlightMap.values),
      dateAdded: mergedDateAdded,
      lastOpenedAt: mergedLastOpened,
      updatedAt: winner.updatedAt,
    );
  }

  VaultBookSidecar copyWith({
    String? bookId,
    String? lastKnownRelPath,
    Object? customTitle = _unset,
    Object? customAuthor = _unset,
    Object? series = _unset,
    Object? seriesIndex = _unset,
    Object? genre = _unset,
    Object? description = _unset,
    List<String>? tags,
    Object? rating = _unset,
    ReadingStatus? readingStatus,
    bool? isFavorite,
    double? progress,
    BookLocation? location,
    int? totalPages,
    Object? customCoverRelPath = _unset,
    BookSettingsOverride? settingsOverride,
    Object? pdfCropBox = _unset,
    List<BookmarkRecord>? bookmarks,
    List<HighlightRecord>? highlights,
    DateTime? dateAdded,
    Object? lastOpenedAt = _unset,
    DateTime? updatedAt,
  }) {
    return VaultBookSidecar(
      bookId: bookId ?? this.bookId,
      lastKnownRelPath: lastKnownRelPath ?? this.lastKnownRelPath,
      customTitle: identical(customTitle, _unset)
          ? this.customTitle
          : customTitle as String?,
      customAuthor: identical(customAuthor, _unset)
          ? this.customAuthor
          : customAuthor as String?,
      series: identical(series, _unset) ? this.series : series as String?,
      seriesIndex: identical(seriesIndex, _unset)
          ? this.seriesIndex
          : seriesIndex as double?,
      genre: identical(genre, _unset) ? this.genre : genre as String?,
      description: identical(description, _unset)
          ? this.description
          : description as String?,
      tags: tags ?? this.tags,
      rating: identical(rating, _unset) ? this.rating : rating as int?,
      readingStatus: readingStatus ?? this.readingStatus,
      isFavorite: isFavorite ?? this.isFavorite,
      progress: (progress ?? this.progress).clamp(0.0, 1.0),
      location: location ?? this.location,
      totalPages: totalPages ?? this.totalPages,
      customCoverRelPath: identical(customCoverRelPath, _unset)
          ? this.customCoverRelPath
          : customCoverRelPath as String?,
      settingsOverride: settingsOverride ?? this.settingsOverride,
      pdfCropBox: identical(pdfCropBox, _unset)
          ? this.pdfCropBox
          : pdfCropBox as PdfCropBox?,
      bookmarks: bookmarks ?? this.bookmarks,
      highlights: highlights ?? this.highlights,
      dateAdded: dateAdded ?? this.dateAdded,
      lastOpenedAt: identical(lastOpenedAt, _unset)
          ? this.lastOpenedAt
          : lastOpenedAt as DateTime?,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'bookId': bookId,
        'lastKnownRelPath': lastKnownRelPath,
        if (customTitle != null) 'customTitle': customTitle,
        if (customAuthor != null) 'customAuthor': customAuthor,
        if (series != null) 'series': series,
        if (seriesIndex != null) 'seriesIndex': seriesIndex,
        if (genre != null) 'genre': genre,
        if (description != null) 'description': description,
        'tags': tags,
        if (rating != null) 'rating': rating,
        'readingStatus': readingStatus.key,
        'isFavorite': isFavorite,
        'progress': progress.clamp(0.0, 1.0),
        'location': location.toJson(),
        'totalPages': totalPages,
        if (customCoverRelPath != null)
          'customCoverRelPath': customCoverRelPath,
        'settingsOverride': settingsOverride.toJson(),
        if (pdfCropBox != null) 'pdfCropBox': pdfCropBox!.toJson(),
        'bookmarks': bookmarks.map((b) => b.toJson()).toList(),
        'highlights': highlights.map((h) => h.toJson()).toList(),
        'dateAdded': dateAdded.toUtc().toIso8601String(),
        if (lastOpenedAt != null)
          'lastOpenedAt': lastOpenedAt!.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory VaultBookSidecar.fromJson(Map<String, dynamic> json) {
    final tagsRaw = json['tags'];
    final locationRaw = json['location'];
    final settingsRaw = json['settingsOverride'];
    final cropRaw = json['pdfCropBox'];
    final bookmarksRaw = json['bookmarks'];
    final highlightsRaw = json['highlights'];

    final bookmarks = <BookmarkRecord>[];
    if (bookmarksRaw is List) {
      for (final item in bookmarksRaw) {
        if (item is Map) {
          bookmarks.add(
            BookmarkRecord.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final highlights = <HighlightRecord>[];
    if (highlightsRaw is List) {
      for (final item in highlightsRaw) {
        if (item is Map) {
          highlights.add(
            HighlightRecord.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    final updatedAt = _parseUtc(json['updatedAt']);
    final dateAdded = _parseUtc(json['dateAdded'], fallback: updatedAt);

    return VaultBookSidecar(
      bookId: json['bookId'] as String? ?? '',
      lastKnownRelPath: json['lastKnownRelPath'] as String? ?? '',
      customTitle: json['customTitle'] as String?,
      customAuthor: json['customAuthor'] as String?,
      series: json['series'] as String?,
      seriesIndex: (json['seriesIndex'] as num?)?.toDouble(),
      genre: json['genre'] as String?,
      description: json['description'] as String?,
      tags: tagsRaw is List
          ? List.unmodifiable(tagsRaw.whereType<String>())
          : const [],
      rating: (json['rating'] as num?)?.toInt(),
      readingStatus: ReadingStatus.fromKey(json['readingStatus'] as String?),
      isFavorite: json['isFavorite'] is bool ? json['isFavorite'] as bool : false,
      progress: json['progress'] is num
          ? (json['progress'] as num).toDouble().clamp(0.0, 1.0)
          : 0.0,
      location: locationRaw is Map
          ? BookLocation.fromJson(Map<String, dynamic>.from(locationRaw))
          : const BookLocation(),
      totalPages: (json['totalPages'] as num?)?.toInt() ?? 0,
      customCoverRelPath: json['customCoverRelPath'] as String?,
      settingsOverride: settingsRaw is Map
          ? BookSettingsOverride.fromJson(
              Map<String, dynamic>.from(settingsRaw),
            )
          : const BookSettingsOverride(),
      pdfCropBox: cropRaw is Map
          ? PdfCropBox.fromJson(Map<String, dynamic>.from(cropRaw))
          : null,
      bookmarks: List.unmodifiable(bookmarks),
      highlights: List.unmodifiable(highlights),
      dateAdded: dateAdded,
      lastOpenedAt: _parseNullableUtc(json['lastOpenedAt']),
      updatedAt: updatedAt,
    );
  }

  static DateTime _earlierNonEpochDate(DateTime a, DateTime b) {
    final aValid = a.millisecondsSinceEpoch > 0;
    final bValid = b.millisecondsSinceEpoch > 0;
    if (aValid && bValid) return a.isBefore(b) ? a : b;
    if (aValid) return a;
    return b;
  }

  static DateTime? _laterNullableDate(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.isAfter(b) ? a : b;
  }

  @override
  List<Object?> get props => [
        bookId,
        lastKnownRelPath,
        customTitle,
        customAuthor,
        series,
        seriesIndex,
        genre,
        description,
        tags,
        rating,
        readingStatus,
        isFavorite,
        progress,
        location,
        totalPages,
        customCoverRelPath,
        settingsOverride,
        pdfCropBox,
        bookmarks,
        highlights,
        dateAdded,
        lastOpenedAt,
        updatedAt,
      ];
}
