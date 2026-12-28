import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Hardware volume button direction intercepted for reader page turning.
enum VolumeKeyDirection {
  up,
  down,
}

/// Ref-counted bridge to Android's native volume-key page-turn channels.
///
/// Calls `setEnabled(true)` only when the first reader acquires control and
/// `setEnabled(false)` when the last reader releases it. Silently no-ops on
/// non-Android platforms or when the native plugin channel is absent.
class VolumeKeyService {
  VolumeKeyService({
    MethodChannel? controlChannel,
    EventChannel? eventChannel,
  })  : _controlChannel = controlChannel ??
            const MethodChannel('com.readme.app/volume_keys_control'),
        _eventChannel =
            eventChannel ?? const EventChannel('com.readme.app/volume_keys');

  /// Shared application-wide instance so overlapping readers share ref-count.
  static final VolumeKeyService instance = VolumeKeyService();

  final MethodChannel _controlChannel;
  final EventChannel _eventChannel;
  final StreamController<VolumeKeyDirection> _controller =
      StreamController<VolumeKeyDirection>.broadcast();

  StreamSubscription<dynamic>? _subscription;
  int _activeCount = 0;

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Broadcast stream of intercepted volume key presses while acquired.
  Stream<VolumeKeyDirection> get events => _controller.stream;

  /// Number of currently active reader leases.
  int get activeCount => _activeCount;

  /// Acquires volume-key interception. Enables the native hook on `0 -> 1`.
  Future<void> acquire() async {
    _activeCount++;
    if (_activeCount != 1 || !_isSupported) return;

    _startListening();
    await _setEnabled(true);
  }

  /// Releases volume-key interception. Disables the native hook on `1 -> 0`.
  Future<void> release() async {
    if (_activeCount <= 0) return;
    _activeCount--;
    if (_activeCount != 0 || !_isSupported) return;

    await _stopListening();
    await _setEnabled(false);
  }

  void _startListening() {
    if (_subscription != null) return;
    try {
      _subscription = _eventChannel.receiveBroadcastStream().listen(
        (dynamic event) {
          if (event == 'up') {
            _controller.add(VolumeKeyDirection.up);
          } else if (event == 'down') {
            _controller.add(VolumeKeyDirection.down);
          }
        },
        onError: (_) {
          // Silently ignore missing/unsupported native stream errors.
        },
      );
    } on MissingPluginException {
      _subscription = null;
    } on PlatformException {
      _subscription = null;
    }
  }

  Future<void> _stopListening() async {
    final sub = _subscription;
    _subscription = null;
    if (sub != null) {
      try {
        await sub.cancel();
      } on MissingPluginException {
        // Ignore on unsupported platforms.
      } on PlatformException {
        // Ignore channel teardown errors.
      }
    }
  }

  Future<void> _setEnabled(bool enabled) async {
    try {
      await _controlChannel.invokeMethod<void>('setEnabled', enabled);
    } on MissingPluginException {
      // Silently no-op when native channel is absent (e.g. tests/desktop).
    } on PlatformException {
      // Silently no-op if platform rejects the call.
    }
  }
}
