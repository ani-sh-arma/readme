import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:readme/core/models/book_format.dart';
import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/models/reading_status.dart';
import 'package:readme/core/utils/book_hasher.dart';
import 'package:readme/data/index/index_database.dart';
import 'package:readme/data/repositories/vault_repository.dart';
import 'package:readme/data/vault/vault_handle.dart';
import 'package:readme/data/vault/vault_schema.dart';
import 'package:readme/features/reader/engines/reader_engine.dart';
import 'package:readme/features/reader/services/loopback_book_server.dart';

Uint8List _buildMinimalEpubBytes({
  required String title,
  required String author,
}) {
  const mime = 'application/epub+zip';
  final mimeBytes = mime.codeUnits;

  const containerXml = '''<?xml version="1.0" encoding="UTF-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
  <rootfiles>
    <rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/>
  </rootfiles>
</container>''';

  final opfXml = '''<?xml version="1.0" encoding="UTF-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="uid">
  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
    <dc:identifier id="uid">urn:uuid:11111111-2222-3333-4444-555555555555</dc:identifier>
    <dc:title>$title</dc:title>
    <dc:creator>$author</dc:creator>
    <dc:language>en</dc:language>
  </metadata>
  <manifest>
    <item id="ch1" href="ch1.xhtml" media-type="application/xhtml+xml"/>
    <item id="ch2" href="ch2.xhtml" media-type="application/xhtml+xml"/>
  </manifest>
  <spine>
    <itemref idref="ch1"/>
    <itemref idref="ch2"/>
  </spine>
</package>''';

  const ch1Xhtml = '''<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml">
  <head><title>Chapter 1</title></head>
  <body><h1>Chapter 1</h1><p>Launch sequence initiated.</p></body>
</html>''';

  const ch2Xhtml = '''<?xml version="1.0" encoding="UTF-8"?>
<html xmlns="http://www.w3.org/1999/xhtml">
  <head><title>Chapter 2</title></head>
  <body><h1>Chapter 2</h1><p>Entering deep orbit.</p></body>
</html>''';

  final archive = Archive()
    ..addFile(ArchiveFile.noCompress('mimetype', mimeBytes.length, mimeBytes))
    ..addFile(ArchiveFile.string('META-INF/container.xml', containerXml))
    ..addFile(ArchiveFile.string('OEBPS/content.opf', opfXml))
    ..addFile(ArchiveFile.string('OEBPS/ch1.xhtml', ch1Xhtml))
    ..addFile(ArchiveFile.string('OEBPS/ch2.xhtml', ch2Xhtml));

  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void _copyDirectoryRecursive(Directory source, Directory destination) {
  if (!destination.existsSync()) {
    destination.createSync(recursive: true);
  }
  for (final entity in source.listSync(recursive: true, followLinks: false)) {
    final relative = p.relative(entity.path, from: source.path);
    final targetPath = p.join(destination.path, relative);
    if (entity is Directory) {
      Directory(targetPath).createSync(recursive: true);
    } else if (entity is File) {
      File(targetPath).parent.createSync(recursive: true);
      entity.copySync(targetPath);
    }
  }
}

void _writeFile(String path, String contents) {
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(contents);
}

Future<Uint8List> _readResponseBytes(HttpClientResponse response) async {
  final builder = BytesBuilder(copy: false);
  await for (final chunk in response) {
    builder.add(chunk);
  }
  return builder.takeBytes();
}

void main() {
  group('End-to-end cross-device vault portability', () {
    test(
      'preserves every customization, tombstone, session, config, and FTS5 index across copied vault and fresh DB',
      () async {
        final vaultA = Directory.systemTemp.createTempSync('readme_vault_a_');
        final vaultB = Directory.systemTemp.createTempSync('readme_vault_b_');
        addTearDown(() {
          if (vaultA.existsSync()) vaultA.deleteSync(recursive: true);
          if (vaultB.existsSync()) vaultB.deleteSync(recursive: true);
        });

        _writeFile(
          p.join(vaultA.path, 'Sci-Fi', 'Dune.txt'),
          'Chapter 1\n\n'
          'A beginning is the time for taking the most delicate care.\n\n'
          'The spice must flow across the desert dunes of Arrakis.',
        );
        _writeFile(
          p.join(vaultA.path, 'Notes', 'Guide.md'),
          '# Heading\n\nPortable markdown notes synced alongside ebooks.\n',
        );
        final epubFile = File(p.join(vaultA.path, 'Fiction', 'Sample.epub'));
        epubFile.parent.createSync(recursive: true);
        epubFile.writeAsBytesSync(
          _buildMinimalEpubBytes(
            title: 'Starlight Voyage',
            author: 'Jane Doe',
          ),
        );

        // --- Device A ---
        SharedPreferences.setMockInitialValues({'readme.device_id': 'device-a'});
        final prefsA = await SharedPreferences.getInstance();
        final dbA = IndexDatabase.forTesting(NativeDatabase.memory());
        final repoA = VaultRepository(
          database: dbA,
          devicePrefs: DevicePrefsService(prefs: prefsA),
        );
        var repoADisposed = false;
        addTearDown(() async {
          if (!repoADisposed) await repoA.dispose();
        });

        await repoA.initialize();
        await repoA.openVault(
          VaultHandle(
            backend: VaultBackend.io,
            uriOrPath: vaultA.path,
            displayName: 'Vault A',
          ),
        );

        final initialBooks = await repoA.watchBooks().first;
        expect(initialBooks, hasLength(3));

        final epubBook = initialBooks.singleWhere(
          (b) => b.format == BookFormat.epub,
        );
        final epubBookId = epubBook.bookId;
        expect(epubBook.title, 'Starlight Voyage');
        expect(epubBook.author, 'Jane Doe');
        expect(epubBook.relativePath, 'Fiction/Sample.epub');
        expect(epubBook.totalPages, 2);

        final initialShelves = await repoA.watchShelves().first;
        expect(
          initialShelves.map((s) => s.relPath),
          containsAll(['Sci-Fi', 'Notes', 'Fiction']),
        );

        // Physical shelf & file mutations.
        await repoA.createShelf('', 'Classics');
        expect(
          Directory(p.join(vaultA.path, 'Classics')).existsSync(),
          isTrue,
        );

        await repoA.moveBookToShelf(epubBookId, 'Classics');
        expect(
          File(p.join(vaultA.path, 'Classics', 'Sample.epub')).existsSync(),
          isTrue,
        );
        expect(
          File(p.join(vaultA.path, 'Fiction', 'Sample.epub')).existsSync(),
          isFalse,
        );

        await repoA.renameShelf('Notes', 'StudyNotes');
        expect(
          Directory(p.join(vaultA.path, 'StudyNotes')).existsSync(),
          isTrue,
        );
        expect(
          Directory(p.join(vaultA.path, 'Notes')).existsSync(),
          isFalse,
        );

        // Wait for any coalesced background syncs before applying metadata edits.
        await repoA.syncNow();

        await repoA.updateBookMetadata(
          epubBookId,
          title: 'Starlight Omnibus',
          author: 'J. Doe',
          series: 'Cosmos',
          seriesIndex: 1.0,
          tags: const ['space', 'classic'],
          rating: 5,
          readingStatus: ReadingStatus.reading,
        );
        await repoA.toggleFavorite(epubBookId);

        const savedLocation = BookLocation(
          cfi: 'epubcfi(/6/4!/4/2)',
          fraction: 0.42,
          chapterTitle: 'Chapter 2',
        );
        await repoA.updateReadingProgress(epubBookId, savedLocation, 0.42);

        await repoA.saveBookSettingsOverride(
          epubBookId,
          const BookSettingsOverride(themeId: 'oled_black', fontSize: 22.0),
        );

        final createdAt = DateTime.utc(2026, 6, 1, 10, 0);
        final bookmark = BookmarkRecord(
          id: 'bm-1',
          bookId: epubBookId,
          location: savedLocation,
          chapterTitle: 'Chapter 2',
          label: 'Deep orbit arrival',
          createdAt: createdAt,
          updatedAt: createdAt,
        );
        await repoA.saveBookmark(bookmark);

        final keptHighlight = HighlightRecord(
          id: 'hl-keep',
          bookId: epubBookId,
          location: const BookLocation(
            cfi: 'epubcfi(/6/2!/4/2)',
            fraction: 0.15,
            chapterTitle: 'Chapter 1',
          ),
          chapterTitle: 'Chapter 1',
          selectedText: 'Launch sequence initiated.',
          note: 'Opening line',
          color: 'blue',
          createdAt: createdAt,
          updatedAt: createdAt,
        );
        final deletedHighlight = HighlightRecord(
          id: 'hl-delete',
          bookId: epubBookId,
          location: const BookLocation(
            cfi: 'epubcfi(/6/4!/4/4)',
            fraction: 0.5,
            chapterTitle: 'Chapter 2',
          ),
          chapterTitle: 'Chapter 2',
          selectedText: 'Temporary note to remove.',
          note: 'Delete me',
          color: 'yellow',
          createdAt: createdAt.add(const Duration(minutes: 1)),
          updatedAt: createdAt.add(const Duration(minutes: 1)),
        );
        await repoA.saveHighlight(keptHighlight);
        await repoA.saveHighlight(deletedHighlight);
        await repoA.deleteHighlight(epubBookId, deletedHighlight.id);

        final sessionStart = DateTime.utc(2026, 6, 2, 20, 0);
        final sessionEnd = sessionStart.add(const Duration(minutes: 15));
        final recordedSession = await repoA.recordSession(
          bookId: epubBookId,
          startedAt: sessionStart,
          endedAt: sessionEnd,
          durationSeconds: 900,
          pagesDelta: 1,
          progressDelta: 0.42,
        );
        expect(
          File(
            p.join(vaultA.path, '.readme', 'sessions', 'device-a.jsonl'),
          ).existsSync(),
          isTrue,
        );

        final collection = CollectionRecord(
          id: 'col-favorites',
          name: 'Weekend Reads',
          description: 'Curated space epics',
          bookIds: [epubBookId],
          sortOrder: 0,
          updatedAt: createdAt,
        );
        await repoA.saveCollection(collection);

        await repoA.updateConfig(
          GlobalReaderConfig.defaults().copyWith(
            appTheme: AppThemePreference.oled,
            goals: const ReadingGoals(dailyMinutesTarget: 45),
          ),
        );

        await repoA.syncNow();
        await repoA.dispose();
        repoADisposed = true;

        // Simulate copying the entire vault (including .readme/) to Device B.
        _copyDirectoryRecursive(vaultA, vaultB);

        // --- Device B (brand-new DB, fresh prefs, new deviceId) ---
        SharedPreferences.setMockInitialValues({'readme.device_id': 'device-b'});
        final prefsB = await SharedPreferences.getInstance();
        final dbB = IndexDatabase.forTesting(NativeDatabase.memory());
        final repoB = VaultRepository(
          database: dbB,
          devicePrefs: DevicePrefsService(prefs: prefsB),
        );
        addTearDown(repoB.dispose);

        await repoB.initialize();
        final deviceIdB = await repoB.devicePrefs.getOrCreateDeviceId();
        expect(deviceIdB, isNot('device-a'));

        await repoB.openVault(
          VaultHandle(
            backend: VaultBackend.io,
            uriOrPath: vaultB.path,
            displayName: 'Vault B',
          ),
        );

        final restoredBooks = await repoB.watchBooks().first;
        expect(restoredBooks, hasLength(3));

        final restoredEpub = restoredBooks.singleWhere(
          (b) => b.bookId == epubBookId,
        );
        expect(restoredEpub.relativePath, 'Classics/Sample.epub');
        expect(restoredEpub.shelfRelPath, 'Classics');
        expect(restoredEpub.title, 'Starlight Omnibus');
        expect(restoredEpub.author, 'J. Doe');
        expect(restoredEpub.series, 'Cosmos');
        expect(restoredEpub.seriesIndex, 1.0);
        expect(restoredEpub.tags, ['space', 'classic']);
        expect(restoredEpub.rating, 5);
        expect(restoredEpub.isFavorite, isTrue);
        expect(restoredEpub.readingStatus, ReadingStatus.reading);
        expect(restoredEpub.progress, closeTo(0.42, 0.001));
        expect(restoredEpub.location.cfi, 'epubcfi(/6/4!/4/2)');
        expect(restoredEpub.totalReadingSeconds, 900);

        final restoredGuide = restoredBooks.singleWhere(
          (b) => b.format == BookFormat.markdown,
        );
        expect(restoredGuide.relativePath, 'StudyNotes/Guide.md');

        final restoredShelves = await repoB.watchShelves().first;
        final shelfPaths = restoredShelves.map((s) => s.relPath).toSet();
        expect(shelfPaths, containsAll(['Classics', 'StudyNotes', 'Sci-Fi']));
        expect(shelfPaths, isNot(contains('Notes')));

        final override = await repoB.getBookSettingsOverride(epubBookId);
        expect(override.themeId, 'oled_black');
        expect(override.fontSize, 22.0);

        final restoredBookmarks =
            await repoB.watchBookmarks(epubBookId).first;
        expect(restoredBookmarks, hasLength(1));
        expect(restoredBookmarks.single.id, 'bm-1');
        expect(restoredBookmarks.single.label, 'Deep orbit arrival');
        expect(restoredBookmarks.single.location.cfi, 'epubcfi(/6/4!/4/2)');

        final restoredHighlights =
            await repoB.watchHighlights(epubBookId).first;
        expect(restoredHighlights, hasLength(1));
        expect(restoredHighlights.single.id, 'hl-keep');
        expect(
          restoredHighlights.single.selectedText,
          'Launch sequence initiated.',
        );

        final sidecarB = await repoB.activeStore!.readBookSidecar(epubBookId);
        expect(sidecarB, isNotNull);
        final tombstone = sidecarB!.highlights.singleWhere(
          (h) => h.id == 'hl-delete',
        );
        expect(tombstone.isDeleted, isTrue);

        final restoredSessions = await repoB.watchSessions().first;
        expect(restoredSessions, hasLength(1));
        expect(restoredSessions.single.id, recordedSession.id);
        expect(restoredSessions.single.deviceId, 'device-a');
        expect(restoredSessions.single.durationSeconds, 900);

        final restoredCollections = await repoB.watchCollections().first;
        expect(restoredCollections, hasLength(1));
        expect(restoredCollections.single.id, 'col-favorites');
        expect(restoredCollections.single.name, 'Weekend Reads');
        expect(restoredCollections.single.bookIds, [epubBookId]);

        expect(repoB.currentConfig.appTheme, AppThemePreference.oled);
        expect(repoB.currentConfig.goals.dailyMinutesTarget, 45);

        final byTitle = await repoB.searchBooks('Omnibus');
        expect(byTitle.map((b) => b.bookId), contains(epubBookId));
        final byTag = await repoB.searchBooks('space');
        expect(byTag.map((b) => b.bookId), contains(epubBookId));
      },
    );
  });

  group('Book hasher and utilities', () {
    test('computeBookId is stable, formatted, and sensitive to size, head, and tail', () {
      final head = Uint8List.fromList(List.generate(64, (i) => i));
      final tail = Uint8List.fromList(List.generate(64, (i) => 255 - i));

      final id1 = computeBookId(fileSize: 1024, headBytes: head, tailBytes: tail);
      final id2 = computeBookId(fileSize: 1024, headBytes: head, tailBytes: tail);

      expect(id1, equals(id2));
      expect(id1, matches(RegExp(r'^b_[0-9a-f]{24}$')));

      final diffSize = computeBookId(
        fileSize: 1025,
        headBytes: head,
        tailBytes: tail,
      );
      expect(diffSize, isNot(equals(id1)));

      final alteredHead = Uint8List.fromList(head)..[0] = 99;
      final diffHead = computeBookId(
        fileSize: 1024,
        headBytes: alteredHead,
        tailBytes: tail,
      );
      expect(diffHead, isNot(equals(id1)));

      final alteredTail = Uint8List.fromList(tail)..[63] = 42;
      final diffTail = computeBookId(
        fileSize: 1024,
        headBytes: head,
        tailBytes: alteredTail,
      );
      expect(diffTail, isNot(equals(id1)));
    });

    test('naturalCompare orders numeric segments naturally', () {
      expect(naturalCompare('page2.jpg', 'page10.jpg'), lessThan(0));
      expect(naturalCompare('ch1', 'ch2'), lessThan(0));
      expect(naturalCompare('ch2', 'ch10'), lessThan(0));
      expect(naturalCompare('ch10', 'ch2'), greaterThan(0));

      final chapters = ['ch10', 'ch2', 'ch1', 'ch20', 'ch3']
        ..sort(naturalCompare);
      expect(chapters, ['ch1', 'ch2', 'ch3', 'ch10', 'ch20']);
    });

    test('decodeTextBytes strips UTF-8 BOM and falls back to Latin-1', () {
      final utf8WithBom = Uint8List.fromList([
        0xEF, 0xBB, 0xBF,
        0x48, 0x65, 0x6C, 0x6C, 0x6F, 0x20, 0x63, 0x61, 0x66, 0xC3, 0xA9,
      ]);
      expect(decodeTextBytes(utf8WithBom), 'Hello café');

      // Invalid UTF-8 byte sequence (0xE9 = 'é' in Latin-1).
      final latin1Bytes = Uint8List.fromList([0x63, 0x61, 0x66, 0xE9]);
      expect(decodeTextBytes(latin1Bytes), 'café');
    });
  });

  group('VaultBookSidecar merge and conflict resolution', () {
    test('applies LWW to scalars and UUID/updatedAt/tombstone union to annotations', () {
      final t0 = DateTime.utc(2026, 1, 1, 12, 0);
      final t1 = DateTime.utc(2026, 1, 2, 12, 0);
      final t2 = DateTime.utc(2026, 1, 3, 12, 0);
      final t3 = DateTime.utc(2026, 1, 4, 12, 0);

      final deviceA = VaultBookSidecar(
        bookId: 'b_0123456789abcdef01234567',
        lastKnownRelPath: 'Fiction/Book.epub',
        customTitle: 'Old Title',
        rating: 3,
        readingStatus: ReadingStatus.reading,
        isFavorite: false,
        progress: 0.25,
        location: const BookLocation(cfi: 'epubcfi(/6/2!/4/2)', fraction: 0.25),
        dateAdded: t0,
        lastOpenedAt: t1,
        updatedAt: t1,
        bookmarks: [
          BookmarkRecord(
            id: 'bm-only-a',
            bookId: 'b_0123456789abcdef01234567',
            location: const BookLocation(fraction: 0.1),
            label: 'From A',
            createdAt: t1,
            updatedAt: t1,
          ),
          BookmarkRecord(
            id: 'bm-shared',
            bookId: 'b_0123456789abcdef01234567',
            location: const BookLocation(fraction: 0.2),
            label: 'Old label',
            createdAt: t0,
            updatedAt: t1,
          ),
          BookmarkRecord(
            id: 'bm-deleted-a',
            bookId: 'b_0123456789abcdef01234567',
            location: const BookLocation(fraction: 0.3),
            label: 'Removed on A',
            createdAt: t0,
            updatedAt: t3,
            isDeleted: true,
          ),
        ],
        highlights: [
          HighlightRecord(
            id: 'hl-only-a',
            bookId: 'b_0123456789abcdef01234567',
            location: const BookLocation(fraction: 0.12),
            selectedText: 'Highlight from A',
            createdAt: t1,
            updatedAt: t1,
          ),
          HighlightRecord(
            id: 'hl-tie-tombstone',
            bookId: 'b_0123456789abcdef01234567',
            location: const BookLocation(fraction: 0.4),
            selectedText: 'Tie deleted on A',
            createdAt: t0,
            updatedAt: t2,
            isDeleted: true,
          ),
        ],
      );

      final deviceB = VaultBookSidecar(
        bookId: 'b_0123456789abcdef01234567',
        lastKnownRelPath: 'Classics/Book.epub',
        customTitle: 'New Title',
        rating: 5,
        readingStatus: ReadingStatus.finished,
        isFavorite: true,
        progress: 0.99,
        location: const BookLocation(cfi: 'epubcfi(/6/8!/4/6)', fraction: 0.99),
        dateAdded: t1,
        lastOpenedAt: t2,
        updatedAt: t2,
        bookmarks: [
          BookmarkRecord(
            id: 'bm-only-b',
            bookId: 'b_0123456789abcdef01234567',
            location: const BookLocation(fraction: 0.8),
            label: 'From B',
            createdAt: t2,
            updatedAt: t2,
          ),
          BookmarkRecord(
            id: 'bm-shared',
            bookId: 'b_0123456789abcdef01234567',
            location: const BookLocation(fraction: 0.2),
            label: 'Updated on B',
            createdAt: t0,
            updatedAt: t2,
          ),
          BookmarkRecord(
            id: 'bm-deleted-a',
            bookId: 'b_0123456789abcdef01234567',
            location: const BookLocation(fraction: 0.3),
            label: 'Removed on A',
            createdAt: t0,
            updatedAt: t1,
            isDeleted: false,
          ),
        ],
        highlights: [
          HighlightRecord(
            id: 'hl-only-b',
            bookId: 'b_0123456789abcdef01234567',
            location: const BookLocation(fraction: 0.75),
            selectedText: 'Highlight from B',
            color: 'green',
            createdAt: t2,
            updatedAt: t2,
          ),
          HighlightRecord(
            id: 'hl-tie-tombstone',
            bookId: 'b_0123456789abcdef01234567',
            location: const BookLocation(fraction: 0.4),
            selectedText: 'Tie deleted on A',
            createdAt: t0,
            updatedAt: t2,
            isDeleted: false,
          ),
        ],
      );

      final mergedAB = deviceA.mergeWith(deviceB);
      final mergedBA = deviceB.mergeWith(deviceA);

      // LWW scalar fields (deviceB has newer updatedAt = t2).
      expect(mergedAB.lastKnownRelPath, 'Classics/Book.epub');
      expect(mergedAB.customTitle, 'New Title');
      expect(mergedAB.rating, 5);
      expect(mergedAB.readingStatus, ReadingStatus.finished);
      expect(mergedAB.isFavorite, isTrue);
      expect(mergedAB.progress, 0.99);
      expect(mergedAB.location.cfi, 'epubcfi(/6/8!/4/6)');
      expect(mergedAB.dateAdded, t0);
      expect(mergedAB.lastOpenedAt, t2);
      expect(mergedAB.updatedAt, t2);

      // Bookmark set-union + LWW + tombstone persistence.
      final bmById = {for (final b in mergedAB.bookmarks) b.id: b};
      expect(
        bmById.keys,
        containsAll(['bm-only-a', 'bm-only-b', 'bm-shared', 'bm-deleted-a']),
      );
      expect(bmById['bm-shared']!.label, 'Updated on B');
      expect(bmById['bm-deleted-a']!.isDeleted, isTrue);

      // Highlight set-union + tombstone wins timestamp tie.
      final hlById = {for (final h in mergedAB.highlights) h.id: h};
      expect(
        hlById.keys,
        containsAll(['hl-only-a', 'hl-only-b', 'hl-tie-tombstone']),
      );
      expect(hlById['hl-tie-tombstone']!.isDeleted, isTrue);

      // Commutativity check across both merge directions.
      expect(mergedBA.customTitle, mergedAB.customTitle);
      expect(mergedBA.bookmarks, unorderedEquals(mergedAB.bookmarks));
      expect(mergedBA.highlights, unorderedEquals(mergedAB.highlights));
    });
  });

  group('LoopbackBookServer HTTP 206 range requests', () {
    test('serves HEAD, closed/open byte ranges, and rejects bad tokens', () async {
      final payload = Uint8List.fromList(List.generate(256, (i) => i));
      final source = BookByteSource(
        fileName: 'sample.epub',
        totalLength: payload.length,
        readRange: (offset, length) async {
          if (offset >= payload.length) return Uint8List(0);
          final end = (offset + length).clamp(0, payload.length);
          return Uint8List.fromList(payload.sublist(offset, end));
        },
        readAll: () async => payload,
      );

      final server = await LoopbackBookServer.start(byteSource: source);
      final client = HttpClient()..autoUncompress = false;
      addTearDown(() => client.close(force: true));
      addTearDown(server.close);

      final bookUri = server.bookUri('sample.epub');

      // HEAD request returns 200 with Accept-Ranges and full Content-Length.
      final headReq = await client.openUrl('HEAD', bookUri);
      final headRes = await headReq.close();
      final headBody = await _readResponseBytes(headRes);
      expect(headRes.statusCode, HttpStatus.ok);
      expect(headRes.headers.value('accept-ranges'), 'bytes');
      expect(headRes.headers.value(HttpHeaders.contentLengthHeader), '256');
      expect(headBody, isEmpty);

      // Closed range: bytes=10-29 -> 206 with exact 20 bytes [10..29].
      final rangeReq = await client.getUrl(bookUri);
      rangeReq.headers.set(HttpHeaders.rangeHeader, 'bytes=10-29');
      final rangeRes = await rangeReq.close();
      final rangeBody = await _readResponseBytes(rangeRes);
      expect(rangeRes.statusCode, HttpStatus.partialContent);
      expect(rangeRes.headers.value('content-range'), 'bytes 10-29/256');
      expect(rangeBody, equals(List.generate(20, (i) => 10 + i)));

      // Open-ended range: bytes=240- -> 206 with exact last 16 bytes [240..255].
      final tailReq = await client.getUrl(bookUri);
      tailReq.headers.set(HttpHeaders.rangeHeader, 'bytes=240-');
      final tailRes = await tailReq.close();
      final tailBody = await _readResponseBytes(tailRes);
      expect(tailRes.statusCode, HttpStatus.partialContent);
      expect(tailRes.headers.value('content-range'), 'bytes 240-255/256');
      expect(tailBody, equals(List.generate(16, (i) => 240 + i)));

      // Unsatisfiable range -> 416.
      final badRangeReq = await client.getUrl(bookUri);
      badRangeReq.headers.set(HttpHeaders.rangeHeader, 'bytes=300-400');
      final badRangeRes = await badRangeReq.close();
      await _readResponseBytes(badRangeRes);
      expect(badRangeRes.statusCode, HttpStatus.requestedRangeNotSatisfiable);
      expect(badRangeRes.headers.value('content-range'), 'bytes */256');

      // Wrong session token -> 403/404.
      final badTokenSegments = [...bookUri.pathSegments];
      badTokenSegments[0] = '0' * 32;
      final badTokenUri = bookUri.replace(pathSegments: badTokenSegments);
      final badTokenReq = await client.getUrl(badTokenUri);
      final badTokenRes = await badTokenReq.close();
      await _readResponseBytes(badTokenRes);
      expect(
        badTokenRes.statusCode,
        anyOf(HttpStatus.forbidden, HttpStatus.notFound),
      );
    });
  });
}
