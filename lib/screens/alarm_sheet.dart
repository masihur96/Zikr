import 'package:flutter/material.dart';

import '../models/zikr_models.dart';
import '../services/zikr_alarm_service.dart';
import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/sheets_and_dialogs.dart';

/// Opens the monochrome Zikr Schedule & Alarm sheet.
Future<void> showZikrAlarmsSheet(
  BuildContext context,
  ZikrController controller,
) {
  final colors = context.zikrColors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: colors.overlay,
    backgroundColor: colors.bg,
    constraints: const BoxConstraints(maxWidth: 430),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _ZikrAlarmsSheet(controller: controller),
  );
}

class _ZikrAlarmsSheet extends StatefulWidget {
  const _ZikrAlarmsSheet({required this.controller});
  final ZikrController controller;

  @override
  State<_ZikrAlarmsSheet> createState() => _ZikrAlarmsSheetState();
}

class _ZikrAlarmsSheetState extends State<_ZikrAlarmsSheet> {
  ZikrAlarmPermissionStatus? _permStatus;

  @override
  void initState() {
    super.initState();
    _refreshPermissions();
  }

  Future<void> _refreshPermissions() async {
    final status = await widget.controller.getAlarmPermissionStatus();
    if (mounted) setState(() => _permStatus = status);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final colors = context.zikrColors;
        final ctrl = widget.controller;
        final alarms = ctrl.alarms;
        final status = _permStatus;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.86,
          maxChildSize: 0.95,
          minChildSize: 0.55,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ctrl.tr.alarmsTitle,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: colors.text,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await showAlarmEditorSheet(context, ctrl);
                          await _refreshPermissions();
                        },
                        style: TextButton.styleFrom(
                          backgroundColor: colors.accent,
                          foregroundColor: colors.accentText,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          ctrl.tr.newAlarmBtn,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: ctrl.tr.closeTooltip,
                        icon: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: colors.textMuted,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: colors.surface,
                          fixedSize: const Size(34, 34),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ctrl.tr.alarmSheetSubtitle,
                    style: TextStyle(fontSize: 12.5, color: colors.textMuted),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: [
                        if (status != null &&
                            (!status.notificationsGranted ||
                                (status.isAndroid &&
                                    !status.exactAlarmsGranted))) ...[
                          _PermissionWarningCard(
                            isEnglish: ctrl.isEnglish,
                            status: status,
                            onRequestNotif: () async {
                              await ctrl.requestAlarmPermissions();
                              await _refreshPermissions();
                            },
                            onRequestExact: () async {
                              await ctrl.requestExactAlarmsPermission();
                              await _refreshPermissions();
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                        for (final alarm in alarms)
                          _AlarmCard(
                            controller: ctrl,
                            alarm: alarm,
                            onToggle: (val) async {
                              await ctrl.toggleAlarmEnabled(alarm.id, val);
                              await _refreshPermissions();
                            },
                            onTap: () async {
                              await showAlarmEditorSheet(
                                context,
                                ctrl,
                                existing: alarm,
                              );
                              await _refreshPermissions();
                            },
                          ),
                        const SizedBox(height: 4),
                        // Custom Zikr Alarm quick create tile
                        Material(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            onTap: () async {
                              await showAlarmEditorSheet(context, ctrl);
                              await _refreshPermissions();
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 14,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: colors.surfaceAlt,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.add_alarm_rounded,
                                      size: 20,
                                      color: colors.text,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ctrl.tr.customAlarmTitle,
                                          style: TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                            color: colors.text,
                                          ),
                                        ),
                                        Text(
                                          ctrl.tr.customAlarmSubtitle,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: colors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                    color: colors.textSubtle,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Reliability / Battery Optimization / iOS note
                        Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: colors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 16,
                                    color: colors.textMuted,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      ctrl.tr.alarmReliabilityTitle,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: colors.text,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                ctrl.tr.alarmReliabilityBody,
                                style: TextStyle(
                                  fontSize: 11.8,
                                  height: 1.45,
                                  color: colors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PermissionWarningCard extends StatelessWidget {
  const _PermissionWarningCard({
    required this.isEnglish,
    required this.status,
    required this.onRequestNotif,
    required this.onRequestExact,
  });

  final bool isEnglish;
  final ZikrAlarmPermissionStatus status;
  final VoidCallback onRequestNotif;
  final VoidCallback onRequestExact;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!status.notificationsGranted)
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEnglish
                        ? 'Notification permission is required for alarms'
                        : 'অ্যালার্মের জন্য নোটিফিকেশন অনুমতি প্রয়োজন',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onRequestNotif,
                  style: TextButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: colors.accentText,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    isEnglish ? 'Allow' : 'অনুমতি দিন',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          if (!status.notificationsGranted &&
              status.isAndroid &&
              !status.exactAlarmsGranted)
            const SizedBox(height: 8),
          if (status.isAndroid && !status.exactAlarmsGranted)
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEnglish
                        ? 'Allow Exact Alarms for accurate scheduling'
                        : 'একদম সঠিক সময়ের জন্য Exact Alarm অনুমতি দিন',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onRequestExact,
                  style: TextButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: colors.accentText,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    isEnglish ? 'Enable' : 'সেট করুন',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({
    required this.controller,
    required this.alarm,
    required this.onToggle,
    required this.onTap,
  });

  final ZikrController controller;
  final ZikrAlarm alarm;
  final ValueChanged<bool> onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final timeStr = ZikrFormatters.formatTime(
      alarm.hour,
      alarm.minute,
      controller.useBengaliDigits,
      english: controller.isEnglish,
    );
    final daysStr = ZikrFormatters.formatRepeatDays(
      alarm.repeatDays,
      english: controller.isEnglish,
    );
    final targetTitle = controller.alarmTargetTitle(alarm);
    final isAlarmMode = alarm.mode == ZikrAlarmMode.alarm;
    final snoozeStr = alarm.snoozeMinutes > 0
        ? controller.tr.snoozeShort(controller.fmtInt(alarm.snoozeMinutes))
        : controller.tr.snoozeOff;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              controller.alarmTitle(alarm),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: alarm.enabled
                                    ? colors.text
                                    : colors.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: alarm.enabled && isAlarmMode
                                  ? colors.accent
                                  : colors.surfaceAlt,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isAlarmMode
                                  ? controller.tr.alarmModeAlarm
                                  : controller.tr.alarmModeReminder,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: alarm.enabled && isAlarmMode
                                    ? colors.accentText
                                    : colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$daysStr · $timeStr',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color:
                              alarm.enabled ? colors.text : colors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '$targetTitle · $snoozeStr',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.textSubtle,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  activeThumbColor: colors.accentText,
                  activeTrackColor: colors.accent,
                  value: alarm.enabled,
                  onChanged: onToggle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the create/edit sheet for a [ZikrAlarm].
Future<void> showAlarmEditorSheet(
  BuildContext context,
  ZikrController controller, {
  ZikrAlarm? existing,
}) {
  final colors = context.zikrColors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: colors.overlay,
    backgroundColor: colors.bg,
    constraints: const BoxConstraints(maxWidth: 430),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _AlarmEditorSheet(
      controller: controller,
      existing: existing,
    ),
  );
}

class _AlarmEditorSheet extends StatefulWidget {
  const _AlarmEditorSheet({
    required this.controller,
    this.existing,
  });

  final ZikrController controller;
  final ZikrAlarm? existing;

  @override
  State<_AlarmEditorSheet> createState() => _AlarmEditorSheetState();
}

class _AlarmEditorSheetState extends State<_AlarmEditorSheet> {
  late final TextEditingController _titleCtrl;
  late TimeOfDay _time;
  late String _targetType;
  late String _targetKey;
  late Set<int> _repeatDays;
  late ZikrAlarmMode _mode;
  late int _snoozeMinutes;
  late bool _enabled;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(
      text: e != null ? widget.controller.alarmTitle(e) : '',
    );
    _time = e != null
        ? TimeOfDay(hour: e.hour, minute: e.minute)
        : const TimeOfDay(hour: 6, minute: 0);
    _targetType = e?.targetType ?? 'zikr';
    _targetKey = e?.targetKey ?? widget.controller.activeZikrKey;
    _repeatDays =
        (e?.normalizedRepeatDays ?? kWeekdaysSatToFri).toSet();
    _mode = e?.mode ?? ZikrAlarmMode.alarm;
    _snoozeMinutes = e?.snoozeMinutes ?? 5;
    _enabled = e?.enabled ?? true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null) {
      setState(() => _time = picked);
    }
  }

  Future<void> _save() async {
    if (_repeatDays.isEmpty) {
      setState(
        () => _errorText = widget.controller.isEnglish
            ? 'Select at least 1 day'
            : 'কমপক্ষে ১টি দিন নির্বাচন করুন',
      );
      return;
    }

    final fallbackTitle = _targetType == 'combo'
        ? (widget.controller.findCombo(_targetKey) != null
            ? widget.controller
                .comboTitle(widget.controller.findCombo(_targetKey)!)
            : widget.controller.tr.alarmsTitle)
        : widget.controller.zikrTitle(
            widget.controller.getZikrByKey(_targetKey),
          );
    final cleanTitle = _titleCtrl.text.trim().isEmpty
        ? fallbackTitle
        : _titleCtrl.text.trim();

    final sortedDays = [
      for (final d in kWeekdaysSatToFri)
        if (_repeatDays.contains(d)) d,
    ];

    if (widget.existing == null) {
      final alarm = ZikrAlarm(
        id: 'alm_${widget.controller.now.microsecondsSinceEpoch}',
        titleBn: cleanTitle,
        hour: _time.hour,
        minute: _time.minute,
        enabled: _enabled,
        targetType: _targetType,
        targetKey: _targetKey,
        repeatDays: sortedDays,
        mode: _mode,
        snoozeMinutes: _snoozeMinutes,
        isPreset: false,
      );
      await widget.controller.addAlarm(alarm);
    } else {
      final updated = widget.existing!.copyWith(
        titleBn: cleanTitle,
        hour: _time.hour,
        minute: _time.minute,
        enabled: _enabled,
        targetType: _targetType,
        targetKey: _targetKey,
        repeatDays: sortedDays,
        mode: _mode,
        snoozeMinutes: _snoozeMinutes,
      );
      await widget.controller.updateAlarm(updated);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final ctrl = widget.controller;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final zikrs = ctrl.activeZikrs;
    final combos = ctrl.allCombos;
    final isEveryday = _repeatDays.length >= 7;

    final timeLabel = ZikrFormatters.formatTime(
      _time.hour,
      _time.minute,
      ctrl.useBengaliDigits,
      english: ctrl.isEnglish,
    );

    final validZikrKey = zikrs.any((z) => z.key == _targetKey)
        ? _targetKey
        : zikrs.first.key;
    final validComboKey = combos.any((c) => c.key == _targetKey)
        ? _targetKey
        : combos.first.key;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      maxChildSize: 0.96,
      minChildSize: 0.6,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, 18 + bottomInset),
          child: ListView(
            controller: scrollController,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing != null
                          ? ctrl.tr.editAlarmTitle
                          : ctrl.tr.newAlarmTitle,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: colors.text,
                      ),
                    ),
                  ),
                  if (widget.existing != null && !widget.existing!.isPreset)
                    IconButton(
                      tooltip: ctrl.isEnglish ? 'Delete alarm' : 'অ্যালার্ম মুছুন',
                      onPressed: () async {
                        final ok = await showZikrConfirmDialog(
                          context,
                          title: ctrl.isEnglish
                              ? 'Delete this alarm?'
                              : 'অ্যালার্ম মুছবেন?',
                          message: ctrl.isEnglish
                              ? '"${ctrl.alarmTitle(widget.existing!)}" will be deleted.'
                              : '"${widget.existing!.titleBn}" অ্যালার্মটি মুছে যাবে।',
                          cancelLabel: ctrl.tr.cancelDefaultBtn,
                          confirmLabel: ctrl.tr.confirmDeleteBtn,
                        );
                        if (ok) {
                          await ctrl.deleteAlarm(widget.existing!.id);
                          if (context.mounted) Navigator.of(context).pop();
                        }
                      },
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 20,
                        color: colors.textMuted,
                      ),
                    ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: ctrl.tr.closeTooltip,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: colors.textMuted,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: colors.surface,
                      fixedSize: const Size(34, 34),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Title
              Text(
                ctrl.isEnglish ? 'Alarm Label' : 'অ্যালার্মের নাম',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  hintText: ctrl.isEnglish
                      ? 'e.g. Post-Fajr Tasbih'
                      : 'যেমন: ফজরের পর তাসবিহ',
                ),
              ),
              const SizedBox(height: 14),

              // Time Picker
              Text(
                ctrl.isEnglish ? 'Time' : 'সময় নির্বাচন করুন',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 20,
                        color: colors.text,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          timeLabel,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: colors.text,
                          ),
                        ),
                      ),
                      Text(
                        ctrl.isEnglish ? 'Change' : 'বদলান',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Target Type & Zikr Selection
              Text(
                ctrl.isEnglish ? 'Zikr to Open' : 'কোন জিকিরের জন্য অ্যালার্ম?',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    _SegmentOption(
                      label: ctrl.isEnglish ? 'Single Zikr' : 'একটি জিকির',
                      selected: _targetType == 'zikr',
                      onTap: () => setState(() {
                        _targetType = 'zikr';
                        _targetKey = validZikrKey;
                      }),
                    ),
                    _SegmentOption(
                      label: ctrl.isEnglish ? 'Zikr Set' : 'জিকির সেট',
                      selected: _targetType == 'combo',
                      onTap: () => setState(() {
                        _targetType = 'combo';
                        _targetKey = validComboKey;
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (_targetType == 'zikr')
                DropdownButtonFormField<String>(
                  initialValue: validZikrKey,
                  isExpanded: true,
                  items: zikrs
                      .map(
                        (z) => DropdownMenuItem<String>(
                          value: z.key,
                          child: Text(
                            ctrl.zikrTitle(z),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _targetKey = v);
                  },
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: validComboKey,
                  isExpanded: true,
                  items: combos
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c.key,
                          child: Text(
                            ctrl.comboTitle(c),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _targetKey = v);
                  },
                ),
              const SizedBox(height: 14),

              // Repeat Days (Sat - Fri)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ctrl.isEnglish ? 'Repeat Days' : 'কোন কোন দিন বাজবে?',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors.text,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() {
                      _errorText = null;
                      _repeatDays = isEveryday
                          ? <int>{DateTime.friday}
                          : kWeekdaysSatToFri.toSet();
                    }),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isEveryday ? colors.accent : colors.surface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        ctrl.isEnglish ? 'Daily' : 'প্রতিদিন',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isEveryday
                              ? colors.accentText
                              : colors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: kWeekdaysSatToFri.map((day) {
                  final selected = _repeatDays.contains(day);
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: day == kWeekdaysSatToFri.last ? 0 : 5,
                      ),
                      child: InkWell(
                        onTap: () => setState(() {
                          _errorText = null;
                          if (selected) {
                            _repeatDays.remove(day);
                          } else {
                            _repeatDays.add(day);
                          }
                        }),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: selected ? colors.accent : colors.surface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            ZikrFormatters.weekdayShort(
                              day,
                              english: ctrl.isEnglish,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? colors.accentText
                                  : colors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Mode Selection: Normal Reminder vs Alarm Mode
              Text(
                ctrl.isEnglish ? 'Notification Mode' : 'নোটিফিকেশন মোড',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _ModeCard(
                    title: ctrl.isEnglish
                        ? 'Normal Reminder'
                        : 'সাধারণ রিমাইন্ডার',
                    subtitle: ctrl.isEnglish
                        ? 'Standard notification'
                        : 'নরমাল নোটিফিকেশন',
                    icon: Icons.notifications_none_rounded,
                    selected: _mode == ZikrAlarmMode.reminder,
                    onTap: () =>
                        setState(() => _mode = ZikrAlarmMode.reminder),
                  ),
                  const SizedBox(width: 10),
                  _ModeCard(
                    title: ctrl.isEnglish ? 'Alarm Mode' : 'অ্যালার্ম মোড',
                    subtitle: ctrl.isEnglish
                        ? 'Sound & vibration alert'
                        : 'শব্দ ও ভাইব্রেশনসহ',
                    icon: Icons.alarm_rounded,
                    selected: _mode == ZikrAlarmMode.alarm,
                    onTap: () => setState(() => _mode = ZikrAlarmMode.alarm),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Snooze
              Text(
                ctrl.isEnglish ? 'Snooze' : 'স্নুজ (পুনরায় রিমাইন্ডার)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [0, 5, 10, 15].map((mins) {
                  final selected = _snoozeMinutes == mins;
                  final label = mins == 0
                      ? (ctrl.isEnglish ? 'Off' : 'বন্ধ')
                      : (ctrl.isEnglish
                          ? '${ctrl.fmtInt(mins)} min'
                          : '${ctrl.fmtInt(mins)} মিঃ');
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: mins == 15 ? 0 : 8),
                      child: InkWell(
                        onTap: () => setState(() => _snoozeMinutes = mins),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected ? colors.accent : colors.surface,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? colors.accentText
                                  : colors.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),

              // Enabled switch
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: colors.accentText,
                activeTrackColor: colors.accent,
                title: Text(
                  ctrl.isEnglish ? 'Enable Alarm' : 'অ্যালার্ম চালু রাখুন',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                  ),
                ),
                value: _enabled,
                onChanged: (v) => setState(() => _enabled = v),
              ),

              if (_errorText != null) ...[
                const SizedBox(height: 6),
                Text(
                  _errorText!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: colors.accentText,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  ctrl.tr.saveBtn,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SegmentOption extends StatelessWidget {
  const _SegmentOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? colors.bg : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? colors.text : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? colors.bg : colors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.borderStrong : colors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: colors.text),
                  const Spacer(),
                  if (selected)
                    Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 13,
                        color: colors.accentText,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: colors.text,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11.5, color: colors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
