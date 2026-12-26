import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/default_zikrs.dart';
import '../models/zikr_models.dart';
import '../utils/formatters.dart';

/// Holds all persisted Zikr counter state, preferences, reports, and actions.
class ZikrController extends ChangeNotifier {
  ZikrController({
    SharedPreferences? prefs,
    DateTime Function()? clock,
    bool enablePlatformPlugins = true,
  })  : _prefs = prefs,
        _clock = clock ?? DateTime.now,
        _enablePlatformPlugins = enablePlatformPlugins;

  static const String _stateStorageKey = 'zikr_app_state_v1';
  static const String _profilesStorageKey = 'zikr_local_profiles_v1';

  SharedPreferences? _prefs;
  final DateTime Function() _clock;
  final bool _enablePlatformPlugins;

  // Preferences
  ThemePreference themePreference = ThemePreference.light;
  NumeralStyle numeralStyle = NumeralStyle.bengali;
  CounterStyle counterStyle = CounterStyle.tasbih;
  TasbihSlideDir tasbihSlideDir = TasbihSlideDir.down;
  bool vibrationEnabled = true;
  bool keepScreenOn = false;

  // Session / UI state
  bool hasStarted = false;
  bool showArabic = false;
  bool focusModeOpen = false;
  int currentTabIndex = 0; // 0 = Counter, 1 = Reports
  ReportRange reportRange = ReportRange.thisWeek;
  bool reportShowAllZikrs = false;

  // Local profile (optional offline profile)
  LocalUserProfile? currentUser;
  final Map<String, LocalUserProfile> _registeredProfiles = {};

  // Zikrs & Combos
  List<ZikrItem> customZikrs = [];
  List<String> zikrOrder = kBuiltinZikrs.map((z) => z.key).toList();
  Set<String> hiddenBuiltinKeys = {};
  List<ZikrCombo> customCombos = [];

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

  DateTime get now => _clock();
  bool get useBengaliDigits => numeralStyle == NumeralStyle.bengali;
  bool get isDarkMode => themePreference == ThemePreference.dark;
  bool get isGuest => currentUser == null;
  int get toastRevision => _toastRevision;
  int get targetPulseRevision => _targetPulseRevision;
  String? get completedComboTitle => _completedComboTitle;
  int get completedComboRevision => _completedComboRevision;

