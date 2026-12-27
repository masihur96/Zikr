import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/default_zikrs.dart';
import '../data/zikr_hive_store.dart';
import '../l10n/app_strings.dart';
import '../models/zikr_models.dart';
import '../services/home_widget_service.dart';
import '../services/report_export_service.dart';
import '../services/volume_button_service.dart';
import '../services/zikr_alarm_service.dart';
import '../utils/formatters.dart';

/// In-app prompt shown when the user opens a Zikr from a triggered alarm notification.
class ActiveAlarmSnoozePrompt {
  const ActiveAlarmSnoozePrompt({
    required this.title,
    required this.targetTitle,
    required this.payloadJson,
    required this.snoozeMinutes,
  });

  final String title;
  final String targetTitle;
  final String payloadJson;
  final int snoozeMinutes;
}

/// Kinds of tactile vibration feedback triggered by [ZikrController].
enum ZikrVibrationKind {
  /// Subtle micro-haptic triggered on each forward tap when per-tap haptic is ON.
  tapHaptic,

  /// Short confirmation tap when the user enables vibration.
  toggleFeedback,

  /// Crisp pulse when completing a Tasbih target or set step.
  targetComplete,

  /// Distinct double pulse when completing an entire Zikr Set.
  comboComplete,
}

/// Holds all persisted Zikr counter state, preferences, reports, and actions.
class ZikrController extends ChangeNotifier {
  ZikrController({
    ZikrHiveStore? store,
    DateTime Function()? clock,
    bool enablePlatformPlugins = true,
    FutureOr<void> Function(ZikrVibrationKind kind)? onVibrate,
    ZikrAlarmScheduler? alarmScheduler,
    VolumeButtonListener? volumeListener,
    ReportExporter? reportExporter,
    HomeWidgetBridge? homeWidgetBridge,
  })  : _store = store,
        _clock = clock ?? DateTime.now,
        _enablePlatformPlugins = enablePlatformPlugins,
        _onVibrate = onVibrate,
        _alarmScheduler = alarmScheduler ??
            (enablePlatformPlugins ? LocalZikrAlarmScheduler() : null),
        _volumeListener = volumeListener ??
            (enablePlatformPlugins ? PlatformVolumeButtonListener() : null),
        _reportExporter = reportExporter ?? PlatformReportExporter(),
        _homeWidgetBridge = homeWidgetBridge ??
            (enablePlatformPlugins ? PlatformHomeWidgetBridge() : null) {
    _initVolumeListener();
    _initHomeWidgetListener();
  }

  ZikrHiveStore? _store;
  final DateTime Function() _clock;
  final bool _enablePlatformPlugins;
  final FutureOr<void> Function(ZikrVibrationKind kind)? _onVibrate;
  final ZikrAlarmScheduler? _alarmScheduler;
  final VolumeButtonListener? _volumeListener;
  final ReportExporter _reportExporter;
  final HomeWidgetBridge? _homeWidgetBridge;
  StreamSubscription<ZikrAlarmResponseEvent>? _alarmSub;
  StreamSubscription<VolumeButtonDirection>? _volumeSub;
  StreamSubscription<void>? _homeWidgetSub;
  bool? _hasVibratorCache;
  bool? _hasAmplitudeCache;

  // Preferences
  ThemePreference themePreference = ThemePreference.light;
  AppLanguage appLanguage = AppLanguage.bn;
  NumeralStyle numeralStyle = NumeralStyle.bengali;
  CounterStyle counterStyle = CounterStyle.tasbih;
  TasbihSlideDir tasbihSlideDir = TasbihSlideDir.down;
  bool vibrationEnabled = true;
  bool perTapHaptic = false;
  bool keepScreenOn = false;
  bool volumeButtonCounting = false;
  bool volumeDownCounts = false;

  // Session / UI state
  bool hasStarted = false;
  bool showArabic = false;
  bool focusModeOpen = false;
  int currentTabIndex = 0; // 0 = Counter, 1 = Reports
  ReportRange reportRange = ReportRange.thisWeek;
  DateTime? _reportMonthAnchor;
  bool reportShowAllZikrs = false;
  bool _volumeRouteActive = true;
  bool _appForegroundActive = true;

  // Local profile (optional offline profile)
  LocalUserProfile? currentUser;
  final Map<String, LocalUserProfile> _registeredProfiles = {};

  // Zikrs & Combos & Alarms
  List<ZikrItem> customZikrs = [];
  List<String> zikrOrder = kBuiltinZikrs.map((z) => z.key).toList();
  Set<String> hiddenBuiltinKeys = {};
  List<String> favoriteZikrKeys = [];
  List<ZikrCombo> customCombos = [];
  List<ZikrAlarm> alarms = List<ZikrAlarm>.from(kDefaultZikrAlarms);

  // Active counting state
  String activeZikrKey = kBuiltinZikrs.first.key;
  String? activeComboKey;
  int comboStepIndex = 0;
  List<int> comboStepProgress = [];

  // Counts & Targets
  Map<String, int> roundCounts = {};
  Map<String, int> sessionTargetOverrides = {};
  Map<String, Map<String, int>> dailyLogs = {};

  // Ephemeral UI feedbacks
  UndoSnapshot? _undoSnapshot;
  String? toastMessage;
  bool toastHasUndo = false;
  int _toastRevision = 0;
  int _targetPulseRevision = 0;
  String? _completedComboTitle;
  int _completedComboRevision = 0;
  ActiveAlarmSnoozePrompt? activeSnoozePrompt;

  DateTime get now => _clock();
  bool get isEnglish => appLanguage == AppLanguage.en;
  AppStrings get tr => isEnglish ? AppStrings.en : AppStrings.bn;
  bool get useBengaliDigits => numeralStyle == NumeralStyle.bengali;
  bool get isDarkMode => themePreference != ThemePreference.light;
  bool get isOledMode => themePreference == ThemePreference.oled;
  bool get isGuest => currentUser == null;
  int get enabledAlarmCount => alarms.where((a) => a.enabled).length;
  bool get isVolumeCountingActive =>
      volumeButtonCounting &&
      hasStarted &&
      _volumeRouteActive &&
      _appForegroundActive &&
      (focusModeOpen || currentTabIndex == 0);
  int get toastRevision => _toastRevision;
  int get targetPulseRevision => _targetPulseRevision;
  String? get completedComboTitle => _completedComboTitle;
  int get completedComboRevision => _completedComboRevision;

  /// Initializes state from Hive local storage, reconciles Home Widget taps,
  /// and syncs alarms/volume hooks.
  Future<void> init() async {
    _store ??= await ZikrHiveStore.open();
    _loadFromStore();
    await reconcilePendingWidgetIncrements();
    await _syncWakelock();
    await _initAlarms();
    await _syncVolumeButtonConfig();
    await syncHomeWidget();
    notifyListeners();
  }

  void _initVolumeListener() {
    final listener = _volumeListener;
    if (listener == null) return;
    _volumeSub?.cancel();
    _volumeSub = listener.presses.listen(_handleVolumePress);
  }

  void _initHomeWidgetListener() {
    final bridge = _homeWidgetBridge;
    if (bridge == null) return;
    _homeWidgetSub?.cancel();
    _homeWidgetSub = bridge.widgetUpdates.listen((_) {
      unawaited(reconcilePendingWidgetIncrements());
    });
  }

