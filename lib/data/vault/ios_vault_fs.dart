import 'dart:async';

import 'package:flutter/services.dart';

import 'io_vault_fs.dart';
import 'vault_fs.dart';
import 'vault_handle.dart';

/// iOS security-scoped bookmark implementation of [VaultFileSystem].
///
/// Resolves persistent bookmarks via `com.readme.app/ios_vault` in
/// `AppDelegate.swift` and delegates all file operations to an internal
/// [IoVaultFileSystem].
class IosVaultFileSystem implements VaultFileSystem {
  IosVaultFileSystem({
    required this._handle,
    this.onHandleRefreshed,
  });

  static const MethodChannel _channel =
      MethodChannel('com.readme.app/ios_vault');

  /// Optional callback invoked when iOS refreshes a stale bookmark.
  final FutureOr<void> Function(VaultHandle refreshed)? onHandleRefreshed;

  VaultHandle _handle;
  IoVaultFileSystem? _delegate;
  String? _resolvedPath;
  Future<IoVaultFileSystem?>? _resolvingFuture;

  /// Presents `UIDocumentPickerViewController` for selecting a folder and
  /// returns a [VaultHandle] containing the security-scoped bookmark data.
  static Future<VaultHandle?> pickDirectory() async {
    final result =
        await _channel.invokeMapMethod<Object?, Object?>('pickDirectory');
    if (result == null) return null;
    final path = result['path'] as String?;
    final bookmark = result['bookmark'] as String?;
    if (path == null || path.isEmpty) return null;
    final name = (result['name'] as String?)?.trim();
    return VaultHandle(
      backend: VaultBackend.iosBookmark,
      uriOrPath: path,
      displayName: (name != null && name.isNotEmpty) ? name : 'Vault',
      iosBookmarkBase64: bookmark,
    );
  }

  /// Resolves the security-scoped bookmark immediately if not yet active.
  Future<bool> ensureResolved() async => (await _getDelegate()) != null;

  @override
  VaultHandle get handle => _handle;

  Future<IoVaultFileSystem?> _getDelegate() {
    if (_delegate != null) return Future.value(_delegate);
    return _resolvingFuture ??= _resolveInternal();
  }

  Future<IoVaultFileSystem?> _resolveInternal() async {
    try {
      final bookmark = _handle.iosBookmarkBase64;
      String? resolvedPath = _handle.uriOrPath;

      if (bookmark != null && bookmark.isNotEmpty) {
        final result = await _channel.invokeMapMethod<Object?, Object?>(
          'resolveBookmark',
          {'bookmark': bookmark},
        );
        if (result == null) return null;
        final path = result['path'] as String?;
        if (path == null || path.isEmpty) return null;
        resolvedPath = path;

        final isStale = result['isStale'] as bool? ?? false;
        final refreshedBookmark = result['bookmark'] as String?;
        if (isStale || path != _handle.uriOrPath) {
          _handle = _handle.copyWith(
            uriOrPath: path,
            iosBookmarkBase64: refreshedBookmark ?? bookmark,
          );
          await onHandleRefreshed?.call(_handle);
        }
      }

      if (resolvedPath.isEmpty) return null;
      _resolvedPath = resolvedPath;
      final ioFs = IoVaultFileSystem(handle: _handle, rootPath: resolvedPath);
      _delegate = ioFs;
      return ioFs;
    } on PlatformException {
      return null;
    } finally {
      _resolvingFuture = null;
    }
  }

  Future<IoVaultFileSystem> _requireDelegate() async {
    final delegate = await _getDelegate();
    if (delegate == null) {
      throw PlatformException(
        code: 'IOS_VAULT_UNAVAILABLE',
        message: 'Could not resolve iOS security-scoped vault bookmark.',
      );
    }
    return delegate;
  }

  @override
  Future<bool> isAvailable() async {
    final delegate = await _getDelegate();
    if (delegate == null) return false;
    return delegate.isAvailable();
  }

  @override
  Future<List<VaultEntry>> listEntries({
    String relPath = '',
    bool recursive = true,
  }) async {
    final delegate = await _requireDelegate();
    return delegate.listEntries(relPath: relPath, recursive: recursive);
  }

  @override
  Future<VaultEntry?> stat(String relPath) async {
    final delegate = await _requireDelegate();
    return delegate.stat(relPath);
  }

  @override
  Future<Uint8List?> readBytes(String relPath) async {
    final delegate = await _requireDelegate();
    return delegate.readBytes(relPath);
  }

  @override
  Future<Uint8List?> readRange(String relPath, int offset, int length) async {
    final delegate = await _requireDelegate();
    return delegate.readRange(relPath, offset, length);
  }

  @override
  Future<void> writeBytes(String relPath, Uint8List bytes) async {
    final delegate = await _requireDelegate();
    await delegate.writeBytes(relPath, bytes);
  }

  @override
  Future<void> appendLine(String relPath, String line) async {
    final delegate = await _requireDelegate();
    await delegate.appendLine(relPath, line);
  }

  @override
  Future<void> createDir(String relPath) async {
    final delegate = await _requireDelegate();
    await delegate.createDir(relPath);
  }

  @override
  Future<void> rename(String relPath, String newName) async {
    final delegate = await _requireDelegate();
    await delegate.rename(relPath, newName);
  }

  @override
  Future<void> move(String fromRelPath, String toRelPath) async {
    final delegate = await _requireDelegate();
    await delegate.move(fromRelPath, toRelPath);
  }

  @override
  Future<void> delete(String relPath) async {
    final delegate = await _requireDelegate();
    await delegate.delete(relPath);
  }

  @override
  String? resolveLocalPath(String relPath) {
    final delegate = _delegate;
    if (delegate == null) return null;
    return delegate.resolveLocalPath(relPath);
  }

  @override
  Stream<VaultFsEvent> watchChanges() {
    final delegate = _delegate;
    if (delegate == null) return const Stream.empty();
    return delegate.watchChanges();
  }

  @override
  Future<void> dispose() async {
    await _delegate?.dispose();
    _delegate = null;
    final path = _resolvedPath;
    _resolvedPath = null;
    if (path != null && path.isNotEmpty) {
      try {
        await _channel.invokeMethod<void>('stopAccessing', {'path': path});
      } on PlatformException {
        // Ignore teardown errors when app is terminating or access already ended.
      }
    }
  }
}
