import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'package:readme/core/models/book_models.dart';
import 'package:readme/core/models/reader_settings.dart';
import 'package:readme/core/utils/book_hasher.dart';

import 'vault_fs.dart';
import 'vault_schema.dart';

/// Structured reader/writer for all portable metadata files inside
/// `<Vault>/.readme/`.
class VaultStore {
  VaultStore({
    required this.fs,
    Future<Directory> Function()? cacheDirProvider,
  }) : _cacheDirProvider = cacheDirProvider ?? getTemporaryDirectory;

  static const Uuid _uuid = Uuid();
  static const JsonEncoder _prettyEncoder = JsonEncoder.withIndent('  ');

  final VaultFileSystem fs;
  final Future<Directory> Function() _cacheDirProvider;

  Directory? _coverCacheDir;

  /// Ensures `.readme/` and its subdirectories plus `vault.json` exist.
  Future<VaultManifest> ensureInitialized() async {
    await fs.createDir(kVaultMetaDir);
    await fs.createDir(kVaultBooksDir);
    await fs.createDir(kVaultCoversDir);
    await fs.createDir(kVaultSessionsDir);
    await fs.createDir(kVaultFontsDir);

    final existing = await readManifest();
    if (existing != null && existing.vaultId.isNotEmpty) {
      return existing;
    }

    final manifest = VaultManifest(
      schemaVersion: 1,
      vaultId: _uuid.v4(),
      createdAt: DateTime.now().toUtc(),
    );
    await _writeJson(kVaultManifestPath, manifest.toJson());
    return manifest;
  }

  Future<VaultManifest?> readManifest() async {
    final json = await _readJson(kVaultManifestPath);
    if (json == null) return null;
    return VaultManifest.fromJson(json);
  }

  Future<GlobalReaderConfig?> readConfig() async {
    final json = await _readJson(kVaultConfigPath);
    if (json == null) return null;
    return GlobalReaderConfig.fromJson(json);
  }

  Future<void> writeConfig(GlobalReaderConfig config) async {
    await _writeJson(kVaultConfigPath, config.toJson());
  }

  Future<VaultCollectionsFile?> readCollections() async {
    final json = await _readJson(kVaultCollectionsPath);
    if (json == null) return null;
    return VaultCollectionsFile.fromJson(json);
  }

  Future<void> writeCollections(VaultCollectionsFile collections) async {
    await _writeJson(kVaultCollectionsPath, collections.toJson());
  }

  String bookSidecarPath(String bookId) => '$kVaultBooksDir/$bookId.json';

  Future<VaultBookSidecar?> readBookSidecar(String bookId) async {
    final json = await _readJson(bookSidecarPath(bookId));
    if (json == null) return null;
    return VaultBookSidecar.fromJson(json);
  }

  Future<void> writeBookSidecar(VaultBookSidecar sidecar) async {
    await _writeJson(bookSidecarPath(sidecar.bookId), sidecar.toJson());
  }

  Future<Uint8List?> readCoverBytes(String coverRelPath) {
    final normalized = normalizeRelPath(coverRelPath);
    if (normalized.isEmpty) return Future.value(null);
    return fs.readBytes(normalized);
  }

  /// Writes a book cover to `.readme/covers/<bookId>.png`, caches a local copy
  /// for fast `FileImage` rendering (including on Android SAF), and returns the
  /// normalized vault-relative cover path.
  Future<String> writeCoverBytes(String bookId, Uint8List bytes) async {
    final relPath = '$kVaultCoversDir/$bookId.png';
    await fs.writeBytes(relPath, bytes);
    await _writeCoverCache(relPath, bytes);
    return relPath;
  }

  /// Lists all existing cover filenames in `.readme/covers/`.
  Future<Set<String>> listExistingCoverRelPaths() async {
    final entries = await fs.listEntries(
      relPath: kVaultCoversDir,
      recursive: false,
    );
    return {
      for (final entry in entries)
        if (!entry.isDir) entry.relPath,
    };
  }

  /// Returns a local filesystem path for rendering [coverRelPath] via
  /// `FileImage`, populating the app cache directory on SAF vaults.
  Future<String?> resolveLocalCoverPath(String? coverRelPath) async {
    if (coverRelPath == null || coverRelPath.trim().isEmpty) return null;
    final normalized = normalizeRelPath(coverRelPath);

    final directPath = fs.resolveLocalPath(normalized);
    if (directPath != null) {
      if (await File(directPath).exists()) {
        return directPath;
      }
      return null;
    }

    final cacheFile = await _coverCacheFile(normalized);
    if (await cacheFile.exists()) {
      return cacheFile.path;
    }

    final bytes = await fs.readBytes(normalized);
    if (bytes == null || bytes.isEmpty) return null;
    await cacheFile.parent.create(recursive: true);
    await cacheFile.writeAsBytes(bytes, flush: true);
    return cacheFile.path;
  }

