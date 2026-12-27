import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Pending counter increment captured natively while user tapped `+1` on the Home Screen Widget.
class HomeWidgetIncrementEvent {
  const HomeWidgetIncrementEvent({
    required this.dateKey,
    required this.delta,
    required this.zikrKey,
    this.comboKey,
  });

  final String dateKey;
  final int delta;
  final String zikrKey;
  final String? comboKey;

  factory HomeWidgetIncrementEvent.fromMap(Map<dynamic, dynamic> raw) {
    return HomeWidgetIncrementEvent(
      dateKey: (raw['dateKey'] ?? '').toString(),
      delta: (raw['delta'] as num?)?.toInt() ?? 0,
      zikrKey: (raw['zikrKey'] ?? '').toString(),
      comboKey: raw['comboKey']?.toString(),
    );
  }
}

/// Snapshot synchronized from Flutter [ZikrController] to native Android/iOS Home Screen Widgets.
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.activeZikrKey,
    required this.activeComboKey,
    required this.activeTitle,
    required this.activeCount,
    required this.activeTarget,
    required this.todayTotal,
    required this.todayDateKey,
    required this.streakDays,
    required this.streakIfTodayZero,
    required this.isDarkMode,
    required this.isOledMode,
    required this.useBengaliDigits,
    required this.isEnglish,
  });

  final String activeZikrKey;
  final String? activeComboKey;
  final String activeTitle;
  final int activeCount;
  final int activeTarget;
  final int todayTotal;
  final String todayDateKey;
  final int streakDays;

  /// Streak count up to yesterday (so widget computes `streakIfTodayZero + 1` on first count of a new day).
  final int streakIfTodayZero;
  final bool isDarkMode;
  final bool isOledMode;
  final bool useBengaliDigits;
  final bool isEnglish;

  Map<String, dynamic> toMap() => {
        'activeZikrKey': activeZikrKey,
        'activeComboKey': activeComboKey,
        'activeTitle': activeTitle,
        'activeCount': activeCount,
        'activeTarget': activeTarget,
        'todayTotal': todayTotal,
        'todayDateKey': todayDateKey,
        'streakDays': streakDays,
        'streakIfTodayZero': streakIfTodayZero,
        'isDarkMode': isDarkMode,
        'isOledMode': isOledMode,
        'useBengaliDigits': useBengaliDigits,
        'isEnglish': isEnglish,
      };
}

/// Platform abstraction for bidirectional Android AppWidget / iOS WidgetKit state sync.
abstract class HomeWidgetBridge {
  Stream<void> get widgetUpdates;

  Future<void> pushSnapshot(HomeWidgetSnapshot snapshot);

  Future<List<HomeWidgetIncrementEvent>> consumePendingIncrements();

  Future<void> dispose();
}

/// MethodChannel implementation communicating with Android `ZikrHomeWidgetProvider`
/// and iOS App Group `UserDefaults` + `WidgetCenter`.
class PlatformHomeWidgetBridge implements HomeWidgetBridge {
  PlatformHomeWidgetBridge({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(_channelName) {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  static const String _channelName = 'com.example.zikr/home_widget';

  final MethodChannel _channel;
  final StreamController<void> _updatesCtrl = StreamController<void>.broadcast();

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Stream<void> get widgetUpdates => _updatesCtrl.stream;

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    if (call.method == 'onWidgetUpdated') {
      _updatesCtrl.add(null);
    }
    return null;
  }

  @override
  Future<void> pushSnapshot(HomeWidgetSnapshot snapshot) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('updateWidgetState', snapshot.toMap());
    } catch (_) {
      // Ignore on unsupported hosts/tests.
    }
  }

  @override
  Future<List<HomeWidgetIncrementEvent>> consumePendingIncrements() async {
    if (!_supported) return const [];
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>(
        'consumePendingIncrements',
      );
      if (raw == null || raw.isEmpty) return const [];
      return [
        for (final entry in raw)
          if (entry is Map)
            HomeWidgetIncrementEvent.fromMap(entry),
      ];
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _updatesCtrl.close();
  }
}
