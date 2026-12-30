import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'index_dao.dart';
import 'index_tables.dart';

part 'index_database.g.dart';

/// Local-only derived Drift SQLite index database.
///
/// The canonical source of truth lives inside `<Vault>/.readme/`. This database
/// can be safely cleared and rebuilt whenever the active vault changes.
@DriftDatabase(
  tables: [
    IndexBooks,
    IndexShelves,
    IndexBookmarks,
    IndexHighlights,
    IndexSessions,
    IndexCollections,
  ],
  daos: [IndexDao],
)
class IndexDatabase extends _$IndexDatabase {
  IndexDatabase() : super(driftDatabase(name: 'readme_vault_index'));

  IndexDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_books_shelf '
        'ON index_books(shelf_rel_path);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_books_last_opened '
        'ON index_books(last_opened_ms);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_books_status '
        'ON index_books(reading_status);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_sessions_book '
        'ON index_sessions(book_id);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_sessions_started '
        'ON index_sessions(started_at_ms);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_highlights_book '
        'ON index_highlights(book_id);',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_bookmarks_book '
        'ON index_bookmarks(book_id);',
      );
      await customStatement(
        'CREATE VIRTUAL TABLE IF NOT EXISTS books_fts USING fts5('
        'book_id UNINDEXED, title, author, series, tags, file_name'
        ');',
      );
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Clears all derived tables and the FTS5 index when switching vaults.
  Future<void> clearAllForVaultSwitch() async {
    await transaction(() async {
      await delete(indexBookmarks).go();
      await delete(indexHighlights).go();
      await delete(indexSessions).go();
      await delete(indexCollections).go();
      await delete(indexShelves).go();
      await delete(indexBooks).go();
      await customStatement('DELETE FROM books_fts;');
    });
  }
}
