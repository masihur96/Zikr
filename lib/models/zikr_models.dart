enum CounterStyle { tasbih, circle }

enum TasbihSlideDir { down, up }

enum ThemePreference { light, dark }

enum NumeralStyle { bengali, latin }

enum ReportRange { today, thisWeek, lastWeek, allTime }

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