  /// Initializes state from [SharedPreferences].
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    _loadFromPrefs();
    await _syncWakelock();
    notifyListeners();
  }

  void _loadFromPrefs() {
    final prefs = _prefs;
    if (prefs == null) return;

    final profilesRaw = prefs.getString(_profilesStorageKey);
    if (profilesRaw != null && profilesRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(profilesRaw) as Map<String, dynamic>;
        _registeredProfiles.clear();
        for (final entry in decoded.entries) {
          _registeredProfiles[entry.key] = LocalUserProfile.fromJson(
            Map<String, dynamic>.from(entry.value as Map),
          );
        }
      } catch (_) {}
    }

    final raw = prefs.getString(_stateStorageKey);
    if (raw == null || raw.isEmpty) {
      _ensureIntegrity();
      return;
    }

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      hasStarted = (map['has_started'] as bool?) ?? false;
      themePreference = (map['theme'] as String?) == 'dark'
          ? ThemePreference.dark
          : ThemePreference.light;
      numeralStyle = (map['numerals'] as String?) == 'latin'
          ? NumeralStyle.latin
          : NumeralStyle.bengali;
      counterStyle = (map['counter_style'] as String?) == 'circle'
          ? CounterStyle.circle
          : CounterStyle.tasbih;
      tasbihSlideDir = (map['tasbih_dir'] as String?) == 'up'
          ? TasbihSlideDir.up
          : TasbihSlideDir.down;
      vibrationEnabled = (map['vibration'] as bool?) ?? true;
      keepScreenOn = (map['keep_screen_on'] as bool?) ?? false;

      final userJson = map['current_user'];
      if (userJson is Map) {
        currentUser =
            LocalUserProfile.fromJson(Map<String, dynamic>.from(userJson));
      }

      customZikrs = ((map['custom_zikrs'] as List?) ?? [])
          .map((e) => ZikrItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      final loadedOrder = ((map['zikr_order'] as List?) ?? [])
          .map((e) => e.toString())
          .toList();
      if (loadedOrder.isNotEmpty) {
        zikrOrder = loadedOrder;
      }

      hiddenBuiltinKeys = ((map['hidden_builtin_keys'] as List?) ?? [])
          .map((e) => e.toString())
          .toSet();

      customCombos = ((map['custom_combos'] as List?) ?? [])
          .map((e) => ZikrCombo.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();

      activeZikrKey =
          (map['active_zikr_key'] as String?) ?? kBuiltinZikrs.first.key;
      activeComboKey = map['active_combo_key'] as String?;
      comboStepIndex = (map['combo_step_index'] as num?)?.toInt() ?? 0;
      comboStepProgress = ((map['combo_step_progress'] as List?) ?? [])
          .map((e) => (e as num).toInt())
          .toList();

      final roundsRaw = map['round_counts'];
      if (roundsRaw is Map) {
        roundCounts = roundsRaw.map(
          (k, v) => MapEntry(k.toString(), (v as num).toInt()),
        );
      }

      final overridesRaw = map['target_overrides'];
      if (overridesRaw is Map) {
        sessionTargetOverrides = overridesRaw.map(
          (k, v) => MapEntry(k.toString(), (v as num).toInt()),
        );
      }

      final logsRaw = map['daily_logs'];
      if (logsRaw is Map) {
        dailyLogs = {};
        for (final dateEntry in logsRaw.entries) {
          final inner = dateEntry.value;
          if (inner is Map) {
            dailyLogs[dateEntry.key.toString()] = inner.map(
              (k, v) => MapEntry(k.toString(), (v as num).toInt()),
            );
          }
        }
      }
    } catch (_) {
      // Fallback safely on malformed data
    }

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

  Future<void> _saveState() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final payload = {
      'has_started': hasStarted,
      'theme': themePreference == ThemePreference.dark ? 'dark' : 'light',
      'numerals': numeralStyle == NumeralStyle.latin ? 'latin' : 'bengali',
      'counter_style': counterStyle == CounterStyle.circle ? 'circle' : 'tasbih',
      'tasbih_dir': tasbihSlideDir == TasbihSlideDir.up ? 'up' : 'down',
      'vibration': vibrationEnabled,
      'keep_screen_on': keepScreenOn,
      'current_user': currentUser?.toJson(),
      'custom_zikrs': customZikrs.map((z) => z.toJson()).toList(),
      'zikr_order': zikrOrder,
      'hidden_builtin_keys': hiddenBuiltinKeys.toList(),
      'custom_combos': customCombos.map((c) => c.toJson()).toList(),
      'active_zikr_key': activeZikrKey,
      'active_combo_key': activeComboKey,
      'combo_step_index': comboStepIndex,
      'combo_step_progress': comboStepProgress,
      'round_counts': roundCounts,
      'target_overrides': sessionTargetOverrides,
      'daily_logs': dailyLogs,
    };
    await prefs.setString(_stateStorageKey, jsonEncode(payload));
  }

  Future<void> _saveProfiles() async {
    final prefs = _prefs;
    if (prefs == null) return;
    final encoded = _registeredProfiles.map(
      (k, v) => MapEntry(k, v.toJson()),
    );
    await prefs.setString(_profilesStorageKey, jsonEncode(encoded));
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
      case ReportRange.allTime:
        final activeDays = dailyLogs.values
            .where((m) => m.values.fold(0, (a, b) => a + b) > 0)
            .length;
        return allTimeTotal / math.max(1, activeDays);
    }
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
    await _saveState();
    notifyListeners();
  }

  void _triggerTargetFeedback() {
    _targetPulseRevision++;
    if (vibrationEnabled && _enablePlatformPlugins) {
      HapticFeedback.mediumImpact();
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
          ? '+${fmtInt(effectiveDelta)} যোগ হয়েছে'
          : '${fmtInt(-effectiveDelta)} কমানো হয়েছে';
      snap = _captureSnapshot(msg);
    }

    final newRound = currentRound + effectiveDelta;
    roundCounts[activeZikrKey] = newRound;
    _incrementDailyLog(now, activeZikrKey, effectiveDelta);
    showArabic = false;

    final target = currentTarget;
    if (effectiveDelta > 0 &&
        target > 0 &&
        (newRound ~/ target) > (currentRound ~/ target)) {
      _triggerTargetFeedback();
    }

    if (snap != null) {
      _undoSnapshot = snap;
      showToast(snap.message, withUndo: true);
    } else {
      notifyListeners();
    }

    await _saveState();
    return true;
  }

  Future<bool> _applyComboDelta(
    ZikrCombo combo,
    int delta, {
    required bool showFeedbackToast,
  }) async {
    _alignComboProgress(combo);

    if (delta < 0) {
      // Decrement current step if > 0; if at 0, step back to previous step with progress.
      var idx = comboStepIndex;
      while (idx > 0 && comboStepProgress[idx] <= 0) {
        idx--;
      }
      if (comboStepProgress[idx] <= 0) return false;

      final take = math.min(-delta, comboStepProgress[idx]);
      final snap = showFeedbackToast
          ? _captureSnapshot('${fmtInt(take)} কমানো হয়েছে')
          : null;

      comboStepIndex = idx;
      comboStepProgress[idx] -= take;
      final stepKey = combo.steps[idx].zikrKey;
      roundCounts[stepKey] = math.max(0, (roundCounts[stepKey] ?? 0) - take);
      _incrementDailyLog(now, stepKey, -take);
      showArabic = false;

      if (snap != null) {
        _undoSnapshot = snap;
        showToast(snap.message, withUndo: true);
      } else {
        notifyListeners();
      }
      await _saveState();
      return true;
    }

    // Forward counting with auto-advance and spillover across steps.
    final snap = showFeedbackToast
        ? _captureSnapshot('+${fmtInt(delta)} যোগ হয়েছে')
        : null;

    final wasAlreadyCompleted = isComboCompleted;
    var remaining = delta;
    var hitTarget = false;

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
        _incrementDailyLog(now, step.zikrKey, take);
        remaining -= take;

        if (comboStepProgress[comboStepIndex] >= step.target) {
          hitTarget = true;
          comboStepIndex++;
        }
      } else {
        comboStepProgress[comboStepIndex] = stepDone + remaining;
        roundCounts[step.zikrKey] = (roundCounts[step.zikrKey] ?? 0) + remaining;
        _incrementDailyLog(now, step.zikrKey, remaining);
        if (stepDone < step.target &&
            comboStepProgress[comboStepIndex] >= step.target) {
          hitTarget = true;
        }
        remaining = 0;
      }
    }

    showArabic = false;

    if (hitTarget) {
      _triggerTargetFeedback();
    }
    if (!wasAlreadyCompleted && isComboCompleted) {
      _completedComboTitle = combo.titleBn;
      _completedComboRevision++;
    }

    if (snap != null) {
      _undoSnapshot = snap;
      showToast(snap.message, withUndo: true);
    } else {
      notifyListeners();
    }

    await _saveState();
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
      showToast('রাউন্ড আগে থেকেই ০ আছে');
      return;
    }
    _undoSnapshot = _captureSnapshot('রাউন্ড জিরো করা হয়েছে');
    roundCounts[activeZikrKey] = 0;
    showToast('রাউন্ড জিরো করা হয়েছে', withUndo: true);
    await _saveState();
  }

  Future<void> resetComboProgress() async {
    final combo = activeCombo;
    if (combo == null) return;
    _undoSnapshot = _captureSnapshot('সেট আবার শুরু করা হয়েছে');
    comboStepIndex = 0;
    comboStepProgress = List<int>.filled(combo.steps.length, 0);
    showArabic = false;
    showToast('সেট আবার শুরু করা হয়েছে', withUndo: true);
    await _saveState();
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
      showToast('ভবিষ্যতের তারিখে হিসাব যোগ করা যাবে না');
      return false;
    }
    if (count <= 0) return false;

    final msg = '+${fmtInt(count)} যোগ হয়েছে';
    _undoSnapshot = _captureSnapshot(msg);
    _incrementDailyLog(chosen, zikrKey, count);
    showToast(msg, withUndo: true);
    await _saveState();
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
    await _saveState();
  }

  Future<void> selectCombo(String comboKey) async {
    final combo = findCombo(comboKey);
    if (combo == null || combo.steps.isEmpty) return;
    activeComboKey = combo.key;
    comboStepIndex = 0;
    comboStepProgress = List<int>.filled(combo.steps.length, 0);
    showArabic = false;
    notifyListeners();
    await _saveState();
  }

  Future<void> selectComboStep(int index) async {
    final combo = activeCombo;
    if (combo == null || index < 0 || index >= combo.steps.length) return;
    comboStepIndex = index;
    showArabic = false;
    notifyListeners();
    await _saveState();
  }

  void toggleShowArabic() {
    showArabic = !showArabic;
    notifyListeners();
  }

  Future<void> setSessionTarget(String zikrKey, int target) async {
    final clamped = target.clamp(1, 1000000);
    sessionTargetOverrides[zikrKey] = clamped;
    notifyListeners();
    await _saveState();
  }

  void setTabIndex(int index) {
    if (index < 0 || index > 1) return;
    currentTabIndex = index;
    notifyListeners();
  }

  void setFocusMode(bool open) {
    focusModeOpen = open;
    notifyListeners();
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
  // Settings Toggles
  // ---------------------------------------------------------------------------

  Future<void> toggleTheme() async {
    themePreference = themePreference == ThemePreference.light
        ? ThemePreference.dark
        : ThemePreference.light;
    notifyListeners();
    await _saveState();
  }

  Future<void> setTheme(ThemePreference pref) async {
    if (themePreference == pref) return;
    themePreference = pref;
    notifyListeners();
    await _saveState();
  }

  Future<void> setNumeralStyle(NumeralStyle style) async {
    if (numeralStyle == style) return;
    numeralStyle = style;
    notifyListeners();
    await _saveState();
  }

  Future<void> setCounterStyle(CounterStyle style) async {
    if (counterStyle == style) return;
    counterStyle = style;
    notifyListeners();
    await _saveState();
  }

  Future<void> setTasbihSlideDir(TasbihSlideDir dir) async {
    if (tasbihSlideDir == dir) return;
    tasbihSlideDir = dir;
    notifyListeners();
    await _saveState();
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    if (vibrationEnabled == enabled) return;
    vibrationEnabled = enabled;
    notifyListeners();
    await _saveState();
  }

  Future<void> toggleVibration() async {
    await setVibrationEnabled(!vibrationEnabled);
  }

  Future<void> setKeepScreenOn(bool enabled) async {
    if (keepScreenOn == enabled) return;
    keepScreenOn = enabled;
    await _syncWakelock();
    notifyListeners();
    await _saveState();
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
    showToast('নতুন কাস্টম জিকির যুক্ত হয়েছে');
    await _saveState();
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
    showToast('কাস্টম জিকির আপডেট হয়েছে');
    await _saveState();
  }

  Future<void> deleteCustomZikr(String key) async {
    customZikrs.removeWhere((z) => z.key == key);
    zikrOrder.remove(key);
    sessionTargetOverrides.remove(key);
    roundCounts.remove(key);
    for (var i = 0; i < customCombos.length; i++) {
      final filtered =
          customCombos[i].steps.where((s) => s.zikrKey != key).toList();
      if (filtered.length >= 2) {
        customCombos[i] = customCombos[i].copyWith(steps: filtered);
      }
    }
    customCombos.removeWhere((c) => c.steps.length < 2);
    _ensureIntegrity();
    notifyListeners();
    await _saveState();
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
    await _saveState();
  }

  Future<void> hideBuiltinZikr(String key) async {
    if (!isBuiltinKey(key)) return;
    if (activeZikrs.length <= 1) {
      showToast('কমপক্ষে ১টি জিকির তালিকায় রাখতে হবে');
      return;
    }
    hiddenBuiltinKeys.add(key);
    _ensureIntegrity();
    notifyListeners();
    await _saveState();
  }

  Future<void> restoreBuiltinZikr(String key) async {
    hiddenBuiltinKeys.remove(key);
    if (!zikrOrder.contains(key)) {
      zikrOrder.add(key);
    }
    _ensureIntegrity();
    notifyListeners();
    await _saveState();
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
    showToast('নতুন জিকির সেট তৈরি হয়েছে');
    await _saveState();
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
    showToast('জিকির সেট আপডেট হয়েছে');
    await _saveState();
  }

  Future<void> deleteCustomCombo(String key) async {
    customCombos.removeWhere((c) => c.key == key);
    if (activeComboKey == key) {
      activeComboKey = null;
      comboStepIndex = 0;
      comboStepProgress = [];
    }
    notifyListeners();
    await _saveState();
  }

  // ---------------------------------------------------------------------------
  // Onboarding & Local Profile Auth
  // ---------------------------------------------------------------------------

  Future<void> continueAsGuest() async {
    hasStarted = true;
    currentUser = null;
    notifyListeners();
    await _saveState();
  }

  Future<String?> registerLocalProfile({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) return 'আপনার নাম লিখুন';
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return 'সঠিক ইমেইল লিখুন';
    }
    if (password.length < 8) return 'পাসওয়ার্ড কমপক্ষে ৮ অক্ষরের হতে হবে';

    final profile = LocalUserProfile(
      name: cleanName,
      email: cleanEmail,
      password: password,
    );
    _registeredProfiles[cleanEmail] = profile;
    currentUser = profile;
    hasStarted = true;
    await _saveProfiles();
    await _saveState();
    showToast('স্বাগতম, $cleanName!');
    return null;
  }

  Future<String?> loginLocalProfile({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      return 'সঠিক ইমেইল লিখুন';
    }
    if (password.isEmpty) return 'পাসওয়ার্ড লিখুন';

    final existing = _registeredProfiles[cleanEmail];
    if (existing == null) {
      return 'এই ইমেইলে কোনো লোকাল অ্যাকাউন্ট পাওয়া যায়নি। নতুন অ্যাকাউন্ট খুলুন।';
    }
    if (existing.password != password) {
      return 'পাসওয়ার্ড সঠিক নয়';
    }
    currentUser = existing;
    hasStarted = true;
    await _saveState();
    showToast('লগইন সফল হয়েছে');
    return null;
  }

  Future<void> logoutToGuest() async {
    currentUser = null;
    notifyListeners();
    await _saveState();
    showToast('গেস্ট মোডে ফিরে এসেছেন');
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
    showToast('সব কাউন্ট মুছে ফেলা হয়েছে');
    await _saveState();
  }

  Future<void> resetAllData() async {
    _undoSnapshot = null;
    dailyLogs.clear();
    roundCounts.clear();
    sessionTargetOverrides.clear();
    customZikrs.clear();
    customCombos.clear();
    hiddenBuiltinKeys.clear();
    zikrOrder = kBuiltinZikrs.map((z) => z.key).toList();
    activeZikrKey = kBuiltinZikrs.first.key;
    activeComboKey = null;
    comboStepIndex = 0;
    comboStepProgress = [];
    showArabic = false;
    showToast('সব ডাটা রিসেট করা হয়েছে');
    await _saveState();
  }
}
