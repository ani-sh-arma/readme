// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'index_dao.dart';

// ignore_for_file: type=lint
mixin _$IndexDaoMixin on DatabaseAccessor<IndexDatabase> {
  $IndexBooksTable get indexBooks => attachedDatabase.indexBooks;
  $IndexShelvesTable get indexShelves => attachedDatabase.indexShelves;
  $IndexBookmarksTable get indexBookmarks => attachedDatabase.indexBookmarks;
  $IndexHighlightsTable get indexHighlights => attachedDatabase.indexHighlights;
  $IndexSessionsTable get indexSessions => attachedDatabase.indexSessions;
  $IndexCollectionsTable get indexCollections =>
      attachedDatabase.indexCollections;
  IndexDaoManager get managers => IndexDaoManager(this);
}

class IndexDaoManager {
  final _$IndexDaoMixin _db;
  IndexDaoManager(this._db);
  $$IndexBooksTableTableManager get indexBooks =>
      $$IndexBooksTableTableManager(_db.attachedDatabase, _db.indexBooks);
  $$IndexShelvesTableTableManager get indexShelves =>
      $$IndexShelvesTableTableManager(_db.attachedDatabase, _db.indexShelves);
  $$IndexBookmarksTableTableManager get indexBookmarks =>
      $$IndexBookmarksTableTableManager(
        _db.attachedDatabase,
        _db.indexBookmarks,
      );
  $$IndexHighlightsTableTableManager get indexHighlights =>
      $$IndexHighlightsTableTableManager(
        _db.attachedDatabase,
        _db.indexHighlights,
      );
  $$IndexSessionsTableTableManager get indexSessions =>
      $$IndexSessionsTableTableManager(_db.attachedDatabase, _db.indexSessions);
  $$IndexCollectionsTableTableManager get indexCollections =>
      $$IndexCollectionsTableTableManager(
        _db.attachedDatabase,
        _db.indexCollections,
      );
}
