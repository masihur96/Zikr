import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../models/zikr_models.dart';

/// Persisted snapshot loaded from Hive boxes on app startup.
class ZikrStoredState {
  const ZikrStoredState({
    required this.hasStarted,
    required this.themePreference,
    required this.appLanguage,
    required this.numeralStyle,
    required this.counterStyle,
    required this.tasbihSlideDir,
    required this.vibrationEnabled,
    required this.perTapHaptic,
    required this.keepScreenOn,
    required this.volumeButtonCounting,
    required this.volumeDownCounts,
    required this.currentUser,
    required this.customZikrs,
    required this.zikrOrder,
    required this.hiddenBuiltinKeys,
    required this.favoriteZikrKeys,
    required this.customCombos,
    required this.activeZikrKey,
    required this.activeComboKey,
    required this.comboStepIndex,
    required this.comboStepProgress,
    required this.roundCounts,
    required this.sessionTargetOverrides,
    required this.dailyLogs,
    required this.registeredProfiles,
    required this.alarms,
    required this.hasStoredAlarms,
  });

  final bool hasStarted;
  final ThemePreference themePreference;
  final AppLanguage appLanguage;
  final NumeralStyle numeralStyle;
  final CounterStyle counterStyle;
  final TasbihSlideDir tasbihSlideDir;
  final bool vibrationEnabled;
  final bool perTapHaptic;
  final bool keepScreenOn;
  final bool volumeButtonCounting;
  final bool volumeDownCounts;
  final LocalUserProfile? currentUser;
  final List<ZikrItem> customZikrs;
  final List<String> zikrOrder;
  final Set<String> hiddenBuiltinKeys;
  final List<String> favoriteZikrKeys;
  final List<ZikrCombo> customCombos;
  final String? activeZikrKey;
  final String? activeComboKey;
  final int comboStepIndex;
  final List<int> comboStepProgress;
  final Map<String, int> roundCounts;
  final Map<String, int> sessionTargetOverrides;
  final Map<String, Map<String, int>> dailyLogs;
  final Map<String, LocalUserProfile> registeredProfiles;
  final List<ZikrAlarm> alarms;
  final bool hasStoredAlarms;
}

/// Hive-backed local storage split across focused boxes for granular O(1) writes.
class ZikrHiveStore {
  ZikrHiveStore({
    required this.settingsBox,
    required this.roundsBox,
    required this.targetsBox,
    required this.dailyLogsBox,
    required this.profilesBox,
  });

  static const String settingsBoxName = 'zikr_settings';
  static const String roundsBoxName = 'zikr_rounds';
  static const String targetsBoxName = 'zikr_targets';
  static const String dailyLogsBoxName = 'zikr_daily_logs';
  static const String profilesBoxName = 'zikr_profiles';

  // Keys inside [settingsBox]
  static const String _kHasStarted = 'has_started';
  static const String _kTheme = 'theme';
  static const String _kLanguage = 'app_language';
  static const String _kNumerals = 'numerals';
  static const String _kCounterStyle = 'counter_style';
  static const String _kTasbihDir = 'tasbih_dir';
  static const String _kVibration = 'vibration';
  static const String _kPerTapHaptic = 'per_tap_haptic';
  static const String _kKeepScreenOn = 'keep_screen_on';
  static const String _kVolumeCounting = 'volume_counting';
  static const String _kVolumeDownCounts = 'volume_down_counts';
  static const String _kCurrentUser = 'current_user';
  static const String _kCustomZikrs = 'custom_zikrs';
  static const String _kZikrOrder = 'zikr_order';
  static const String _kHiddenBuiltinKeys = 'hidden_builtin_keys';
  static const String _kFavoriteZikrKeys = 'favorite_zikr_keys';
  static const String _kCustomCombos = 'custom_combos';
  static const String _kActiveZikrKey = 'active_zikr_key';
  static const String _kActiveComboKey = 'active_combo_key';
  static const String _kComboStepIndex = 'combo_step_index';
  static const String _kComboStepProgress = 'combo_step_progress';
  static const String _kAlarms = 'zikr_alarms';

  final Box<dynamic> settingsBox;
  final Box<int> roundsBox;
  final Box<int> targetsBox;
  final Box<dynamic> dailyLogsBox;
  final Box<dynamic> profilesBox;

  /// Initializes Hive for Flutter and opens all Zikr boxes.
  static Future<ZikrHiveStore> open({String? subDir}) async {
    await Hive.initFlutter(subDir);
    return openBoxes();
  }

