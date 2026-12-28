import 'package:equatable/equatable.dart';

import 'book_format.dart';
import 'reading_status.dart';

const Object _unset = Object();

DateTime _parseDateTime(Object? raw, {DateTime? fallback}) {
  if (raw is String) {
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) return parsed.toUtc();
  }
  return fallback ?? DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
}

DateTime? _parseNullableDateTime(Object? raw) {
  if (raw is String) return DateTime.tryParse(raw)?.toUtc();
  return null;
}

/// Format-agnostic reading position within a book.
class BookLocation extends Equatable {
  const BookLocation({
    this.cfi,
    this.page,
    this.totalPages,
    this.fraction = 0.0,
    this.chapterIndex,
    this.chapterTitle,
    this.scrollOffset,
  });

  final String? cfi;
  final int? page;
  final int? totalPages;

  /// Normalized reading progress between `0.0` and `1.0`.
  final double fraction;
  final int? chapterIndex;
  final String? chapterTitle;
  final double? scrollOffset;

  /// Concise human-readable location label for bookmarks, highlights, and headers.
  String get displayLabel {
    final pct = '${(fraction.clamp(0.0, 1.0) * 100).round()}%';
    final currentPage = page;
    final pages = totalPages;
    if (currentPage != null && currentPage > 0) {
      if (pages != null && pages > 0) {
        return 'Page $currentPage of $pages';
      }
      return 'Page $currentPage';
    }
    final title = chapterTitle?.trim();
    if (title != null && title.isNotEmpty) {
      return '$title · $pct';
    }
    final index = chapterIndex;
    if (index != null && index >= 0) {
      return 'Ch. ${index + 1} · $pct';
    }
    return pct;
  }

  BookLocation copyWith({
    Object? cfi = _unset,
    Object? page = _unset,
    Object? totalPages = _unset,
    double? fraction,
    Object? chapterIndex = _unset,
    Object? chapterTitle = _unset,
    Object? scrollOffset = _unset,
  }) {
    return BookLocation(
      cfi: identical(cfi, _unset) ? this.cfi : cfi as String?,
      page: identical(page, _unset) ? this.page : page as int?,
      totalPages:
          identical(totalPages, _unset) ? this.totalPages : totalPages as int?,
      fraction: (fraction ?? this.fraction).clamp(0.0, 1.0),
      chapterIndex: identical(chapterIndex, _unset)
          ? this.chapterIndex
          : chapterIndex as int?,
      chapterTitle: identical(chapterTitle, _unset)
          ? this.chapterTitle
          : chapterTitle as String?,
      scrollOffset: identical(scrollOffset, _unset)
          ? this.scrollOffset
          : scrollOffset as double?,
    );
  }

  Map<String, dynamic> toJson() => {
        if (cfi != null) 'cfi': cfi,
        if (page != null) 'page': page,
        if (totalPages != null) 'totalPages': totalPages,
        'fraction': fraction.clamp(0.0, 1.0),
        if (chapterIndex != null) 'chapterIndex': chapterIndex,
        if (chapterTitle != null) 'chapterTitle': chapterTitle,
        if (scrollOffset != null) 'scrollOffset': scrollOffset,
      };

  factory BookLocation.fromJson(Map<String, dynamic> json) {
    final fractionRaw = json['fraction'];
    return BookLocation(
      cfi: json['cfi'] as String?,
      page: (json['page'] as num?)?.toInt(),
      totalPages: (json['totalPages'] as num?)?.toInt(),
      fraction:
          fractionRaw is num ? fractionRaw.toDouble().clamp(0.0, 1.0) : 0.0,
      chapterIndex: (json['chapterIndex'] as num?)?.toInt(),
      chapterTitle: json['chapterTitle'] as String?,
      scrollOffset: (json['scrollOffset'] as num?)?.toDouble(),
    );
  }

  @override
  List<Object?> get props => [
        cfi,
        page,
        totalPages,
        fraction,
        chapterIndex,
        chapterTitle,
        scrollOffset,
      ];
}

/// Core indexed representation of a book stored in the vault.
class BookRecord extends Equatable {
  const BookRecord({
    required this.bookId,
    required this.relativePath,
    this.shelfRelPath = '',
    required this.fileName,
    required this.format,
    required this.fileSize,
    required this.mtimeMs,
    required this.title,
    this.author = '',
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
    this.coverRelPath,
    this.totalReadingSeconds = 0,
    required this.dateAdded,
    this.lastOpenedAt,
    required this.updatedAt,
    this.isMissing = false,
  });