  /// Appends a single reading session record as a JSON line to
  /// `.readme/sessions/<deviceId>.jsonl`.
  Future<void> appendSession(
    String deviceId,
    ReadingSessionRecord session,
  ) async {
    final safeDeviceId = deviceId.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final relPath = '$kVaultSessionsDir/$safeDeviceId.jsonl';
    await fs.appendLine(relPath, jsonEncode(session.toJson()));
  }

  /// Reads and deduplicates all reading session records across every `*.jsonl`
  /// file inside `.readme/sessions/`, tolerating blank or corrupt lines.
  Future<List<ReadingSessionRecord>> readAllSessions() async {
    final entries = await fs.listEntries(
      relPath: kVaultSessionsDir,
      recursive: false,
    );
    final sessionsById = <String, ReadingSessionRecord>{};

    for (final entry in entries) {
      if (entry.isDir || !entry.name.toLowerCase().endsWith('.jsonl')) {
        continue;
      }
      final bytes = await fs.readBytes(entry.relPath);
      if (bytes == null || bytes.isEmpty) continue;
      final content = decodeTextBytes(bytes);
      for (final rawLine in const LineSplitter().convert(content)) {
        final line = rawLine.trim();
        if (line.isEmpty) continue;
        try {
          final decoded = jsonDecode(line);
          if (decoded is Map) {
            final record = ReadingSessionRecord.fromJson(
              Map<String, dynamic>.from(decoded),
            );
            if (record.id.isNotEmpty && record.bookId.isNotEmpty) {
              sessionsById[record.id] = record;
            }
          }
        } on FormatException {
          // Skip corrupt line gracefully.
        }
      }
    }

    return sessionsById.values.toList(growable: false);
  }

  /// Returns a map of display font family name -> filename for `.ttf` / `.otf`
  /// files inside `.readme/fonts/`.
  Future<Map<String, String>> listCustomFonts() async {
    final entries = await fs.listEntries(
      relPath: kVaultFontsDir,
      recursive: false,
    );
    final result = <String, String>{};
    for (final entry in entries) {
      if (entry.isDir) continue;
      final lower = entry.name.toLowerCase();
      if (!lower.endsWith('.ttf') && !lower.endsWith('.otf')) continue;
      final display = _fontDisplayName(entry.name);
      result[display] = entry.name;
    }
    return result;
  }

  Future<Uint8List?> readCustomFontBytes(String fileName) {
    validateEntryName(fileName);
    return fs.readBytes('$kVaultFontsDir/$fileName');
  }

  Future<Map<String, dynamic>?> _readJson(String relPath) async {
    final bytes = await fs.readBytes(relPath);
    if (bytes == null || bytes.isEmpty) return null;
    try {
      final decoded = jsonDecode(decodeTextBytes(bytes));
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } on FormatException {
      // Treat malformed JSON as absent rather than crashing sync.
    }
    return null;
  }

  Future<void> _writeJson(String relPath, Map<String, dynamic> json) async {
    final encoded = _prettyEncoder.convert(json);
    await fs.writeBytes(relPath, Uint8List.fromList(utf8.encode(encoded)));
  }

  Future<Directory> _ensureCoverCacheDir() async {
    if (_coverCacheDir != null) return _coverCacheDir!;
    final temp = await _cacheDirProvider();
    final vaultHash = sha256
        .convert(utf8.encode(fs.handle.uriOrPath))
        .toString()
        .substring(0, 16);
    final dir = Directory(p.join(temp.path, 'readme_covers', vaultHash));
    await dir.create(recursive: true);
    _coverCacheDir = dir;
    return dir;
  }

  Future<File> _coverCacheFile(String coverRelPath) async {
    final dir = await _ensureCoverCacheDir();
    final safeName = p.basename(coverRelPath).replaceAll(
          RegExp(r'[^a-zA-Z0-9._-]'),
          '_',
        );
    return File(p.join(dir.path, safeName));
  }

  Future<void> _writeCoverCache(String coverRelPath, Uint8List bytes) async {
    try {
      final file = await _coverCacheFile(coverRelPath);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
    } on FileSystemException {
      // Cache is strictly best-effort.
    }
  }

  static String _fontDisplayName(String fileName) {
    final base = p.basenameWithoutExtension(fileName);
    final spaced = base.replaceAll(RegExp(r'[_-]+'), ' ').trim();
    if (spaced.isEmpty) return base;
    return spaced
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
