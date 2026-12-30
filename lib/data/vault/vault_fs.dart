import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import 'vault_handle.dart';

/// Normalizes a vault-relative path to POSIX `/` separators with no leading or
/// trailing slash. Rejects any `..` traversal segment with an [ArgumentError].
String normalizeRelPath(String relPath) {
  final replaced = relPath.trim().replaceAll(r'\', '/');
  if (replaced.isEmpty) return '';

  final segments = <String>[];
  for (final rawSegment in replaced.split('/')) {
    if (rawSegment.isEmpty || rawSegment == '.') continue;
    if (rawSegment == '..') {
      throw ArgumentError.value(
        relPath,
        'relPath',
        'Path traversal ("..") is not allowed inside a vault.',
      );
    }
    segments.add(rawSegment);
  }
  return segments.join('/');
}

/// Returns the parent directory of a normalized relative path, or `''` for
/// top-level entries.
String parentRelPathOf(String relPath) {
  final normalized = normalizeRelPath(relPath);
  final slashIndex = normalized.lastIndexOf('/');
  if (slashIndex <= 0) return '';
  return normalized.substring(0, slashIndex);
}

/// Returns the final path segment (file or directory name) of [relPath].
String baseNameOf(String relPath) {
  final normalized = normalizeRelPath(relPath);
  final slashIndex = normalized.lastIndexOf('/');
  if (slashIndex < 0) return normalized;
  return normalized.substring(slashIndex + 1);
}

/// Joins two vault-relative path segments cleanly.
String joinRelPath(String parent, String child) {
  final p = normalizeRelPath(parent);
  final c = normalizeRelPath(child);
  if (p.isEmpty) return c;
  if (c.isEmpty) return p;
  return '$p/$c';
}

/// Validates a single file or directory name (used by rename/create).
void validateEntryName(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty ||
      trimmed == '.' ||
      trimmed == '..' ||
      trimmed.contains('/') ||
      trimmed.contains(r'\')) {
    throw ArgumentError.value(name, 'name', 'Invalid entry name.');
  }
}

/// Metadata entry describing a file or directory inside a vault.
class VaultEntry extends Equatable {
  const VaultEntry({
    required this.relPath,
    required this.name,
    required this.isDir,
    this.size = 0,
    this.mtimeMs = 0,
  });

  /// POSIX `/` normalized path relative to the vault root, no leading slash.
  final String relPath;
  final String name;
  final bool isDir;
  final int size;
  final int mtimeMs;

  @override
  List<Object?> get props => [relPath, name, isDir, size, mtimeMs];
}

/// Filesystem change event kinds emitted by [VaultFileSystem.watchChanges].
enum VaultFsEventType {
  created,
  modified,
  deleted,
}

/// Change notification for a single vault-relative path.
class VaultFsEvent extends Equatable {
  const VaultFsEvent({
    required this.relPath,
    required this.type,
  });

  final String relPath;
  final VaultFsEventType type;

  @override
  List<Object?> get props => [relPath, type];
}

/// Platform-agnostic filesystem interface over a portable ReadMe vault.
abstract class VaultFileSystem {
  VaultHandle get handle;

  Future<bool> isAvailable();

  Future<List<VaultEntry>> listEntries({
    String relPath = '',
    bool recursive = true,
  });

  Future<VaultEntry?> stat(String relPath);

  Future<Uint8List?> readBytes(String relPath);

  Future<Uint8List?> readRange(String relPath, int offset, int length);

  Future<void> writeBytes(String relPath, Uint8List bytes);

  Future<void> appendLine(String relPath, String line);

  Future<void> createDir(String relPath);

  Future<void> rename(String relPath, String newName);

  Future<void> move(String fromRelPath, String toRelPath);

  Future<void> delete(String relPath);

  /// Returns an absolute local filesystem path when backed by `dart:io` or an
  /// iOS security-scoped bookmark; returns `null` for Android SAF vaults.
  String? resolveLocalPath(String relPath);

  Stream<VaultFsEvent> watchChanges();

  Future<void> dispose();
}