  int get streakWithoutToday {
    var cursor =
        ZikrFormatters.dateOnly(now).subtract(const Duration(days: 1));
    var streak = 0;
    while (dayTotal(cursor) > 0) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  HomeWidgetSnapshot buildHomeWidgetSnapshot() {
    final combo = activeCombo;
    final activeTitle =
        combo != null ? tr.setPrefix(comboTitle(combo)) : zikrTitle(currentZikr);
    return HomeWidgetSnapshot(
      activeZikrKey: currentZikr.key,
      activeComboKey: activeComboKey,
      activeTitle: activeTitle,
      activeCount: currentCount,
      activeTarget: currentTarget,
      todayTotal: todayTotal,
      todayDateKey: ZikrFormatters.dateKey(now),
      streakDays: currentStreakDays,
      streakIfTodayZero: streakWithoutToday,
      isDarkMode: isDarkMode,
      isOledMode: isOledMode,
      useBengaliDigits: useBengaliDigits,
      isEnglish: isEnglish,
    );
  }

  Future<void> syncHomeWidget() async {
    final bridge = _homeWidgetBridge;
    if (bridge == null) return;
    await bridge.pushSnapshot(buildHomeWidgetSnapshot());
  }

  /// Pulls any queued `+1` counts tapped from Android/iOS Home Screen Widgets
  /// while the app was closed or backgrounded and persists them to Hive.
  Future<int> reconcilePendingWidgetIncrements() async {
    final bridge = _homeWidgetBridge;
    if (bridge == null) return 0;
    final events = await bridge.consumePendingIncrements();
    if (events.isEmpty) return 0;

    final todayStr = ZikrFormatters.dateKey(now);
    final touchedZikrs = <String>{};
    final touchedDates = <String>{};
    var totalAdded = 0;
    var touchedCombo = false;

    for (final ev in events) {
      if (ev.delta <= 0) continue;
      totalAdded += ev.delta;
      final parsedDate =
          ZikrFormatters.parseDateKey(ev.dateKey) ?? ZikrFormatters.dateOnly(now);
      final targetDateKey = ZikrFormatters.dateKey(parsedDate);

      final combo = ev.comboKey != null ? findCombo(ev.comboKey!) : null;
      if (combo != null &&
          activeComboKey == combo.key &&
          combo.steps.isNotEmpty &&
          targetDateKey == todayStr) {
        _alignComboProgress(combo);
        var remaining = ev.delta;
        while (remaining > 0) {
          final step = combo.steps[comboStepIndex];
          final stepDone = comboStepProgress[comboStepIndex];
          final isLast = comboStepIndex >= combo.steps.length - 1;
          if (!isLast) {
            final need = math.max(0, step.target - stepDone);
            if (need == 0) {
              comboStepIndex++;
              continue;
            }
            final take = math.min(remaining, need);
            comboStepProgress[comboStepIndex] = stepDone + take;
            roundCounts[step.zikrKey] = (roundCounts[step.zikrKey] ?? 0) + take;
            _incrementDailyLog(parsedDate, step.zikrKey, take);
            touchedZikrs.add(step.zikrKey);
            touchedDates.add(targetDateKey);
            remaining -= take;
            if (comboStepProgress[comboStepIndex] >= step.target) {
              comboStepIndex++;
            }
          } else {
            comboStepProgress[comboStepIndex] = stepDone + remaining;
            roundCounts[step.zikrKey] =
                (roundCounts[step.zikrKey] ?? 0) + remaining;
            _incrementDailyLog(parsedDate, step.zikrKey, remaining);
            touchedZikrs.add(step.zikrKey);
            touchedDates.add(targetDateKey);
            remaining = 0;
          }
        }
        touchedCombo = true;
      } else {
        final targetKey =
            allZikrsMap.containsKey(ev.zikrKey) ? ev.zikrKey : activeZikrKey;
        roundCounts[targetKey] = (roundCounts[targetKey] ?? 0) + ev.delta;
        _incrementDailyLog(parsedDate, targetKey, ev.delta);
        touchedZikrs.add(targetKey);
        touchedDates.add(targetDateKey);
      }
    }

    if (totalAdded <= 0) return 0;

    final store = _store;
    if (store != null) {
      await Future.wait([
        for (final key in touchedZikrs)
          store.saveRoundCount(key, roundCounts[key] ?? 0),
        for (final dk in touchedDates) store.saveDailyLog(dk, dailyLogs[dk]),
        if (touchedCombo)
          store.saveComboProgress(
            stepIndex: comboStepIndex,
            stepProgress: comboStepProgress,
          ),
      ]);
    }
    notifyListeners();
    await syncHomeWidget();
    return totalAdded;
  }

  void _handleVolumePress(VolumeButtonDirection dir) {
    if (!isVolumeCountingActive) return;
    if (dir == VolumeButtonDirection.down && !volumeDownCounts) return;
    unawaited(applyDelta(1));
  }

  Future<void> _syncVolumeButtonConfig() async {
    final listener = _volumeListener;
    if (listener == null) return;
    await listener.updateConfig(
      active: isVolumeCountingActive,
      countOnVolumeDown: volumeDownCounts,
    );
  }

  Future<void> _initAlarms() async {
    final scheduler = _alarmScheduler;
    if (scheduler == null) return;
    try {
      await scheduler.init();
      await _alarmSub?.cancel();
      _alarmSub = scheduler.responses.listen((event) {
        unawaited(handleAlarmResponse(event));
      });
      await _syncAlarmsToPlatform();
      final launchPayload = await scheduler.getLaunchPayload();
      if (launchPayload != null && launchPayload.isNotEmpty) {
        await handleAlarmResponse(
          ZikrAlarmResponseEvent(payload: launchPayload),
        );
      }
    } catch (_) {
      // Fail gracefully on unsupported hosts/platforms
    }
  }

  @override
  void dispose() {
    _alarmSub?.cancel();
    _volumeSub?.cancel();
    _homeWidgetSub?.cancel();
    _volumeListener?.dispose();
    _homeWidgetBridge?.dispose();
    super.dispose();
  }

  void _loadFromStore() {
    final store = _store;
    if (store == null) {
      _ensureIntegrity();
      return;
    }

    final state = store.loadState();
    hasStarted = state.hasStarted;
    themePreference = state.themePreference;
    appLanguage = state.appLanguage;
    numeralStyle = state.numeralStyle;
    counterStyle = state.counterStyle;
    tasbihSlideDir = state.tasbihSlideDir;
    vibrationEnabled = state.vibrationEnabled;
    perTapHaptic = state.perTapHaptic;
    keepScreenOn = state.keepScreenOn;
    volumeButtonCounting = state.volumeButtonCounting;
    volumeDownCounts = state.volumeDownCounts;
    currentUser = state.currentUser;

    _registeredProfiles
      ..clear()
      ..addAll(state.registeredProfiles);

    customZikrs = List<ZikrItem>.from(state.customZikrs);
    if (state.zikrOrder.isNotEmpty) {
      zikrOrder = List<String>.from(state.zikrOrder);
    }
    hiddenBuiltinKeys = Set<String>.from(state.hiddenBuiltinKeys);
    favoriteZikrKeys = List<String>.from(state.favoriteZikrKeys);
    customCombos = List<ZikrCombo>.from(state.customCombos);
    alarms = state.hasStoredAlarms
        ? List<ZikrAlarm>.from(state.alarms)
        : List<ZikrAlarm>.from(kDefaultZikrAlarms);

    activeZikrKey = state.activeZikrKey ?? kBuiltinZikrs.first.key;
    activeComboKey = state.activeComboKey;
    comboStepIndex = state.comboStepIndex;
    comboStepProgress = List<int>.from(state.comboStepProgress);

    roundCounts = Map<String, int>.from(state.roundCounts);
    sessionTargetOverrides = Map<String, int>.from(state.sessionTargetOverrides);
    dailyLogs = {
      for (final entry in state.dailyLogs.entries)
        entry.key: Map<String, int>.from(entry.value),
    };

    _ensureIntegrity();
  }

  void _ensureIntegrity() {
    final allKeys = allZikrsMap.keys.toSet();
    final seen = <String>{};
    final cleanedOrder = <String>[];
    for (final key in zikrOrder) {
      if (allKeys.contains(key) && seen.add(key)) {
        cleanedOrder.add(key);
      }
    }
    for (final key in allKeys) {
      if (seen.add(key)) {
        cleanedOrder.add(key);
      }
    }
    zikrOrder = cleanedOrder;
    hiddenBuiltinKeys.removeWhere((k) => !isBuiltinKey(k));

    final visible = activeZikrs;
    if (visible.isEmpty) {
      hiddenBuiltinKeys.clear();
    }

    final seenFavs = <String>{};
    favoriteZikrKeys = [
      for (final key in favoriteZikrKeys)
        if (allKeys.contains(key) &&
            !hiddenBuiltinKeys.contains(key) &&
            seenFavs.add(key))
          key,
    ];

    if (!allKeys.contains(activeZikrKey) ||
        hiddenBuiltinKeys.contains(activeZikrKey)) {
      activeZikrKey = activeZikrs.first.key;
    }

    if (activeComboKey != null) {
      final combo = findCombo(activeComboKey!);
      if (combo == null || combo.steps.isEmpty) {
        activeComboKey = null;
        comboStepIndex = 0;
        comboStepProgress = [];
      } else {
        _alignComboProgress(combo);
      }
    }

    // Ensure every alarm points to an existing Zikr or Combo.
    final fallbackZikrKey = activeZikrs.first.key;
    alarms = [
      for (final alarm in alarms)
        if (alarm.targetType == 'combo')
          (findCombo(alarm.targetKey) != null
              ? alarm
              : alarm.copyWith(targetType: 'zikr', targetKey: fallbackZikrKey))
        else
          (allKeys.contains(alarm.targetKey)
              ? alarm
              : alarm.copyWith(targetType: 'zikr', targetKey: fallbackZikrKey)),
    ];
  }

  void _alignComboProgress(ZikrCombo combo) {
    if (comboStepProgress.length != combo.steps.length) {
      comboStepProgress = List<int>.generate(
        combo.steps.length,
        (i) => i < comboStepProgress.length ? comboStepProgress[i] : 0,
      );
    }
    comboStepIndex = comboStepIndex.clamp(0, combo.steps.length - 1);
  }

  Future<void> _saveSettings() async {
    final store = _store;
    if (store == null) return;
    await store.saveSettings(
      hasStarted: hasStarted,
      themePreference: themePreference,
      appLanguage: appLanguage,
      numeralStyle: numeralStyle,
      counterStyle: counterStyle,
      tasbihSlideDir: tasbihSlideDir,
      vibrationEnabled: vibrationEnabled,
      perTapHaptic: perTapHaptic,
      keepScreenOn: keepScreenOn,
      volumeButtonCounting: volumeButtonCounting,
      volumeDownCounts: volumeDownCounts,
      currentUser: currentUser,
      customZikrs: customZikrs,
      zikrOrder: zikrOrder,
      hiddenBuiltinKeys: hiddenBuiltinKeys,
      favoriteZikrKeys: favoriteZikrKeys,
      customCombos: customCombos,
      activeZikrKey: activeZikrKey,
      activeComboKey: activeComboKey,
      comboStepIndex: comboStepIndex,
      comboStepProgress: comboStepProgress,
      alarms: alarms,
    );
  }

  Future<void> _persistProfile(String email, LocalUserProfile profile) async {
    await _store?.saveProfile(email, profile);
  }

  Future<void> _syncWakelock() async {
    if (!_enablePlatformPlugins || kIsWeb) return;
    try {
      if (keepScreenOn) {
        await WakelockPlus.enable();
      } else {
        await WakelockPlus.disable();
      }
    } catch (_) {
      // Ignore on unsupported desktop/test hosts
    }
  }

  // ---------------------------------------------------------------------------
  // Lookup helpers
  // ---------------------------------------------------------------------------

  bool isBuiltinKey(String key) => kBuiltinZikrs.any((z) => z.key == key);

  String zikrTitle(ZikrItem item) {
    if (isEnglish && item.isBuiltin) {
      return kBuiltinZikrEn[item.key]?.title ?? item.titleBn;
    }
    return item.titleBn;
  }

  String zikrMeaning(ZikrItem item) {
    if (isEnglish && item.isBuiltin) {
      return kBuiltinZikrEn[item.key]?.meaning ?? item.meaningBn;
    }
    return item.meaningBn;
  }

  String zikrVirtue(ZikrItem item) {
    if (isEnglish && item.isBuiltin) {
      return kBuiltinZikrEn[item.key]?.virtue ?? item.virtueBn;
    }
    return item.virtueBn;
  }

  String comboTitle(ZikrCombo combo) {
    if (isEnglish && combo.key == 'fatemi') {
      return kFatemiComboTitleEn;
    }
    return combo.titleBn;
  }

  String alarmTitle(ZikrAlarm alarm) {
    if (isEnglish && alarm.isPreset) {
      return kPresetAlarmTitleEn[alarm.id] ?? alarm.titleBn;
    }
    return alarm.titleBn;
  }

  Map<String, ZikrItem> get allZikrsMap {
    final map = <String, ZikrItem>{};
    for (final item in kBuiltinZikrs) {
      map[item.key] = item;
    }
    for (final item in customZikrs) {
      map[item.key] = item;
    }
    return map;
  }

  /// Active visible Zikrs in user's arranged order.
  List<ZikrItem> get activeZikrs {
    final map = allZikrsMap;
    return [
      for (final key in zikrOrder)
        if (map.containsKey(key) && !hiddenBuiltinKeys.contains(key)) map[key]!,
    ];
  }

  /// Hidden built-in Zikrs so user can restore them anytime.
  List<ZikrItem> get hiddenBuiltinZikrs => [
        for (final z in kBuiltinZikrs)
          if (hiddenBuiltinKeys.contains(z.key)) z,
      ];

  /// All available Zikrs including hidden built-ins (for reports breakdown).
  List<ZikrItem> get allZikrsOrdered {
    final map = allZikrsMap;
    return [
      for (final key in zikrOrder)
        if (map.containsKey(key)) map[key]!,
    ];
  }

  bool isFavoriteZikr(String key) => favoriteZikrKeys.contains(key);

  bool get isCurrentZikrFavorite =>
      !isComboMode && isFavoriteZikr(activeZikrKey);

  /// Pinned Favourite Zikrs in user's pin order (newest pinned first).
  List<ZikrItem> get favoriteZikrs {
    final map = allZikrsMap;
    return [
      for (final key in favoriteZikrKeys)
        if (map.containsKey(key) && !hiddenBuiltinKeys.contains(key)) map[key]!,
    ];
  }

  Future<void> toggleFavoriteZikr(String key) async {
    if (!allZikrsMap.containsKey(key) || hiddenBuiltinKeys.contains(key)) {
      return;
    }
    if (favoriteZikrKeys.contains(key)) {
      favoriteZikrKeys.remove(key);
      showToast(
        isEnglish ? 'Removed from Favourites' : 'Favourite থেকে সরানো হয়েছে',
      );
    } else {
      favoriteZikrKeys.insert(0, key);
      showToast(
        isEnglish ? 'Pinned as Favourite' : 'Favourite হিসেবে পিন করা হয়েছে',
      );
    }
    await _saveSettings();
  }

  List<ZikrCombo> get allCombos => [kDefaultFatemiCombo, ...customCombos];

  ZikrCombo? findCombo(String key) {
    for (final combo in allCombos) {
      if (combo.key == key) return combo;
    }
    return null;
  }

  ZikrCombo? get activeCombo =>
      activeComboKey == null ? null : findCombo(activeComboKey!);

  bool get isComboMode => activeCombo != null;

  ZikrItem getZikrByKey(String key) =>
      allZikrsMap[key] ?? kBuiltinZikrs.first;

  ZikrItem get currentZikr {
    final combo = activeCombo;
    if (combo != null && combo.steps.isNotEmpty) {
      final idx = comboStepIndex.clamp(0, combo.steps.length - 1);
      return getZikrByKey(combo.steps[idx].zikrKey);
    }
    return getZikrByKey(activeZikrKey);
  }

  int getTargetForZikr(String key) {
    return sessionTargetOverrides[key] ?? getZikrByKey(key).defaultTarget;
  }

  int get currentTarget {
    final combo = activeCombo;
    if (combo != null && combo.steps.isNotEmpty) {
      final idx = comboStepIndex.clamp(0, combo.steps.length - 1);
      return combo.steps[idx].target;
    }
    return getTargetForZikr(activeZikrKey);
  }

  int get currentCount {
    final combo = activeCombo;
    if (combo != null && comboStepProgress.isNotEmpty) {
      final idx = comboStepIndex.clamp(0, comboStepProgress.length - 1);
      return comboStepProgress[idx];
    }
    return roundCounts[activeZikrKey] ?? 0;
  }

  int get comboCompletedCount =>
      comboStepProgress.fold(0, (sum, value) => sum + value);

  int get comboTotalTarget => activeCombo?.totalTarget ?? 0;

  bool get isComboCompleted {
    final combo = activeCombo;
    if (combo == null || combo.steps.isEmpty) return false;
    for (var i = 0; i < combo.steps.length; i++) {
      final done = i < comboStepProgress.length ? comboStepProgress[i] : 0;
      if (done < combo.steps[i].target) return false;
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Formatting convenience
  // ---------------------------------------------------------------------------

  String fmtInt(int value) => ZikrFormatters.formatInt(value, useBengaliDigits);

  String fmtAvg(double value) =>
      ZikrFormatters.formatAverage(value, useBengaliDigits);

  String fmtDigits(String text) =>
      ZikrFormatters.localizeDigits(text, useBengaliDigits);

  // ---------------------------------------------------------------------------
  // Statistics & Reports
  // ---------------------------------------------------------------------------

  int dayTotal(DateTime date) {
    final key = ZikrFormatters.dateKey(date);
    final entries = dailyLogs[key];
    if (entries == null) return 0;
    return entries.values.fold(0, (sum, count) => sum + count);
  }

  int get todayTotal => dayTotal(now);

  int get thisWeekTotal {
    var sum = 0;
    for (final d in ZikrFormatters.weekDates(now)) {
      sum += dayTotal(d);
    }
    return sum;
  }

  int get lastWeekTotal {
    final lastWeekAnchor = now.subtract(const Duration(days: 7));
    var sum = 0;
    for (final d in ZikrFormatters.weekDates(lastWeekAnchor)) {
      sum += dayTotal(d);
    }
    return sum;
  }

  int get allTimeTotal {
    var sum = 0;
    for (final dayMap in dailyLogs.values) {
      for (final count in dayMap.values) {
        sum += count;
      }
    }
    return sum;
  }

  int rangeTotal(ReportRange range) {
    switch (range) {
      case ReportRange.today:
        return todayTotal;
      case ReportRange.thisWeek:
        return thisWeekTotal;
      case ReportRange.lastWeek:
        return lastWeekTotal;
      case ReportRange.thisMonth:
        return monthTotal(effectiveReportMonth);
      case ReportRange.allTime:
        return allTimeTotal;
    }
  }

  double rangeDailyAverage(ReportRange range) {
    switch (range) {
      case ReportRange.today:
        return todayTotal.toDouble();
      case ReportRange.thisWeek:
        return thisWeekTotal / 7.0;
      case ReportRange.lastWeek:
        return lastWeekTotal / 7.0;
      case ReportRange.thisMonth:
        return monthDailyAverage(effectiveReportMonth);
      case ReportRange.allTime:
        final activeDays = dailyLogs.values
            .where((m) => m.values.fold(0, (a, b) => a + b) > 0)
            .length;
        return allTimeTotal / math.max(1, activeDays);
    }
  }

  DateTime get effectiveReportMonth {
    final currentMonth = DateTime(now.year, now.month, 1);
    final raw = _reportMonthAnchor;
    if (raw == null) return currentMonth;
    final normalized = DateTime(raw.year, raw.month, 1);
    if (normalized.isAfter(currentMonth)) return currentMonth;
    if (normalized.isBefore(DateTime(2020, 1, 1))) {
      return DateTime(2020, 1, 1);
    }
    return normalized;
  }

  bool get isViewingCurrentReportMonth {
    final m = effectiveReportMonth;
    return m.year == now.year && m.month == now.month;
  }

  bool get canGoToNextReportMonth => !isViewingCurrentReportMonth;

  bool get canGoToPrevReportMonth =>
      effectiveReportMonth.isAfter(DateTime(2020, 1, 1));

  void shiftReportMonth(int deltaMonths) {
    final currentMonth = DateTime(now.year, now.month, 1);
    final earliest = DateTime(2020, 1, 1);
    final m = effectiveReportMonth;
    var next = DateTime(m.year, m.month + deltaMonths, 1);
    if (next.isAfter(currentMonth)) next = currentMonth;
    if (next.isBefore(earliest)) next = earliest;
    if (next.year == m.year && next.month == m.month) return;
    _reportMonthAnchor = next;
    notifyListeners();
  }

  void resetReportMonthToCurrent() {
    _reportMonthAnchor = DateTime(now.year, now.month, 1);
    notifyListeners();
  }

  int monthTotal(DateTime monthAnchor) {
    var sum = 0;
    for (final d in ZikrFormatters.monthDates(monthAnchor)) {
      sum += dayTotal(d);
    }
    return sum;
  }

  int monthActiveDaysCount(DateTime monthAnchor) {
    var count = 0;
    for (final d in ZikrFormatters.monthDates(monthAnchor)) {
      if (dayTotal(d) > 0) count++;
    }
    return count;
  }

  int monthElapsedDays(DateTime monthAnchor) {
    final normalized = DateTime(monthAnchor.year, monthAnchor.month, 1);
    final currentMonth = DateTime(now.year, now.month, 1);
    if (normalized.year == currentMonth.year &&
        normalized.month == currentMonth.month) {
      return math.max(1, now.day);
    }
    if (normalized.isAfter(currentMonth)) return 1;
    return math.max(
      1,
      ZikrFormatters.daysInMonth(normalized.year, normalized.month),
    );
  }

  double monthDailyAverage(DateTime monthAnchor) {
    return monthTotal(monthAnchor) / monthElapsedDays(monthAnchor);
  }

  ({DateTime? date, int count}) monthBestDay(DateTime monthAnchor) {
    DateTime? bestDate;
    var bestCount = 0;
    for (final d in ZikrFormatters.monthDates(monthAnchor)) {
      final total = dayTotal(d);
      if (total > bestCount) {
        bestCount = total;
        bestDate = d;
      }
    }
    return (date: bestDate, count: bestCount);
  }

  List<MapEntry<DateTime, int>> monthCalendarDays(DateTime monthAnchor) {
    return [
      for (final d in ZikrFormatters.monthDates(monthAnchor))
        MapEntry(d, dayTotal(d)),
    ];
  }

  int get currentStreakDays {
    final today = ZikrFormatters.dateOnly(now);
    var cursor = dayTotal(today) > 0
        ? today
        : today.subtract(const Duration(days: 1));
    var streak = 0;
    while (dayTotal(cursor) > 0) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int get bestDayTotal {
    var best = 0;
    for (final dayMap in dailyLogs.values) {
      final total = dayMap.values.fold(0, (sum, c) => sum + c);
      if (total > best) best = total;
    }
    return best;
  }

  DateTime get chartWeekAnchor => reportRange == ReportRange.lastWeek
      ? now.subtract(const Duration(days: 7))
      : now;

  List<MapEntry<DateTime, int>> get chartWeekBars {
    return [
      for (final day in ZikrFormatters.weekDates(chartWeekAnchor))
        MapEntry(day, dayTotal(day)),
    ];
  }

  /// Returns 4 Saturday–Friday week totals leading up to [now] for the `সব সময়` trend chart.
  List<({DateTime weekStart, int total})> get recentFourWeekBars {
    final currentStart = ZikrFormatters.weekStartSaturday(now);
    return List.generate(4, (i) {
      final start = currentStart.subtract(Duration(days: (3 - i) * 7));
      var sum = 0;
      for (final d in ZikrFormatters.weekDates(start)) {
        sum += dayTotal(d);
      }
      return (weekStart: start, total: sum);
    });
  }

  List<ZikrBreakdownEntry> breakdownForRange(
    ReportRange range, {
    required bool includeAll,
  }) {
    final countsByKey = <String, int>{};

    void accumulateDay(DateTime date) {
      final entries = dailyLogs[ZikrFormatters.dateKey(date)];
      if (entries == null) return;
      for (final entry in entries.entries) {
        countsByKey[entry.key] = (countsByKey[entry.key] ?? 0) + entry.value;
      }
    }

    switch (range) {
      case ReportRange.today:
        accumulateDay(now);
        break;
      case ReportRange.thisWeek:
        for (final d in ZikrFormatters.weekDates(now)) {
          accumulateDay(d);
        }
        break;
      case ReportRange.lastWeek:
        for (final d
            in ZikrFormatters.weekDates(now.subtract(const Duration(days: 7)))) {
          accumulateDay(d);
        }
        break;
      case ReportRange.thisMonth:
        for (final d in ZikrFormatters.monthDates(effectiveReportMonth)) {
          accumulateDay(d);
        }
        break;
      case ReportRange.allTime:
        for (final dayMap in dailyLogs.values) {
          for (final entry in dayMap.entries) {
            countsByKey[entry.key] = (countsByKey[entry.key] ?? 0) + entry.value;
          }
        }
        break;
    }

    final result = <ZikrBreakdownEntry>[];
    final seen = <String>{};

    for (final z in allZikrsOrdered) {
      seen.add(z.key);
      final count = countsByKey[z.key] ?? 0;
      if (count > 0 || (includeAll && !hiddenBuiltinKeys.contains(z.key))) {
        result.add(ZikrBreakdownEntry(zikr: z, count: count));
      }
    }

    // Include historical logs for deleted custom zikrs if they have counts.
    for (final entry in countsByKey.entries) {
      if (!seen.contains(entry.key) && entry.value > 0) {
        result.add(
          ZikrBreakdownEntry(
            zikr: ZikrItem(
              key: entry.key,
              titleBn: entry.key,
              arabic: '',
              meaningBn: '',
              virtueBn: '',
              defaultTarget: 100,
              isBuiltin: false,
            ),
            count: entry.value,
          ),
        );
      }
    }

    result.sort((a, b) => b.count.compareTo(a.count));
    return result;
  }

  /// Returns logged dates (with count > 0) within [range], newest first.
  List<DateTime> loggedDatesForRange(ReportRange range) {
    final dates = <DateTime>[];
    switch (range) {
      case ReportRange.today:
        final today = ZikrFormatters.dateOnly(now);
        if (dayTotal(today) > 0) dates.add(today);
      case ReportRange.thisWeek:
        for (final d in ZikrFormatters.weekDates(now).reversed) {
          if (dayTotal(d) > 0) dates.add(d);
        }
      case ReportRange.lastWeek:
        for (final d in ZikrFormatters.weekDates(
          now.subtract(const Duration(days: 7)),
        ).reversed) {
          if (dayTotal(d) > 0) dates.add(d);
        }
      case ReportRange.thisMonth:
        for (final d in ZikrFormatters.monthDates(effectiveReportMonth).reversed) {
          if (dayTotal(d) > 0) dates.add(d);
        }
      case ReportRange.allTime:
        for (final entry in dailyLogs.entries) {
          final total = entry.value.values.fold(0, (a, b) => a + b);
          if (total <= 0) continue;
          final parsed = ZikrFormatters.parseDateKey(entry.key);
          if (parsed != null) dates.add(parsed);
        }
        dates.sort((a, b) => b.compareTo(a));
    }
    return dates;
  }

  /// Returns per-Zikr breakdown for a specific [date], sorted by count descending.
  List<ZikrBreakdownEntry> breakdownForDate(DateTime date) {
    final entries = dailyLogs[ZikrFormatters.dateKey(date)];
    if (entries == null || entries.isEmpty) return const [];

    final map = allZikrsMap;
    final result = <ZikrBreakdownEntry>[];
    for (final entry in entries.entries) {
      if (entry.value <= 0) continue;
      final zikr = map[entry.key] ??
          ZikrItem(
            key: entry.key,
            titleBn: entry.key,
            arabic: '',
            meaningBn: '',
            virtueBn: '',
            defaultTarget: 100,
            isBuiltin: false,
          );
      result.add(ZikrBreakdownEntry(zikr: zikr, count: entry.value));
    }
    result.sort((a, b) => b.count.compareTo(a.count));
    return result;
  }

  // ---------------------------------------------------------------------------
  // Toast & Undo helpers
  // ---------------------------------------------------------------------------

  UndoSnapshot _captureSnapshot(String message) {
    final copiedLogs = <String, Map<String, int>>{};
    for (final entry in dailyLogs.entries) {
      copiedLogs[entry.key] = Map<String, int>.from(entry.value);
    }
    return UndoSnapshot(
      message: message,
      dailyLogs: copiedLogs,
      roundCounts: Map<String, int>.from(roundCounts),
      activeZikrKey: activeZikrKey,
      activeComboKey: activeComboKey,
      comboStepIndex: comboStepIndex,
      comboStepProgress: List<int>.from(comboStepProgress),
    );
  }

  void showToast(String message, {bool withUndo = false}) {
    toastMessage = message;
    toastHasUndo = withUndo && _undoSnapshot != null;
    _toastRevision++;
    notifyListeners();
  }

  void dismissToast() {
    if (toastMessage == null) return;
    toastMessage = null;
    toastHasUndo = false;
    notifyListeners();
  }

  Future<void> undoLastAction() async {
    final snap = _undoSnapshot;
    if (snap == null) return;
    _undoSnapshot = null;
    dailyLogs = snap.dailyLogs;
    roundCounts = snap.roundCounts;
    activeZikrKey = snap.activeZikrKey;
    activeComboKey = snap.activeComboKey;
    comboStepIndex = snap.comboStepIndex;
    comboStepProgress = snap.comboStepProgress;
    toastMessage = null;
    toastHasUndo = false;
    final store = _store;
    if (store != null) {
      await store.replaceCounts(
        roundCounts: roundCounts,
        dailyLogs: dailyLogs,
      );
      await _saveSettings();
    }
    await syncHomeWidget();
    notifyListeners();
  }

  void _triggerTargetFeedback({bool isComboCompletion = false}) {
    _targetPulseRevision++;
    if (vibrationEnabled) {
      unawaited(
        _triggerVibration(
          isComboCompletion
              ? ZikrVibrationKind.comboComplete
              : ZikrVibrationKind.targetComplete,
        ),
      );
    }
  }

  void _triggerTapHapticIfEnabled() {
    if (vibrationEnabled && perTapHaptic) {
      unawaited(_triggerVibration(ZikrVibrationKind.tapHaptic));
    }
  }

  Future<void> _triggerVibration(ZikrVibrationKind kind) async {
    final hook = _onVibrate;
    if (hook != null) {
      await hook(kind);
      return;
    }
    if (!_enablePlatformPlugins || kIsWeb) return;

    try {
      final hasVibrator = _hasVibratorCache ??= await Vibration.hasVibrator();
      if (hasVibrator) {
        switch (kind) {
          case ZikrVibrationKind.tapHaptic:
            if (defaultTargetPlatform == TargetPlatform.iOS) {
              await HapticFeedback.selectionClick();
              return;
            }
            final hasAmp = _hasAmplitudeCache ??=
                await Vibration.hasAmplitudeControl();
            if (hasAmp) {
              await Vibration.vibrate(duration: 16, amplitude: 55);
            } else {
              await Vibration.vibrate(duration: 12);
            }
          case ZikrVibrationKind.toggleFeedback:
            await Vibration.vibrate(duration: 45);
          case ZikrVibrationKind.targetComplete:
            await Vibration.vibrate(duration: 140);
          case ZikrVibrationKind.comboComplete:
            await Vibration.vibrate(pattern: const [0, 120, 90, 180]);
        }
        return;
      }
    } catch (_) {
      // Fall back to system haptics if platform plugin fails or is unsupported.
    }

    switch (kind) {
      case ZikrVibrationKind.tapHaptic:
      case ZikrVibrationKind.toggleFeedback:
        await HapticFeedback.selectionClick();
      case ZikrVibrationKind.targetComplete:
        await HapticFeedback.mediumImpact();
      case ZikrVibrationKind.comboComplete:
        await HapticFeedback.heavyImpact();
    }
  }

  void _incrementDailyLog(DateTime date, String zikrKey, int delta) {
    final key = ZikrFormatters.dateKey(date);
    final dayMap = dailyLogs.putIfAbsent(key, () => {});
    final updated = (dayMap[zikrKey] ?? 0) + delta;
    if (updated <= 0) {
      dayMap.remove(zikrKey);
      if (dayMap.isEmpty) dailyLogs.remove(key);
    } else {
      dayMap[zikrKey] = updated;
    }
  }

  // ---------------------------------------------------------------------------
  // Counting Actions
  // ---------------------------------------------------------------------------

  /// Applies [delta] (+1, -1, +10, +33, or bulk) to active Zikr/Combo.
  Future<bool> applyDelta(
    int delta, {
    bool showFeedbackToast = false,
  }) async {
    if (delta == 0) return false;

    final combo = activeCombo;
    if (combo != null && combo.steps.isNotEmpty) {
      return _applyComboDelta(combo, delta, showFeedbackToast: showFeedbackToast);
    }

    final currentRound = roundCounts[activeZikrKey] ?? 0;
    if (delta < 0 && currentRound <= 0) {
      return false;
    }

    final effectiveDelta =
        delta < 0 ? -math.min(-delta, currentRound) : delta;
    if (effectiveDelta == 0) return false;

    UndoSnapshot? snap;
    if (showFeedbackToast) {
      final msg = effectiveDelta > 0
          ? (isEnglish
              ? '+${fmtInt(effectiveDelta)} added'
              : '+${fmtInt(effectiveDelta)} যোগ হয়েছে')
          : (isEnglish
              ? '${fmtInt(-effectiveDelta)} removed'
              : '${fmtInt(-effectiveDelta)} কমানো হয়েছে');
      snap = _captureSnapshot(msg);
    }

    final newRound = currentRound + effectiveDelta;
    final today = now;
    final todayKey = ZikrFormatters.dateKey(today);
    roundCounts[activeZikrKey] = newRound;
    _incrementDailyLog(today, activeZikrKey, effectiveDelta);
    showArabic = false;

    final target = currentTarget;
    final hitTarget = effectiveDelta > 0 &&
        target > 0 &&
        (newRound ~/ target) > (currentRound ~/ target);
    if (hitTarget) {
      _triggerTargetFeedback();
    } else if (effectiveDelta > 0) {
      _triggerTapHapticIfEnabled();
    }

    if (snap != null) {
      _undoSnapshot = snap;
      showToast(snap.message, withUndo: true);
    } else {
      notifyListeners();
    }

    final store = _store;
    if (store != null) {
      await Future.wait([
        store.saveRoundCount(activeZikrKey, newRound),
        store.saveDailyLog(todayKey, dailyLogs[todayKey]),
      ]);
    }
    await syncHomeWidget();
    return true;
  }

  Future<bool> _applyComboDelta(
    ZikrCombo combo,
    int delta, {
    required bool showFeedbackToast,
  }) async {
    _alignComboProgress(combo);
    final today = now;
    final todayKey = ZikrFormatters.dateKey(today);

    if (delta < 0) {
      // Decrement current step if > 0; if at 0, step back to previous step with progress.
      var idx = comboStepIndex;
      while (idx > 0 && comboStepProgress[idx] <= 0) {
        idx--;
      }
      if (comboStepProgress[idx] <= 0) return false;

      final take = math.min(-delta, comboStepProgress[idx]);
      final snap = showFeedbackToast
          ? _captureSnapshot(
              isEnglish
                  ? '${fmtInt(take)} removed'
                  : '${fmtInt(take)} কমানো হয়েছে',
            )
          : null;

      comboStepIndex = idx;
      comboStepProgress[idx] -= take;
      final stepKey = combo.steps[idx].zikrKey;
      final updatedRound = math.max(0, (roundCounts[stepKey] ?? 0) - take);
      roundCounts[stepKey] = updatedRound;
      _incrementDailyLog(today, stepKey, -take);
      showArabic = false;

      if (snap != null) {
        _undoSnapshot = snap;
        showToast(snap.message, withUndo: true);
      } else {
        notifyListeners();
      }
      final store = _store;
      if (store != null) {
        await Future.wait([
          store.saveRoundCount(stepKey, updatedRound),
          store.saveDailyLog(todayKey, dailyLogs[todayKey]),
          store.saveComboProgress(
            stepIndex: comboStepIndex,
            stepProgress: comboStepProgress,
          ),
        ]);
      }
      await syncHomeWidget();
      return true;
    }

    // Forward counting with auto-advance and spillover across steps.
    final snap = showFeedbackToast
        ? _captureSnapshot(
            isEnglish
                ? '+${fmtInt(delta)} added'
                : '+${fmtInt(delta)} যোগ হয়েছে',
          )
        : null;

    final wasAlreadyCompleted = isComboCompleted;
    var remaining = delta;
    var hitTarget = false;
    final touchedZikrKeys = <String>{};

    while (remaining > 0) {
      final step = combo.steps[comboStepIndex];
      final stepDone = comboStepProgress[comboStepIndex];
      final isLast = comboStepIndex >= combo.steps.length - 1;

      if (!isLast) {
        final need = math.max(0, step.target - stepDone);
        if (need == 0) {
          comboStepIndex++;
          continue;
        }
        final take = math.min(remaining, need);
        comboStepProgress[comboStepIndex] = stepDone + take;
        roundCounts[step.zikrKey] = (roundCounts[step.zikrKey] ?? 0) + take;
        _incrementDailyLog(today, step.zikrKey, take);
        touchedZikrKeys.add(step.zikrKey);
        remaining -= take;

        if (comboStepProgress[comboStepIndex] >= step.target) {
          hitTarget = true;
          comboStepIndex++;
        }
      } else {
        final newDone = stepDone + remaining;
        comboStepProgress[comboStepIndex] = newDone;
        roundCounts[step.zikrKey] = (roundCounts[step.zikrKey] ?? 0) + remaining;
        _incrementDailyLog(today, step.zikrKey, remaining);
        touchedZikrKeys.add(step.zikrKey);
        if (step.target > 0 &&
            (newDone ~/ step.target) > (stepDone ~/ step.target)) {
          hitTarget = true;
        }
        remaining = 0;
      }
    }

    showArabic = false;

    final justCompletedCombo = !wasAlreadyCompleted && isComboCompleted;
    if (hitTarget || justCompletedCombo) {
      _triggerTargetFeedback(isComboCompletion: justCompletedCombo);
    } else {
      _triggerTapHapticIfEnabled();
    }
    if (justCompletedCombo) {
      _completedComboTitle = comboTitle(combo);
      _completedComboRevision++;
    }

    if (snap != null) {
      _undoSnapshot = snap;
      showToast(snap.message, withUndo: true);
    } else {
      notifyListeners();
    }

    final store = _store;
    if (store != null) {
      await Future.wait([
        for (final key in touchedZikrKeys)
          store.saveRoundCount(key, roundCounts[key] ?? 0),
        store.saveDailyLog(todayKey, dailyLogs[todayKey]),
        store.saveComboProgress(
          stepIndex: comboStepIndex,
          stepProgress: comboStepProgress,
        ),
      ]);
    }
    await syncHomeWidget();
    return true;
  }

  /// Resets only the current round counter to 0 (keeps daily/weekly/total intact).
  Future<void> resetCurrentRound() async {
    if (isComboMode) {
      await resetComboProgress();
      return;
    }
    final current = roundCounts[activeZikrKey] ?? 0;
    if (current == 0) {
      showToast(isEnglish ? 'Round is already 0' : 'রাউন্ড আগে থেকেই ০ আছে');
      return;
    }
    final msg = isEnglish ? 'Round reset to 0' : 'রাউন্ড জিরো করা হয়েছে';
    _undoSnapshot = _captureSnapshot(msg);
    roundCounts[activeZikrKey] = 0;
    showToast(msg, withUndo: true);
    await _store?.saveRoundCount(activeZikrKey, 0);
    await syncHomeWidget();
  }

  Future<void> resetComboProgress() async {
    final combo = activeCombo;
    if (combo == null) return;
    final msg = isEnglish ? 'Zikr set restarted' : 'সেট আবার শুরু করা হয়েছে';
    _undoSnapshot = _captureSnapshot(msg);
    comboStepIndex = 0;
    comboStepProgress = List<int>.filled(combo.steps.length, 0);
    showArabic = false;
    showToast(msg, withUndo: true);
    await _store?.saveComboProgress(
      stepIndex: comboStepIndex,
      stepProgress: comboStepProgress,
    );
    await syncHomeWidget();
  }

  /// Adds an entry for a past date (from Reports -> `+ আগের দিন`).
  Future<bool> addPastDayEntry({
    required DateTime date,
    required String zikrKey,
    required int count,
  }) async {
    final today = ZikrFormatters.dateOnly(now);
    final chosen = ZikrFormatters.dateOnly(date);
    if (chosen.isAfter(today)) {
      showToast(
        isEnglish
            ? 'Cannot add logs to a future date'
            : 'ভবিষ্যতের তারিখে হিসাব যোগ করা যাবে না',
      );
      return false;
    }
    if (count <= 0) return false;

    final chosenKey = ZikrFormatters.dateKey(chosen);
    final msg = isEnglish
        ? '+${fmtInt(count)} added'
        : '+${fmtInt(count)} যোগ হয়েছে';
    _undoSnapshot = _captureSnapshot(msg);
    _incrementDailyLog(chosen, zikrKey, count);
    showToast(msg, withUndo: true);
    await _store?.saveDailyLog(chosenKey, dailyLogs[chosenKey]);
    await syncHomeWidget();
    return true;
  }

  /// Sets (edits) or removes (`count <= 0`) a specific Zikr count for [date].
  Future<bool> setDayEntry({
    required DateTime date,
    required String zikrKey,
    required int count,
  }) async {
    final today = ZikrFormatters.dateOnly(now);
    final chosen = ZikrFormatters.dateOnly(date);
    if (chosen.isAfter(today)) {
      showToast(
        isEnglish
            ? 'Cannot edit logs for a future date'
            : 'ভবিষ্যতের তারিখে হিসাব পরিবর্তন করা যাবে না',
      );
      return false;
    }

    final chosenKey = ZikrFormatters.dateKey(chosen);
    final clamped = count <= 0 ? 0 : count.clamp(1, 1000000);
    final existing = dailyLogs[chosenKey]?[zikrKey] ?? 0;
    if (existing == clamped) return true;

    final msg = clamped == 0
        ? (isEnglish ? 'Entry removed' : 'জিকিরের হিসাব মুছে ফেলা হয়েছে')
        : (isEnglish ? 'Count updated' : 'হিসাব আপডেট হয়েছে');
    _undoSnapshot = _captureSnapshot(msg);

    if (clamped == 0) {
      final dayMap = dailyLogs[chosenKey];
      if (dayMap != null) {
        dayMap.remove(zikrKey);
        if (dayMap.isEmpty) dailyLogs.remove(chosenKey);
      }
    } else {
      final dayMap = dailyLogs.putIfAbsent(chosenKey, () => {});
      dayMap[zikrKey] = clamped;
    }

    showToast(msg, withUndo: true);
    await _store?.saveDailyLog(chosenKey, dailyLogs[chosenKey]);
    await syncHomeWidget();
    return true;
  }

  /// Deletes a single Zikr entry on [date].
  Future<bool> deleteDayEntry({
    required DateTime date,
    required String zikrKey,
  }) {
    return setDayEntry(date: date, zikrKey: zikrKey, count: 0);
  }

  /// Deletes all logged Zikr counts for [date].
  Future<bool> deleteDayLogs(DateTime date) async {
    final chosen = ZikrFormatters.dateOnly(date);
    final chosenKey = ZikrFormatters.dateKey(chosen);
    final existing = dailyLogs[chosenKey];
    if (existing == null || existing.isEmpty) return false;

    final label = ZikrFormatters.formatDayMonth(chosen, useBengaliDigits);
    final msg = isEnglish
        ? 'Deleted logs for $label'
        : '$label তারিখের হিসাব মুছে ফেলা হয়েছে';
    _undoSnapshot = _captureSnapshot(msg);
    dailyLogs.remove(chosenKey);
    showToast(msg, withUndo: true);
    await _store?.saveDailyLog(chosenKey, null);
    await syncHomeWidget();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Selection & UI Toggles
  // ---------------------------------------------------------------------------

  Future<void> selectZikr(String zikrKey) async {
    if (!allZikrsMap.containsKey(zikrKey)) return;
    activeComboKey = null;
    activeZikrKey = zikrKey;
    comboStepIndex = 0;
    comboStepProgress = [];
    showArabic = false;
    notifyListeners();
    await _saveSettings();
    await syncHomeWidget();
  }

  Future<void> selectCombo(String comboKey) async {
    final combo = findCombo(comboKey);
    if (combo == null || combo.steps.isEmpty) return;
    activeComboKey = combo.key;
    comboStepIndex = 0;
    comboStepProgress = List<int>.filled(combo.steps.length, 0);
    showArabic = false;
    notifyListeners();
    await _saveSettings();
    await syncHomeWidget();
  }

  Future<void> selectComboStep(int index) async {
    final combo = activeCombo;
    if (combo == null || index < 0 || index >= combo.steps.length) return;
    comboStepIndex = index;
    showArabic = false;
    notifyListeners();
    await _saveSettings();
    await syncHomeWidget();
  }

  void toggleShowArabic() {
    showArabic = !showArabic;
    notifyListeners();
  }

  Future<void> setSessionTarget(String zikrKey, int target) async {
    final clamped = target.clamp(1, 1000000);
    sessionTargetOverrides[zikrKey] = clamped;
    notifyListeners();
    await _store?.saveTargetOverride(zikrKey, clamped);
    await syncHomeWidget();
  }

  void setTabIndex(int index) {
    if (index < 0 || index > 1) return;
    currentTabIndex = index;
    unawaited(_syncVolumeButtonConfig());
    notifyListeners();
  }

  void setFocusMode(bool open) {
    focusModeOpen = open;
    unawaited(_syncVolumeButtonConfig());
    notifyListeners();
  }

  void setVolumeRouteActive(bool active) {
    if (_volumeRouteActive == active) return;
    _volumeRouteActive = active;
    unawaited(_syncVolumeButtonConfig());
  }

  void setAppForegroundActive(bool active) {
    if (_appForegroundActive == active) return;
    _appForegroundActive = active;
    unawaited(_syncVolumeButtonConfig());
  }

  void setReportRange(ReportRange range) {
    reportRange = range;
    notifyListeners();
  }

  void toggleReportShowAll() {
    reportShowAllZikrs = !reportShowAllZikrs;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // CSV Export & Shareable Summary Card Helpers
  // ---------------------------------------------------------------------------

  String reportPeriodTitle(ReportRange range) {
    switch (range) {
      case ReportRange.today:
        final dm = ZikrFormatters.formatDayMonth(now, useBengaliDigits);
        return isEnglish ? 'Today ($dm)' : 'আজকে ($dm)';
      case ReportRange.thisWeek:
        final wr = ZikrFormatters.formatWeekRange(now, useBengaliDigits);
        return isEnglish ? 'This Week ($wr)' : 'এই সপ্তাহ ($wr)';
      case ReportRange.lastWeek:
        final wr = ZikrFormatters.formatWeekRange(
          now.subtract(const Duration(days: 7)),
          useBengaliDigits,
        );
        return isEnglish ? 'Last Week ($wr)' : 'গত সপ্তাহ ($wr)';
      case ReportRange.thisMonth:
        return ZikrFormatters.formatMonthYear(
          effectiveReportMonth,
          useBengaliDigits,
          english: isEnglish,
        );
      case ReportRange.allTime:
        return isEnglish ? 'All Time' : 'সব সময়';
    }
  }

  ({int days, int entries, int total}) csvExportStats({
    required ReportRange range,
  }) {
    final dates = loggedDatesForRange(range);
    var entries = 0;
    var total = 0;
    for (final d in dates) {
      final rows = breakdownForDate(d);
      entries += rows.length;
      for (final r in rows) {
        total += r.count;
      }
    }
    return (days: dates.length, entries: entries, total: total);
  }

  /// Builds an RFC-4180 CSV string for [range] sorted chronologically (`Date,Weekday,Zikr,Count`).
  String buildCsvExport({required ReportRange range}) {
    final buffer = StringBuffer('Date,Weekday,Zikr,Count\n');
    final chronologicalDates = loggedDatesForRange(range).reversed.toList();
    for (final date in chronologicalDates) {
      final dateStr = ZikrFormatters.dateKey(date);
      final weekday = ZikrFormatters.escapeCsvField(
        ZikrFormatters.weekdayShort(date.weekday, english: isEnglish),
      );
      for (final entry in breakdownForDate(date)) {
        final title = ZikrFormatters.escapeCsvField(zikrTitle(entry.zikr));
        buffer.writeln('$dateStr,$weekday,$title,${entry.count}');
      }
    }
    return buffer.toString().trimRight();
  }

  Uint8List _encodeCsvBytesWithBom(String csvContent) {
    final utf8Bytes = utf8.encode(csvContent);
    return Uint8List.fromList(<int>[0xEF, 0xBB, 0xBF, ...utf8Bytes]);
  }

  String _csvFilename(ReportRange range) {
    if (range == ReportRange.thisMonth) {
      final m = effectiveReportMonth;
      final ym = '${m.year}-${m.month.toString().padLeft(2, '0')}';
      return 'zikr_report_$ym.csv';
    }
    if (range == ReportRange.allTime) {
      return 'zikr_report_all_${ZikrFormatters.dateKey(now)}.csv';
    }
    return 'zikr_report_${range.name}_${ZikrFormatters.dateKey(now)}.csv';
  }

  Future<ReportExportResult> shareCsvExport({required ReportRange range}) async {
    final csv = buildCsvExport(range: range);
    final filename = _csvFilename(range);
    final result = await _reportExporter.shareFile(
      filename: filename,
      mimeType: 'text/csv',
      bytes: _encodeCsvBytesWithBom(csv),
      subject: isEnglish
          ? 'Zikr CSV Report — ${reportPeriodTitle(range)}'
          : 'Zikr CSV রিপোর্ট — ${reportPeriodTitle(range)}',
      text: isEnglish
          ? 'Zikr Analytics & Reports (${reportPeriodTitle(range)})'
          : 'Zikr হিসাব ও রিপোর্ট (${reportPeriodTitle(range)})',
    );
    if (!result.success) {
      showToast(
        result.message ??
            (isEnglish ? 'Unable to share CSV' : 'CSV শেয়ার করা যায়নি'),
      );
    } else if (!result.sharedViaSheet && result.savedPath != null) {
      showToast(isEnglish ? 'CSV file saved' : 'CSV ফাইল সেভ হয়েছে');
    }
    return result;
  }

  Future<ReportExportResult> saveCsvExport({required ReportRange range}) async {
    final csv = buildCsvExport(range: range);
    final filename = _csvFilename(range);
    final result = await _reportExporter.saveFile(
      filename: filename,
      mimeType: 'text/csv',
      bytes: _encodeCsvBytesWithBom(csv),
    );
    if (result.success) {
      showToast(
        isEnglish
            ? 'CSV saved: $filename'
            : 'CSV সেভ হয়েছে: $filename',
      );
    } else {
      showToast(
        result.message ??
            (isEnglish ? 'Unable to save CSV' : 'CSV সেভ করা যায়নি'),
      );
    }
    return result;
  }

  String buildSummaryShareText(ReportRange range) {
    final period = reportPeriodTitle(range);
    final total = rangeTotal(range);
    final avg = rangeDailyAverage(range);
    final breakdown =
        breakdownForRange(range, includeAll: false).take(3).toList();
    final buffer = StringBuffer();
    if (isEnglish) {
      buffer
        ..writeln('Zikr Summary — $period')
        ..writeln('Total Zikr: ${fmtInt(total)}')
        ..writeln('Daily Avg: ${fmtAvg(avg)}')
        ..writeln('Streak: ${fmtInt(currentStreakDays)} days');
    } else {
      buffer
        ..writeln('জিকির সামারি — $period')
        ..writeln('মোট জিকির: ${fmtInt(total)} বার')
        ..writeln('দৈনিক গড়: ${fmtAvg(avg)} বার')
        ..writeln('টানা স্ট্রিক: ${fmtInt(currentStreakDays)} দিন');
    }

    if (range == ReportRange.thisMonth) {
      final activeDays = monthActiveDaysCount(effectiveReportMonth);
      final daysCount = ZikrFormatters.daysInMonth(
        effectiveReportMonth.year,
        effectiveReportMonth.month,
      );
      final best = monthBestDay(effectiveReportMonth);
      buffer.writeln(
        isEnglish
            ? 'Active days in month: ${fmtInt(activeDays)}/${fmtInt(daysCount)}'
            : 'মাসে সক্রিয় দিন: ${fmtInt(activeDays)}/${fmtInt(daysCount)} দিন',
      );
      if (best.count > 0) {
        buffer.writeln(
          isEnglish
              ? 'Best day in month: ${fmtInt(best.count)}'
              : 'মাসের সেরা দিন: ${fmtInt(best.count)} বার',
        );
      }
    } else {
      buffer.writeln(
        isEnglish
            ? 'Best day: ${fmtInt(bestDayTotal)}'
            : 'সেরা দিন: ${fmtInt(bestDayTotal)} বার',
      );
    }

    if (breakdown.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln(isEnglish ? 'Top Zikrs:' : 'শীর্ষ জিকির:');
      for (var i = 0; i < breakdown.length; i++) {
        final name = zikrTitle(breakdown[i].zikr);
        buffer.writeln(
          isEnglish
              ? '${fmtInt(i + 1)}. $name — ${fmtInt(breakdown[i].count)}'
              : '${fmtInt(i + 1)}. $name — ${fmtInt(breakdown[i].count)} বার',
        );
      }
    }
    return buffer.toString().trimRight();
  }

  Future<ReportExportResult> shareSummaryCardImage({
    required Uint8List pngBytes,
    required ReportRange range,
  }) async {
    final period = reportPeriodTitle(range);
    final filename = range == ReportRange.thisMonth
        ? 'zikr_summary_${effectiveReportMonth.year}-${effectiveReportMonth.month.toString().padLeft(2, '0')}.png'
        : 'zikr_summary_${ZikrFormatters.dateKey(now)}.png';
    final result = await _reportExporter.shareFile(
      filename: filename,
      mimeType: 'image/png',
      bytes: pngBytes,
      subject:
          isEnglish ? 'Zikr Summary — $period' : 'জিকির সামারি — $period',
      text: buildSummaryShareText(range),
    );
    if (!result.success) {
      showToast(
        result.message ??
            (isEnglish ? 'Unable to share card' : 'কার্ড শেয়ার করা যায়নি'),
      );
    } else if (!result.sharedViaSheet && result.savedPath != null) {
      showToast(
        isEnglish ? 'Summary card saved' : 'সামারি কার্ড সেভ হয়েছে',
      );
    }
    return result;
  }

  Future<ReportExportResult> saveSummaryCardImage({
    required Uint8List pngBytes,
    required ReportRange range,
  }) async {
    final filename = range == ReportRange.thisMonth
        ? 'zikr_summary_${effectiveReportMonth.year}-${effectiveReportMonth.month.toString().padLeft(2, '0')}.png'
        : 'zikr_summary_${ZikrFormatters.dateKey(now)}.png';
    final result = await _reportExporter.saveFile(
      filename: filename,
      mimeType: 'image/png',
      bytes: pngBytes,
    );
    if (result.success) {
      showToast(
        isEnglish
            ? 'Summary card saved: $filename'
            : 'সামারি কার্ড সেভ হয়েছে: $filename',
      );
    } else {
      showToast(
        result.message ??
            (isEnglish
                ? 'Unable to save summary card'
                : 'সামারি কার্ড সেভ করা যায়নি'),
      );
    }
    return result;
  }

  Future<bool> shareSummaryText(ReportRange range) async {
    final text = buildSummaryShareText(range);
    final shared = await _reportExporter.shareText(
      text: text,
      subject: isEnglish
          ? 'Zikr Summary — ${reportPeriodTitle(range)}'
          : 'জিকির সামারি — ${reportPeriodTitle(range)}',
    );
    if (!shared) {
      await Clipboard.setData(ClipboardData(text: text));
      showToast(
        isEnglish ? 'Summary text copied' : 'সামারি টেক্সট কপি করা হয়েছে',
      );
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Settings Toggles
  // ---------------------------------------------------------------------------

  Future<void> toggleTheme() async {
    switch (themePreference) {
      case ThemePreference.light:
        themePreference = ThemePreference.dark;
      case ThemePreference.dark:
        themePreference = ThemePreference.oled;
      case ThemePreference.oled:
        themePreference = ThemePreference.light;
    }
    notifyListeners();
    await _saveSettings();
    await syncHomeWidget();
  }

  Future<void> setTheme(ThemePreference pref) async {
    if (themePreference == pref) return;
    themePreference = pref;
    notifyListeners();
    await _saveSettings();
    await syncHomeWidget();
  }

  Future<void> setLanguage(AppLanguage lang) async {
    if (appLanguage == lang) return;
    appLanguage = lang;
    numeralStyle =
        lang == AppLanguage.en ? NumeralStyle.latin : NumeralStyle.bengali;
    notifyListeners();
    await _saveSettings();
    await _syncAlarmsToPlatform();
    await syncHomeWidget();
  }

  Future<void> setNumeralStyle(NumeralStyle style) async {
    if (numeralStyle == style) return;
    numeralStyle = style;
    notifyListeners();
    await _saveSettings();
    await _syncAlarmsToPlatform();
    await syncHomeWidget();
  }

  Future<void> setCounterStyle(CounterStyle style) async {
    if (counterStyle == style) return;
    counterStyle = style;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setTasbihSlideDir(TasbihSlideDir dir) async {
    if (tasbihSlideDir == dir) return;
    tasbihSlideDir = dir;
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    if (vibrationEnabled == enabled) return;
    vibrationEnabled = enabled;
    notifyListeners();
    if (enabled) {
      unawaited(_triggerVibration(ZikrVibrationKind.toggleFeedback));
    }
    await _saveSettings();
  }

  Future<void> toggleVibration() async {
    await setVibrationEnabled(!vibrationEnabled);
  }

  Future<void> setPerTapHaptic(bool enabled) async {
    if (perTapHaptic == enabled && (!enabled || vibrationEnabled)) return;
    perTapHaptic = enabled;
    if (enabled && !vibrationEnabled) {
      vibrationEnabled = true;
    }
    notifyListeners();
    if (enabled) {
      unawaited(_triggerVibration(ZikrVibrationKind.tapHaptic));
    }
    await _saveSettings();
  }

  Future<void> togglePerTapHaptic() async {
    await setPerTapHaptic(!perTapHaptic);
  }

  Future<void> setKeepScreenOn(bool enabled) async {
    if (keepScreenOn == enabled) return;
    keepScreenOn = enabled;
    await _syncWakelock();
    notifyListeners();
    await _saveSettings();
  }

  Future<void> setVolumeButtonCounting(bool enabled) async {
    if (volumeButtonCounting == enabled) return;
    volumeButtonCounting = enabled;
    notifyListeners();
    await _syncVolumeButtonConfig();
    await _saveSettings();
    showToast(
      enabled
          ? (isEnglish
              ? 'Volume button counting enabled'
              : 'ভলিউম বাটনে গণনা চালু হয়েছে')
          : (isEnglish
              ? 'Volume button counting disabled'
              : 'ভলিউম বাটনে গণনা বন্ধ হয়েছে'),
    );
  }

  Future<void> toggleVolumeButtonCounting() async {
    await setVolumeButtonCounting(!volumeButtonCounting);
  }

  Future<void> setVolumeDownCounts(bool enabled) async {
    if (volumeDownCounts == enabled) return;
    volumeDownCounts = enabled;
    notifyListeners();
    await _syncVolumeButtonConfig();
    await _saveSettings();
  }

  // ---------------------------------------------------------------------------
  // Custom Zikrs, Zikr List Reordering & Hiding
  // ---------------------------------------------------------------------------

  Future<void> addCustomZikr({
    required String titleBn,
    String arabic = '',
    String meaningBn = '',
    String virtueBn = '',
    int defaultTarget = 100,
  }) async {
    final key = 'c_${now.microsecondsSinceEpoch}';
    final item = ZikrItem(
      key: key,
      titleBn: titleBn.trim(),
      arabic: arabic.trim(),
      meaningBn: meaningBn.trim(),
      virtueBn: virtueBn.trim(),
      defaultTarget: defaultTarget.clamp(1, 1000000),
      isBuiltin: false,
    );
    customZikrs.add(item);
    zikrOrder.insert(0, key);
    showToast(
      isEnglish ? 'Custom Zikr added' : 'নতুন কাস্টম জিকির যুক্ত হয়েছে',
    );
    await _saveSettings();
    await syncHomeWidget();
  }

  Future<void> updateCustomZikr({
    required String key,
    required String titleBn,
    String arabic = '',
    String meaningBn = '',
    String virtueBn = '',
    int defaultTarget = 100,
  }) async {
    final index = customZikrs.indexWhere((z) => z.key == key);
    if (index == -1) return;
    customZikrs[index] = customZikrs[index].copyWith(
      titleBn: titleBn.trim(),
      arabic: arabic.trim(),
      meaningBn: meaningBn.trim(),
      virtueBn: virtueBn.trim(),
      defaultTarget: defaultTarget.clamp(1, 1000000),
    );
    showToast(
      isEnglish ? 'Custom Zikr updated' : 'কাস্টম জিকির আপডেট হয়েছে',
    );
    await _saveSettings();
    await _syncAlarmsToPlatform();
    await syncHomeWidget();
  }

  /// Returns custom combos impacted if custom Zikr [zikrKey] is deleted,
  /// grouped into combos that keep >= 2 steps ([modified]) vs combos deleted ([removed]).
  ({List<ZikrCombo> modified, List<ZikrCombo> removed})
      impactedCombosForCustomZikr(String zikrKey) {
    final modified = <ZikrCombo>[];
    final removed = <ZikrCombo>[];
    for (final combo in customCombos) {
      if (!combo.steps.any((s) => s.zikrKey == zikrKey)) continue;
      final remainingCount =
          combo.steps.where((s) => s.zikrKey != zikrKey).length;
      if (remainingCount < 2) {
        removed.add(combo);
      } else {
        modified.add(combo);
      }
    }
    return (modified: modified, removed: removed);
  }

  Future<void> deleteCustomZikr(String key) async {
    customZikrs.removeWhere((z) => z.key == key);
    zikrOrder.remove(key);
    sessionTargetOverrides.remove(key);
    roundCounts.remove(key);
    for (var i = 0; i < customCombos.length; i++) {
      final filtered =
          customCombos[i].steps.where((s) => s.zikrKey != key).toList();
      customCombos[i] = customCombos[i].copyWith(steps: filtered);
    }
    customCombos.removeWhere((c) => c.steps.length < 2);
    _ensureIntegrity();
    notifyListeners();
    final store = _store;
    if (store != null) {
      await Future.wait([
        store.deleteTargetOverride(key),
        store.saveRoundCount(key, 0),
        _saveSettings(),
      ]);
    }
    await _syncAlarmsToPlatform();
  }

  Future<void> reorderActiveZikrs(int oldIndex, int newIndex) async {
    final visible = activeZikrs;
    if (oldIndex < 0 ||
        oldIndex >= visible.length ||
        newIndex < 0 ||
        newIndex > visible.length) {
      return;
    }
    if (newIndex > oldIndex) newIndex--;
    if (oldIndex == newIndex) return;

    final moved = visible.removeAt(oldIndex);
    visible.insert(newIndex, moved);

    // Rebuild zikrOrder keeping hidden keys at end.
    zikrOrder = [
      ...visible.map((z) => z.key),
      ...hiddenBuiltinKeys,
    ];
    notifyListeners();
    await _saveSettings();
  }

  Future<void> hideBuiltinZikr(String key) async {
    if (!isBuiltinKey(key)) return;
    if (activeZikrs.length <= 1) {
      showToast(
        isEnglish
            ? 'At least 1 Zikr must remain visible'
            : 'কমপক্ষে ১টি জিকির তালিকায় রাখতে হবে',
      );
      return;
    }
    hiddenBuiltinKeys.add(key);
    _ensureIntegrity();
    notifyListeners();
    await _saveSettings();
  }

  Future<void> restoreBuiltinZikr(String key) async {
    hiddenBuiltinKeys.remove(key);
    if (!zikrOrder.contains(key)) {
      zikrOrder.add(key);
    }
    _ensureIntegrity();
    notifyListeners();
    await _saveSettings();
  }

  // ---------------------------------------------------------------------------
  // Custom Combos (Zikr Sets)
  // ---------------------------------------------------------------------------

  Future<void> addCustomCombo({
    required String titleBn,
    required List<ZikrComboStep> steps,
  }) async {
    final key = 'cb_${now.microsecondsSinceEpoch}';
    final combo = ZikrCombo(
      key: key,
      titleBn: titleBn.trim(),
      isBuiltin: false,
      steps: steps,
    );
    customCombos.add(combo);
    showToast(isEnglish ? 'Zikr set created' : 'নতুন জিকির সেট তৈরি হয়েছে');
    await _saveSettings();
  }

  Future<void> updateCustomCombo({
    required String key,
    required String titleBn,
    required List<ZikrComboStep> steps,
  }) async {
    final idx = customCombos.indexWhere((c) => c.key == key);
    if (idx == -1) return;
    customCombos[idx] = customCombos[idx].copyWith(
      titleBn: titleBn.trim(),
      steps: steps,
    );
    if (activeComboKey == key) {
      _alignComboProgress(customCombos[idx]);
    }
    showToast(isEnglish ? 'Zikr set updated' : 'জিকির সেট আপডেট হয়েছে');
    await _saveSettings();
    await _syncAlarmsToPlatform();
    await syncHomeWidget();
  }

  Future<void> deleteCustomCombo(String key) async {
    customCombos.removeWhere((c) => c.key == key);
    if (activeComboKey == key) {
      activeComboKey = null;
      comboStepIndex = 0;
      comboStepProgress = [];
    }
    _ensureIntegrity();
    notifyListeners();
    await _saveSettings();
    await _syncAlarmsToPlatform();
    await syncHomeWidget();
  }

  // ---------------------------------------------------------------------------
  // Zikr Schedule & Alarms
  // ---------------------------------------------------------------------------

  String alarmTargetTitle(ZikrAlarm alarm) {
    if (alarm.targetType == 'combo') {
      final combo = findCombo(alarm.targetKey);
      if (combo != null) return tr.setPrefix(comboTitle(combo));
    }
    return zikrTitle(getZikrByKey(alarm.targetKey));
  }

  Future<void> _syncAlarmsToPlatform() async {
    final scheduler = _alarmScheduler;
    if (scheduler == null) return;
    await scheduler.syncAlarms(
      alarms: alarms,
      targetTitleResolver: alarmTargetTitle,
      useBengaliDigits: useBengaliDigits,
      isEnglish: isEnglish,
      alarmTitleResolver: alarmTitle,
    );
  }

  Future<ZikrAlarmPermissionStatus> getAlarmPermissionStatus() async {
    final scheduler = _alarmScheduler;
    if (scheduler == null) {
      return const ZikrAlarmPermissionStatus(
        notificationsGranted: true,
        exactAlarmsGranted: true,
        isAndroid: false,
        isIos: false,
      );
    }
    return scheduler.getPermissionStatus();
  }

  Future<bool> requestAlarmPermissions() async {
    final scheduler = _alarmScheduler;
    if (scheduler == null) return true;
    return scheduler.requestPermissions();
  }

  Future<bool> requestExactAlarmsPermission() async {
    final scheduler = _alarmScheduler;
    if (scheduler == null) return true;
    final granted = await scheduler.requestExactAlarmsPermission();
    await _syncAlarmsToPlatform();
    return granted;
  }

  Future<bool> toggleAlarmEnabled(String alarmId, bool enabled) async {
    final idx = alarms.indexWhere((a) => a.id == alarmId);
    if (idx == -1) return false;

    if (enabled && _alarmScheduler != null) {
      final granted = await _alarmScheduler.requestPermissions();
      if (!granted) {
        showToast(
          isEnglish
              ? 'Allow notifications to enable Zikr alarm'
              : 'অ্যালার্ম চালু করতে নোটিফিকেশন অনুমতি দিন',
        );
        return false;
      }
    }

    alarms[idx] = alarms[idx].copyWith(enabled: enabled);
    notifyListeners();
    await _saveSettings();
    await _syncAlarmsToPlatform();
    showToast(
      enabled
          ? (isEnglish ? 'Zikr alarm enabled' : 'জিকির অ্যালার্ম চালু হয়েছে')
          : (isEnglish ? 'Zikr alarm disabled' : 'জিকির অ্যালার্ম বন্ধ হয়েছে'),
    );
    return true;
  }

  Future<bool> addAlarm(ZikrAlarm alarm) async {
    var item = alarm;
    if (item.enabled && _alarmScheduler != null) {
      final granted = await _alarmScheduler.requestPermissions();
      if (!granted) {
        item = item.copyWith(enabled: false);
        showToast(
          isEnglish
              ? 'Saved disabled because permission was not granted'
              : 'অনুমতি না থাকায় অ্যালার্ম বন্ধ অবস্থায় সেভ হয়েছে',
        );
      } else {
        showToast(
          isEnglish ? 'Zikr alarm saved' : 'নতুন জিকির অ্যালার্ম সেভ হয়েছে',
        );
      }
    } else {
      showToast(
        isEnglish ? 'Zikr alarm saved' : 'নতুন জিকির অ্যালার্ম সেভ হয়েছে',
      );
    }
    alarms = [...alarms, item];
    _ensureIntegrity();
    notifyListeners();
    await _saveSettings();
    await _syncAlarmsToPlatform();
    return true;
  }

  Future<bool> updateAlarm(ZikrAlarm updated) async {
    final idx = alarms.indexWhere((a) => a.id == updated.id);
    if (idx == -1) return false;

    var item = updated;
    if (item.enabled && _alarmScheduler != null) {
      final granted = await _alarmScheduler.requestPermissions();
      if (!granted) {
        item = item.copyWith(enabled: false);
        showToast(
          isEnglish
              ? 'Saved disabled (notification permission missing)'
              : 'নোটিফিকেশন অনুমতি না থাকায় অ্যালার্ম বন্ধ রাখা হয়েছে',
        );
      } else {
        showToast(
          isEnglish ? 'Zikr alarm updated' : 'জিকির অ্যালার্ম আপডেট হয়েছে',
        );
      }
    } else {
      showToast(
        isEnglish ? 'Zikr alarm updated' : 'জিকির অ্যালার্ম আপডেট হয়েছে',
      );
    }
    alarms[idx] = item;
    _ensureIntegrity();
    notifyListeners();
    await _saveSettings();
    await _syncAlarmsToPlatform();
    return true;
  }

  Future<void> deleteAlarm(String alarmId) async {
    alarms.removeWhere((a) => a.id == alarmId);
    notifyListeners();
    await _saveSettings();
    await _syncAlarmsToPlatform();
    showToast(
      isEnglish ? 'Zikr alarm deleted' : 'জিকির অ্যালার্ম মুছে ফেলা হয়েছে',
    );
  }

  Future<void> handleAlarmResponse(ZikrAlarmResponseEvent event) async {
    final map = LocalZikrAlarmScheduler.decodePayload(event.payload);
    if (map == null) return;

    final snoozeMinutes =
        ((map['snooze_minutes'] as num?)?.toInt() ?? 5).clamp(0, 60);

    if (event.actionId == LocalZikrAlarmScheduler.actionSnooze) {
      final minutes = snoozeMinutes > 0 ? snoozeMinutes : 5;
      await _alarmScheduler?.scheduleSnooze(
        payloadJson: event.payload,
        minutes: minutes,
        useBengaliDigits: useBengaliDigits,
        isEnglish: isEnglish,
      );
      activeSnoozePrompt = null;
      showToast(
        isEnglish
            ? 'Reminder snoozed for ${fmtInt(minutes)} min'
            : '${fmtInt(minutes)} মিনিট পর আবার জানানো হবে',
      );
      return;
    }

    final targetType = (map['target_type'] as String?) ?? 'zikr';
    final targetKey = (map['target_key'] as String?) ?? activeZikrKey;
    final alarmId = (map['alarm_id'] as String?) ?? '';
    final rawTitle = (map['title'] as String?) ?? 'Zikr Alarm';
    final matchedAlarm = alarms.where((a) => a.id == alarmId).firstOrNull;
    final title = matchedAlarm != null ? alarmTitle(matchedAlarm) : rawTitle;

    hasStarted = true;
    currentTabIndex = 0;
    focusModeOpen = false;
    unawaited(_syncVolumeButtonConfig());

    if (targetType == 'combo' && findCombo(targetKey) != null) {
      await selectCombo(targetKey);
    } else if (allZikrsMap.containsKey(targetKey)) {
      await selectZikr(targetKey);
    } else {
      await _saveSettings();
    }

    final resolvedTitle = activeCombo != null
        ? tr.setPrefix(comboTitle(activeCombo!))
        : zikrTitle(currentZikr);
    activeSnoozePrompt = snoozeMinutes > 0
        ? ActiveAlarmSnoozePrompt(
            title: title,
            targetTitle: resolvedTitle,
            payloadJson: event.payload,
            snoozeMinutes: snoozeMinutes,
          )
        : null;
    notifyListeners();
  }

  Future<void> snoozeActivePrompt([int? overrideMinutes]) async {
    final prompt = activeSnoozePrompt;
    if (prompt == null) return;
    final minutes = (overrideMinutes ?? prompt.snoozeMinutes).clamp(1, 60);
    await _alarmScheduler?.scheduleSnooze(
      payloadJson: prompt.payloadJson,
      minutes: minutes,
      useBengaliDigits: useBengaliDigits,
      isEnglish: isEnglish,
    );
    activeSnoozePrompt = null;
    showToast(
      isEnglish
          ? 'Reminder snoozed for ${fmtInt(minutes)} min'
          : '${fmtInt(minutes)} মিনিট পর আবার জানানো হবে',
    );
  }

  void dismissSnoozePrompt() {
    if (activeSnoozePrompt == null) return;
    activeSnoozePrompt = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Onboarding & Local Profile Auth
  // ---------------------------------------------------------------------------

  Future<void> continueAsGuest() async {
    hasStarted = true;
    currentUser = null;
    notifyListeners();
    await _syncVolumeButtonConfig();
    await _saveSettings();
  }

  Future<String?> registerLocalProfile({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) {
      return isEnglish ? 'Please enter your name' : 'আপনার নাম লিখুন';
    }
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return isEnglish ? 'Enter a valid email' : 'সঠিক ইমেইল লিখুন';
    }
    if (password.length < 8) {
      return isEnglish
          ? 'Password must be at least 8 characters'
          : 'পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে';
    }

    final profile = LocalUserProfile(
      name: cleanName,
      email: cleanEmail,
      password: password,
    );
    _registeredProfiles[cleanEmail] = profile;
    currentUser = profile;
    hasStarted = true;
    await _persistProfile(cleanEmail, profile);
    await _syncVolumeButtonConfig();
    await _saveSettings();
    showToast(isEnglish ? 'Welcome, $cleanName!' : 'স্বাগতম, $cleanName!');
    return null;
  }

  Future<String?> loginLocalProfile({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return isEnglish ? 'Enter a valid email' : 'সঠিক ইমেইল লিখুন';
    }
    if (password.isEmpty) {
      return isEnglish ? 'Enter your password' : 'পাসওয়ার্ড লিখুন';
    }

    final existing = _registeredProfiles[cleanEmail];
    if (existing == null) {
      return isEnglish
          ? 'No local account found for this email. Please sign up first.'
          : 'এই ইমেইলে কোনো লোকাল অ্যাকাউন্ট পাওয়া যায়নি। নতুন অ্যাকাউন্ট খুলুন।';
    }
    if (existing.password != password) {
      return isEnglish ? 'Incorrect password' : 'পাসওয়ার্ড সঠিক নয়';
    }
    currentUser = existing;
    hasStarted = true;
    await _syncVolumeButtonConfig();
    await _saveSettings();
    showToast(isEnglish ? 'Signed in' : 'লগইন সফল হয়েছে');
    return null;
  }

  Future<void> logoutToGuest() async {
    currentUser = null;
    notifyListeners();
    await _saveSettings();
    showToast(isEnglish ? 'Switched to Guest Mode' : 'গেস্ট মোডে ফিরে এসেছেন');
  }

  // ---------------------------------------------------------------------------
  // Resets
  // ---------------------------------------------------------------------------

  Future<void> resetCountsOnly() async {
    _undoSnapshot = null;
    dailyLogs.clear();
    roundCounts.clear();
    if (activeCombo != null) {
      comboStepIndex = 0;
      comboStepProgress = List<int>.filled(activeCombo!.steps.length, 0);
    }
    showToast(isEnglish ? 'All counts cleared' : 'সব কাউন্ট মুছে ফেলা হয়েছে');
    final store = _store;
    if (store != null) {
      await store.clearCounts();
      await _saveSettings();
    }
    await syncHomeWidget();
  }

  Future<void> resetAllData() async {
    _undoSnapshot = null;
    dailyLogs.clear();
    roundCounts.clear();
    sessionTargetOverrides.clear();
    customZikrs.clear();
    customCombos.clear();
    hiddenBuiltinKeys.clear();
    favoriteZikrKeys.clear();
    alarms = List<ZikrAlarm>.from(kDefaultZikrAlarms);
    activeSnoozePrompt = null;
    zikrOrder = kBuiltinZikrs.map((z) => z.key).toList();
    activeZikrKey = kBuiltinZikrs.first.key;
    activeComboKey = null;
    comboStepIndex = 0;
    comboStepProgress = [];
    _reportMonthAnchor = null;
    showArabic = false;
    showToast(isEnglish ? 'All data reset' : 'সব ডাটা রিসেট করা হয়েছে');
    final store = _store;
    if (store != null) {
      await store.clearCountsAndTargets();
      await _saveSettings();
    }
    await _alarmScheduler?.cancelAll();
    await syncHomeWidget();
  }
}
