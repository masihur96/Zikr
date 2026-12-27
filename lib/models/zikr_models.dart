enum CounterStyle { tasbih, circle }

enum TasbihSlideDir { down, up }

enum ThemePreference { light, dark, oled }

enum NumeralStyle { bengali, latin }

enum AppLanguage { bn, en }

enum ReportRange { today, thisWeek, lastWeek, thisMonth, allTime }

/// Represents either a built-in or user-created Zikr item.
class ZikrItem {
  const ZikrItem({
    required this.key,
    required this.titleBn,
    required this.arabic,
    required this.meaningBn,
    required this.virtueBn,
    required this.defaultTarget,
    required this.isBuiltin,
  });

  final String key;
  final String titleBn;
  final String arabic;
  final String meaningBn;
  final String virtueBn;
  final int defaultTarget;
  final bool isBuiltin;

  ZikrItem copyWith({
    String? titleBn,
    String? arabic,
    String? meaningBn,
    String? virtueBn,
    int? defaultTarget,
  }) {
    return ZikrItem(
      key: key,
      titleBn: titleBn ?? this.titleBn,
      arabic: arabic ?? this.arabic,
      meaningBn: meaningBn ?? this.meaningBn,
      virtueBn: virtueBn ?? this.virtueBn,
      defaultTarget: defaultTarget ?? this.defaultTarget,
      isBuiltin: isBuiltin,
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'title_bn': titleBn,
        'arabic': arabic,
        'meaning_bn': meaningBn,
        'virtue_bn': virtueBn,
        'default_target': defaultTarget,
        'is_builtin': isBuiltin,
      };

  factory ZikrItem.fromJson(Map<String, dynamic> json) => ZikrItem(
        key: json['key'] as String,
        titleBn: json['title_bn'] as String,
        arabic: (json['arabic'] as String?) ?? '',
        meaningBn: (json['meaning_bn'] as String?) ?? '',
        virtueBn: (json['virtue_bn'] as String?) ?? '',
        defaultTarget: (json['default_target'] as num?)?.toInt() ?? 100,
        isBuiltin: (json['is_builtin'] as bool?) ?? false,
      );
}

/// One step inside a sequential Zikr Set (Combo).
class ZikrComboStep {
  const ZikrComboStep({
    required this.zikrKey,
    required this.target,
  });

  final String zikrKey;
  final int target;

  ZikrComboStep copyWith({String? zikrKey, int? target}) => ZikrComboStep(
        zikrKey: zikrKey ?? this.zikrKey,
        target: target ?? this.target,
      );

  Map<String, dynamic> toJson() => {
        'zikr_key': zikrKey,
        'target': target,
      };

  factory ZikrComboStep.fromJson(Map<String, dynamic> json) => ZikrComboStep(
        zikrKey: json['zikr_key'] as String,
        target: ((json['target'] as num?)?.toInt() ?? 33).clamp(1, 1000000),
      );
}

/// A sequential Zikr Set (e.g. তাসবিহে ফাতেমী).
class ZikrCombo {
  const ZikrCombo({
    required this.key,
    required this.titleBn,
    required this.isBuiltin,
    required this.steps,
  });

  final String key;
  final String titleBn;
  final bool isBuiltin;
  final List<ZikrComboStep> steps;

  int get totalTarget => steps.fold(0, (sum, step) => sum + step.target);

  ZikrCombo copyWith({
    String? titleBn,
    List<ZikrComboStep>? steps,
  }) =>
      ZikrCombo(
        key: key,
        titleBn: titleBn ?? this.titleBn,
        isBuiltin: isBuiltin,
        steps: steps ?? this.steps,
      );

  Map<String, dynamic> toJson() => {
        'combo_key': key,
        'title_bn': titleBn,
        'is_builtin': isBuiltin,
        'steps': steps.map((s) => s.toJson()).toList(),
      };

