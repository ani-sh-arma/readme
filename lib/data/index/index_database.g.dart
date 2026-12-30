// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'index_database.dart';

// ignore_for_file: type=lint
class $IndexBooksTable extends IndexBooks
    with TableInfo<$IndexBooksTable, IndexBook> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndexBooksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relativePathMeta = const VerificationMeta(
    'relativePath',
  );
  @override
  late final GeneratedColumn<String> relativePath = GeneratedColumn<String>(
    'relative_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _shelfRelPathMeta = const VerificationMeta(
    'shelfRelPath',
  );
  @override
  late final GeneratedColumn<String> shelfRelPath = GeneratedColumn<String>(
    'shelf_rel_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _fileNameMeta = const VerificationMeta(
    'fileName',
  );
  @override
  late final GeneratedColumn<String> fileName = GeneratedColumn<String>(
    'file_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formatMeta = const VerificationMeta('format');
  @override
  late final GeneratedColumn<String> format = GeneratedColumn<String>(
    'format',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fileSizeMeta = const VerificationMeta(
    'fileSize',
  );
  @override
  late final GeneratedColumn<int> fileSize = GeneratedColumn<int>(
    'file_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _mtimeMsMeta = const VerificationMeta(
    'mtimeMs',
  );
  @override
  late final GeneratedColumn<int> mtimeMs = GeneratedColumn<int>(
    'mtime_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _authorMeta = const VerificationMeta('author');
  @override
  late final GeneratedColumn<String> author = GeneratedColumn<String>(
    'author',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('Unknown Author'),
  );
  static const VerificationMeta _seriesMeta = const VerificationMeta('series');
  @override
  late final GeneratedColumn<String> series = GeneratedColumn<String>(
    'series',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _seriesIndexMeta = const VerificationMeta(
    'seriesIndex',
  );
  @override
  late final GeneratedColumn<double> seriesIndex = GeneratedColumn<double>(
    'series_index',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _genreMeta = const VerificationMeta('genre');
  @override
  late final GeneratedColumn<String> genre = GeneratedColumn<String>(
    'genre',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagsJsonMeta = const VerificationMeta(
    'tagsJson',
  );
  @override
  late final GeneratedColumn<String> tagsJson = GeneratedColumn<String>(
    'tags_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<int> rating = GeneratedColumn<int>(
    'rating',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readingStatusMeta = const VerificationMeta(
    'readingStatus',
  );
  @override
  late final GeneratedColumn<String> readingStatus = GeneratedColumn<String>(
    'reading_status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('wantToRead'),
  );
  static const VerificationMeta _isFavoriteMeta = const VerificationMeta(
    'isFavorite',
  );
  @override
  late final GeneratedColumn<bool> isFavorite = GeneratedColumn<bool>(
    'is_favorite',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_favorite" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _progressMeta = const VerificationMeta(
    'progress',
  );
  @override
  late final GeneratedColumn<double> progress = GeneratedColumn<double>(
    'progress',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  static const VerificationMeta _locationJsonMeta = const VerificationMeta(
    'locationJson',
  );
  @override
  late final GeneratedColumn<String> locationJson = GeneratedColumn<String>(
    'location_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('{}'),
  );
  static const VerificationMeta _totalPagesMeta = const VerificationMeta(
    'totalPages',
  );
  @override
  late final GeneratedColumn<int> totalPages = GeneratedColumn<int>(
    'total_pages',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _coverRelPathMeta = const VerificationMeta(
    'coverRelPath',
  );
  @override
  late final GeneratedColumn<String> coverRelPath = GeneratedColumn<String>(
    'cover_rel_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalReadingSecondsMeta =
      const VerificationMeta('totalReadingSeconds');
  @override
  late final GeneratedColumn<int> totalReadingSeconds = GeneratedColumn<int>(
    'total_reading_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _dateAddedMsMeta = const VerificationMeta(
    'dateAddedMs',
  );
  @override
  late final GeneratedColumn<int> dateAddedMs = GeneratedColumn<int>(
    'date_added_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastOpenedMsMeta = const VerificationMeta(
    'lastOpenedMs',
  );
  @override
  late final GeneratedColumn<int> lastOpenedMs = GeneratedColumn<int>(
    'last_opened_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isMissingMeta = const VerificationMeta(
    'isMissing',
  );
  @override
  late final GeneratedColumn<bool> isMissing = GeneratedColumn<bool>(
    'is_missing',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_missing" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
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
    tagsJson,
    rating,
    readingStatus,
    isFavorite,
    progress,
    locationJson,
    totalPages,
    coverRelPath,
    totalReadingSeconds,
    dateAddedMs,
    lastOpenedMs,
    updatedAtMs,
    isMissing,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'index_books';
  @override
  VerificationContext validateIntegrity(
    Insertable<IndexBook> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('relative_path')) {
      context.handle(
        _relativePathMeta,
        relativePath.isAcceptableOrUnknown(
          data['relative_path']!,
          _relativePathMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_relativePathMeta);
    }
    if (data.containsKey('shelf_rel_path')) {
      context.handle(
        _shelfRelPathMeta,
        shelfRelPath.isAcceptableOrUnknown(
          data['shelf_rel_path']!,
          _shelfRelPathMeta,
        ),
      );
    }
    if (data.containsKey('file_name')) {
      context.handle(
        _fileNameMeta,
        fileName.isAcceptableOrUnknown(data['file_name']!, _fileNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fileNameMeta);
    }
    if (data.containsKey('format')) {
      context.handle(
        _formatMeta,
        format.isAcceptableOrUnknown(data['format']!, _formatMeta),
      );
    } else if (isInserting) {
      context.missing(_formatMeta);
    }
    if (data.containsKey('file_size')) {
      context.handle(
        _fileSizeMeta,
        fileSize.isAcceptableOrUnknown(data['file_size']!, _fileSizeMeta),
      );
    }
    if (data.containsKey('mtime_ms')) {
      context.handle(
        _mtimeMsMeta,
        mtimeMs.isAcceptableOrUnknown(data['mtime_ms']!, _mtimeMsMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('author')) {
      context.handle(
        _authorMeta,
        author.isAcceptableOrUnknown(data['author']!, _authorMeta),
      );
    }
    if (data.containsKey('series')) {
      context.handle(
        _seriesMeta,
        series.isAcceptableOrUnknown(data['series']!, _seriesMeta),
      );
    }
    if (data.containsKey('series_index')) {
      context.handle(
        _seriesIndexMeta,
        seriesIndex.isAcceptableOrUnknown(
          data['series_index']!,
          _seriesIndexMeta,
        ),
      );
    }
    if (data.containsKey('genre')) {
      context.handle(
        _genreMeta,
        genre.isAcceptableOrUnknown(data['genre']!, _genreMeta),
      );
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('tags_json')) {
      context.handle(
        _tagsJsonMeta,
        tagsJson.isAcceptableOrUnknown(data['tags_json']!, _tagsJsonMeta),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('reading_status')) {
      context.handle(
        _readingStatusMeta,
        readingStatus.isAcceptableOrUnknown(
          data['reading_status']!,
          _readingStatusMeta,
        ),
      );
    }
    if (data.containsKey('is_favorite')) {
      context.handle(
        _isFavoriteMeta,
        isFavorite.isAcceptableOrUnknown(data['is_favorite']!, _isFavoriteMeta),
      );
    }
    if (data.containsKey('progress')) {
      context.handle(
        _progressMeta,
        progress.isAcceptableOrUnknown(data['progress']!, _progressMeta),
      );
    }
    if (data.containsKey('location_json')) {
      context.handle(
        _locationJsonMeta,
        locationJson.isAcceptableOrUnknown(
          data['location_json']!,
          _locationJsonMeta,
        ),
      );
    }
    if (data.containsKey('total_pages')) {
      context.handle(
        _totalPagesMeta,
        totalPages.isAcceptableOrUnknown(data['total_pages']!, _totalPagesMeta),
      );
    }
    if (data.containsKey('cover_rel_path')) {
      context.handle(
        _coverRelPathMeta,
        coverRelPath.isAcceptableOrUnknown(
          data['cover_rel_path']!,
          _coverRelPathMeta,
        ),
      );
    }
    if (data.containsKey('total_reading_seconds')) {
      context.handle(
        _totalReadingSecondsMeta,
        totalReadingSeconds.isAcceptableOrUnknown(
          data['total_reading_seconds']!,
          _totalReadingSecondsMeta,
        ),
      );
    }
    if (data.containsKey('date_added_ms')) {
      context.handle(
        _dateAddedMsMeta,
        dateAddedMs.isAcceptableOrUnknown(
          data['date_added_ms']!,
          _dateAddedMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dateAddedMsMeta);
    }
    if (data.containsKey('last_opened_ms')) {
      context.handle(
        _lastOpenedMsMeta,
        lastOpenedMs.isAcceptableOrUnknown(
          data['last_opened_ms']!,
          _lastOpenedMsMeta,
        ),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    if (data.containsKey('is_missing')) {
      context.handle(
        _isMissingMeta,
        isMissing.isAcceptableOrUnknown(data['is_missing']!, _isMissingMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {bookId};
  @override
  IndexBook map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndexBook(
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      relativePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}relative_path'],
      )!,
      shelfRelPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}shelf_rel_path'],
      )!,
      fileName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}file_name'],
      )!,
      format: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}format'],
      )!,
      fileSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}file_size'],
      )!,
      mtimeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mtime_ms'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      author: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}author'],
      )!,
      series: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}series'],
      ),
      seriesIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}series_index'],
      ),
      genre: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}genre'],
      ),
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      ),
      tagsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tags_json'],
      )!,
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}rating'],
      ),
      readingStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading_status'],
      )!,
      isFavorite: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_favorite'],
      )!,
      progress: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}progress'],
      )!,
      locationJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_json'],
      )!,
      totalPages: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_pages'],
      )!,
      coverRelPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cover_rel_path'],
      ),
      totalReadingSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_reading_seconds'],
      )!,
      dateAddedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}date_added_ms'],
      )!,
      lastOpenedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_opened_ms'],
      ),
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
      isMissing: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_missing'],
      )!,
    );
  }

  @override
  $IndexBooksTable createAlias(String alias) {
    return $IndexBooksTable(attachedDatabase, alias);
  }
}

class IndexBook extends DataClass implements Insertable<IndexBook> {
  final String bookId;
  final String relativePath;
  final String shelfRelPath;
  final String fileName;
  final String format;
  final int fileSize;
  final int mtimeMs;
  final String title;
  final String author;
  final String? series;
  final double? seriesIndex;
  final String? genre;
  final String? description;
  final String tagsJson;
  final int? rating;
  final String readingStatus;
  final bool isFavorite;
  final double progress;
  final String locationJson;
  final int totalPages;
  final String? coverRelPath;
  final int totalReadingSeconds;
  final int dateAddedMs;
  final int? lastOpenedMs;
  final int updatedAtMs;
  final bool isMissing;
  const IndexBook({
    required this.bookId,
    required this.relativePath,
    required this.shelfRelPath,
    required this.fileName,
    required this.format,
    required this.fileSize,
    required this.mtimeMs,
    required this.title,
    required this.author,
    this.series,
    this.seriesIndex,
    this.genre,
    this.description,
    required this.tagsJson,
    this.rating,
    required this.readingStatus,
    required this.isFavorite,
    required this.progress,
    required this.locationJson,
    required this.totalPages,
    this.coverRelPath,
    required this.totalReadingSeconds,
    required this.dateAddedMs,
    this.lastOpenedMs,
    required this.updatedAtMs,
    required this.isMissing,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['book_id'] = Variable<String>(bookId);
    map['relative_path'] = Variable<String>(relativePath);
    map['shelf_rel_path'] = Variable<String>(shelfRelPath);
    map['file_name'] = Variable<String>(fileName);
    map['format'] = Variable<String>(format);
    map['file_size'] = Variable<int>(fileSize);
    map['mtime_ms'] = Variable<int>(mtimeMs);
    map['title'] = Variable<String>(title);
    map['author'] = Variable<String>(author);
    if (!nullToAbsent || series != null) {
      map['series'] = Variable<String>(series);
    }
    if (!nullToAbsent || seriesIndex != null) {
      map['series_index'] = Variable<double>(seriesIndex);
    }
    if (!nullToAbsent || genre != null) {
      map['genre'] = Variable<String>(genre);
    }
    if (!nullToAbsent || description != null) {
      map['description'] = Variable<String>(description);
    }
    map['tags_json'] = Variable<String>(tagsJson);
    if (!nullToAbsent || rating != null) {
      map['rating'] = Variable<int>(rating);
    }
    map['reading_status'] = Variable<String>(readingStatus);
    map['is_favorite'] = Variable<bool>(isFavorite);
    map['progress'] = Variable<double>(progress);
    map['location_json'] = Variable<String>(locationJson);
    map['total_pages'] = Variable<int>(totalPages);
    if (!nullToAbsent || coverRelPath != null) {
      map['cover_rel_path'] = Variable<String>(coverRelPath);
    }
    map['total_reading_seconds'] = Variable<int>(totalReadingSeconds);
    map['date_added_ms'] = Variable<int>(dateAddedMs);
    if (!nullToAbsent || lastOpenedMs != null) {
      map['last_opened_ms'] = Variable<int>(lastOpenedMs);
    }
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    map['is_missing'] = Variable<bool>(isMissing);
    return map;
  }

  IndexBooksCompanion toCompanion(bool nullToAbsent) {
    return IndexBooksCompanion(
      bookId: Value(bookId),
      relativePath: Value(relativePath),
      shelfRelPath: Value(shelfRelPath),
      fileName: Value(fileName),
      format: Value(format),
      fileSize: Value(fileSize),
      mtimeMs: Value(mtimeMs),
      title: Value(title),
      author: Value(author),
      series: series == null && nullToAbsent
          ? const Value.absent()
          : Value(series),
      seriesIndex: seriesIndex == null && nullToAbsent
          ? const Value.absent()
          : Value(seriesIndex),
      genre: genre == null && nullToAbsent
          ? const Value.absent()
          : Value(genre),
      description: description == null && nullToAbsent
          ? const Value.absent()
          : Value(description),
      tagsJson: Value(tagsJson),
      rating: rating == null && nullToAbsent
          ? const Value.absent()
          : Value(rating),
      readingStatus: Value(readingStatus),
      isFavorite: Value(isFavorite),
      progress: Value(progress),
      locationJson: Value(locationJson),
      totalPages: Value(totalPages),
      coverRelPath: coverRelPath == null && nullToAbsent
          ? const Value.absent()
          : Value(coverRelPath),
      totalReadingSeconds: Value(totalReadingSeconds),
      dateAddedMs: Value(dateAddedMs),
      lastOpenedMs: lastOpenedMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastOpenedMs),
      updatedAtMs: Value(updatedAtMs),
      isMissing: Value(isMissing),
    );
  }