  final String bookId;
  final String relativePath;
  final String shelfRelPath;
  final String fileName;
  final BookFormat format;
  final int fileSize;
  final int mtimeMs;
  final String title;
  final String author;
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
  final String? coverRelPath;
  final int totalReadingSeconds;
  final DateTime dateAdded;
  final DateTime? lastOpenedAt;
  final DateTime updatedAt;
  final bool isMissing;

  /// Estimates time remaining to finish the book at [wpm] words per minute.
  ///
  /// Uses a 275-word/page estimate when [totalPages] is known, and falls back
  /// to extrapolating from [totalReadingSeconds] when sufficient progress has
  /// been recorded. Returns `null` when finished or insufficient data exists.
  Duration? estimatedTimeRemaining(int wpm) {
    final clamped = progress.clamp(0.0, 1.0);
    if (wpm <= 0 || clamped >= 1.0) return null;

    if (totalPages > 0) {
      final remainingPages = totalPages * (1.0 - clamped);
      final minutes = (remainingPages * 275.0 / wpm).round();
      return Duration(minutes: minutes < 1 ? 1 : minutes);
    }

    if (clamped >= 0.02 && totalReadingSeconds >= 60) {
      final estimatedTotalSeconds = totalReadingSeconds / clamped;
      final remainingSeconds = (estimatedTotalSeconds - totalReadingSeconds)
          .round()
          .clamp(60, 60 * 60 * 500);
      return Duration(seconds: remainingSeconds);
    }

    return null;
  }

  BookRecord copyWith({
    String? bookId,
    String? relativePath,
    String? shelfRelPath,
    String? fileName,
    BookFormat? format,
    int? fileSize,
    int? mtimeMs,
    String? title,
    String? author,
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
    Object? coverRelPath = _unset,
    int? totalReadingSeconds,
    DateTime? dateAdded,
    Object? lastOpenedAt = _unset,
    DateTime? updatedAt,
    bool? isMissing,
  }) {
    return BookRecord(
      bookId: bookId ?? this.bookId,
      relativePath: relativePath ?? this.relativePath,
      shelfRelPath: shelfRelPath ?? this.shelfRelPath,
      fileName: fileName ?? this.fileName,
      format: format ?? this.format,
      fileSize: fileSize ?? this.fileSize,
      mtimeMs: mtimeMs ?? this.mtimeMs,
      title: title ?? this.title,
      author: author ?? this.author,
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
      coverRelPath: identical(coverRelPath, _unset)
          ? this.coverRelPath
          : coverRelPath as String?,
      totalReadingSeconds: totalReadingSeconds ?? this.totalReadingSeconds,
      dateAdded: dateAdded ?? this.dateAdded,
      lastOpenedAt: identical(lastOpenedAt, _unset)
          ? this.lastOpenedAt
          : lastOpenedAt as DateTime?,
      updatedAt: updatedAt ?? this.updatedAt,
      isMissing: isMissing ?? this.isMissing,
    );
  }

  Map<String, dynamic> toJson() => {
        'bookId': bookId,
        'relativePath': relativePath,
        'shelfRelPath': shelfRelPath,
        'fileName': fileName,
        'format': format.name,
        'fileSize': fileSize,
        'mtimeMs': mtimeMs,
        'title': title,
        'author': author,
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
        if (coverRelPath != null) 'coverRelPath': coverRelPath,
        'totalReadingSeconds': totalReadingSeconds,
        'dateAdded': dateAdded.toUtc().toIso8601String(),
        if (lastOpenedAt != null)
          'lastOpenedAt': lastOpenedAt!.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'isMissing': isMissing,
      };

