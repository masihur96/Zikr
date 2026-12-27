import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Direction of a hardware volume key press.
enum VolumeButtonDirection { up, down }

/// Abstraction for listening to hardware volume button presses while active.
abstract class VolumeButtonListener {
  Stream<VolumeButtonDirection> get presses;

  /// Updates whether hardware volume keys should be intercepted and counted.
  Future<void> updateConfig({
    required bool active,
    required bool countOnVolumeDown,
  });

  Future<void> dispose();
}

/// Platform channel implementation backed by native Android `onKeyDown`
/// and iOS `AVAudioSession.outputVolume` observation.
class PlatformVolumeButtonListener implements VolumeButtonListener {
  PlatformVolumeButtonListener({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(_channelName) {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  static const String _channelName = 'com.example.zikr/volume_counter';

  final MethodChannel _channel;
  final StreamController<VolumeButtonDirection> _pressCtrl =
      StreamController<VolumeButtonDirection>.broadcast();

  bool? _lastActive;
  bool? _lastCountDown;

  @override
  Stream<VolumeButtonDirection> get presses => _pressCtrl.stream;

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    if (call.method != 'onVolumeButton') return null;
    final arg = call.arguments?.toString();
    if (arg == 'up') {
      _pressCtrl.add(VolumeButtonDirection.up);
    } else if (arg == 'down') {
      _pressCtrl.add(VolumeButtonDirection.down);
    }
    return null;
  }

  @override
  Future<void> updateConfig({
    required bool active,
    required bool countOnVolumeDown,
  }) async {
    if (kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    if (_lastActive == active && _lastCountDown == countOnVolumeDown) return;
    _lastActive = active;
    _lastCountDown = countOnVolumeDown;

    try {
      await _channel.invokeMethod<void>('setConfig', {
        'active': active,
        'countDown': countOnVolumeDown,
      });
    } catch (_) {
      // Ignore on unsupported hosts/tests.
    }
  }

  @override
  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _pressCtrl.close();
  }
}