  factory ZikrCombo.fromJson(Map<String, dynamic> json) => ZikrCombo(
        key: json['combo_key'] as String,
        titleBn: json['title_bn'] as String,
        isBuiltin: (json['is_builtin'] as bool?) ?? false,
        steps: ((json['steps'] as List?) ?? [])
            .map((e) => ZikrComboStep.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

/// Local offline profile stored on-device when user registers or signs in.
class LocalUserProfile {
  const LocalUserProfile({
    required this.name,
    required this.email,
    required this.password,
  });

  final String name;
  final String email;
  final String password;

  String get initial {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'U';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'password': password,
      };

  factory LocalUserProfile.fromJson(Map<String, dynamic> json) =>
      LocalUserProfile(
        name: (json['name'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        password: (json['password'] as String?) ?? '',
      );
}

/// Breakdown row for Reports view.
class ZikrBreakdownEntry {
  const ZikrBreakdownEntry({
    required this.zikr,
    required this.count,
  });

  final ZikrItem zikr;
  final int count;
}

/// Snapshot captured before mutating counts so Undo (`ফিরিয়ে আনুন`) restores exact state.
class UndoSnapshot {
  UndoSnapshot({
    required this.message,
    required this.dailyLogs,
    required this.roundCounts,
    required this.activeZikrKey,
    required this.activeComboKey,
    required this.comboStepIndex,
    required this.comboStepProgress,
  });

  final String message;
  final Map<String, Map<String, int>> dailyLogs;
  final Map<String, int> roundCounts;
  final String activeZikrKey;
  final String? activeComboKey;
  final int comboStepIndex;
  final List<int> comboStepProgress;
}

/// About & changelog version entry.
class ChangelogRelease {
  const ChangelogRelease({
    required this.version,
    required this.items,
    this.isNew = false,
  });

  final String version;
  final List<String> items;
  final bool isNew;
}

/// Notification delivery mode for a scheduled Zikr alarm.
enum ZikrAlarmMode {
  /// Standard quiet/normal reminder notification.
  reminder,

  /// High-priority alarm mode with alarm audio stream and vibration.
  alarm,
}

/// Saturday-through-Friday weekday order matching the Zikr calendar week.
const List<int> kWeekdaysSatToFri = [
  DateTime.saturday,
  DateTime.sunday,
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
];

/// A scheduled daily or custom-day Zikr reminder / alarm.
class ZikrAlarm {
  const ZikrAlarm({
    required this.id,
    required this.titleBn,
    required this.hour,
    required this.minute,
    required this.enabled,
    required this.targetType,
    required this.targetKey,
    required this.repeatDays,
    required this.mode,
    required this.snoozeMinutes,
    this.isPreset = false,
  });

  final String id;
  final String titleBn;
  final int hour;
  final int minute;
  final bool enabled;

  /// Either `'zikr'` or `'combo'`.
  final String targetType;
  final String targetKey;

  /// Dart weekday numbers (`1`..`7`); all 7 or empty means daily.
  final List<int> repeatDays;
  final ZikrAlarmMode mode;

  /// `0` disables snooze; typically `5`, `10`, or `15`.
  final int snoozeMinutes;
  final bool isPreset;

  bool get isEveryday {
    final unique = repeatDays.where((d) => d >= 1 && d <= 7).toSet();
    return unique.isEmpty || unique.length >= 7;
  }

  List<int> get normalizedRepeatDays {
    final unique = repeatDays.where((d) => d >= 1 && d <= 7).toSet();
    if (unique.isEmpty || unique.length >= 7) {
      return List<int>.from(kWeekdaysSatToFri);
    }
    return [
      for (final d in kWeekdaysSatToFri)
        if (unique.contains(d)) d,
    ];
  }

  ZikrAlarm copyWith({
    String? titleBn,
    int? hour,
    int? minute,
    bool? enabled,
    String? targetType,
    String? targetKey,
    List<int>? repeatDays,
    ZikrAlarmMode? mode,
    int? snoozeMinutes,
  }) {
    return ZikrAlarm(
      id: id,
      titleBn: titleBn ?? this.titleBn,
      hour: (hour ?? this.hour).clamp(0, 23),
      minute: (minute ?? this.minute).clamp(0, 59),
      enabled: enabled ?? this.enabled,
      targetType: targetType ?? this.targetType,
      targetKey: targetKey ?? this.targetKey,
      repeatDays: repeatDays ?? this.repeatDays,
      mode: mode ?? this.mode,
      snoozeMinutes: (snoozeMinutes ?? this.snoozeMinutes).clamp(0, 60),
      isPreset: isPreset,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title_bn': titleBn,
        'hour': hour,
        'minute': minute,
        'enabled': enabled,
        'target_type': targetType,
        'target_key': targetKey,
        'repeat_days': normalizedRepeatDays,
        'mode': mode == ZikrAlarmMode.alarm ? 'alarm' : 'reminder',
        'snooze_minutes': snoozeMinutes,
        'is_preset': isPreset,
      };

  factory ZikrAlarm.fromJson(Map<String, dynamic> json) {
    final rawDays = (json['repeat_days'] as List?)
            ?.whereType<num>()
            .map((e) => e.toInt())
            .where((d) => d >= 1 && d <= 7)
            .toList() ??
        kWeekdaysSatToFri;
    return ZikrAlarm(
      id: (json['id'] as String?) ?? '',
      titleBn: (json['title_bn'] as String?) ?? 'জিকির অ্যালার্ম',
      hour: ((json['hour'] as num?)?.toInt() ?? 6).clamp(0, 23),
      minute: ((json['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      enabled: (json['enabled'] as bool?) ?? false,
      targetType: (json['target_type'] as String?) == 'combo' ? 'combo' : 'zikr',
      targetKey: (json['target_key'] as String?) ?? 'subhanallah',
      repeatDays: rawDays.isEmpty ? kWeekdaysSatToFri : rawDays,
      mode: (json['mode'] as String?) == 'alarm'
          ? ZikrAlarmMode.alarm
          : ZikrAlarmMode.reminder,
      snoozeMinutes: ((json['snooze_minutes'] as num?)?.toInt() ?? 5).clamp(0, 60),
      isPreset: (json['is_preset'] as bool?) ?? false,
    );
  }
}