  /// Opens all Zikr boxes using an already-initialized Hive instance
  /// (useful for tests calling `Hive.init(tempDir.path)`).
  static Future<ZikrHiveStore> openBoxes() async {
    final results = await Future.wait([
      Hive.openBox<dynamic>(settingsBoxName),
      Hive.openBox<int>(roundsBoxName),
      Hive.openBox<int>(targetsBoxName),
      Hive.openBox<dynamic>(dailyLogsBoxName),
      Hive.openBox<dynamic>(profilesBoxName),
    ]);

    return ZikrHiveStore(
      settingsBox: results[0],
      roundsBox: results[1] as Box<int>,
      targetsBox: results[2] as Box<int>,
      dailyLogsBox: results[3],
      profilesBox: results[4],
    );
  }

  /// Closes all open underlying Hive boxes.
  Future<void> close() async {
    await Future.wait([
      if (settingsBox.isOpen) settingsBox.close(),
      if (roundsBox.isOpen) roundsBox.close(),
      if (targetsBox.isOpen) targetsBox.close(),
      if (dailyLogsBox.isOpen) dailyLogsBox.close(),
      if (profilesBox.isOpen) profilesBox.close(),
    ]);
  }

  /// Loads all persisted state from the Hive boxes.
  ZikrStoredState loadState() {
    final registeredProfiles = <String, LocalUserProfile>{};
    for (final key in profilesBox.keys) {
      final raw = profilesBox.get(key);
      if (raw is Map) {
        try {
          registeredProfiles[key.toString()] =
              LocalUserProfile.fromJson(_toStringDynamicMap(raw));
        } catch (_) {}
      }
    }

    LocalUserProfile? currentUser;
    final rawUser = settingsBox.get(_kCurrentUser);
    if (rawUser is Map) {
      try {
        currentUser = LocalUserProfile.fromJson(_toStringDynamicMap(rawUser));
      } catch (_) {}
    }

    final customZikrs = <ZikrItem>[];
    final rawCustomZikrs = settingsBox.get(_kCustomZikrs);
    if (rawCustomZikrs is List) {
      for (final entry in rawCustomZikrs) {
        if (entry is Map) {
          try {
            customZikrs.add(ZikrItem.fromJson(_toStringDynamicMap(entry)));
          } catch (_) {}
        }
      }
    }

    final zikrOrder = _toStringList(settingsBox.get(_kZikrOrder));
    final hiddenBuiltinKeys =
        _toStringList(settingsBox.get(_kHiddenBuiltinKeys)).toSet();
    final favoriteZikrKeys = _toStringList(settingsBox.get(_kFavoriteZikrKeys));

    final customCombos = <ZikrCombo>[];
    final rawCustomCombos = settingsBox.get(_kCustomCombos);
    if (rawCustomCombos is List) {
      for (final entry in rawCustomCombos) {
        if (entry is Map) {
          try {
            customCombos.add(ZikrCombo.fromJson(_toStringDynamicMap(entry)));
          } catch (_) {}
        }
      }
    }

    final roundCounts = <String, int>{};
    for (final key in roundsBox.keys) {
      final val = roundsBox.get(key);
      if (val != null) {
        roundCounts[key.toString()] = val;
      }
    }

    final sessionTargetOverrides = <String, int>{};
    for (final key in targetsBox.keys) {
      final val = targetsBox.get(key);
      if (val != null) {
        sessionTargetOverrides[key.toString()] = val;
      }
    }

    final dailyLogs = <String, Map<String, int>>{};
    for (final key in dailyLogsBox.keys) {
      final rawDay = dailyLogsBox.get(key);
      if (rawDay is Map) {
        final dayMap = <String, int>{};
        for (final entry in rawDay.entries) {
          final v = entry.value;
          if (v is num && v > 0) {
            dayMap[entry.key.toString()] = v.toInt();
          }
        }
        if (dayMap.isNotEmpty) {
          dailyLogs[key.toString()] = dayMap;
        }
      }
    }

    final rawProgress = settingsBox.get(_kComboStepProgress);
    final comboStepProgress = rawProgress is List
        ? rawProgress.whereType<num>().map((e) => e.toInt()).toList()
        : <int>[];

    final hasStoredAlarms = settingsBox.containsKey(_kAlarms);
    final alarms = <ZikrAlarm>[];
    final rawAlarms = settingsBox.get(_kAlarms);
    if (rawAlarms is List) {
      for (final entry in rawAlarms) {
        if (entry is Map) {
          try {
            final alarm = ZikrAlarm.fromJson(_toStringDynamicMap(entry));
            if (alarm.id.isNotEmpty) alarms.add(alarm);
          } catch (_) {}
        }
      }
    }

    return ZikrStoredState(
      hasStarted: (settingsBox.get(_kHasStarted) as bool?) ?? false,
      themePreference: _parseThemePreference(settingsBox.get(_kTheme)),
      appLanguage: settingsBox.get(_kLanguage) == 'en'
          ? AppLanguage.en
          : AppLanguage.bn,
      numeralStyle: settingsBox.get(_kNumerals) == 'latin'
          ? NumeralStyle.latin
          : NumeralStyle.bengali,
      counterStyle: settingsBox.get(_kCounterStyle) == 'circle'
          ? CounterStyle.circle
          : CounterStyle.tasbih,
      tasbihSlideDir: settingsBox.get(_kTasbihDir) == 'up'
          ? TasbihSlideDir.up
          : TasbihSlideDir.down,
      vibrationEnabled: (settingsBox.get(_kVibration) as bool?) ?? true,
      perTapHaptic: (settingsBox.get(_kPerTapHaptic) as bool?) ?? false,
      keepScreenOn: (settingsBox.get(_kKeepScreenOn) as bool?) ?? false,
      volumeButtonCounting:
          (settingsBox.get(_kVolumeCounting) as bool?) ?? false,
      volumeDownCounts:
          (settingsBox.get(_kVolumeDownCounts) as bool?) ?? false,
      currentUser: currentUser,
      customZikrs: customZikrs,
      zikrOrder: zikrOrder,
      hiddenBuiltinKeys: hiddenBuiltinKeys,
      favoriteZikrKeys: favoriteZikrKeys,
      customCombos: customCombos,
      activeZikrKey: settingsBox.get(_kActiveZikrKey) as String?,
      activeComboKey: settingsBox.get(_kActiveComboKey) as String?,
      comboStepIndex: (settingsBox.get(_kComboStepIndex) as num?)?.toInt() ?? 0,
      comboStepProgress: comboStepProgress,
      roundCounts: roundCounts,
      sessionTargetOverrides: sessionTargetOverrides,
      dailyLogs: dailyLogs,
      registeredProfiles: registeredProfiles,
      alarms: alarms,
      hasStoredAlarms: hasStoredAlarms,
    );
  }

