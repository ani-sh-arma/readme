import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'vault_fs.dart';
import 'vault_handle.dart';

/// Android Storage Access Framework implementation of [VaultFileSystem].
///
/// Communicates with `MainActivity.kt` over the `com.readme.app/saf_vault`
/// [MethodChannel].
class SafVaultFileSystem implements VaultFileSystem {
  SafVaultFileSystem({required this._handle});

  static const MethodChannel _channel =
      MethodChannel('com.readme.app/saf_vault');

  final VaultHandle _handle;

  /// Opens the native Android SAF folder picker and persists read/write URI
  /// permissions for the selected tree.
  static Future<VaultHandle?> pickDirectory() async {
    final result =
        await _channel.invokeMapMethod<Object?, Object?>('pickDirectory');
    if (result == null) return null;
    final uri = result['uri'] as String?;
    if (uri == null || uri.isEmpty) return null;
    final name = (result['name'] as String?)?.trim();
    return VaultHandle(
      backend: VaultBackend.saf,
      uriOrPath: uri,
      displayName: (name != null && name.isNotEmpty) ? name : 'Vault',
    );
  }

  @override
  VaultHandle get handle => _handle;

  @override
  Future<bool> isAvailable() async {
    try {
      final permitted = await _channel.invokeMethod<bool>(
        'hasPermission',
        {'treeUri': _handle.uriOrPath},
      );
      return permitted ?? false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<List<VaultEntry>> listEntries({
    String relPath = '',
    bool recursive = true,
  }) async {
    final normalized = normalizeRelPath(relPath);
    final raw = await _channel.invokeListMethod<Object?>(
      'listTree',
      {
        'treeUri': _handle.uriOrPath,
        'relPath': normalized,
        'recursive': recursive,
      },
    );
    if (raw == null) return const [];

    final entries = <VaultEntry>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final itemRel = item['relPath'] as String?;
      final name = item['name'] as String?;
      if (itemRel == null || name == null) continue;
      entries.add(
        VaultEntry(
          relPath: normalizeRelPath(itemRel),
          name: name,
          isDir: item['isDir'] as bool? ?? false,
          size: (item['size'] as num?)?.toInt() ?? 0,
          mtimeMs: (item['mtimeMs'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return entries;
  }

  @override
  Future<VaultEntry?> stat(String relPath) async {
    final normalized = normalizeRelPath(relPath);
    final raw = await _channel.invokeMapMethod<Object?, Object?>(
      'stat',
      {
        'treeUri': _handle.uriOrPath,
        'relPath': normalized,
      },
    );
    if (raw == null) return null;
    final exists = raw['exists'] as bool? ?? true;
    if (!exists) return null;
    final isDir = raw['isDir'] as bool? ?? false;
    return VaultEntry(
      relPath: normalized,
      name: normalized.isEmpty ? _handle.displayName : baseNameOf(normalized),
      isDir: isDir,
      size: isDir ? 0 : ((raw['size'] as num?)?.toInt() ?? 0),
      mtimeMs: (raw['mtimeMs'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  Future<Uint8List?> readBytes(String relPath) async {
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) return null;
    try {
      return await _channel.invokeMethod<Uint8List>(
        'readBytes',
        {
          'treeUri': _handle.uriOrPath,
          'relPath': normalized,
        },
      );
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<Uint8List?> readRange(String relPath, int offset, int length) async {
    if (offset < 0 || length < 0) {
      throw ArgumentError('offset and length must be non-negative.');
    }
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) return null;
    if (length == 0) return Uint8List(0);
    try {
      return await _channel.invokeMethod<Uint8List>(
        'readRange',
        {
          'treeUri': _handle.uriOrPath,
          'relPath': normalized,
          'offset': offset,
          'length': length,
        },
      );
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> writeBytes(String relPath, Uint8List bytes) async {
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) {
      throw ArgumentError.value(relPath, 'relPath', 'Expected a file path.');
    }
    await _channel.invokeMethod<void>(
      'writeBytes',
      {
        'treeUri': _handle.uriOrPath,
        'relPath': normalized,
        'bytes': bytes,
      },
    );
  }

  @override
  Future<void> appendLine(String relPath, String line) async {
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) {
      throw ArgumentError.value(relPath, 'relPath', 'Expected a file path.');
    }
    final existing = await readBytes(normalized);
    final payload = line.endsWith('\n') ? line : '$line\n';
    final lineBytes = utf8.encode(payload);

    final builder = BytesBuilder(copy: false);
    if (existing != null && existing.isNotEmpty) {
      builder.add(existing);
      if (existing.last != 0x0A) {
        builder.addByte(0x0A);
      }
    }
    builder.add(lineBytes);
    await writeBytes(normalized, builder.takeBytes());
  }

  @override
  Future<void> createDir(String relPath) async {
    final normalized = normalizeRelPath(relPath);
    if (normalized.isEmpty) return;
    await _channel.invokeMethod<void>(
      'createDir',
      {
        'treeUri': _handle.uriOrPath,
        'relPath': normalized,
      },
    );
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
    final ok = await _channel.invokeMethod<bool>(
      'rename',
      {
        'treeUri': _handle.uriOrPath,
        'relPath': normalized,
        'newName': newName.trim(),
      },
    );
    if (ok != true) {
      throw PlatformException(
        code: 'SAF_RENAME_FAILED',
        message: 'Failed to rename "$normalized" to "$newName".',
      );
    }
  }

  @override
  Future<void> move(String fromRelPath, String toRelPath) async {
    final fromNorm = normalizeRelPath(fromRelPath);
    final toNorm = normalizeRelPath(toRelPath);
    if (fromNorm.isEmpty || toNorm.isEmpty) {
      throw ArgumentError('Source and destination paths must be non-empty.');
    }
    if (fromNorm == toNorm) return;
    final ok = await _channel.invokeMethod<bool>(
      'move',
      {
        'treeUri': _handle.uriOrPath,
        'fromRelPath': fromNorm,
        'toRelPath': toNorm,
      },
    );
    if (ok != true) {
      throw PlatformException(
        code: 'SAF_MOVE_FAILED',
        message: 'Failed to move "$fromNorm" to "$toNorm".',
      );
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
    await _channel.invokeMethod<bool>(
      'delete',
      {
        'treeUri': _handle.uriOrPath,
        'relPath': normalized,
      },
    );
  }

  @override
  String? resolveLocalPath(String relPath) => null;

  @override
  Stream<VaultFsEvent> watchChanges() => const Stream.empty();

  @override
  Future<void> dispose() async {}
}
