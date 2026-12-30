import 'package:drift/drift.dart';

/// Local-only derived table mirroring books discovered in `<Vault>/.readme/`.
@DataClassName('IndexBook')
class IndexBooks extends Table {
  TextColumn get bookId => text()();
  TextColumn get relativePath => text().unique()();
  TextColumn get shelfRelPath => text().withDefault(const Constant(''))();
  TextColumn get fileName => text()();
  TextColumn get format => text()();
  IntColumn get fileSize => integer().withDefault(const Constant(0))();
  IntColumn get mtimeMs => integer().withDefault(const Constant(0))();
  TextColumn get title => text()();
  TextColumn get author =>
      text().withDefault(const Constant('Unknown Author'))();
  TextColumn get series => text().nullable()();
  RealColumn get seriesIndex => real().nullable()();
  TextColumn get genre => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get tagsJson => text().withDefault(const Constant('[]'))();
  IntColumn get rating => integer().nullable()();
  TextColumn get readingStatus =>
      text().withDefault(const Constant('wantToRead'))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  RealColumn get progress => real().withDefault(const Constant(0.0))();
  TextColumn get locationJson => text().withDefault(const Constant('{}'))();
  IntColumn get totalPages => integer().withDefault(const Constant(0))();
  TextColumn get coverRelPath => text().nullable()();
  IntColumn get totalReadingSeconds =>
      integer().withDefault(const Constant(0))();
  IntColumn get dateAddedMs => integer()();
  IntColumn get lastOpenedMs => integer().nullable()();
  IntColumn get updatedAtMs => integer()();
  BoolColumn get isMissing => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {bookId};
}

/// Local-only derived table representing folder-backed shelves in the vault.
@DataClassName('IndexShelf')
class IndexShelves extends Table {
  TextColumn get relPath => text()();
  TextColumn get name => text()();
  TextColumn get parentRelPath => text().nullable()();
  IntColumn get bookCount => integer().withDefault(const Constant(0))();
  IntColumn get displayOrder => integer().withDefault(const Constant(0))();
  TextColumn get iconName => text().nullable()();
  TextColumn get colorHex => text().nullable()();

  @override
  Set<Column> get primaryKey => {relPath};
}

/// Local-only derived table mirroring bookmarks for each book.
@DataClassName('IndexBookmark')
class IndexBookmarks extends Table {
  TextColumn get id => text()();
  TextColumn get bookId =>
      text().references(IndexBooks, #bookId, onDelete: KeyAction.cascade)();
  TextColumn get locationJson => text()();
  TextColumn get chapterTitle => text().withDefault(const Constant(''))();
  TextColumn get label => text().withDefault(const Constant(''))();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local-only derived table mirroring highlights and notes for each book.
@DataClassName('IndexHighlight')
class IndexHighlights extends Table {
  TextColumn get id => text()();
  TextColumn get bookId =>
      text().references(IndexBooks, #bookId, onDelete: KeyAction.cascade)();
  TextColumn get locationJson => text()();
  TextColumn get chapterTitle => text().withDefault(const Constant(''))();
  TextColumn get selectedText => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get color => text().withDefault(const Constant('yellow'))();
  IntColumn get createdAtMs => integer()();
  IntColumn get updatedAtMs => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local-only derived table mirroring append-only reading sessions.
@DataClassName('IndexSession')
class IndexSessions extends Table {
  TextColumn get id => text()();
  TextColumn get bookId =>
      text().references(IndexBooks, #bookId, onDelete: KeyAction.cascade)();
  TextColumn get deviceId => text()();
  IntColumn get startedAtMs => integer()();
  IntColumn get endedAtMs => integer()();
  IntColumn get durationSeconds => integer()();
  IntColumn get pagesDelta => integer().withDefault(const Constant(0))();
  RealColumn get progressDelta => real().withDefault(const Constant(0.0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local-only derived table mirroring user-curated book collections.
@DataClassName('IndexCollection')
class IndexCollections extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text().withDefault(const Constant(''))();
  TextColumn get bookIdsJson => text().withDefault(const Constant('[]'))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get updatedAtMs => integer()();
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}