  factory IndexBook.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndexBook(
      bookId: serializer.fromJson<String>(json['bookId']),
      relativePath: serializer.fromJson<String>(json['relativePath']),
      shelfRelPath: serializer.fromJson<String>(json['shelfRelPath']),
      fileName: serializer.fromJson<String>(json['fileName']),
      format: serializer.fromJson<String>(json['format']),
      fileSize: serializer.fromJson<int>(json['fileSize']),
      mtimeMs: serializer.fromJson<int>(json['mtimeMs']),
      title: serializer.fromJson<String>(json['title']),
      author: serializer.fromJson<String>(json['author']),
      series: serializer.fromJson<String?>(json['series']),
      seriesIndex: serializer.fromJson<double?>(json['seriesIndex']),
      genre: serializer.fromJson<String?>(json['genre']),
      description: serializer.fromJson<String?>(json['description']),
      tagsJson: serializer.fromJson<String>(json['tagsJson']),
      rating: serializer.fromJson<int?>(json['rating']),
      readingStatus: serializer.fromJson<String>(json['readingStatus']),
      isFavorite: serializer.fromJson<bool>(json['isFavorite']),
      progress: serializer.fromJson<double>(json['progress']),
      locationJson: serializer.fromJson<String>(json['locationJson']),
      totalPages: serializer.fromJson<int>(json['totalPages']),
      coverRelPath: serializer.fromJson<String?>(json['coverRelPath']),
      totalReadingSeconds: serializer.fromJson<int>(
        json['totalReadingSeconds'],
      ),
      dateAddedMs: serializer.fromJson<int>(json['dateAddedMs']),
      lastOpenedMs: serializer.fromJson<int?>(json['lastOpenedMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
      isMissing: serializer.fromJson<bool>(json['isMissing']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'bookId': serializer.toJson<String>(bookId),
      'relativePath': serializer.toJson<String>(relativePath),
      'shelfRelPath': serializer.toJson<String>(shelfRelPath),
      'fileName': serializer.toJson<String>(fileName),
      'format': serializer.toJson<String>(format),
      'fileSize': serializer.toJson<int>(fileSize),
      'mtimeMs': serializer.toJson<int>(mtimeMs),
      'title': serializer.toJson<String>(title),
      'author': serializer.toJson<String>(author),
      'series': serializer.toJson<String?>(series),
      'seriesIndex': serializer.toJson<double?>(seriesIndex),
      'genre': serializer.toJson<String?>(genre),
      'description': serializer.toJson<String?>(description),
      'tagsJson': serializer.toJson<String>(tagsJson),
      'rating': serializer.toJson<int?>(rating),
      'readingStatus': serializer.toJson<String>(readingStatus),
      'isFavorite': serializer.toJson<bool>(isFavorite),
      'progress': serializer.toJson<double>(progress),
      'locationJson': serializer.toJson<String>(locationJson),
      'totalPages': serializer.toJson<int>(totalPages),
      'coverRelPath': serializer.toJson<String?>(coverRelPath),
      'totalReadingSeconds': serializer.toJson<int>(totalReadingSeconds),
      'dateAddedMs': serializer.toJson<int>(dateAddedMs),
      'lastOpenedMs': serializer.toJson<int?>(lastOpenedMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
      'isMissing': serializer.toJson<bool>(isMissing),
    };
  }

  IndexBook copyWith({
    String? bookId,
    String? relativePath,
    String? shelfRelPath,
    String? fileName,
    String? format,
    int? fileSize,
    int? mtimeMs,
    String? title,
    String? author,
    Value<String?> series = const Value.absent(),
    Value<double?> seriesIndex = const Value.absent(),
    Value<String?> genre = const Value.absent(),
    Value<String?> description = const Value.absent(),
    String? tagsJson,
    Value<int?> rating = const Value.absent(),
    String? readingStatus,
    bool? isFavorite,
    double? progress,
    String? locationJson,
    int? totalPages,
    Value<String?> coverRelPath = const Value.absent(),
    int? totalReadingSeconds,
    int? dateAddedMs,
    Value<int?> lastOpenedMs = const Value.absent(),
    int? updatedAtMs,
    bool? isMissing,
  }) => IndexBook(
    bookId: bookId ?? this.bookId,
    relativePath: relativePath ?? this.relativePath,
    shelfRelPath: shelfRelPath ?? this.shelfRelPath,
    fileName: fileName ?? this.fileName,
    format: format ?? this.format,
    fileSize: fileSize ?? this.fileSize,
    mtimeMs: mtimeMs ?? this.mtimeMs,
    title: title ?? this.title,
    author: author ?? this.author,
    series: series.present ? series.value : this.series,
    seriesIndex: seriesIndex.present ? seriesIndex.value : this.seriesIndex,
    genre: genre.present ? genre.value : this.genre,
    description: description.present ? description.value : this.description,
    tagsJson: tagsJson ?? this.tagsJson,
    rating: rating.present ? rating.value : this.rating,
    readingStatus: readingStatus ?? this.readingStatus,
    isFavorite: isFavorite ?? this.isFavorite,
    progress: progress ?? this.progress,
    locationJson: locationJson ?? this.locationJson,
    totalPages: totalPages ?? this.totalPages,
    coverRelPath: coverRelPath.present ? coverRelPath.value : this.coverRelPath,
    totalReadingSeconds: totalReadingSeconds ?? this.totalReadingSeconds,
    dateAddedMs: dateAddedMs ?? this.dateAddedMs,
    lastOpenedMs: lastOpenedMs.present ? lastOpenedMs.value : this.lastOpenedMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    isMissing: isMissing ?? this.isMissing,
  );
  IndexBook copyWithCompanion(IndexBooksCompanion data) {
    return IndexBook(
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      relativePath: data.relativePath.present
          ? data.relativePath.value
          : this.relativePath,
      shelfRelPath: data.shelfRelPath.present
          ? data.shelfRelPath.value
          : this.shelfRelPath,
      fileName: data.fileName.present ? data.fileName.value : this.fileName,
      format: data.format.present ? data.format.value : this.format,
      fileSize: data.fileSize.present ? data.fileSize.value : this.fileSize,
      mtimeMs: data.mtimeMs.present ? data.mtimeMs.value : this.mtimeMs,
      title: data.title.present ? data.title.value : this.title,
      author: data.author.present ? data.author.value : this.author,
      series: data.series.present ? data.series.value : this.series,
      seriesIndex: data.seriesIndex.present
          ? data.seriesIndex.value
          : this.seriesIndex,
      genre: data.genre.present ? data.genre.value : this.genre,
      description: data.description.present
          ? data.description.value
          : this.description,
      tagsJson: data.tagsJson.present ? data.tagsJson.value : this.tagsJson,
      rating: data.rating.present ? data.rating.value : this.rating,
      readingStatus: data.readingStatus.present
          ? data.readingStatus.value
          : this.readingStatus,
      isFavorite: data.isFavorite.present
          ? data.isFavorite.value
          : this.isFavorite,
      progress: data.progress.present ? data.progress.value : this.progress,
      locationJson: data.locationJson.present
          ? data.locationJson.value
          : this.locationJson,
      totalPages: data.totalPages.present
          ? data.totalPages.value
          : this.totalPages,
      coverRelPath: data.coverRelPath.present
          ? data.coverRelPath.value
          : this.coverRelPath,
      totalReadingSeconds: data.totalReadingSeconds.present
          ? data.totalReadingSeconds.value
          : this.totalReadingSeconds,
      dateAddedMs: data.dateAddedMs.present
          ? data.dateAddedMs.value
          : this.dateAddedMs,
      lastOpenedMs: data.lastOpenedMs.present
          ? data.lastOpenedMs.value
          : this.lastOpenedMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
      isMissing: data.isMissing.present ? data.isMissing.value : this.isMissing,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndexBook(')
          ..write('bookId: $bookId, ')
          ..write('relativePath: $relativePath, ')
          ..write('shelfRelPath: $shelfRelPath, ')
          ..write('fileName: $fileName, ')
          ..write('format: $format, ')
          ..write('fileSize: $fileSize, ')
          ..write('mtimeMs: $mtimeMs, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('series: $series, ')
          ..write('seriesIndex: $seriesIndex, ')
          ..write('genre: $genre, ')
          ..write('description: $description, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('rating: $rating, ')
          ..write('readingStatus: $readingStatus, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('progress: $progress, ')
          ..write('locationJson: $locationJson, ')
          ..write('totalPages: $totalPages, ')
          ..write('coverRelPath: $coverRelPath, ')
          ..write('totalReadingSeconds: $totalReadingSeconds, ')
          ..write('dateAddedMs: $dateAddedMs, ')
          ..write('lastOpenedMs: $lastOpenedMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('isMissing: $isMissing')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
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
    tagsJson,
    rating,
    readingStatus,
    isFavorite,
    progress,
    locationJson,
    totalPages,
    coverRelPath,
    totalReadingSeconds,
    dateAddedMs,
    lastOpenedMs,
    updatedAtMs,
    isMissing,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndexBook &&
          other.bookId == this.bookId &&
          other.relativePath == this.relativePath &&
          other.shelfRelPath == this.shelfRelPath &&
          other.fileName == this.fileName &&
          other.format == this.format &&
          other.fileSize == this.fileSize &&
          other.mtimeMs == this.mtimeMs &&
          other.title == this.title &&
          other.author == this.author &&
          other.series == this.series &&
          other.seriesIndex == this.seriesIndex &&
          other.genre == this.genre &&
          other.description == this.description &&
          other.tagsJson == this.tagsJson &&
          other.rating == this.rating &&
          other.readingStatus == this.readingStatus &&
          other.isFavorite == this.isFavorite &&
          other.progress == this.progress &&
          other.locationJson == this.locationJson &&
          other.totalPages == this.totalPages &&
          other.coverRelPath == this.coverRelPath &&
          other.totalReadingSeconds == this.totalReadingSeconds &&
          other.dateAddedMs == this.dateAddedMs &&
          other.lastOpenedMs == this.lastOpenedMs &&
          other.updatedAtMs == this.updatedAtMs &&
          other.isMissing == this.isMissing);
}

class IndexBooksCompanion extends UpdateCompanion<IndexBook> {
  final Value<String> bookId;
  final Value<String> relativePath;
  final Value<String> shelfRelPath;
  final Value<String> fileName;
  final Value<String> format;
  final Value<int> fileSize;
  final Value<int> mtimeMs;
  final Value<String> title;
  final Value<String> author;
  final Value<String?> series;
  final Value<double?> seriesIndex;
  final Value<String?> genre;
  final Value<String?> description;
  final Value<String> tagsJson;
  final Value<int?> rating;
  final Value<String> readingStatus;
  final Value<bool> isFavorite;
  final Value<double> progress;
  final Value<String> locationJson;
  final Value<int> totalPages;
  final Value<String?> coverRelPath;
  final Value<int> totalReadingSeconds;
  final Value<int> dateAddedMs;
  final Value<int?> lastOpenedMs;
  final Value<int> updatedAtMs;
  final Value<bool> isMissing;
  final Value<int> rowid;
  const IndexBooksCompanion({
    this.bookId = const Value.absent(),
    this.relativePath = const Value.absent(),
    this.shelfRelPath = const Value.absent(),
    this.fileName = const Value.absent(),
    this.format = const Value.absent(),
    this.fileSize = const Value.absent(),
    this.mtimeMs = const Value.absent(),
    this.title = const Value.absent(),
    this.author = const Value.absent(),
    this.series = const Value.absent(),
    this.seriesIndex = const Value.absent(),
    this.genre = const Value.absent(),
    this.description = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.rating = const Value.absent(),
    this.readingStatus = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.progress = const Value.absent(),
    this.locationJson = const Value.absent(),
    this.totalPages = const Value.absent(),
    this.coverRelPath = const Value.absent(),
    this.totalReadingSeconds = const Value.absent(),
    this.dateAddedMs = const Value.absent(),
    this.lastOpenedMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.isMissing = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndexBooksCompanion.insert({
    required String bookId,
    required String relativePath,
    this.shelfRelPath = const Value.absent(),
    required String fileName,
    required String format,
    this.fileSize = const Value.absent(),
    this.mtimeMs = const Value.absent(),
    required String title,
    this.author = const Value.absent(),
    this.series = const Value.absent(),
    this.seriesIndex = const Value.absent(),
    this.genre = const Value.absent(),
    this.description = const Value.absent(),
    this.tagsJson = const Value.absent(),
    this.rating = const Value.absent(),
    this.readingStatus = const Value.absent(),
    this.isFavorite = const Value.absent(),
    this.progress = const Value.absent(),
    this.locationJson = const Value.absent(),
    this.totalPages = const Value.absent(),
    this.coverRelPath = const Value.absent(),
    this.totalReadingSeconds = const Value.absent(),
    required int dateAddedMs,
    this.lastOpenedMs = const Value.absent(),
    required int updatedAtMs,
    this.isMissing = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : bookId = Value(bookId),
       relativePath = Value(relativePath),
       fileName = Value(fileName),
       format = Value(format),
       title = Value(title),
       dateAddedMs = Value(dateAddedMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<IndexBook> custom({
    Expression<String>? bookId,
    Expression<String>? relativePath,
    Expression<String>? shelfRelPath,
    Expression<String>? fileName,
    Expression<String>? format,
    Expression<int>? fileSize,
    Expression<int>? mtimeMs,
    Expression<String>? title,
    Expression<String>? author,
    Expression<String>? series,
    Expression<double>? seriesIndex,
    Expression<String>? genre,
    Expression<String>? description,
    Expression<String>? tagsJson,
    Expression<int>? rating,
    Expression<String>? readingStatus,
    Expression<bool>? isFavorite,
    Expression<double>? progress,
    Expression<String>? locationJson,
    Expression<int>? totalPages,
    Expression<String>? coverRelPath,
    Expression<int>? totalReadingSeconds,
    Expression<int>? dateAddedMs,
    Expression<int>? lastOpenedMs,
    Expression<int>? updatedAtMs,
    Expression<bool>? isMissing,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (bookId != null) 'book_id': bookId,
      if (relativePath != null) 'relative_path': relativePath,
      if (shelfRelPath != null) 'shelf_rel_path': shelfRelPath,
      if (fileName != null) 'file_name': fileName,
      if (format != null) 'format': format,
      if (fileSize != null) 'file_size': fileSize,
      if (mtimeMs != null) 'mtime_ms': mtimeMs,
      if (title != null) 'title': title,
      if (author != null) 'author': author,
      if (series != null) 'series': series,
      if (seriesIndex != null) 'series_index': seriesIndex,
      if (genre != null) 'genre': genre,
      if (description != null) 'description': description,
      if (tagsJson != null) 'tags_json': tagsJson,
      if (rating != null) 'rating': rating,
      if (readingStatus != null) 'reading_status': readingStatus,
      if (isFavorite != null) 'is_favorite': isFavorite,
      if (progress != null) 'progress': progress,
      if (locationJson != null) 'location_json': locationJson,
      if (totalPages != null) 'total_pages': totalPages,
      if (coverRelPath != null) 'cover_rel_path': coverRelPath,
      if (totalReadingSeconds != null)
        'total_reading_seconds': totalReadingSeconds,
      if (dateAddedMs != null) 'date_added_ms': dateAddedMs,
      if (lastOpenedMs != null) 'last_opened_ms': lastOpenedMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (isMissing != null) 'is_missing': isMissing,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndexBooksCompanion copyWith({
    Value<String>? bookId,
    Value<String>? relativePath,
    Value<String>? shelfRelPath,
    Value<String>? fileName,
    Value<String>? format,
    Value<int>? fileSize,
    Value<int>? mtimeMs,
    Value<String>? title,
    Value<String>? author,
    Value<String?>? series,
    Value<double?>? seriesIndex,
    Value<String?>? genre,
    Value<String?>? description,
    Value<String>? tagsJson,
    Value<int?>? rating,
    Value<String>? readingStatus,
    Value<bool>? isFavorite,
    Value<double>? progress,
    Value<String>? locationJson,
    Value<int>? totalPages,
    Value<String?>? coverRelPath,
    Value<int>? totalReadingSeconds,
    Value<int>? dateAddedMs,
    Value<int?>? lastOpenedMs,
    Value<int>? updatedAtMs,
    Value<bool>? isMissing,
    Value<int>? rowid,
  }) {
    return IndexBooksCompanion(
      bookId: bookId ?? this.bookId,
      relativePath: relativePath ?? this.relativePath,
      shelfRelPath: shelfRelPath ?? this.shelfRelPath,
      fileName: fileName ?? this.fileName,
      format: format ?? this.format,
      fileSize: fileSize ?? this.fileSize,
      mtimeMs: mtimeMs ?? this.mtimeMs,
      title: title ?? this.title,
      author: author ?? this.author,
      series: series ?? this.series,
      seriesIndex: seriesIndex ?? this.seriesIndex,
      genre: genre ?? this.genre,
      description: description ?? this.description,
      tagsJson: tagsJson ?? this.tagsJson,
      rating: rating ?? this.rating,
      readingStatus: readingStatus ?? this.readingStatus,
      isFavorite: isFavorite ?? this.isFavorite,
      progress: progress ?? this.progress,
      locationJson: locationJson ?? this.locationJson,
      totalPages: totalPages ?? this.totalPages,
      coverRelPath: coverRelPath ?? this.coverRelPath,
      totalReadingSeconds: totalReadingSeconds ?? this.totalReadingSeconds,
      dateAddedMs: dateAddedMs ?? this.dateAddedMs,
      lastOpenedMs: lastOpenedMs ?? this.lastOpenedMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      isMissing: isMissing ?? this.isMissing,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (relativePath.present) {
      map['relative_path'] = Variable<String>(relativePath.value);
    }
    if (shelfRelPath.present) {
      map['shelf_rel_path'] = Variable<String>(shelfRelPath.value);
    }
    if (fileName.present) {
      map['file_name'] = Variable<String>(fileName.value);
    }
    if (format.present) {
      map['format'] = Variable<String>(format.value);
    }
    if (fileSize.present) {
      map['file_size'] = Variable<int>(fileSize.value);
    }
    if (mtimeMs.present) {
      map['mtime_ms'] = Variable<int>(mtimeMs.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (author.present) {
      map['author'] = Variable<String>(author.value);
    }
    if (series.present) {
      map['series'] = Variable<String>(series.value);
    }
    if (seriesIndex.present) {
      map['series_index'] = Variable<double>(seriesIndex.value);
    }
    if (genre.present) {
      map['genre'] = Variable<String>(genre.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (tagsJson.present) {
      map['tags_json'] = Variable<String>(tagsJson.value);
    }
    if (rating.present) {
      map['rating'] = Variable<int>(rating.value);
    }
    if (readingStatus.present) {
      map['reading_status'] = Variable<String>(readingStatus.value);
    }
    if (isFavorite.present) {
      map['is_favorite'] = Variable<bool>(isFavorite.value);
    }
    if (progress.present) {
      map['progress'] = Variable<double>(progress.value);
    }
    if (locationJson.present) {
      map['location_json'] = Variable<String>(locationJson.value);
    }
    if (totalPages.present) {
      map['total_pages'] = Variable<int>(totalPages.value);
    }
    if (coverRelPath.present) {
      map['cover_rel_path'] = Variable<String>(coverRelPath.value);
    }
    if (totalReadingSeconds.present) {
      map['total_reading_seconds'] = Variable<int>(totalReadingSeconds.value);
    }
    if (dateAddedMs.present) {
      map['date_added_ms'] = Variable<int>(dateAddedMs.value);
    }
    if (lastOpenedMs.present) {
      map['last_opened_ms'] = Variable<int>(lastOpenedMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (isMissing.present) {
      map['is_missing'] = Variable<bool>(isMissing.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndexBooksCompanion(')
          ..write('bookId: $bookId, ')
          ..write('relativePath: $relativePath, ')
          ..write('shelfRelPath: $shelfRelPath, ')
          ..write('fileName: $fileName, ')
          ..write('format: $format, ')
          ..write('fileSize: $fileSize, ')
          ..write('mtimeMs: $mtimeMs, ')
          ..write('title: $title, ')
          ..write('author: $author, ')
          ..write('series: $series, ')
          ..write('seriesIndex: $seriesIndex, ')
          ..write('genre: $genre, ')
          ..write('description: $description, ')
          ..write('tagsJson: $tagsJson, ')
          ..write('rating: $rating, ')
          ..write('readingStatus: $readingStatus, ')
          ..write('isFavorite: $isFavorite, ')
          ..write('progress: $progress, ')
          ..write('locationJson: $locationJson, ')
          ..write('totalPages: $totalPages, ')
          ..write('coverRelPath: $coverRelPath, ')
          ..write('totalReadingSeconds: $totalReadingSeconds, ')
          ..write('dateAddedMs: $dateAddedMs, ')
          ..write('lastOpenedMs: $lastOpenedMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('isMissing: $isMissing, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IndexShelvesTable extends IndexShelves
    with TableInfo<$IndexShelvesTable, IndexShelf> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndexShelvesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _relPathMeta = const VerificationMeta(
    'relPath',
  );
  @override
  late final GeneratedColumn<String> relPath = GeneratedColumn<String>(
    'rel_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentRelPathMeta = const VerificationMeta(
    'parentRelPath',
  );
  @override
  late final GeneratedColumn<String> parentRelPath = GeneratedColumn<String>(
    'parent_rel_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bookCountMeta = const VerificationMeta(
    'bookCount',
  );
  @override
  late final GeneratedColumn<int> bookCount = GeneratedColumn<int>(
    'book_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _displayOrderMeta = const VerificationMeta(
    'displayOrder',
  );
  @override
  late final GeneratedColumn<int> displayOrder = GeneratedColumn<int>(
    'display_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _iconNameMeta = const VerificationMeta(
    'iconName',
  );
  @override
  late final GeneratedColumn<String> iconName = GeneratedColumn<String>(
    'icon_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _colorHexMeta = const VerificationMeta(
    'colorHex',
  );
  @override
  late final GeneratedColumn<String> colorHex = GeneratedColumn<String>(
    'color_hex',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    relPath,
    name,
    parentRelPath,
    bookCount,
    displayOrder,
    iconName,
    colorHex,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'index_shelves';
  @override
  VerificationContext validateIntegrity(
    Insertable<IndexShelf> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('rel_path')) {
      context.handle(
        _relPathMeta,
        relPath.isAcceptableOrUnknown(data['rel_path']!, _relPathMeta),
      );
    } else if (isInserting) {
      context.missing(_relPathMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('parent_rel_path')) {
      context.handle(
        _parentRelPathMeta,
        parentRelPath.isAcceptableOrUnknown(
          data['parent_rel_path']!,
          _parentRelPathMeta,
        ),
      );
    }
    if (data.containsKey('book_count')) {
      context.handle(
        _bookCountMeta,
        bookCount.isAcceptableOrUnknown(data['book_count']!, _bookCountMeta),
      );
    }
    if (data.containsKey('display_order')) {
      context.handle(
        _displayOrderMeta,
        displayOrder.isAcceptableOrUnknown(
          data['display_order']!,
          _displayOrderMeta,
        ),
      );
    }
    if (data.containsKey('icon_name')) {
      context.handle(
        _iconNameMeta,
        iconName.isAcceptableOrUnknown(data['icon_name']!, _iconNameMeta),
      );
    }
    if (data.containsKey('color_hex')) {
      context.handle(
        _colorHexMeta,
        colorHex.isAcceptableOrUnknown(data['color_hex']!, _colorHexMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {relPath};
  @override
  IndexShelf map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndexShelf(
      relPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rel_path'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      parentRelPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_rel_path'],
      ),
      bookCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}book_count'],
      )!,
      displayOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}display_order'],
      )!,
      iconName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_name'],
      ),
      colorHex: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color_hex'],
      ),
    );
  }

  @override
  $IndexShelvesTable createAlias(String alias) {
    return $IndexShelvesTable(attachedDatabase, alias);
  }
}

class IndexShelf extends DataClass implements Insertable<IndexShelf> {
  final String relPath;
  final String name;
  final String? parentRelPath;
  final int bookCount;
  final int displayOrder;
  final String? iconName;
  final String? colorHex;
  const IndexShelf({
    required this.relPath,
    required this.name,
    this.parentRelPath,
    required this.bookCount,
    required this.displayOrder,
    this.iconName,
    this.colorHex,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['rel_path'] = Variable<String>(relPath);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || parentRelPath != null) {
      map['parent_rel_path'] = Variable<String>(parentRelPath);
    }
    map['book_count'] = Variable<int>(bookCount);
    map['display_order'] = Variable<int>(displayOrder);
    if (!nullToAbsent || iconName != null) {
      map['icon_name'] = Variable<String>(iconName);
    }
    if (!nullToAbsent || colorHex != null) {
      map['color_hex'] = Variable<String>(colorHex);
    }
    return map;
  }

  IndexShelvesCompanion toCompanion(bool nullToAbsent) {
    return IndexShelvesCompanion(
      relPath: Value(relPath),
      name: Value(name),
      parentRelPath: parentRelPath == null && nullToAbsent
          ? const Value.absent()
          : Value(parentRelPath),
      bookCount: Value(bookCount),
      displayOrder: Value(displayOrder),
      iconName: iconName == null && nullToAbsent
          ? const Value.absent()
          : Value(iconName),
      colorHex: colorHex == null && nullToAbsent
          ? const Value.absent()
          : Value(colorHex),
    );
  }

  factory IndexShelf.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndexShelf(
      relPath: serializer.fromJson<String>(json['relPath']),
      name: serializer.fromJson<String>(json['name']),
      parentRelPath: serializer.fromJson<String?>(json['parentRelPath']),
      bookCount: serializer.fromJson<int>(json['bookCount']),
      displayOrder: serializer.fromJson<int>(json['displayOrder']),
      iconName: serializer.fromJson<String?>(json['iconName']),
      colorHex: serializer.fromJson<String?>(json['colorHex']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'relPath': serializer.toJson<String>(relPath),
      'name': serializer.toJson<String>(name),
      'parentRelPath': serializer.toJson<String?>(parentRelPath),
      'bookCount': serializer.toJson<int>(bookCount),
      'displayOrder': serializer.toJson<int>(displayOrder),
      'iconName': serializer.toJson<String?>(iconName),
      'colorHex': serializer.toJson<String?>(colorHex),
    };
  }

  IndexShelf copyWith({
    String? relPath,
    String? name,
    Value<String?> parentRelPath = const Value.absent(),
    int? bookCount,
    int? displayOrder,
    Value<String?> iconName = const Value.absent(),
    Value<String?> colorHex = const Value.absent(),
  }) => IndexShelf(
    relPath: relPath ?? this.relPath,
    name: name ?? this.name,
    parentRelPath: parentRelPath.present
        ? parentRelPath.value
        : this.parentRelPath,
    bookCount: bookCount ?? this.bookCount,
    displayOrder: displayOrder ?? this.displayOrder,
    iconName: iconName.present ? iconName.value : this.iconName,
    colorHex: colorHex.present ? colorHex.value : this.colorHex,
  );
  IndexShelf copyWithCompanion(IndexShelvesCompanion data) {
    return IndexShelf(
      relPath: data.relPath.present ? data.relPath.value : this.relPath,
      name: data.name.present ? data.name.value : this.name,
      parentRelPath: data.parentRelPath.present
          ? data.parentRelPath.value
          : this.parentRelPath,
      bookCount: data.bookCount.present ? data.bookCount.value : this.bookCount,
      displayOrder: data.displayOrder.present
          ? data.displayOrder.value
          : this.displayOrder,
      iconName: data.iconName.present ? data.iconName.value : this.iconName,
      colorHex: data.colorHex.present ? data.colorHex.value : this.colorHex,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndexShelf(')
          ..write('relPath: $relPath, ')
          ..write('name: $name, ')
          ..write('parentRelPath: $parentRelPath, ')
          ..write('bookCount: $bookCount, ')
          ..write('displayOrder: $displayOrder, ')
          ..write('iconName: $iconName, ')
          ..write('colorHex: $colorHex')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    relPath,
    name,
    parentRelPath,
    bookCount,
    displayOrder,
    iconName,
    colorHex,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndexShelf &&
          other.relPath == this.relPath &&
          other.name == this.name &&
          other.parentRelPath == this.parentRelPath &&
          other.bookCount == this.bookCount &&
          other.displayOrder == this.displayOrder &&
          other.iconName == this.iconName &&
          other.colorHex == this.colorHex);
}

class IndexShelvesCompanion extends UpdateCompanion<IndexShelf> {
  final Value<String> relPath;
  final Value<String> name;
  final Value<String?> parentRelPath;
  final Value<int> bookCount;
  final Value<int> displayOrder;
  final Value<String?> iconName;
  final Value<String?> colorHex;
  final Value<int> rowid;
  const IndexShelvesCompanion({
    this.relPath = const Value.absent(),
    this.name = const Value.absent(),
    this.parentRelPath = const Value.absent(),
    this.bookCount = const Value.absent(),
    this.displayOrder = const Value.absent(),
    this.iconName = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndexShelvesCompanion.insert({
    required String relPath,
    required String name,
    this.parentRelPath = const Value.absent(),
    this.bookCount = const Value.absent(),
    this.displayOrder = const Value.absent(),
    this.iconName = const Value.absent(),
    this.colorHex = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : relPath = Value(relPath),
       name = Value(name);
  static Insertable<IndexShelf> custom({
    Expression<String>? relPath,
    Expression<String>? name,
    Expression<String>? parentRelPath,
    Expression<int>? bookCount,
    Expression<int>? displayOrder,
    Expression<String>? iconName,
    Expression<String>? colorHex,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (relPath != null) 'rel_path': relPath,
      if (name != null) 'name': name,
      if (parentRelPath != null) 'parent_rel_path': parentRelPath,
      if (bookCount != null) 'book_count': bookCount,
      if (displayOrder != null) 'display_order': displayOrder,
      if (iconName != null) 'icon_name': iconName,
      if (colorHex != null) 'color_hex': colorHex,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndexShelvesCompanion copyWith({
    Value<String>? relPath,
    Value<String>? name,
    Value<String?>? parentRelPath,
    Value<int>? bookCount,
    Value<int>? displayOrder,
    Value<String?>? iconName,
    Value<String?>? colorHex,
    Value<int>? rowid,
  }) {
    return IndexShelvesCompanion(
      relPath: relPath ?? this.relPath,
      name: name ?? this.name,
      parentRelPath: parentRelPath ?? this.parentRelPath,
      bookCount: bookCount ?? this.bookCount,
      displayOrder: displayOrder ?? this.displayOrder,
      iconName: iconName ?? this.iconName,
      colorHex: colorHex ?? this.colorHex,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (relPath.present) {
      map['rel_path'] = Variable<String>(relPath.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (parentRelPath.present) {
      map['parent_rel_path'] = Variable<String>(parentRelPath.value);
    }
    if (bookCount.present) {
      map['book_count'] = Variable<int>(bookCount.value);
    }
    if (displayOrder.present) {
      map['display_order'] = Variable<int>(displayOrder.value);
    }
    if (iconName.present) {
      map['icon_name'] = Variable<String>(iconName.value);
    }
    if (colorHex.present) {
      map['color_hex'] = Variable<String>(colorHex.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndexShelvesCompanion(')
          ..write('relPath: $relPath, ')
          ..write('name: $name, ')
          ..write('parentRelPath: $parentRelPath, ')
          ..write('bookCount: $bookCount, ')
          ..write('displayOrder: $displayOrder, ')
          ..write('iconName: $iconName, ')
          ..write('colorHex: $colorHex, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IndexBookmarksTable extends IndexBookmarks
    with TableInfo<$IndexBookmarksTable, IndexBookmark> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndexBookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES index_books (book_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _locationJsonMeta = const VerificationMeta(
    'locationJson',
  );
  @override
  late final GeneratedColumn<String> locationJson = GeneratedColumn<String>(
    'location_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterTitleMeta = const VerificationMeta(
    'chapterTitle',
  );
  @override
  late final GeneratedColumn<String> chapterTitle = GeneratedColumn<String>(
    'chapter_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    locationJson,
    chapterTitle,
    label,
    createdAtMs,
    updatedAtMs,
    isDeleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'index_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<IndexBookmark> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('location_json')) {
      context.handle(
        _locationJsonMeta,
        locationJson.isAcceptableOrUnknown(
          data['location_json']!,
          _locationJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_locationJsonMeta);
    }
    if (data.containsKey('chapter_title')) {
      context.handle(
        _chapterTitleMeta,
        chapterTitle.isAcceptableOrUnknown(
          data['chapter_title']!,
          _chapterTitleMeta,
        ),
      );
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IndexBookmark map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndexBookmark(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      locationJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_json'],
      )!,
      chapterTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_title'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
    );
  }

  @override
  $IndexBookmarksTable createAlias(String alias) {
    return $IndexBookmarksTable(attachedDatabase, alias);
  }
}

class IndexBookmark extends DataClass implements Insertable<IndexBookmark> {
  final String id;
  final String bookId;
  final String locationJson;
  final String chapterTitle;
  final String label;
  final int createdAtMs;
  final int updatedAtMs;
  final bool isDeleted;
  const IndexBookmark({
    required this.id,
    required this.bookId,
    required this.locationJson,
    required this.chapterTitle,
    required this.label,
    required this.createdAtMs,
    required this.updatedAtMs,
    required this.isDeleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    map['location_json'] = Variable<String>(locationJson);
    map['chapter_title'] = Variable<String>(chapterTitle);
    map['label'] = Variable<String>(label);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    map['is_deleted'] = Variable<bool>(isDeleted);
    return map;
  }

  IndexBookmarksCompanion toCompanion(bool nullToAbsent) {
    return IndexBookmarksCompanion(
      id: Value(id),
      bookId: Value(bookId),
      locationJson: Value(locationJson),
      chapterTitle: Value(chapterTitle),
      label: Value(label),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: Value(updatedAtMs),
      isDeleted: Value(isDeleted),
    );
  }

  factory IndexBookmark.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndexBookmark(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      locationJson: serializer.fromJson<String>(json['locationJson']),
      chapterTitle: serializer.fromJson<String>(json['chapterTitle']),
      label: serializer.fromJson<String>(json['label']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'locationJson': serializer.toJson<String>(locationJson),
      'chapterTitle': serializer.toJson<String>(chapterTitle),
      'label': serializer.toJson<String>(label),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
      'isDeleted': serializer.toJson<bool>(isDeleted),
    };
  }

  IndexBookmark copyWith({
    String? id,
    String? bookId,
    String? locationJson,
    String? chapterTitle,
    String? label,
    int? createdAtMs,
    int? updatedAtMs,
    bool? isDeleted,
  }) => IndexBookmark(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    locationJson: locationJson ?? this.locationJson,
    chapterTitle: chapterTitle ?? this.chapterTitle,
    label: label ?? this.label,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    isDeleted: isDeleted ?? this.isDeleted,
  );
  IndexBookmark copyWithCompanion(IndexBookmarksCompanion data) {
    return IndexBookmark(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      locationJson: data.locationJson.present
          ? data.locationJson.value
          : this.locationJson,
      chapterTitle: data.chapterTitle.present
          ? data.chapterTitle.value
          : this.chapterTitle,
      label: data.label.present ? data.label.value : this.label,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndexBookmark(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('locationJson: $locationJson, ')
          ..write('chapterTitle: $chapterTitle, ')
          ..write('label: $label, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('isDeleted: $isDeleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    locationJson,
    chapterTitle,
    label,
    createdAtMs,
    updatedAtMs,
    isDeleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndexBookmark &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.locationJson == this.locationJson &&
          other.chapterTitle == this.chapterTitle &&
          other.label == this.label &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs &&
          other.isDeleted == this.isDeleted);
}

class IndexBookmarksCompanion extends UpdateCompanion<IndexBookmark> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<String> locationJson;
  final Value<String> chapterTitle;
  final Value<String> label;
  final Value<int> createdAtMs;
  final Value<int> updatedAtMs;
  final Value<bool> isDeleted;
  final Value<int> rowid;
  const IndexBookmarksCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.locationJson = const Value.absent(),
    this.chapterTitle = const Value.absent(),
    this.label = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndexBookmarksCompanion.insert({
    required String id,
    required String bookId,
    required String locationJson,
    this.chapterTitle = const Value.absent(),
    this.label = const Value.absent(),
    required int createdAtMs,
    required int updatedAtMs,
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bookId = Value(bookId),
       locationJson = Value(locationJson),
       createdAtMs = Value(createdAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<IndexBookmark> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<String>? locationJson,
    Expression<String>? chapterTitle,
    Expression<String>? label,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<bool>? isDeleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (locationJson != null) 'location_json': locationJson,
      if (chapterTitle != null) 'chapter_title': chapterTitle,
      if (label != null) 'label': label,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndexBookmarksCompanion copyWith({
    Value<String>? id,
    Value<String>? bookId,
    Value<String>? locationJson,
    Value<String>? chapterTitle,
    Value<String>? label,
    Value<int>? createdAtMs,
    Value<int>? updatedAtMs,
    Value<bool>? isDeleted,
    Value<int>? rowid,
  }) {
    return IndexBookmarksCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      locationJson: locationJson ?? this.locationJson,
      chapterTitle: chapterTitle ?? this.chapterTitle,
      label: label ?? this.label,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      isDeleted: isDeleted ?? this.isDeleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (locationJson.present) {
      map['location_json'] = Variable<String>(locationJson.value);
    }
    if (chapterTitle.present) {
      map['chapter_title'] = Variable<String>(chapterTitle.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndexBookmarksCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('locationJson: $locationJson, ')
          ..write('chapterTitle: $chapterTitle, ')
          ..write('label: $label, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IndexHighlightsTable extends IndexHighlights
    with TableInfo<$IndexHighlightsTable, IndexHighlight> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndexHighlightsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES index_books (book_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _locationJsonMeta = const VerificationMeta(
    'locationJson',
  );
  @override
  late final GeneratedColumn<String> locationJson = GeneratedColumn<String>(
    'location_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _chapterTitleMeta = const VerificationMeta(
    'chapterTitle',
  );
  @override
  late final GeneratedColumn<String> chapterTitle = GeneratedColumn<String>(
    'chapter_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _selectedTextMeta = const VerificationMeta(
    'selectedText',
  );
  @override
  late final GeneratedColumn<String> selectedText = GeneratedColumn<String>(
    'selected_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _colorMeta = const VerificationMeta('color');
  @override
  late final GeneratedColumn<String> color = GeneratedColumn<String>(
    'color',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('yellow'),
  );
  static const VerificationMeta _createdAtMsMeta = const VerificationMeta(
    'createdAtMs',
  );
  @override
  late final GeneratedColumn<int> createdAtMs = GeneratedColumn<int>(
    'created_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    locationJson,
    chapterTitle,
    selectedText,
    note,
    color,
    createdAtMs,
    updatedAtMs,
    isDeleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'index_highlights';
  @override
  VerificationContext validateIntegrity(
    Insertable<IndexHighlight> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('location_json')) {
      context.handle(
        _locationJsonMeta,
        locationJson.isAcceptableOrUnknown(
          data['location_json']!,
          _locationJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_locationJsonMeta);
    }
    if (data.containsKey('chapter_title')) {
      context.handle(
        _chapterTitleMeta,
        chapterTitle.isAcceptableOrUnknown(
          data['chapter_title']!,
          _chapterTitleMeta,
        ),
      );
    }
    if (data.containsKey('selected_text')) {
      context.handle(
        _selectedTextMeta,
        selectedText.isAcceptableOrUnknown(
          data['selected_text']!,
          _selectedTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_selectedTextMeta);
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('color')) {
      context.handle(
        _colorMeta,
        color.isAcceptableOrUnknown(data['color']!, _colorMeta),
      );
    }
    if (data.containsKey('created_at_ms')) {
      context.handle(
        _createdAtMsMeta,
        createdAtMs.isAcceptableOrUnknown(
          data['created_at_ms']!,
          _createdAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_createdAtMsMeta);
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IndexHighlight map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndexHighlight(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      locationJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}location_json'],
      )!,
      chapterTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chapter_title'],
      )!,
      selectedText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}selected_text'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      )!,
      color: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}color'],
      )!,
      createdAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at_ms'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
    );
  }

  @override
  $IndexHighlightsTable createAlias(String alias) {
    return $IndexHighlightsTable(attachedDatabase, alias);
  }
}

class IndexHighlight extends DataClass implements Insertable<IndexHighlight> {
  final String id;
  final String bookId;
  final String locationJson;
  final String chapterTitle;
  final String selectedText;
  final String note;
  final String color;
  final int createdAtMs;
  final int updatedAtMs;
  final bool isDeleted;
  const IndexHighlight({
    required this.id,
    required this.bookId,
    required this.locationJson,
    required this.chapterTitle,
    required this.selectedText,
    required this.note,
    required this.color,
    required this.createdAtMs,
    required this.updatedAtMs,
    required this.isDeleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    map['location_json'] = Variable<String>(locationJson);
    map['chapter_title'] = Variable<String>(chapterTitle);
    map['selected_text'] = Variable<String>(selectedText);
    map['note'] = Variable<String>(note);
    map['color'] = Variable<String>(color);
    map['created_at_ms'] = Variable<int>(createdAtMs);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    map['is_deleted'] = Variable<bool>(isDeleted);
    return map;
  }

  IndexHighlightsCompanion toCompanion(bool nullToAbsent) {
    return IndexHighlightsCompanion(
      id: Value(id),
      bookId: Value(bookId),
      locationJson: Value(locationJson),
      chapterTitle: Value(chapterTitle),
      selectedText: Value(selectedText),
      note: Value(note),
      color: Value(color),
      createdAtMs: Value(createdAtMs),
      updatedAtMs: Value(updatedAtMs),
      isDeleted: Value(isDeleted),
    );
  }

  factory IndexHighlight.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndexHighlight(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      locationJson: serializer.fromJson<String>(json['locationJson']),
      chapterTitle: serializer.fromJson<String>(json['chapterTitle']),
      selectedText: serializer.fromJson<String>(json['selectedText']),
      note: serializer.fromJson<String>(json['note']),
      color: serializer.fromJson<String>(json['color']),
      createdAtMs: serializer.fromJson<int>(json['createdAtMs']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'locationJson': serializer.toJson<String>(locationJson),
      'chapterTitle': serializer.toJson<String>(chapterTitle),
      'selectedText': serializer.toJson<String>(selectedText),
      'note': serializer.toJson<String>(note),
      'color': serializer.toJson<String>(color),
      'createdAtMs': serializer.toJson<int>(createdAtMs),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
      'isDeleted': serializer.toJson<bool>(isDeleted),
    };
  }

  IndexHighlight copyWith({
    String? id,
    String? bookId,
    String? locationJson,
    String? chapterTitle,
    String? selectedText,
    String? note,
    String? color,
    int? createdAtMs,
    int? updatedAtMs,
    bool? isDeleted,
  }) => IndexHighlight(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    locationJson: locationJson ?? this.locationJson,
    chapterTitle: chapterTitle ?? this.chapterTitle,
    selectedText: selectedText ?? this.selectedText,
    note: note ?? this.note,
    color: color ?? this.color,
    createdAtMs: createdAtMs ?? this.createdAtMs,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    isDeleted: isDeleted ?? this.isDeleted,
  );
  IndexHighlight copyWithCompanion(IndexHighlightsCompanion data) {
    return IndexHighlight(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      locationJson: data.locationJson.present
          ? data.locationJson.value
          : this.locationJson,
      chapterTitle: data.chapterTitle.present
          ? data.chapterTitle.value
          : this.chapterTitle,
      selectedText: data.selectedText.present
          ? data.selectedText.value
          : this.selectedText,
      note: data.note.present ? data.note.value : this.note,
      color: data.color.present ? data.color.value : this.color,
      createdAtMs: data.createdAtMs.present
          ? data.createdAtMs.value
          : this.createdAtMs,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndexHighlight(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('locationJson: $locationJson, ')
          ..write('chapterTitle: $chapterTitle, ')
          ..write('selectedText: $selectedText, ')
          ..write('note: $note, ')
          ..write('color: $color, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('isDeleted: $isDeleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    locationJson,
    chapterTitle,
    selectedText,
    note,
    color,
    createdAtMs,
    updatedAtMs,
    isDeleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndexHighlight &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.locationJson == this.locationJson &&
          other.chapterTitle == this.chapterTitle &&
          other.selectedText == this.selectedText &&
          other.note == this.note &&
          other.color == this.color &&
          other.createdAtMs == this.createdAtMs &&
          other.updatedAtMs == this.updatedAtMs &&
          other.isDeleted == this.isDeleted);
}

class IndexHighlightsCompanion extends UpdateCompanion<IndexHighlight> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<String> locationJson;
  final Value<String> chapterTitle;
  final Value<String> selectedText;
  final Value<String> note;
  final Value<String> color;
  final Value<int> createdAtMs;
  final Value<int> updatedAtMs;
  final Value<bool> isDeleted;
  final Value<int> rowid;
  const IndexHighlightsCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.locationJson = const Value.absent(),
    this.chapterTitle = const Value.absent(),
    this.selectedText = const Value.absent(),
    this.note = const Value.absent(),
    this.color = const Value.absent(),
    this.createdAtMs = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndexHighlightsCompanion.insert({
    required String id,
    required String bookId,
    required String locationJson,
    this.chapterTitle = const Value.absent(),
    required String selectedText,
    this.note = const Value.absent(),
    this.color = const Value.absent(),
    required int createdAtMs,
    required int updatedAtMs,
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bookId = Value(bookId),
       locationJson = Value(locationJson),
       selectedText = Value(selectedText),
       createdAtMs = Value(createdAtMs),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<IndexHighlight> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<String>? locationJson,
    Expression<String>? chapterTitle,
    Expression<String>? selectedText,
    Expression<String>? note,
    Expression<String>? color,
    Expression<int>? createdAtMs,
    Expression<int>? updatedAtMs,
    Expression<bool>? isDeleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (locationJson != null) 'location_json': locationJson,
      if (chapterTitle != null) 'chapter_title': chapterTitle,
      if (selectedText != null) 'selected_text': selectedText,
      if (note != null) 'note': note,
      if (color != null) 'color': color,
      if (createdAtMs != null) 'created_at_ms': createdAtMs,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndexHighlightsCompanion copyWith({
    Value<String>? id,
    Value<String>? bookId,
    Value<String>? locationJson,
    Value<String>? chapterTitle,
    Value<String>? selectedText,
    Value<String>? note,
    Value<String>? color,
    Value<int>? createdAtMs,
    Value<int>? updatedAtMs,
    Value<bool>? isDeleted,
    Value<int>? rowid,
  }) {
    return IndexHighlightsCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      locationJson: locationJson ?? this.locationJson,
      chapterTitle: chapterTitle ?? this.chapterTitle,
      selectedText: selectedText ?? this.selectedText,
      note: note ?? this.note,
      color: color ?? this.color,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      isDeleted: isDeleted ?? this.isDeleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (locationJson.present) {
      map['location_json'] = Variable<String>(locationJson.value);
    }
    if (chapterTitle.present) {
      map['chapter_title'] = Variable<String>(chapterTitle.value);
    }
    if (selectedText.present) {
      map['selected_text'] = Variable<String>(selectedText.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (color.present) {
      map['color'] = Variable<String>(color.value);
    }
    if (createdAtMs.present) {
      map['created_at_ms'] = Variable<int>(createdAtMs.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndexHighlightsCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('locationJson: $locationJson, ')
          ..write('chapterTitle: $chapterTitle, ')
          ..write('selectedText: $selectedText, ')
          ..write('note: $note, ')
          ..write('color: $color, ')
          ..write('createdAtMs: $createdAtMs, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IndexSessionsTable extends IndexSessions
    with TableInfo<$IndexSessionsTable, IndexSession> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndexSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookIdMeta = const VerificationMeta('bookId');
  @override
  late final GeneratedColumn<String> bookId = GeneratedColumn<String>(
    'book_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES index_books (book_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMsMeta = const VerificationMeta(
    'startedAtMs',
  );
  @override
  late final GeneratedColumn<int> startedAtMs = GeneratedColumn<int>(
    'started_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMsMeta = const VerificationMeta(
    'endedAtMs',
  );
  @override
  late final GeneratedColumn<int> endedAtMs = GeneratedColumn<int>(
    'ended_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationSecondsMeta = const VerificationMeta(
    'durationSeconds',
  );
  @override
  late final GeneratedColumn<int> durationSeconds = GeneratedColumn<int>(
    'duration_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pagesDeltaMeta = const VerificationMeta(
    'pagesDelta',
  );
  @override
  late final GeneratedColumn<int> pagesDelta = GeneratedColumn<int>(
    'pages_delta',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _progressDeltaMeta = const VerificationMeta(
    'progressDelta',
  );
  @override
  late final GeneratedColumn<double> progressDelta = GeneratedColumn<double>(
    'progress_delta',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(0.0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bookId,
    deviceId,
    startedAtMs,
    endedAtMs,
    durationSeconds,
    pagesDelta,
    progressDelta,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'index_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<IndexSession> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('book_id')) {
      context.handle(
        _bookIdMeta,
        bookId.isAcceptableOrUnknown(data['book_id']!, _bookIdMeta),
      );
    } else if (isInserting) {
      context.missing(_bookIdMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    if (data.containsKey('started_at_ms')) {
      context.handle(
        _startedAtMsMeta,
        startedAtMs.isAcceptableOrUnknown(
          data['started_at_ms']!,
          _startedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_startedAtMsMeta);
    }
    if (data.containsKey('ended_at_ms')) {
      context.handle(
        _endedAtMsMeta,
        endedAtMs.isAcceptableOrUnknown(data['ended_at_ms']!, _endedAtMsMeta),
      );
    } else if (isInserting) {
      context.missing(_endedAtMsMeta);
    }
    if (data.containsKey('duration_seconds')) {
      context.handle(
        _durationSecondsMeta,
        durationSeconds.isAcceptableOrUnknown(
          data['duration_seconds']!,
          _durationSecondsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_durationSecondsMeta);
    }
    if (data.containsKey('pages_delta')) {
      context.handle(
        _pagesDeltaMeta,
        pagesDelta.isAcceptableOrUnknown(data['pages_delta']!, _pagesDeltaMeta),
      );
    }
    if (data.containsKey('progress_delta')) {
      context.handle(
        _progressDeltaMeta,
        progressDelta.isAcceptableOrUnknown(
          data['progress_delta']!,
          _progressDeltaMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IndexSession map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndexSession(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bookId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_id'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
      startedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at_ms'],
      )!,
      endedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}ended_at_ms'],
      )!,
      durationSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_seconds'],
      )!,
      pagesDelta: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pages_delta'],
      )!,
      progressDelta: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}progress_delta'],
      )!,
    );
  }

  @override
  $IndexSessionsTable createAlias(String alias) {
    return $IndexSessionsTable(attachedDatabase, alias);
  }
}

class IndexSession extends DataClass implements Insertable<IndexSession> {
  final String id;
  final String bookId;
  final String deviceId;
  final int startedAtMs;
  final int endedAtMs;
  final int durationSeconds;
  final int pagesDelta;
  final double progressDelta;
  const IndexSession({
    required this.id,
    required this.bookId,
    required this.deviceId,
    required this.startedAtMs,
    required this.endedAtMs,
    required this.durationSeconds,
    required this.pagesDelta,
    required this.progressDelta,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['book_id'] = Variable<String>(bookId);
    map['device_id'] = Variable<String>(deviceId);
    map['started_at_ms'] = Variable<int>(startedAtMs);
    map['ended_at_ms'] = Variable<int>(endedAtMs);
    map['duration_seconds'] = Variable<int>(durationSeconds);
    map['pages_delta'] = Variable<int>(pagesDelta);
    map['progress_delta'] = Variable<double>(progressDelta);
    return map;
  }

  IndexSessionsCompanion toCompanion(bool nullToAbsent) {
    return IndexSessionsCompanion(
      id: Value(id),
      bookId: Value(bookId),
      deviceId: Value(deviceId),
      startedAtMs: Value(startedAtMs),
      endedAtMs: Value(endedAtMs),
      durationSeconds: Value(durationSeconds),
      pagesDelta: Value(pagesDelta),
      progressDelta: Value(progressDelta),
    );
  }

  factory IndexSession.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndexSession(
      id: serializer.fromJson<String>(json['id']),
      bookId: serializer.fromJson<String>(json['bookId']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
      startedAtMs: serializer.fromJson<int>(json['startedAtMs']),
      endedAtMs: serializer.fromJson<int>(json['endedAtMs']),
      durationSeconds: serializer.fromJson<int>(json['durationSeconds']),
      pagesDelta: serializer.fromJson<int>(json['pagesDelta']),
      progressDelta: serializer.fromJson<double>(json['progressDelta']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bookId': serializer.toJson<String>(bookId),
      'deviceId': serializer.toJson<String>(deviceId),
      'startedAtMs': serializer.toJson<int>(startedAtMs),
      'endedAtMs': serializer.toJson<int>(endedAtMs),
      'durationSeconds': serializer.toJson<int>(durationSeconds),
      'pagesDelta': serializer.toJson<int>(pagesDelta),
      'progressDelta': serializer.toJson<double>(progressDelta),
    };
  }

  IndexSession copyWith({
    String? id,
    String? bookId,
    String? deviceId,
    int? startedAtMs,
    int? endedAtMs,
    int? durationSeconds,
    int? pagesDelta,
    double? progressDelta,
  }) => IndexSession(
    id: id ?? this.id,
    bookId: bookId ?? this.bookId,
    deviceId: deviceId ?? this.deviceId,
    startedAtMs: startedAtMs ?? this.startedAtMs,
    endedAtMs: endedAtMs ?? this.endedAtMs,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    pagesDelta: pagesDelta ?? this.pagesDelta,
    progressDelta: progressDelta ?? this.progressDelta,
  );
  IndexSession copyWithCompanion(IndexSessionsCompanion data) {
    return IndexSession(
      id: data.id.present ? data.id.value : this.id,
      bookId: data.bookId.present ? data.bookId.value : this.bookId,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      startedAtMs: data.startedAtMs.present
          ? data.startedAtMs.value
          : this.startedAtMs,
      endedAtMs: data.endedAtMs.present ? data.endedAtMs.value : this.endedAtMs,
      durationSeconds: data.durationSeconds.present
          ? data.durationSeconds.value
          : this.durationSeconds,
      pagesDelta: data.pagesDelta.present
          ? data.pagesDelta.value
          : this.pagesDelta,
      progressDelta: data.progressDelta.present
          ? data.progressDelta.value
          : this.progressDelta,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndexSession(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('deviceId: $deviceId, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('pagesDelta: $pagesDelta, ')
          ..write('progressDelta: $progressDelta')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bookId,
    deviceId,
    startedAtMs,
    endedAtMs,
    durationSeconds,
    pagesDelta,
    progressDelta,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndexSession &&
          other.id == this.id &&
          other.bookId == this.bookId &&
          other.deviceId == this.deviceId &&
          other.startedAtMs == this.startedAtMs &&
          other.endedAtMs == this.endedAtMs &&
          other.durationSeconds == this.durationSeconds &&
          other.pagesDelta == this.pagesDelta &&
          other.progressDelta == this.progressDelta);
}

class IndexSessionsCompanion extends UpdateCompanion<IndexSession> {
  final Value<String> id;
  final Value<String> bookId;
  final Value<String> deviceId;
  final Value<int> startedAtMs;
  final Value<int> endedAtMs;
  final Value<int> durationSeconds;
  final Value<int> pagesDelta;
  final Value<double> progressDelta;
  final Value<int> rowid;
  const IndexSessionsCompanion({
    this.id = const Value.absent(),
    this.bookId = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.startedAtMs = const Value.absent(),
    this.endedAtMs = const Value.absent(),
    this.durationSeconds = const Value.absent(),
    this.pagesDelta = const Value.absent(),
    this.progressDelta = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndexSessionsCompanion.insert({
    required String id,
    required String bookId,
    required String deviceId,
    required int startedAtMs,
    required int endedAtMs,
    required int durationSeconds,
    this.pagesDelta = const Value.absent(),
    this.progressDelta = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bookId = Value(bookId),
       deviceId = Value(deviceId),
       startedAtMs = Value(startedAtMs),
       endedAtMs = Value(endedAtMs),
       durationSeconds = Value(durationSeconds);
  static Insertable<IndexSession> custom({
    Expression<String>? id,
    Expression<String>? bookId,
    Expression<String>? deviceId,
    Expression<int>? startedAtMs,
    Expression<int>? endedAtMs,
    Expression<int>? durationSeconds,
    Expression<int>? pagesDelta,
    Expression<double>? progressDelta,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bookId != null) 'book_id': bookId,
      if (deviceId != null) 'device_id': deviceId,
      if (startedAtMs != null) 'started_at_ms': startedAtMs,
      if (endedAtMs != null) 'ended_at_ms': endedAtMs,
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
      if (pagesDelta != null) 'pages_delta': pagesDelta,
      if (progressDelta != null) 'progress_delta': progressDelta,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndexSessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? bookId,
    Value<String>? deviceId,
    Value<int>? startedAtMs,
    Value<int>? endedAtMs,
    Value<int>? durationSeconds,
    Value<int>? pagesDelta,
    Value<double>? progressDelta,
    Value<int>? rowid,
  }) {
    return IndexSessionsCompanion(
      id: id ?? this.id,
      bookId: bookId ?? this.bookId,
      deviceId: deviceId ?? this.deviceId,
      startedAtMs: startedAtMs ?? this.startedAtMs,
      endedAtMs: endedAtMs ?? this.endedAtMs,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      pagesDelta: pagesDelta ?? this.pagesDelta,
      progressDelta: progressDelta ?? this.progressDelta,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (bookId.present) {
      map['book_id'] = Variable<String>(bookId.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (startedAtMs.present) {
      map['started_at_ms'] = Variable<int>(startedAtMs.value);
    }
    if (endedAtMs.present) {
      map['ended_at_ms'] = Variable<int>(endedAtMs.value);
    }
    if (durationSeconds.present) {
      map['duration_seconds'] = Variable<int>(durationSeconds.value);
    }
    if (pagesDelta.present) {
      map['pages_delta'] = Variable<int>(pagesDelta.value);
    }
    if (progressDelta.present) {
      map['progress_delta'] = Variable<double>(progressDelta.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndexSessionsCompanion(')
          ..write('id: $id, ')
          ..write('bookId: $bookId, ')
          ..write('deviceId: $deviceId, ')
          ..write('startedAtMs: $startedAtMs, ')
          ..write('endedAtMs: $endedAtMs, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('pagesDelta: $pagesDelta, ')
          ..write('progressDelta: $progressDelta, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $IndexCollectionsTable extends IndexCollections
    with TableInfo<$IndexCollectionsTable, IndexCollection> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IndexCollectionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _descriptionMeta = const VerificationMeta(
    'description',
  );
  @override
  late final GeneratedColumn<String> description = GeneratedColumn<String>(
    'description',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _bookIdsJsonMeta = const VerificationMeta(
    'bookIdsJson',
  );
  @override
  late final GeneratedColumn<String> bookIdsJson = GeneratedColumn<String>(
    'book_ids_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _updatedAtMsMeta = const VerificationMeta(
    'updatedAtMs',
  );
  @override
  late final GeneratedColumn<int> updatedAtMs = GeneratedColumn<int>(
    'updated_at_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isDeletedMeta = const VerificationMeta(
    'isDeleted',
  );
  @override
  late final GeneratedColumn<bool> isDeleted = GeneratedColumn<bool>(
    'is_deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_deleted" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    description,
    bookIdsJson,
    sortOrder,
    updatedAtMs,
    isDeleted,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'index_collections';
  @override
  VerificationContext validateIntegrity(
    Insertable<IndexCollection> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('description')) {
      context.handle(
        _descriptionMeta,
        description.isAcceptableOrUnknown(
          data['description']!,
          _descriptionMeta,
        ),
      );
    }
    if (data.containsKey('book_ids_json')) {
      context.handle(
        _bookIdsJsonMeta,
        bookIdsJson.isAcceptableOrUnknown(
          data['book_ids_json']!,
          _bookIdsJsonMeta,
        ),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('updated_at_ms')) {
      context.handle(
        _updatedAtMsMeta,
        updatedAtMs.isAcceptableOrUnknown(
          data['updated_at_ms']!,
          _updatedAtMsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMsMeta);
    }
    if (data.containsKey('is_deleted')) {
      context.handle(
        _isDeletedMeta,
        isDeleted.isAcceptableOrUnknown(data['is_deleted']!, _isDeletedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IndexCollection map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IndexCollection(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      description: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}description'],
      )!,
      bookIdsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}book_ids_json'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      updatedAtMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at_ms'],
      )!,
      isDeleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_deleted'],
      )!,
    );
  }

  @override
  $IndexCollectionsTable createAlias(String alias) {
    return $IndexCollectionsTable(attachedDatabase, alias);
  }
}

class IndexCollection extends DataClass implements Insertable<IndexCollection> {
  final String id;
  final String name;
  final String description;
  final String bookIdsJson;
  final int sortOrder;
  final int updatedAtMs;
  final bool isDeleted;
  const IndexCollection({
    required this.id,
    required this.name,
    required this.description,
    required this.bookIdsJson,
    required this.sortOrder,
    required this.updatedAtMs,
    required this.isDeleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['description'] = Variable<String>(description);
    map['book_ids_json'] = Variable<String>(bookIdsJson);
    map['sort_order'] = Variable<int>(sortOrder);
    map['updated_at_ms'] = Variable<int>(updatedAtMs);
    map['is_deleted'] = Variable<bool>(isDeleted);
    return map;
  }

  IndexCollectionsCompanion toCompanion(bool nullToAbsent) {
    return IndexCollectionsCompanion(
      id: Value(id),
      name: Value(name),
      description: Value(description),
      bookIdsJson: Value(bookIdsJson),
      sortOrder: Value(sortOrder),
      updatedAtMs: Value(updatedAtMs),
      isDeleted: Value(isDeleted),
    );
  }

  factory IndexCollection.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IndexCollection(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      description: serializer.fromJson<String>(json['description']),
      bookIdsJson: serializer.fromJson<String>(json['bookIdsJson']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      updatedAtMs: serializer.fromJson<int>(json['updatedAtMs']),
      isDeleted: serializer.fromJson<bool>(json['isDeleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'description': serializer.toJson<String>(description),
      'bookIdsJson': serializer.toJson<String>(bookIdsJson),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'updatedAtMs': serializer.toJson<int>(updatedAtMs),
      'isDeleted': serializer.toJson<bool>(isDeleted),
    };
  }

  IndexCollection copyWith({
    String? id,
    String? name,
    String? description,
    String? bookIdsJson,
    int? sortOrder,
    int? updatedAtMs,
    bool? isDeleted,
  }) => IndexCollection(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    bookIdsJson: bookIdsJson ?? this.bookIdsJson,
    sortOrder: sortOrder ?? this.sortOrder,
    updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    isDeleted: isDeleted ?? this.isDeleted,
  );
  IndexCollection copyWithCompanion(IndexCollectionsCompanion data) {
    return IndexCollection(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      description: data.description.present
          ? data.description.value
          : this.description,
      bookIdsJson: data.bookIdsJson.present
          ? data.bookIdsJson.value
          : this.bookIdsJson,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      updatedAtMs: data.updatedAtMs.present
          ? data.updatedAtMs.value
          : this.updatedAtMs,
      isDeleted: data.isDeleted.present ? data.isDeleted.value : this.isDeleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IndexCollection(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('bookIdsJson: $bookIdsJson, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('isDeleted: $isDeleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    description,
    bookIdsJson,
    sortOrder,
    updatedAtMs,
    isDeleted,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IndexCollection &&
          other.id == this.id &&
          other.name == this.name &&
          other.description == this.description &&
          other.bookIdsJson == this.bookIdsJson &&
          other.sortOrder == this.sortOrder &&
          other.updatedAtMs == this.updatedAtMs &&
          other.isDeleted == this.isDeleted);
}

class IndexCollectionsCompanion extends UpdateCompanion<IndexCollection> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> description;
  final Value<String> bookIdsJson;
  final Value<int> sortOrder;
  final Value<int> updatedAtMs;
  final Value<bool> isDeleted;
  final Value<int> rowid;
  const IndexCollectionsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.description = const Value.absent(),
    this.bookIdsJson = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.updatedAtMs = const Value.absent(),
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  IndexCollectionsCompanion.insert({
    required String id,
    required String name,
    this.description = const Value.absent(),
    this.bookIdsJson = const Value.absent(),
    this.sortOrder = const Value.absent(),
    required int updatedAtMs,
    this.isDeleted = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       updatedAtMs = Value(updatedAtMs);
  static Insertable<IndexCollection> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? description,
    Expression<String>? bookIdsJson,
    Expression<int>? sortOrder,
    Expression<int>? updatedAtMs,
    Expression<bool>? isDeleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (bookIdsJson != null) 'book_ids_json': bookIdsJson,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (updatedAtMs != null) 'updated_at_ms': updatedAtMs,
      if (isDeleted != null) 'is_deleted': isDeleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  IndexCollectionsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? description,
    Value<String>? bookIdsJson,
    Value<int>? sortOrder,
    Value<int>? updatedAtMs,
    Value<bool>? isDeleted,
    Value<int>? rowid,
  }) {
    return IndexCollectionsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      bookIdsJson: bookIdsJson ?? this.bookIdsJson,
      sortOrder: sortOrder ?? this.sortOrder,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
      isDeleted: isDeleted ?? this.isDeleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (description.present) {
      map['description'] = Variable<String>(description.value);
    }
    if (bookIdsJson.present) {
      map['book_ids_json'] = Variable<String>(bookIdsJson.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (updatedAtMs.present) {
      map['updated_at_ms'] = Variable<int>(updatedAtMs.value);
    }
    if (isDeleted.present) {
      map['is_deleted'] = Variable<bool>(isDeleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IndexCollectionsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('description: $description, ')
          ..write('bookIdsJson: $bookIdsJson, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('updatedAtMs: $updatedAtMs, ')
          ..write('isDeleted: $isDeleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$IndexDatabase extends GeneratedDatabase {
  _$IndexDatabase(QueryExecutor e) : super(e);
  $IndexDatabaseManager get managers => $IndexDatabaseManager(this);
  late final $IndexBooksTable indexBooks = $IndexBooksTable(this);
  late final $IndexShelvesTable indexShelves = $IndexShelvesTable(this);
  late final $IndexBookmarksTable indexBookmarks = $IndexBookmarksTable(this);
  late final $IndexHighlightsTable indexHighlights = $IndexHighlightsTable(
    this,
  );
  late final $IndexSessionsTable indexSessions = $IndexSessionsTable(this);
  late final $IndexCollectionsTable indexCollections = $IndexCollectionsTable(
    this,
  );
  late final IndexDao indexDao = IndexDao(this as IndexDatabase);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    indexBooks,
    indexShelves,
    indexBookmarks,
    indexHighlights,
    indexSessions,
    indexCollections,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'index_books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('index_bookmarks', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'index_books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('index_highlights', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'index_books',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('index_sessions', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$IndexBooksTableCreateCompanionBuilder = IndexBooksCompanion Function({
  required String bookId,
  required String relativePath,
  Value<String> shelfRelPath,
  required String fileName,
  required String format,
  Value<int> fileSize,
  Value<int> mtimeMs,
  required String title,
  Value<String> author,
  Value<String?> series,
  Value<double?> seriesIndex,
  Value<String?> genre,
  Value<String?> description,
  Value<String> tagsJson,
  Value<int?> rating,
  Value<String> readingStatus,
  Value<bool> isFavorite,
  Value<double> progress,
  Value<String> locationJson,
  Value<int> totalPages,
  Value<String?> coverRelPath,
  Value<int> totalReadingSeconds,
  required int dateAddedMs,
  Value<int?> lastOpenedMs,
  required int updatedAtMs,
  Value<bool> isMissing,
  Value<int> rowid,
});
typedef $$IndexBooksTableUpdateCompanionBuilder = IndexBooksCompanion Function({
  Value<String> bookId,
  Value<String> relativePath,
  Value<String> shelfRelPath,
  Value<String> fileName,
  Value<String> format,
  Value<int> fileSize,
  Value<int> mtimeMs,
  Value<String> title,
  Value<String> author,
  Value<String?> series,
  Value<double?> seriesIndex,
  Value<String?> genre,
  Value<String?> description,
  Value<String> tagsJson,
  Value<int?> rating,
  Value<String> readingStatus,
  Value<bool> isFavorite,
  Value<double> progress,
  Value<String> locationJson,
  Value<int> totalPages,
  Value<String?> coverRelPath,
  Value<int> totalReadingSeconds,
  Value<int> dateAddedMs,
  Value<int?> lastOpenedMs,
  Value<int> updatedAtMs,
  Value<bool> isMissing,
  Value<int> rowid,
});

final class $$IndexBooksTableReferences
    extends BaseReferences<_$IndexDatabase, $IndexBooksTable, IndexBook> {
  $$IndexBooksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$IndexBookmarksTable, List<IndexBookmark>>
  _indexBookmarksRefsTable(_$IndexDatabase db) => MultiTypedResultKey.fromTable(
    db.indexBookmarks,
    aliasName: 'index_books__book_id__index_bookmarks__book_id',
  );

  $$IndexBookmarksTableProcessedTableManager get indexBookmarksRefs {
    final manager = $$IndexBookmarksTableTableManager($_db, $_db.indexBookmarks)
        .filter(
          (f) => f.bookId.bookId.sqlEquals($_itemColumn<String>('book_id')!),
        );

    final cache = $_typedResult.readTableOrNull(_indexBookmarksRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$IndexHighlightsTable, List<IndexHighlight>>
  _indexHighlightsRefsTable(_$IndexDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.indexHighlights,
        aliasName: 'index_books__book_id__index_highlights__book_id',
      );

  $$IndexHighlightsTableProcessedTableManager get indexHighlightsRefs {
    final manager =
        $$IndexHighlightsTableTableManager($_db, $_db.indexHighlights).filter(
          (f) => f.bookId.bookId.sqlEquals($_itemColumn<String>('book_id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _indexHighlightsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$IndexSessionsTable, List<IndexSession>>
  _indexSessionsRefsTable(_$IndexDatabase db) => MultiTypedResultKey.fromTable(
    db.indexSessions,
    aliasName: 'index_books__book_id__index_sessions__book_id',
  );

  $$IndexSessionsTableProcessedTableManager get indexSessionsRefs {
    final manager = $$IndexSessionsTableTableManager($_db, $_db.indexSessions)
        .filter(
          (f) => f.bookId.bookId.sqlEquals($_itemColumn<String>('book_id')!),
        );

    final cache = $_typedResult.readTableOrNull(_indexSessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$IndexBooksTableFilterComposer
    extends Composer<_$IndexDatabase, $IndexBooksTable> {
  $$IndexBooksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get shelfRelPath => $composableBuilder(
    column: $table.shelfRelPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get mtimeMs => $composableBuilder(
    column: $table.mtimeMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get series => $composableBuilder(
    column: $table.series,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get seriesIndex => $composableBuilder(
    column: $table.seriesIndex,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get readingStatus => $composableBuilder(
    column: $table.readingStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get coverRelPath => $composableBuilder(
    column: $table.coverRelPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalReadingSeconds => $composableBuilder(
    column: $table.totalReadingSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dateAddedMs => $composableBuilder(
    column: $table.dateAddedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastOpenedMs => $composableBuilder(
    column: $table.lastOpenedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isMissing => $composableBuilder(
    column: $table.isMissing,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> indexBookmarksRefs(
    Expression<bool> Function($$IndexBookmarksTableFilterComposer f) f,
  ) {
    final $$IndexBookmarksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBookmarks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBookmarksTableFilterComposer(
            $db: $db,
            $table: $db.indexBookmarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> indexHighlightsRefs(
    Expression<bool> Function($$IndexHighlightsTableFilterComposer f) f,
  ) {
    final $$IndexHighlightsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexHighlights,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexHighlightsTableFilterComposer(
            $db: $db,
            $table: $db.indexHighlights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> indexSessionsRefs(
    Expression<bool> Function($$IndexSessionsTableFilterComposer f) f,
  ) {
    final $$IndexSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexSessions,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexSessionsTableFilterComposer(
            $db: $db,
            $table: $db.indexSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$IndexBooksTableOrderingComposer
    extends Composer<_$IndexDatabase, $IndexBooksTable> {
  $$IndexBooksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get bookId => $composableBuilder(
    column: $table.bookId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get shelfRelPath => $composableBuilder(
    column: $table.shelfRelPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fileName => $composableBuilder(
    column: $table.fileName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get format => $composableBuilder(
    column: $table.format,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fileSize => $composableBuilder(
    column: $table.fileSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get mtimeMs => $composableBuilder(
    column: $table.mtimeMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get author => $composableBuilder(
    column: $table.author,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get series => $composableBuilder(
    column: $table.series,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get seriesIndex => $composableBuilder(
    column: $table.seriesIndex,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get genre => $composableBuilder(
    column: $table.genre,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tagsJson => $composableBuilder(
    column: $table.tagsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get readingStatus => $composableBuilder(
    column: $table.readingStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get progress => $composableBuilder(
    column: $table.progress,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get coverRelPath => $composableBuilder(
    column: $table.coverRelPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalReadingSeconds => $composableBuilder(
    column: $table.totalReadingSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dateAddedMs => $composableBuilder(
    column: $table.dateAddedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastOpenedMs => $composableBuilder(
    column: $table.lastOpenedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isMissing => $composableBuilder(
    column: $table.isMissing,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IndexBooksTableAnnotationComposer
    extends Composer<_$IndexDatabase, $IndexBooksTable> {
  $$IndexBooksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get bookId =>
      $composableBuilder(column: $table.bookId, builder: (column) => column);

  GeneratedColumn<String> get relativePath => $composableBuilder(
    column: $table.relativePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get shelfRelPath => $composableBuilder(
    column: $table.shelfRelPath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get fileName =>
      $composableBuilder(column: $table.fileName, builder: (column) => column);

  GeneratedColumn<String> get format =>
      $composableBuilder(column: $table.format, builder: (column) => column);

  GeneratedColumn<int> get fileSize =>
      $composableBuilder(column: $table.fileSize, builder: (column) => column);

  GeneratedColumn<int> get mtimeMs =>
      $composableBuilder(column: $table.mtimeMs, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get author =>
      $composableBuilder(column: $table.author, builder: (column) => column);

  GeneratedColumn<String> get series =>
      $composableBuilder(column: $table.series, builder: (column) => column);

  GeneratedColumn<double> get seriesIndex => $composableBuilder(
    column: $table.seriesIndex,
    builder: (column) => column,
  );

  GeneratedColumn<String> get genre =>
      $composableBuilder(column: $table.genre, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get tagsJson =>
      $composableBuilder(column: $table.tagsJson, builder: (column) => column);

  GeneratedColumn<int> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<String> get readingStatus => $composableBuilder(
    column: $table.readingStatus,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isFavorite => $composableBuilder(
    column: $table.isFavorite,
    builder: (column) => column,
  );

  GeneratedColumn<double> get progress =>
      $composableBuilder(column: $table.progress, builder: (column) => column);

  GeneratedColumn<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalPages => $composableBuilder(
    column: $table.totalPages,
    builder: (column) => column,
  );

  GeneratedColumn<String> get coverRelPath => $composableBuilder(
    column: $table.coverRelPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalReadingSeconds => $composableBuilder(
    column: $table.totalReadingSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dateAddedMs => $composableBuilder(
    column: $table.dateAddedMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastOpenedMs => $composableBuilder(
    column: $table.lastOpenedMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isMissing =>
      $composableBuilder(column: $table.isMissing, builder: (column) => column);

  Expression<T> indexBookmarksRefs<T extends Object>(
    Expression<T> Function($$IndexBookmarksTableAnnotationComposer a) f,
  ) {
    final $$IndexBookmarksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBookmarks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBookmarksTableAnnotationComposer(
            $db: $db,
            $table: $db.indexBookmarks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> indexHighlightsRefs<T extends Object>(
    Expression<T> Function($$IndexHighlightsTableAnnotationComposer a) f,
  ) {
    final $$IndexHighlightsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexHighlights,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexHighlightsTableAnnotationComposer(
            $db: $db,
            $table: $db.indexHighlights,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> indexSessionsRefs<T extends Object>(
    Expression<T> Function($$IndexSessionsTableAnnotationComposer a) f,
  ) {
    final $$IndexSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexSessions,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.indexSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$IndexBooksTableTableManager
    extends
        RootTableManager<
          _$IndexDatabase,
          $IndexBooksTable,
          IndexBook,
          $$IndexBooksTableFilterComposer,
          $$IndexBooksTableOrderingComposer,
          $$IndexBooksTableAnnotationComposer,
          $$IndexBooksTableCreateCompanionBuilder,
          $$IndexBooksTableUpdateCompanionBuilder,
          (IndexBook, $$IndexBooksTableReferences),
          IndexBook,
          PrefetchHooks Function({
            bool indexBookmarksRefs,
            bool indexHighlightsRefs,
            bool indexSessionsRefs,
          })
        > {
  $$IndexBooksTableTableManager(_$IndexDatabase db, $IndexBooksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndexBooksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IndexBooksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IndexBooksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> bookId = const Value.absent(),
                Value<String> relativePath = const Value.absent(),
                Value<String> shelfRelPath = const Value.absent(),
                Value<String> fileName = const Value.absent(),
                Value<String> format = const Value.absent(),
                Value<int> fileSize = const Value.absent(),
                Value<int> mtimeMs = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> author = const Value.absent(),
                Value<String?> series = const Value.absent(),
                Value<double?> seriesIndex = const Value.absent(),
                Value<String?> genre = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String> readingStatus = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<double> progress = const Value.absent(),
                Value<String> locationJson = const Value.absent(),
                Value<int> totalPages = const Value.absent(),
                Value<String?> coverRelPath = const Value.absent(),
                Value<int> totalReadingSeconds = const Value.absent(),
                Value<int> dateAddedMs = const Value.absent(),
                Value<int?> lastOpenedMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<bool> isMissing = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexBooksCompanion(
                bookId: bookId,
                relativePath: relativePath,
                shelfRelPath: shelfRelPath,
                fileName: fileName,
                format: format,
                fileSize: fileSize,
                mtimeMs: mtimeMs,
                title: title,
                author: author,
                series: series,
                seriesIndex: seriesIndex,
                genre: genre,
                description: description,
                tagsJson: tagsJson,
                rating: rating,
                readingStatus: readingStatus,
                isFavorite: isFavorite,
                progress: progress,
                locationJson: locationJson,
                totalPages: totalPages,
                coverRelPath: coverRelPath,
                totalReadingSeconds: totalReadingSeconds,
                dateAddedMs: dateAddedMs,
                lastOpenedMs: lastOpenedMs,
                updatedAtMs: updatedAtMs,
                isMissing: isMissing,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String bookId,
                required String relativePath,
                Value<String> shelfRelPath = const Value.absent(),
                required String fileName,
                required String format,
                Value<int> fileSize = const Value.absent(),
                Value<int> mtimeMs = const Value.absent(),
                required String title,
                Value<String> author = const Value.absent(),
                Value<String?> series = const Value.absent(),
                Value<double?> seriesIndex = const Value.absent(),
                Value<String?> genre = const Value.absent(),
                Value<String?> description = const Value.absent(),
                Value<String> tagsJson = const Value.absent(),
                Value<int?> rating = const Value.absent(),
                Value<String> readingStatus = const Value.absent(),
                Value<bool> isFavorite = const Value.absent(),
                Value<double> progress = const Value.absent(),
                Value<String> locationJson = const Value.absent(),
                Value<int> totalPages = const Value.absent(),
                Value<String?> coverRelPath = const Value.absent(),
                Value<int> totalReadingSeconds = const Value.absent(),
                required int dateAddedMs,
                Value<int?> lastOpenedMs = const Value.absent(),
                required int updatedAtMs,
                Value<bool> isMissing = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexBooksCompanion.insert(
                bookId: bookId,
                relativePath: relativePath,
                shelfRelPath: shelfRelPath,
                fileName: fileName,
                format: format,
                fileSize: fileSize,
                mtimeMs: mtimeMs,
                title: title,
                author: author,
                series: series,
                seriesIndex: seriesIndex,
                genre: genre,
                description: description,
                tagsJson: tagsJson,
                rating: rating,
                readingStatus: readingStatus,
                isFavorite: isFavorite,
                progress: progress,
                locationJson: locationJson,
                totalPages: totalPages,
                coverRelPath: coverRelPath,
                totalReadingSeconds: totalReadingSeconds,
                dateAddedMs: dateAddedMs,
                lastOpenedMs: lastOpenedMs,
                updatedAtMs: updatedAtMs,
                isMissing: isMissing,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IndexBooksTable, IndexBook>(table),
                  $$IndexBooksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                indexBookmarksRefs = false,
                indexHighlightsRefs = false,
                indexSessionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (indexBookmarksRefs) db.indexBookmarks,
                    if (indexHighlightsRefs) db.indexHighlights,
                    if (indexSessionsRefs) db.indexSessions,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (indexBookmarksRefs)
                        await $_getPrefetchedDataByColumns<
                          IndexBook,
                          $IndexBooksTable,
                          IndexBookmark,
                          $IndexBookmarksTable
                        >(
                          currentTable: table,
                          referencedTable: $$IndexBooksTableReferences
                              ._indexBookmarksRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$IndexBooksTableReferences(
                                db,
                                table,
                                p0,
                              ).indexBookmarksRefs,
                          currentColumn: 'book_id',
                          referencedColumn: 'book_id',
                          typedResults: items,
                        ),
                      if (indexHighlightsRefs)
                        await $_getPrefetchedDataByColumns<
                          IndexBook,
                          $IndexBooksTable,
                          IndexHighlight,
                          $IndexHighlightsTable
                        >(
                          currentTable: table,
                          referencedTable: $$IndexBooksTableReferences
                              ._indexHighlightsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$IndexBooksTableReferences(
                                db,
                                table,
                                p0,
                              ).indexHighlightsRefs,
                          currentColumn: 'book_id',
                          referencedColumn: 'book_id',
                          typedResults: items,
                        ),
                      if (indexSessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          IndexBook,
                          $IndexBooksTable,
                          IndexSession,
                          $IndexSessionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$IndexBooksTableReferences
                              ._indexSessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$IndexBooksTableReferences(
                                db,
                                table,
                                p0,
                              ).indexSessionsRefs,
                          currentColumn: 'book_id',
                          referencedColumn: 'book_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$IndexBooksTableProcessedTableManager =
    ProcessedTableManager<
      _$IndexDatabase,
      $IndexBooksTable,
      IndexBook,
      $$IndexBooksTableFilterComposer,
      $$IndexBooksTableOrderingComposer,
      $$IndexBooksTableAnnotationComposer,
      $$IndexBooksTableCreateCompanionBuilder,
      $$IndexBooksTableUpdateCompanionBuilder,
      (IndexBook, $$IndexBooksTableReferences),
      IndexBook,
      PrefetchHooks Function({
        bool indexBookmarksRefs,
        bool indexHighlightsRefs,
        bool indexSessionsRefs,
      })
    >;
typedef $$IndexShelvesTableCreateCompanionBuilder =
    IndexShelvesCompanion Function({
      required String relPath,
      required String name,
      Value<String?> parentRelPath,
      Value<int> bookCount,
      Value<int> displayOrder,
      Value<String?> iconName,
      Value<String?> colorHex,
      Value<int> rowid,
    });
typedef $$IndexShelvesTableUpdateCompanionBuilder =
    IndexShelvesCompanion Function({
      Value<String> relPath,
      Value<String> name,
      Value<String?> parentRelPath,
      Value<int> bookCount,
      Value<int> displayOrder,
      Value<String?> iconName,
      Value<String?> colorHex,
      Value<int> rowid,
    });

class $$IndexShelvesTableFilterComposer
    extends Composer<_$IndexDatabase, $IndexShelvesTable> {
  $$IndexShelvesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get relPath => $composableBuilder(
    column: $table.relPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentRelPath => $composableBuilder(
    column: $table.parentRelPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bookCount => $composableBuilder(
    column: $table.bookCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get displayOrder => $composableBuilder(
    column: $table.displayOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconName => $composableBuilder(
    column: $table.iconName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IndexShelvesTableOrderingComposer
    extends Composer<_$IndexDatabase, $IndexShelvesTable> {
  $$IndexShelvesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get relPath => $composableBuilder(
    column: $table.relPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentRelPath => $composableBuilder(
    column: $table.parentRelPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bookCount => $composableBuilder(
    column: $table.bookCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get displayOrder => $composableBuilder(
    column: $table.displayOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconName => $composableBuilder(
    column: $table.iconName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get colorHex => $composableBuilder(
    column: $table.colorHex,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IndexShelvesTableAnnotationComposer
    extends Composer<_$IndexDatabase, $IndexShelvesTable> {
  $$IndexShelvesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get relPath =>
      $composableBuilder(column: $table.relPath, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get parentRelPath => $composableBuilder(
    column: $table.parentRelPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get bookCount =>
      $composableBuilder(column: $table.bookCount, builder: (column) => column);

  GeneratedColumn<int> get displayOrder => $composableBuilder(
    column: $table.displayOrder,
    builder: (column) => column,
  );

  GeneratedColumn<String> get iconName =>
      $composableBuilder(column: $table.iconName, builder: (column) => column);

  GeneratedColumn<String> get colorHex =>
      $composableBuilder(column: $table.colorHex, builder: (column) => column);
}

class $$IndexShelvesTableTableManager
    extends
        RootTableManager<
          _$IndexDatabase,
          $IndexShelvesTable,
          IndexShelf,
          $$IndexShelvesTableFilterComposer,
          $$IndexShelvesTableOrderingComposer,
          $$IndexShelvesTableAnnotationComposer,
          $$IndexShelvesTableCreateCompanionBuilder,
          $$IndexShelvesTableUpdateCompanionBuilder,
          (
            IndexShelf,
            BaseReferences<_$IndexDatabase, $IndexShelvesTable, IndexShelf>,
          ),
          IndexShelf,
          PrefetchHooks Function()
        > {
  $$IndexShelvesTableTableManager(_$IndexDatabase db, $IndexShelvesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndexShelvesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IndexShelvesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IndexShelvesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> relPath = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> parentRelPath = const Value.absent(),
                Value<int> bookCount = const Value.absent(),
                Value<int> displayOrder = const Value.absent(),
                Value<String?> iconName = const Value.absent(),
                Value<String?> colorHex = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexShelvesCompanion(
                relPath: relPath,
                name: name,
                parentRelPath: parentRelPath,
                bookCount: bookCount,
                displayOrder: displayOrder,
                iconName: iconName,
                colorHex: colorHex,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String relPath,
                required String name,
                Value<String?> parentRelPath = const Value.absent(),
                Value<int> bookCount = const Value.absent(),
                Value<int> displayOrder = const Value.absent(),
                Value<String?> iconName = const Value.absent(),
                Value<String?> colorHex = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexShelvesCompanion.insert(
                relPath: relPath,
                name: name,
                parentRelPath: parentRelPath,
                bookCount: bookCount,
                displayOrder: displayOrder,
                iconName: iconName,
                colorHex: colorHex,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IndexShelvesTable, IndexShelf>(table),
                  BaseReferences<
                    _$IndexDatabase,
                    $IndexShelvesTable,
                    IndexShelf
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IndexShelvesTableProcessedTableManager =
    ProcessedTableManager<
      _$IndexDatabase,
      $IndexShelvesTable,
      IndexShelf,
      $$IndexShelvesTableFilterComposer,
      $$IndexShelvesTableOrderingComposer,
      $$IndexShelvesTableAnnotationComposer,
      $$IndexShelvesTableCreateCompanionBuilder,
      $$IndexShelvesTableUpdateCompanionBuilder,
      (
        IndexShelf,
        BaseReferences<_$IndexDatabase, $IndexShelvesTable, IndexShelf>,
      ),
      IndexShelf,
      PrefetchHooks Function()
    >;
typedef $$IndexBookmarksTableCreateCompanionBuilder =
    IndexBookmarksCompanion Function({
      required String id,
      required String bookId,
      required String locationJson,
      Value<String> chapterTitle,
      Value<String> label,
      required int createdAtMs,
      required int updatedAtMs,
      Value<bool> isDeleted,
      Value<int> rowid,
    });
typedef $$IndexBookmarksTableUpdateCompanionBuilder =
    IndexBookmarksCompanion Function({
      Value<String> id,
      Value<String> bookId,
      Value<String> locationJson,
      Value<String> chapterTitle,
      Value<String> label,
      Value<int> createdAtMs,
      Value<int> updatedAtMs,
      Value<bool> isDeleted,
      Value<int> rowid,
    });

final class $$IndexBookmarksTableReferences
    extends
        BaseReferences<_$IndexDatabase, $IndexBookmarksTable, IndexBookmark> {
  $$IndexBookmarksTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $IndexBooksTable _bookIdTable(_$IndexDatabase db) => db.indexBooks
      .createAlias('index_bookmarks__book_id__index_books__book_id');

  $$IndexBooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$IndexBooksTableTableManager(
      $_db,
      $_db.indexBooks,
    ).filter((f) => f.bookId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$IndexBookmarksTableFilterComposer
    extends Composer<_$IndexDatabase, $IndexBookmarksTable> {
  $$IndexBookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  $$IndexBooksTableFilterComposer get bookId {
    final $$IndexBooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBooks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBooksTableFilterComposer(
            $db: $db,
            $table: $db.indexBooks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$IndexBookmarksTableOrderingComposer
    extends Composer<_$IndexDatabase, $IndexBookmarksTable> {
  $$IndexBookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  $$IndexBooksTableOrderingComposer get bookId {
    final $$IndexBooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBooks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBooksTableOrderingComposer(
            $db: $db,
            $table: $db.indexBooks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$IndexBookmarksTableAnnotationComposer
    extends Composer<_$IndexDatabase, $IndexBookmarksTable> {
  $$IndexBookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  $$IndexBooksTableAnnotationComposer get bookId {
    final $$IndexBooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBooks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBooksTableAnnotationComposer(
            $db: $db,
            $table: $db.indexBooks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$IndexBookmarksTableTableManager
    extends
        RootTableManager<
          _$IndexDatabase,
          $IndexBookmarksTable,
          IndexBookmark,
          $$IndexBookmarksTableFilterComposer,
          $$IndexBookmarksTableOrderingComposer,
          $$IndexBookmarksTableAnnotationComposer,
          $$IndexBookmarksTableCreateCompanionBuilder,
          $$IndexBookmarksTableUpdateCompanionBuilder,
          (IndexBookmark, $$IndexBookmarksTableReferences),
          IndexBookmark,
          PrefetchHooks Function({bool bookId})
        > {
  $$IndexBookmarksTableTableManager(
    _$IndexDatabase db,
    $IndexBookmarksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndexBookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IndexBookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IndexBookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> locationJson = const Value.absent(),
                Value<String> chapterTitle = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexBookmarksCompanion(
                id: id,
                bookId: bookId,
                locationJson: locationJson,
                chapterTitle: chapterTitle,
                label: label,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bookId,
                required String locationJson,
                Value<String> chapterTitle = const Value.absent(),
                Value<String> label = const Value.absent(),
                required int createdAtMs,
                required int updatedAtMs,
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexBookmarksCompanion.insert(
                id: id,
                bookId: bookId,
                locationJson: locationJson,
                chapterTitle: chapterTitle,
                label: label,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IndexBookmarksTable, IndexBookmark>(table),
                  $$IndexBookmarksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bookId,
                        referencedTable: $$IndexBookmarksTableReferences
                            ._bookIdTable(db),
                        referencedColumn: $$IndexBookmarksTableReferences
                            ._bookIdTable(db)
                            .bookId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$IndexBookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$IndexDatabase,
      $IndexBookmarksTable,
      IndexBookmark,
      $$IndexBookmarksTableFilterComposer,
      $$IndexBookmarksTableOrderingComposer,
      $$IndexBookmarksTableAnnotationComposer,
      $$IndexBookmarksTableCreateCompanionBuilder,
      $$IndexBookmarksTableUpdateCompanionBuilder,
      (IndexBookmark, $$IndexBookmarksTableReferences),
      IndexBookmark,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$IndexHighlightsTableCreateCompanionBuilder =
    IndexHighlightsCompanion Function({
      required String id,
      required String bookId,
      required String locationJson,
      Value<String> chapterTitle,
      required String selectedText,
      Value<String> note,
      Value<String> color,
      required int createdAtMs,
      required int updatedAtMs,
      Value<bool> isDeleted,
      Value<int> rowid,
    });
typedef $$IndexHighlightsTableUpdateCompanionBuilder =
    IndexHighlightsCompanion Function({
      Value<String> id,
      Value<String> bookId,
      Value<String> locationJson,
      Value<String> chapterTitle,
      Value<String> selectedText,
      Value<String> note,
      Value<String> color,
      Value<int> createdAtMs,
      Value<int> updatedAtMs,
      Value<bool> isDeleted,
      Value<int> rowid,
    });

final class $$IndexHighlightsTableReferences
    extends
        BaseReferences<_$IndexDatabase, $IndexHighlightsTable, IndexHighlight> {
  $$IndexHighlightsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $IndexBooksTable _bookIdTable(_$IndexDatabase db) => db.indexBooks
      .createAlias('index_highlights__book_id__index_books__book_id');

  $$IndexBooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$IndexBooksTableTableManager(
      $_db,
      $_db.indexBooks,
    ).filter((f) => f.bookId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$IndexHighlightsTableFilterComposer
    extends Composer<_$IndexDatabase, $IndexHighlightsTable> {
  $$IndexHighlightsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get selectedText => $composableBuilder(
    column: $table.selectedText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );

  $$IndexBooksTableFilterComposer get bookId {
    final $$IndexBooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBooks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBooksTableFilterComposer(
            $db: $db,
            $table: $db.indexBooks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$IndexHighlightsTableOrderingComposer
    extends Composer<_$IndexDatabase, $IndexHighlightsTable> {
  $$IndexHighlightsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get selectedText => $composableBuilder(
    column: $table.selectedText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get color => $composableBuilder(
    column: $table.color,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );

  $$IndexBooksTableOrderingComposer get bookId {
    final $$IndexBooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBooks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBooksTableOrderingComposer(
            $db: $db,
            $table: $db.indexBooks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$IndexHighlightsTableAnnotationComposer
    extends Composer<_$IndexDatabase, $IndexHighlightsTable> {
  $$IndexHighlightsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get locationJson => $composableBuilder(
    column: $table.locationJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get chapterTitle => $composableBuilder(
    column: $table.chapterTitle,
    builder: (column) => column,
  );

  GeneratedColumn<String> get selectedText => $composableBuilder(
    column: $table.selectedText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get color =>
      $composableBuilder(column: $table.color, builder: (column) => column);

  GeneratedColumn<int> get createdAtMs => $composableBuilder(
    column: $table.createdAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);

  $$IndexBooksTableAnnotationComposer get bookId {
    final $$IndexBooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBooks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBooksTableAnnotationComposer(
            $db: $db,
            $table: $db.indexBooks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$IndexHighlightsTableTableManager
    extends
        RootTableManager<
          _$IndexDatabase,
          $IndexHighlightsTable,
          IndexHighlight,
          $$IndexHighlightsTableFilterComposer,
          $$IndexHighlightsTableOrderingComposer,
          $$IndexHighlightsTableAnnotationComposer,
          $$IndexHighlightsTableCreateCompanionBuilder,
          $$IndexHighlightsTableUpdateCompanionBuilder,
          (IndexHighlight, $$IndexHighlightsTableReferences),
          IndexHighlight,
          PrefetchHooks Function({bool bookId})
        > {
  $$IndexHighlightsTableTableManager(
    _$IndexDatabase db,
    $IndexHighlightsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndexHighlightsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IndexHighlightsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IndexHighlightsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> locationJson = const Value.absent(),
                Value<String> chapterTitle = const Value.absent(),
                Value<String> selectedText = const Value.absent(),
                Value<String> note = const Value.absent(),
                Value<String> color = const Value.absent(),
                Value<int> createdAtMs = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexHighlightsCompanion(
                id: id,
                bookId: bookId,
                locationJson: locationJson,
                chapterTitle: chapterTitle,
                selectedText: selectedText,
                note: note,
                color: color,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bookId,
                required String locationJson,
                Value<String> chapterTitle = const Value.absent(),
                required String selectedText,
                Value<String> note = const Value.absent(),
                Value<String> color = const Value.absent(),
                required int createdAtMs,
                required int updatedAtMs,
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexHighlightsCompanion.insert(
                id: id,
                bookId: bookId,
                locationJson: locationJson,
                chapterTitle: chapterTitle,
                selectedText: selectedText,
                note: note,
                color: color,
                createdAtMs: createdAtMs,
                updatedAtMs: updatedAtMs,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IndexHighlightsTable, IndexHighlight>(table),
                  $$IndexHighlightsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bookId,
                        referencedTable: $$IndexHighlightsTableReferences
                            ._bookIdTable(db),
                        referencedColumn: $$IndexHighlightsTableReferences
                            ._bookIdTable(db)
                            .bookId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$IndexHighlightsTableProcessedTableManager =
    ProcessedTableManager<
      _$IndexDatabase,
      $IndexHighlightsTable,
      IndexHighlight,
      $$IndexHighlightsTableFilterComposer,
      $$IndexHighlightsTableOrderingComposer,
      $$IndexHighlightsTableAnnotationComposer,
      $$IndexHighlightsTableCreateCompanionBuilder,
      $$IndexHighlightsTableUpdateCompanionBuilder,
      (IndexHighlight, $$IndexHighlightsTableReferences),
      IndexHighlight,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$IndexSessionsTableCreateCompanionBuilder =
    IndexSessionsCompanion Function({
      required String id,
      required String bookId,
      required String deviceId,
      required int startedAtMs,
      required int endedAtMs,
      required int durationSeconds,
      Value<int> pagesDelta,
      Value<double> progressDelta,
      Value<int> rowid,
    });
typedef $$IndexSessionsTableUpdateCompanionBuilder =
    IndexSessionsCompanion Function({
      Value<String> id,
      Value<String> bookId,
      Value<String> deviceId,
      Value<int> startedAtMs,
      Value<int> endedAtMs,
      Value<int> durationSeconds,
      Value<int> pagesDelta,
      Value<double> progressDelta,
      Value<int> rowid,
    });

final class $$IndexSessionsTableReferences
    extends BaseReferences<_$IndexDatabase, $IndexSessionsTable, IndexSession> {
  $$IndexSessionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $IndexBooksTable _bookIdTable(_$IndexDatabase db) => db.indexBooks
      .createAlias('index_sessions__book_id__index_books__book_id');

  $$IndexBooksTableProcessedTableManager get bookId {
    final $_column = $_itemColumn<String>('book_id')!;

    final manager = $$IndexBooksTableTableManager(
      $_db,
      $_db.indexBooks,
    ).filter((f) => f.bookId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_bookIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$IndexSessionsTableFilterComposer
    extends Composer<_$IndexDatabase, $IndexSessionsTable> {
  $$IndexSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pagesDelta => $composableBuilder(
    column: $table.pagesDelta,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get progressDelta => $composableBuilder(
    column: $table.progressDelta,
    builder: (column) => ColumnFilters(column),
  );

  $$IndexBooksTableFilterComposer get bookId {
    final $$IndexBooksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBooks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBooksTableFilterComposer(
            $db: $db,
            $table: $db.indexBooks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$IndexSessionsTableOrderingComposer
    extends Composer<_$IndexDatabase, $IndexSessionsTable> {
  $$IndexSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endedAtMs => $composableBuilder(
    column: $table.endedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pagesDelta => $composableBuilder(
    column: $table.pagesDelta,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get progressDelta => $composableBuilder(
    column: $table.progressDelta,
    builder: (column) => ColumnOrderings(column),
  );

  $$IndexBooksTableOrderingComposer get bookId {
    final $$IndexBooksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBooks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBooksTableOrderingComposer(
            $db: $db,
            $table: $db.indexBooks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$IndexSessionsTableAnnotationComposer
    extends Composer<_$IndexDatabase, $IndexSessionsTable> {
  $$IndexSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<int> get startedAtMs => $composableBuilder(
    column: $table.startedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<int> get endedAtMs =>
      $composableBuilder(column: $table.endedAtMs, builder: (column) => column);

  GeneratedColumn<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pagesDelta => $composableBuilder(
    column: $table.pagesDelta,
    builder: (column) => column,
  );

  GeneratedColumn<double> get progressDelta => $composableBuilder(
    column: $table.progressDelta,
    builder: (column) => column,
  );

  $$IndexBooksTableAnnotationComposer get bookId {
    final $$IndexBooksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.bookId,
      referencedTable: $db.indexBooks,
      getReferencedColumn: (t) => t.bookId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$IndexBooksTableAnnotationComposer(
            $db: $db,
            $table: $db.indexBooks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$IndexSessionsTableTableManager
    extends
        RootTableManager<
          _$IndexDatabase,
          $IndexSessionsTable,
          IndexSession,
          $$IndexSessionsTableFilterComposer,
          $$IndexSessionsTableOrderingComposer,
          $$IndexSessionsTableAnnotationComposer,
          $$IndexSessionsTableCreateCompanionBuilder,
          $$IndexSessionsTableUpdateCompanionBuilder,
          (IndexSession, $$IndexSessionsTableReferences),
          IndexSession,
          PrefetchHooks Function({bool bookId})
        > {
  $$IndexSessionsTableTableManager(
    _$IndexDatabase db,
    $IndexSessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndexSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IndexSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IndexSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> bookId = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> startedAtMs = const Value.absent(),
                Value<int> endedAtMs = const Value.absent(),
                Value<int> durationSeconds = const Value.absent(),
                Value<int> pagesDelta = const Value.absent(),
                Value<double> progressDelta = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexSessionsCompanion(
                id: id,
                bookId: bookId,
                deviceId: deviceId,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                durationSeconds: durationSeconds,
                pagesDelta: pagesDelta,
                progressDelta: progressDelta,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String bookId,
                required String deviceId,
                required int startedAtMs,
                required int endedAtMs,
                required int durationSeconds,
                Value<int> pagesDelta = const Value.absent(),
                Value<double> progressDelta = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexSessionsCompanion.insert(
                id: id,
                bookId: bookId,
                deviceId: deviceId,
                startedAtMs: startedAtMs,
                endedAtMs: endedAtMs,
                durationSeconds: durationSeconds,
                pagesDelta: pagesDelta,
                progressDelta: progressDelta,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IndexSessionsTable, IndexSession>(table),
                  $$IndexSessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({bookId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (bookId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.bookId,
                        referencedTable: $$IndexSessionsTableReferences
                            ._bookIdTable(db),
                        referencedColumn: $$IndexSessionsTableReferences
                            ._bookIdTable(db)
                            .bookId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$IndexSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$IndexDatabase,
      $IndexSessionsTable,
      IndexSession,
      $$IndexSessionsTableFilterComposer,
      $$IndexSessionsTableOrderingComposer,
      $$IndexSessionsTableAnnotationComposer,
      $$IndexSessionsTableCreateCompanionBuilder,
      $$IndexSessionsTableUpdateCompanionBuilder,
      (IndexSession, $$IndexSessionsTableReferences),
      IndexSession,
      PrefetchHooks Function({bool bookId})
    >;
typedef $$IndexCollectionsTableCreateCompanionBuilder =
    IndexCollectionsCompanion Function({
      required String id,
      required String name,
      Value<String> description,
      Value<String> bookIdsJson,
      Value<int> sortOrder,
      required int updatedAtMs,
      Value<bool> isDeleted,
      Value<int> rowid,
    });
typedef $$IndexCollectionsTableUpdateCompanionBuilder =
    IndexCollectionsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> description,
      Value<String> bookIdsJson,
      Value<int> sortOrder,
      Value<int> updatedAtMs,
      Value<bool> isDeleted,
      Value<int> rowid,
    });

class $$IndexCollectionsTableFilterComposer
    extends Composer<_$IndexDatabase, $IndexCollectionsTable> {
  $$IndexCollectionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get bookIdsJson => $composableBuilder(
    column: $table.bookIdsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnFilters(column),
  );
}

class $$IndexCollectionsTableOrderingComposer
    extends Composer<_$IndexDatabase, $IndexCollectionsTable> {
  $$IndexCollectionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bookIdsJson => $composableBuilder(
    column: $table.bookIdsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDeleted => $composableBuilder(
    column: $table.isDeleted,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$IndexCollectionsTableAnnotationComposer
    extends Composer<_$IndexDatabase, $IndexCollectionsTable> {
  $$IndexCollectionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get description => $composableBuilder(
    column: $table.description,
    builder: (column) => column,
  );

  GeneratedColumn<String> get bookIdsJson => $composableBuilder(
    column: $table.bookIdsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<int> get updatedAtMs => $composableBuilder(
    column: $table.updatedAtMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDeleted =>
      $composableBuilder(column: $table.isDeleted, builder: (column) => column);
}

class $$IndexCollectionsTableTableManager
    extends
        RootTableManager<
          _$IndexDatabase,
          $IndexCollectionsTable,
          IndexCollection,
          $$IndexCollectionsTableFilterComposer,
          $$IndexCollectionsTableOrderingComposer,
          $$IndexCollectionsTableAnnotationComposer,
          $$IndexCollectionsTableCreateCompanionBuilder,
          $$IndexCollectionsTableUpdateCompanionBuilder,
          (
            IndexCollection,
            BaseReferences<
              _$IndexDatabase,
              $IndexCollectionsTable,
              IndexCollection
            >,
          ),
          IndexCollection,
          PrefetchHooks Function()
        > {
  $$IndexCollectionsTableTableManager(
    _$IndexDatabase db,
    $IndexCollectionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$IndexCollectionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$IndexCollectionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$IndexCollectionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> description = const Value.absent(),
                Value<String> bookIdsJson = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> updatedAtMs = const Value.absent(),
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexCollectionsCompanion(
                id: id,
                name: name,
                description: description,
                bookIdsJson: bookIdsJson,
                sortOrder: sortOrder,
                updatedAtMs: updatedAtMs,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String> description = const Value.absent(),
                Value<String> bookIdsJson = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                required int updatedAtMs,
                Value<bool> isDeleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => IndexCollectionsCompanion.insert(
                id: id,
                name: name,
                description: description,
                bookIdsJson: bookIdsJson,
                sortOrder: sortOrder,
                updatedAtMs: updatedAtMs,
                isDeleted: isDeleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IndexCollectionsTable, IndexCollection>(table),
                  BaseReferences<
                    _$IndexDatabase,
                    $IndexCollectionsTable,
                    IndexCollection
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IndexCollectionsTableProcessedTableManager =
    ProcessedTableManager<
      _$IndexDatabase,
      $IndexCollectionsTable,
      IndexCollection,
      $$IndexCollectionsTableFilterComposer,
      $$IndexCollectionsTableOrderingComposer,
      $$IndexCollectionsTableAnnotationComposer,
      $$IndexCollectionsTableCreateCompanionBuilder,
      $$IndexCollectionsTableUpdateCompanionBuilder,
      (
        IndexCollection,
        BaseReferences<
          _$IndexDatabase,
          $IndexCollectionsTable,
          IndexCollection
        >,
      ),
      IndexCollection,
      PrefetchHooks Function()
    >;

class $IndexDatabaseManager {
  final _$IndexDatabase _db;
  $IndexDatabaseManager(this._db);
  $$IndexBooksTableTableManager get indexBooks =>
      $$IndexBooksTableTableManager(_db, _db.indexBooks);
  $$IndexShelvesTableTableManager get indexShelves =>
      $$IndexShelvesTableTableManager(_db, _db.indexShelves);
  $$IndexBookmarksTableTableManager get indexBookmarks =>
      $$IndexBookmarksTableTableManager(_db, _db.indexBookmarks);
  $$IndexHighlightsTableTableManager get indexHighlights =>
      $$IndexHighlightsTableTableManager(_db, _db.indexHighlights);
  $$IndexSessionsTableTableManager get indexSessions =>
      $$IndexSessionsTableTableManager(_db, _db.indexSessions);
  $$IndexCollectionsTableTableManager get indexCollections =>
      $$IndexCollectionsTableTableManager(_db, _db.indexCollections);
}