  /// Writes only the settings metadata entries (not full count history).
  Future<void> saveSettings({
    required bool hasStarted,
    required ThemePreference themePreference,
    required AppLanguage appLanguage,
    required NumeralStyle numeralStyle,
    required CounterStyle counterStyle,
    required TasbihSlideDir tasbihSlideDir,
    required bool vibrationEnabled,
    required bool perTapHaptic,
    required bool keepScreenOn,
    required bool volumeButtonCounting,
    required bool volumeDownCounts,
    required LocalUserProfile? currentUser,
    required List<ZikrItem> customZikrs,
    required List<String> zikrOrder,
    required Set<String> hiddenBuiltinKeys,
    required List<String> favoriteZikrKeys,
    required List<ZikrCombo> customCombos,
    required String activeZikrKey,
    required String? activeComboKey,
    required int comboStepIndex,
    required List<int> comboStepProgress,
    required List<ZikrAlarm> alarms,
  }) async {
    await settingsBox.putAll({
      _kHasStarted: hasStarted,
      _kTheme: _themePreferenceName(themePreference),
      _kLanguage: appLanguage == AppLanguage.en ? 'en' : 'bn',
      _kNumerals: numeralStyle == NumeralStyle.latin ? 'latin' : 'bengali',
      _kCounterStyle:
          counterStyle == CounterStyle.circle ? 'circle' : 'tasbih',
      _kTasbihDir: tasbihSlideDir == TasbihSlideDir.up ? 'up' : 'down',
      _kVibration: vibrationEnabled,
      _kPerTapHaptic: perTapHaptic,
      _kKeepScreenOn: keepScreenOn,
      _kVolumeCounting: volumeButtonCounting,
      _kVolumeDownCounts: volumeDownCounts,
      _kCurrentUser: currentUser?.toJson(),
      _kCustomZikrs: customZikrs.map((z) => z.toJson()).toList(),
      _kZikrOrder: List<String>.from(zikrOrder),
      _kHiddenBuiltinKeys: hiddenBuiltinKeys.toList(),
      _kFavoriteZikrKeys: List<String>.from(favoriteZikrKeys),
      _kCustomCombos: customCombos.map((c) => c.toJson()).toList(),
      _kActiveZikrKey: activeZikrKey,
      _kActiveComboKey: activeComboKey,
      _kComboStepIndex: comboStepIndex,
      _kComboStepProgress: List<int>.from(comboStepProgress),
      _kAlarms: alarms.map((a) => a.toJson()).toList(),
    });
  }