  factory BookRecord.fromJson(Map<String, dynamic> json) {
    final formatRaw = json['format'];
    final format = formatRaw is String
        ? BookFormat.values.firstWhere(
            (v) => v.name == formatRaw,
            orElse: () => BookFormat.fromExtension(formatRaw),
          )
        : BookFormat.unknown;
    final tagsRaw = json['tags'];
    final locationRaw = json['location'];

    return BookRecord(
      bookId: json['bookId'] as String? ?? '',
      relativePath: json['relativePath'] as String? ?? '',
      shelfRelPath: json['shelfRelPath'] as String? ?? '',
      fileName: json['fileName'] as String? ?? '',
      format: format,
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      mtimeMs: (json['mtimeMs'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? 'Untitled',
      author: json['author'] as String? ?? '',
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
      coverRelPath: json['coverRelPath'] as String?,
      totalReadingSeconds: (json['totalReadingSeconds'] as num?)?.toInt() ?? 0,
      dateAdded: _parseDateTime(json['dateAdded']),
      lastOpenedAt: _parseNullableDateTime(json['lastOpenedAt']),
      updatedAt: _parseDateTime(json['updatedAt']),
      isMissing: json['isMissing'] is bool ? json['isMissing'] as bool : false,
    );
  }

  @override
  List<Object?> get props => [
        bookId,
        relativePath,
        shelfRelPath,
        fileName,
        format,
        fileSize,
        mtimeMs,
        title,
        author,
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
        coverRelPath,
        totalReadingSeconds,
        dateAdded,
        lastOpenedAt,
        updatedAt,
        isMissing,
      ];
}

/// Saved bookmark pointing to a [BookLocation] inside a book.
class BookmarkRecord extends Equatable {
  const BookmarkRecord({
    required this.id,
    required this.bookId,
    required this.location,
    this.chapterTitle = '',
    this.label = '',
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  final String id;
  final String bookId;
  final BookLocation location;
  final String chapterTitle;
  final String label;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;

  BookmarkRecord copyWith({
    String? id,
    String? bookId,
    BookLocation? location,
    String? chapterTitle,
    String? label,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return BookmarkRecord(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      location: location ?? this.location,
      chapterTitle: chapterTitle ?? this.chapterTitle,
      label: label ?? this.label,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'location': location.toJson(),
        'chapterTitle': chapterTitle,
        'label': label,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'isDeleted': isDeleted,
      };

  factory BookmarkRecord.fromJson(Map<String, dynamic> json) {
    final locationRaw = json['location'];
    final createdAt = _parseDateTime(json['createdAt']);
    return BookmarkRecord(
      id: json['id'] as String? ?? '',
      bookId: json['bookId'] as String? ?? '',
      location: locationRaw is Map
          ? BookLocation.fromJson(Map<String, dynamic>.from(locationRaw))
          : const BookLocation(),
      chapterTitle: json['chapterTitle'] as String? ?? '',
      label: json['label'] as String? ?? '',
      createdAt: createdAt,
      updatedAt: _parseDateTime(json['updatedAt'], fallback: createdAt),
      isDeleted: json['isDeleted'] is bool ? json['isDeleted'] as bool : false,
    );
  }

  @override
  List<Object?> get props => [
        id,
        bookId,
        location,
        chapterTitle,
        label,
        createdAt,
        updatedAt,
        isDeleted,
      ];
}

/// Text highlight and optional note saved within a book.
class HighlightRecord extends Equatable {
  const HighlightRecord({
    required this.id,
    required this.bookId,
    required this.location,
    this.chapterTitle = '',
    required this.selectedText,
    this.note = '',
    this.color = 'yellow',
    required this.createdAt,
    required this.updatedAt,
    this.isDeleted = false,
  });

  final String id;
  final String bookId;
  final BookLocation location;
  final String chapterTitle;
  final String selectedText;
  final String note;

  /// One of `'yellow'`, `'green'`, `'blue'`, `'pink'`, or `'purple'`.
  final String color;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isDeleted;

  HighlightRecord copyWith({
    String? id,
    String? bookId,
    BookLocation? location,
    String? chapterTitle,
    String? selectedText,
    String? note,
    String? color,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return HighlightRecord(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      location: location ?? this.location,
      chapterTitle: chapterTitle ?? this.chapterTitle,
      selectedText: selectedText ?? this.selectedText,
      note: note ?? this.note,
      color: color ?? this.color,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'location': location.toJson(),
        'chapterTitle': chapterTitle,
        'selectedText': selectedText,
        'note': note,
        'color': color,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'isDeleted': isDeleted,
      };

  factory HighlightRecord.fromJson(Map<String, dynamic> json) {
    final locationRaw = json['location'];
    final createdAt = _parseDateTime(json['createdAt']);
    final colorRaw = json['color'] as String?;
    const allowedColors = {'yellow', 'green', 'blue', 'pink', 'purple'};
    return HighlightRecord(
      id: json['id'] as String? ?? '',
      bookId: json['bookId'] as String? ?? '',
      location: locationRaw is Map
          ? BookLocation.fromJson(Map<String, dynamic>.from(locationRaw))
          : const BookLocation(),
      chapterTitle: json['chapterTitle'] as String? ?? '',
      selectedText: json['selectedText'] as String? ?? '',
      note: json['note'] as String? ?? '',
      color: allowedColors.contains(colorRaw) ? colorRaw! : 'yellow',
      createdAt: createdAt,
      updatedAt: _parseDateTime(json['updatedAt'], fallback: createdAt),
      isDeleted: json['isDeleted'] is bool ? json['isDeleted'] as bool : false,
    );
  }

  @override
  List<Object?> get props => [
        id,
        bookId,
        location,
        chapterTitle,
        selectedText,
        note,
        color,
        createdAt,
        updatedAt,
        isDeleted,
      ];
}

/// Logged reading session entry used for statistics, streaks, and goals.
class ReadingSessionRecord extends Equatable {
  const ReadingSessionRecord({
    required this.id,
    required this.bookId,
    required this.deviceId,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
    this.pagesDelta = 0,
    this.progressDelta = 0.0,
  });

  final String id;
  final String bookId;
  final String deviceId;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSeconds;
  final int pagesDelta;
  final double progressDelta;

  ReadingSessionRecord copyWith({
    String? id,
    String? bookId,
    String? deviceId,
    DateTime? startedAt,
    DateTime? endedAt,
    int? durationSeconds,
    int? pagesDelta,
    double? progressDelta,
  }) {
    return ReadingSessionRecord(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      deviceId: deviceId ?? this.deviceId,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      pagesDelta: pagesDelta ?? this.pagesDelta,
      progressDelta: progressDelta ?? this.progressDelta,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'deviceId': deviceId,
        'startedAt': startedAt.toUtc().toIso8601String(),
        'endedAt': endedAt.toUtc().toIso8601String(),
        'durationSeconds': durationSeconds,
        'pagesDelta': pagesDelta,
        'progressDelta': progressDelta,
      };

  factory ReadingSessionRecord.fromJson(Map<String, dynamic> json) {
    final startedAt = _parseDateTime(json['startedAt']);
    return ReadingSessionRecord(
      id: json['id'] as String? ?? '',
      bookId: json['bookId'] as String? ?? '',
      deviceId: json['deviceId'] as String? ?? '',
      startedAt: startedAt,
      endedAt: _parseDateTime(json['endedAt'], fallback: startedAt),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      pagesDelta: (json['pagesDelta'] as num?)?.toInt() ?? 0,
      progressDelta: (json['progressDelta'] as num?)?.toDouble() ?? 0.0,
    );
  }

  @override
  List<Object?> get props => [
        id,
        bookId,
        deviceId,
        startedAt,
        endedAt,
        durationSeconds,
        pagesDelta,
        progressDelta,
      ];
}

/// Custom user-curated collection referencing vault books by ID.
class CollectionRecord extends Equatable {
  const CollectionRecord({
    required this.id,
    required this.name,
    this.description = '',
    this.bookIds = const [],
    this.sortOrder = 0,
    required this.updatedAt,
    this.isDeleted = false,
  });

  final String id;
  final String name;
  final String description;
  final List<String> bookIds;
  final int sortOrder;
  final DateTime updatedAt;
  final bool isDeleted;

  CollectionRecord copyWith({
    String? id,
    String? name,
    String? description,
    List<String>? bookIds,
    int? sortOrder,
    DateTime? updatedAt,
    bool? isDeleted,
  }) {
    return CollectionRecord(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      bookIds: bookIds ?? this.bookIds,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'bookIds': bookIds,
        'sortOrder': sortOrder,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
        'isDeleted': isDeleted,
      };

  factory CollectionRecord.fromJson(Map<String, dynamic> json) {
    final idsRaw = json['bookIds'];
    return CollectionRecord(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      bookIds: idsRaw is List
          ? List.unmodifiable(idsRaw.whereType<String>())
          : const [],
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
      updatedAt: _parseDateTime(json['updatedAt']),
      isDeleted: json['isDeleted'] is bool ? json['isDeleted'] as bool : false,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        bookIds,
        sortOrder,
        updatedAt,
        isDeleted,
      ];
}

/// Directory-backed shelf inside the vault.
class ShelfRecord extends Equatable {
  const ShelfRecord({
    required this.relPath,
    required this.name,
    this.parentRelPath,
    this.bookCount = 0,
    this.displayOrder = 0,
    this.iconName,
    this.colorHex,
  });

  final String relPath;
  final String name;
  final String? parentRelPath;
  final int bookCount;
  final int displayOrder;
  final String? iconName;
  final String? colorHex;

  ShelfRecord copyWith({
    String? relPath,
    String? name,
    Object? parentRelPath = _unset,
    int? bookCount,
    int? displayOrder,
    Object? iconName = _unset,
    Object? colorHex = _unset,
  }) {
    return ShelfRecord(
      relPath: relPath ?? this.relPath,
      name: name ?? this.name,
      parentRelPath: identical(parentRelPath, _unset)
          ? this.parentRelPath
          : parentRelPath as String?,
      bookCount: bookCount ?? this.bookCount,
      displayOrder: displayOrder ?? this.displayOrder,
      iconName:
          identical(iconName, _unset) ? this.iconName : iconName as String?,
      colorHex:
          identical(colorHex, _unset) ? this.colorHex : colorHex as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'relPath': relPath,
        'name': name,
        if (parentRelPath != null) 'parentRelPath': parentRelPath,
        'bookCount': bookCount,
        'displayOrder': displayOrder,
        if (iconName != null) 'iconName': iconName,
        if (colorHex != null) 'colorHex': colorHex,
      };

  factory ShelfRecord.fromJson(Map<String, dynamic> json) {
    return ShelfRecord(
      relPath: json['relPath'] as String? ?? '',
      name: json['name'] as String? ?? '',
      parentRelPath: json['parentRelPath'] as String?,
      bookCount: (json['bookCount'] as num?)?.toInt() ?? 0,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      iconName: json['iconName'] as String?,
      colorHex: json['colorHex'] as String?,
    );
  }

  @override
  List<Object?> get props => [
        relPath,
        name,
        parentRelPath,
        bookCount,
        displayOrder,
        iconName,
        colorHex,
      ];
}

/// Recursive table-of-contents node returned by reader engines.
class TocEntry extends Equatable {
  const TocEntry({
    required this.title,
    this.href,
    this.page,
    this.children = const [],
  });

  final String title;
  final String? href;
  final int? page;
  final List<TocEntry> children;

  Map<String, dynamic> toJson() => {
        'title': title,
        if (href != null) 'href': href,
        if (page != null) 'page': page,
        if (children.isNotEmpty)
          'children': children.map((c) => c.toJson()).toList(),
      };

  factory TocEntry.fromJson(Map<String, dynamic> json) {
    final childrenRaw = json['children'];
    final children = <TocEntry>[];
    if (childrenRaw is List) {
      for (final item in childrenRaw) {
        if (item is Map) {
          children.add(TocEntry.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return TocEntry(
      title: json['title'] as String? ?? '',
      href: json['href'] as String?,
      page: (json['page'] as num?)?.toInt(),
      children: List.unmodifiable(children),
    );
  }

  @override
  List<Object?> get props => [title, href, page, children];
}

/// Single in-book full-text search hit.
class SearchMatch extends Equatable {
  const SearchMatch({
    required this.excerpt,
    this.cfi,
    this.page,
    this.chapterTitle,
  });

  final String excerpt;
  final String? cfi;
  final int? page;
  final String? chapterTitle;

  Map<String, dynamic> toJson() => {
        'excerpt': excerpt,
        if (cfi != null) 'cfi': cfi,
        if (page != null) 'page': page,
        if (chapterTitle != null) 'chapterTitle': chapterTitle,
      };

  factory SearchMatch.fromJson(Map<String, dynamic> json) {
    return SearchMatch(
      excerpt: json['excerpt'] as String? ?? '',
      cfi: json['cfi'] as String?,
      page: (json['page'] as num?)?.toInt(),
      chapterTitle: json['chapterTitle'] as String?,
    );
  }

  @override
  List<Object?> get props => [excerpt, cfi, page, chapterTitle];
}
