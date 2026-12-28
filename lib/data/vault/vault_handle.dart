import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// Storage backend used to access a portable vault folder.
enum VaultBackend {
  /// Direct POSIX/NTFS access via `dart:io` (desktop, or Android direct FS).
  io,

  /// Android Storage Access Framework (`ACTION_OPEN_DOCUMENT_TREE`).
  saf,

  /// iOS security-scoped folder bookmark resolved to a local path.
  iosBookmark;

  static VaultBackend fromName(String? raw) {
    return switch (raw) {
      'io' => VaultBackend.io,
      'saf' => VaultBackend.saf,
      'iosBookmark' => VaultBackend.iosBookmark,
      _ => VaultBackend.io,
    };
  }
}

/// Persistent pointer to a user-selected vault folder.
class VaultHandle extends Equatable {
  const VaultHandle({
    required this.backend,
    required this.uriOrPath,
    required this.displayName,
    this.iosBookmarkBase64,
  });

  final VaultBackend backend;
  final String uriOrPath;
  final String displayName;
  final String? iosBookmarkBase64;

  VaultHandle copyWith({
    VaultBackend? backend,
    String? uriOrPath,
    String? displayName,
    String? iosBookmarkBase64,
    bool clearIosBookmark = false,
  }) {
    return VaultHandle(
      backend: backend ?? this.backend,
      uriOrPath: uriOrPath ?? this.uriOrPath,
      displayName: displayName ?? this.displayName,
      iosBookmarkBase64: clearIosBookmark
          ? null
          : (iosBookmarkBase64 ?? this.iosBookmarkBase64),
    );
  }

  Map<String, dynamic> toJson() => {
        'backend': backend.name,
        'uriOrPath': uriOrPath,
        'displayName': displayName,
        if (iosBookmarkBase64 != null) 'iosBookmarkBase64': iosBookmarkBase64,
      };

  factory VaultHandle.fromJson(Map<String, dynamic> json) {
    return VaultHandle(
      backend: VaultBackend.fromName(json['backend'] as String?),
      uriOrPath: json['uriOrPath'] as String? ?? '',
      displayName: json['displayName'] as String? ?? 'Vault',
      iosBookmarkBase64: json['iosBookmarkBase64'] as String?,
    );
  }

  @override
  List<Object?> get props => [
        backend,
        uriOrPath,
        displayName,
        iosBookmarkBase64,
      ];
}

/// Device-local preference store backed by [SharedPreferences].
///
/// Only strictly device-local state belongs here; portable user data lives
/// inside `<Vault>/.readme/`.
class DevicePrefsService {
  DevicePrefsService({this._prefs});

  static const String _keyDeviceId = 'readme.device_id';
  static const String _keyActiveVaultHandle = 'readme.active_vault_handle';
  static const String _keyUseAndroidDirectFs = 'readme.use_android_direct_fs';
  static const Uuid _uuid = Uuid();

  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  /// Returns a stable UUID v4 persisted once per device for
  /// `.readme/sessions/<deviceId>.jsonl`.
  Future<String> getOrCreateDeviceId() async {
    final prefs = await _instance();
    final existing = prefs.getString(_keyDeviceId);
    if (existing != null && existing.trim().isNotEmpty) {
      return existing.trim();
    }
    final generated = _uuid.v4();
    await prefs.setString(_keyDeviceId, generated);
    return generated;
  }

  /// Loads the last opened [VaultHandle], or `null` if none is saved.
  Future<VaultHandle?> loadActiveVaultHandle() async {
    final prefs = await _instance();
    final raw = prefs.getString(_keyActiveVaultHandle);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        final handle =
            VaultHandle.fromJson(Map<String, dynamic>.from(decoded));
        if (handle.uriOrPath.isNotEmpty) return handle;
      }
    } on FormatException {
      // Corrupt preference; treat as unset.
    }
    return null;
  }

  /// Saves or clears the active [VaultHandle].
  Future<void> saveActiveVaultHandle(VaultHandle? handle) async {
    final prefs = await _instance();
    if (handle == null) {
      await prefs.remove(_keyActiveVaultHandle);
      return;
    }
    await prefs.setString(_keyActiveVaultHandle, jsonEncode(handle.toJson()));
  }

  /// Whether Android should prefer direct filesystem access over SAF.
  Future<bool> getUseAndroidDirectFs() async {
    final prefs = await _instance();
    return prefs.getBool(_keyUseAndroidDirectFs) ?? false;
  }

  /// Persists the Android direct filesystem preference.
  Future<void> setUseAndroidDirectFs(bool value) async {
    final prefs = await _instance();
    await prefs.setBool(_keyUseAndroidDirectFs, value);
  }
}