  /// Persists only a single Zikr's round count.
  Future<void> saveRoundCount(String zikrKey, int count) async {
    if (count <= 0) {
      await roundsBox.delete(zikrKey);
    } else {
      await roundsBox.put(zikrKey, count);
    }
  }

  /// Persists only a single Zikr's target override.
  Future<void> saveTargetOverride(String zikrKey, int target) async {
    await targetsBox.put(zikrKey, target);
  }

  /// Removes a single Zikr's target override.
  Future<void> deleteTargetOverride(String zikrKey) async {
    await targetsBox.delete(zikrKey);
  }

  /// Persists only a single day's log entry (`YYYY-MM-DD`).
  Future<void> saveDailyLog(String dateKey, Map<String, int>? dayMap) async {
    if (dayMap == null || dayMap.isEmpty) {
      await dailyLogsBox.delete(dateKey);
    } else {
      await dailyLogsBox.put(dateKey, Map<String, int>.from(dayMap));
    }
  }

  /// Persists combo cursor/progress inside [settingsBox].
  Future<void> saveComboProgress({
    required int stepIndex,
    required List<int> stepProgress,
  }) async {
    await settingsBox.putAll({
      _kComboStepIndex: stepIndex,
      _kComboStepProgress: List<int>.from(stepProgress),
    });
  }

  /// Persists a single user profile keyed by normalized email.
  Future<void> saveProfile(String email, LocalUserProfile profile) async {
    await profilesBox.put(email, profile.toJson());
  }

  /// Atomically replaces round counts and daily logs (used by Undo and reset).
  Future<void> replaceCounts({
    required Map<String, int> roundCounts,
    required Map<String, Map<String, int>> dailyLogs,
  }) async {
    await roundsBox.clear();
    if (roundCounts.isNotEmpty) {
      final nonZero = <String, int>{
        for (final e in roundCounts.entries)
          if (e.value > 0) e.key: e.value,
      };
      if (nonZero.isNotEmpty) {
        await roundsBox.putAll(nonZero);
      }
    }

    await dailyLogsBox.clear();
    if (dailyLogs.isNotEmpty) {
      final copied = <String, Map<String, int>>{
        for (final e in dailyLogs.entries)
          if (e.value.isNotEmpty) e.key: Map<String, int>.from(e.value),
      };
      if (copied.isNotEmpty) {
        await dailyLogsBox.putAll(copied);
      }
    }
  }

  /// Clears only counts (round counts and daily logs).
  Future<void> clearCounts() async {
    await Future.wait([
      roundsBox.clear(),
      dailyLogsBox.clear(),
    ]);
  }

  /// Clears counts and target overrides (used during full app data reset).
  Future<void> clearCountsAndTargets() async {
    await Future.wait([
      roundsBox.clear(),
      dailyLogsBox.clear(),
      targetsBox.clear(),
    ]);
  }

  static Map<String, dynamic> _toStringDynamicMap(Map<dynamic, dynamic> raw) {
    final result = <String, dynamic>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is Map) {
        result[entry.key.toString()] = _toStringDynamicMap(value);
      } else if (value is List) {
        result[entry.key.toString()] = value.map((item) {
          if (item is Map) return _toStringDynamicMap(item);
          return item;
        }).toList();
      } else {
        result[entry.key.toString()] = value;
      }
    }
    return result;
  }

  static List<String> _toStringList(dynamic raw) {
    if (raw is! List) return <String>[];
    return raw.map((e) => e.toString()).toList();
  }

  static ThemePreference _parseThemePreference(dynamic raw) {
    switch (raw?.toString()) {
      case 'dark':
        return ThemePreference.dark;
      case 'oled':
        return ThemePreference.oled;
      default:
        return ThemePreference.light;
    }
  }

  static String _themePreferenceName(ThemePreference pref) {
    switch (pref) {
      case ThemePreference.light:
        return 'light';
      case ThemePreference.dark:
        return 'dark';
      case ThemePreference.oled:
        return 'oled';
    }
  }
}
