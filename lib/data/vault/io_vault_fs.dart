import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:watcher/watcher.dart';

import 'vault_fs.dart';
import 'vault_handle.dart';

/// Direct `dart:io` implementation of [VaultFileSystem].
class IoVaultFileSystem implements VaultFileSystem {
  IoVaultFileSystem({
    required VaultHandle handle,
    String? rootPath,
  })  : _handle = handle,
        _rootPath = p.normalize(rootPath ?? handle.uriOrPath);

  static final Random _random = Random();
  static int _writeSeq = 0;

  final VaultHandle _handle;
  final String _rootPath;

  StreamSubscription<WatchEvent>? _watchSub;
  StreamController<VaultFsEvent>? _eventController;
  bool _disposed = false;

  String get rootPath => _rootPath;

  @override
  VaultHandle get handle => _handle;

  @override
  Future<bool> isAvailable() async {
    try {
      final dir = Directory(_rootPath);
      if (!await dir.exists()) return false;
      // Verify the directory is actually readable.
      await dir.list(followLinks: false).take(1).toList();
      return true;
    } on FileSystemException {
      return false;
    } on OSError {
      return false;
    }
  }

  @override
  String? resolveLocalPath(String relPath) {
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) return _rootPath;
    final parts = normalized.split('/');
    final resolved = p.normalize(p.joinAll([_rootPath, ...parts]));
    if (resolved != _rootPath && !p.isWithin(_rootPath, resolved)) {
      throw ArgumentError.value(
        relPath,
        'relPath',
        'Resolved path escapes vault root.',
      );
    }
    return resolved;
  }

  @override
  Future<List<VaultEntry>> listEntries({
    String relPath = '',
    bool recursive = true,
  }) async {
    final normalizedBase = normalizeRelPath(relPath);
    final basePath = resolveLocalPath(normalizedBase)!;
    final baseDir = Directory(basePath);
    if (!await baseDir.exists()) return const [];

    final results = <VaultEntry>[];
    final queue = Queue<({Directory dir, String prefix})>()
      ..add((dir: baseDir, prefix: normalizedBase));

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      List<FileSystemEntity> children;
      try {
        children = await current.dir.list(followLinks: false).toList();
      } on FileSystemException {
        continue;
      }

      for (final entity in children) {
        final name = p.basename(entity.path);
        final childRel =
            current.prefix.isEmpty ? name : '${current.prefix}/$name';
        FileStat stat;
        try {
          stat = await entity.stat();
        } on FileSystemException {
          continue;
        }

        if (stat.type == FileSystemEntityType.notFound ||
            stat.type == FileSystemEntityType.link) {
          continue;
        }

        final isDir = stat.type == FileSystemEntityType.directory;
        results.add(
          VaultEntry(
            relPath: childRel,
            name: name,
            isDir: isDir,
            size: isDir ? 0 : stat.size,
            mtimeMs: stat.modified.millisecondsSinceEpoch,
          ),
        );

        if (recursive && isDir) {
          queue.add((dir: Directory(entity.path), prefix: childRel));
        }
      }
    }

    return results;
  }

  @override
  Future<VaultEntry?> stat(String relPath) async {
    final normalized = normalizeRelPath(relPath);
    final fullPath = resolveLocalPath(normalized)!;
    FileStat fileStat;
    try {
      fileStat = await FileStat.stat(fullPath);
    } on FileSystemException {
      return null;
    }
    if (fileStat.type == FileSystemEntityType.notFound) return null;
    final isDir = fileStat.type == FileSystemEntityType.directory;
    return VaultEntry(
      relPath: normalized,
      name: normalized.isEmpty ? _handle.displayName : baseNameOf(normalized),
      isDir: isDir,
      size: isDir ? 0 : fileStat.size,
      mtimeMs: fileStat.modified.millisecondsSinceEpoch,
    );
  }

  @override
  Future<Uint8List?> readBytes(String relPath) async {
    final fullPath = resolveLocalPath(relPath)!;
    final file = File(fullPath);
    try {
      if (!await file.exists()) return null;
      return await file.readAsBytes();
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<Uint8List?> readRange(String relPath, int offset, int length) async {
    if (offset < 0 || length < 0) {
      throw ArgumentError('offset and length must be non-negative.');
    }
    final fullPath = resolveLocalPath(relPath)!;
    final file = File(fullPath);
    if (!await file.exists()) return null;
    if (length == 0) return Uint8List(0);

    RandomAccessFile? raf;
    try {
      raf = await file.open(mode: FileMode.read);
      final fileLength = await raf.length();
      if (offset >= fileLength) return Uint8List(0);
      final effectiveLength =
          offset + length > fileLength ? fileLength - offset : length;
      await raf.setPosition(offset);
      final bytes = await raf.read(effectiveLength);
      return bytes;
    } on FileSystemException {
      return null;
    } finally {
      if (raf != null) {
        try {
          await raf.close();
        } on FileSystemException {
          // Ignore close errors.
        }
      }
    }
  }

  @override
  Future<void> writeBytes(String relPath, Uint8List bytes) async {
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) {
      throw ArgumentError.value(relPath, 'relPath', 'Expected a file path.');
    }
    final fullPath = resolveLocalPath(normalized)!;
    final targetFile = File(fullPath);
    await targetFile.parent.create(recursive: true);

    final suffix =
        '${DateTime.now().microsecondsSinceEpoch}.${_writeSeq++}.${_random.nextInt(0x7fffffff)}';
    final tmpFile = File('$fullPath.tmp.$suffix');
    try {
      final sink = await tmpFile.open(mode: FileMode.write);
      try {
        await sink.writeFrom(bytes);
        await sink.flush();
      } finally {
        await sink.close();
      }
      try {
        await tmpFile.rename(fullPath);
      } on FileSystemException {
        if (await targetFile.exists()) {
          await targetFile.delete();
        }
        await tmpFile.rename(fullPath);
      }
    } catch (_) {
      try {
        if (await tmpFile.exists()) {
          await tmpFile.delete();
        }
      } on FileSystemException {
        // Best-effort temp cleanup.
      }
      rethrow;
    }
  }

  @override
  Future<void> appendLine(String relPath, String line) async {
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) {
      throw ArgumentError.value(relPath, 'relPath', 'Expected a file path.');
    }
    final fullPath = resolveLocalPath(normalized)!;
    final file = File(fullPath);
    await file.parent.create(recursive: true);

    final payload = line.endsWith('\n') ? line : '$line\n';
    final raf = await file.open(mode: FileMode.append);
    try {
      await raf.writeString(payload);
      await raf.flush();
    } finally {
      await raf.close();
    }
  }

  @override
  Future<void> createDir(String relPath) async {
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) return;
    final fullPath = resolveLocalPath(normalized)!;
    await Directory(fullPath).create(recursive: true);
  }

  @override
  Future<void> rename(String relPath, String newName) async {
    validateEntryName(newName);
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        relPath,
        'relPath',
        'Cannot rename the vault root.',
      );
    }
    final parent = parentRelPathOf(normalized);
    final targetRel = joinRelPath(parent, newName.trim());
    if (targetRel == normalized) return;
    await move(normalized, targetRel);
  }

  @override
  Future<void> move(String fromRelPath, String toRelPath) async {
    final fromNorm = normalizeRelPath(fromRelPath);
    final toNorm = normalizeRelPath(toRelPath);
    if (fromNorm.isEmpty || toNorm.isEmpty) {
      throw ArgumentError('Source and destination paths must be non-empty.');
    }
    if (fromNorm == toNorm) return;

    final fromPath = resolveLocalPath(fromNorm)!;
    final toPath = resolveLocalPath(toNorm)!;
    final stat = await FileStat.stat(fromPath);
    if (stat.type == FileSystemEntityType.notFound) {
      throw FileSystemException('Source path not found.', fromPath);
    }

    await Directory(p.dirname(toPath)).create(recursive: true);

    if (stat.type == FileSystemEntityType.directory) {
      final sourceDir = Directory(fromPath);
      try {
        await sourceDir.rename(toPath);
      } on FileSystemException {
        await _copyDirRecursive(sourceDir, Directory(toPath));
        await sourceDir.delete(recursive: true);
      }
      return;
    }

    final sourceFile = File(fromPath);
    try {
      await sourceFile.rename(toPath);
    } on FileSystemException {
      await sourceFile.copy(toPath);
      await sourceFile.delete();
    }
  }

  @override
  Future<void> delete(String relPath) async {
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        relPath,
        'relPath',
        'Refusing to delete the vault root.',
      );
    }
    final fullPath = resolveLocalPath(normalized)!;
    final stat = await FileStat.stat(fullPath);
    if (stat.type == FileSystemEntityType.notFound) return;
    if (stat.type == FileSystemEntityType.directory) {
      await Directory(fullPath).delete(recursive: true);
    } else {
      await File(fullPath).delete();
    }
  }

  @override
  Stream<VaultFsEvent> watchChanges() {
    if (_disposed) return const Stream.empty();
    if (_eventController != null) return _eventController!.stream;

    final controller = StreamController<VaultFsEvent>.broadcast();
    _eventController = controller;

    try {
      final watcher = DirectoryWatcher(_rootPath);
      _watchSub = watcher.events.listen(
        (event) {
          if (controller.isClosed) return;
          final rel = _toPosixRelPath(event.path);
          if (rel == null || _shouldIgnoreWatchPath(rel)) return;
          final type = switch (event.type) {
            ChangeType.ADD => VaultFsEventType.created,
            ChangeType.REMOVE => VaultFsEventType.deleted,
            _ => VaultFsEventType.modified,
          };
          controller.add(VaultFsEvent(relPath: rel, type: type));
        },
        onError: (Object error, StackTrace stackTrace) {
          // Guard stream against watcher crashes on transient FS errors.
        },
      );
    } catch (_) {
      // Directory may be temporarily unavailable; keep stream alive but idle.
    }

    return controller.stream;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _watchSub?.cancel();
    _watchSub = null;
    await _eventController?.close();
    _eventController = null;
  }

  String? _toPosixRelPath(String absPath) {
    final normalizedAbs = p.normalize(absPath);
    if (!p.isWithin(_rootPath, normalizedAbs)) return null;
    final raw = p.relative(normalizedAbs, from: _rootPath);
    return raw.replaceAll(r'\', '/');
  }

  bool _shouldIgnoreWatchPath(String relPath) {
    if (relPath.isEmpty) return true;
    if (relPath == '.readme' || relPath.startsWith('.readme/')) return true;
    if (relPath.contains('.tmp.')) return true;
    return false;
  }

  Future<void> _copyDirRecursive(Directory src, Directory dest) async {
    await dest.create(recursive: true);
    await for (final entity in src.list(followLinks: false)) {
      final name = p.basename(entity.path);
      final targetPath = p.join(dest.path, name);
      if (entity is Directory) {
        await _copyDirRecursive(entity, Directory(targetPath));
      } else if (entity is File) {
        await entity.copy(targetPath);
      }
    }
  }
}
