import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/zikr_models.dart';

/// Current OS permission state relevant to scheduling Zikr alarms.
class ZikrAlarmPermissionStatus {
  const ZikrAlarmPermissionStatus({
    required this.notificationsGranted,
    required this.exactAlarmsGranted,
    required this.isAndroid,
    required this.isIos,
  });

  final bool notificationsGranted;
  final bool exactAlarmsGranted;
  final bool isAndroid;
  final bool isIos;
}

/// Event emitted when a user taps a Zikr alarm notification or action button.
class ZikrAlarmResponseEvent {
  const ZikrAlarmResponseEvent({
    required this.payload,
    this.actionId,
  });

  final String payload;
  final String? actionId;
}

/// Abstract alarm/notification scheduler so controller & UI can be unit tested.
abstract class ZikrAlarmScheduler {
  Stream<ZikrAlarmResponseEvent> get responses;

  Future<void> init();
  Future<String?> getLaunchPayload();
  Future<ZikrAlarmPermissionStatus> getPermissionStatus();
  Future<bool> requestPermissions();
  Future<bool> requestExactAlarmsPermission();
  Future<void> syncAlarms({
    required List<ZikrAlarm> alarms,
    required String Function(ZikrAlarm alarm) targetTitleResolver,
    required bool useBengaliDigits,
    bool isEnglish = false,
    String Function(ZikrAlarm alarm)? alarmTitleResolver,
  });
  Future<void> scheduleSnooze({
    required String payloadJson,
    required int minutes,
    required bool useBengaliDigits,
    bool isEnglish = false,
  });
  Future<void> cancelAll();
}

/// Background isolate handler for notification Snooze action buttons.
@pragma('vm:entry-point')
Future<void> zikrNotificationBackgroundHandler(
  NotificationResponse response,
) async {
  if (response.actionId != LocalZikrAlarmScheduler.actionSnooze) return;
  final payload = response.payload;
  if (payload == null || payload.isEmpty) return;

  WidgetsFlutterBinding.ensureInitialized();
  await LocalZikrAlarmScheduler.scheduleSnoozeFromBackground(payload);
}

/// Offline local notification & exact-alarm scheduler backed by `flutter_local_notifications`.
class LocalZikrAlarmScheduler implements ZikrAlarmScheduler {
  LocalZikrAlarmScheduler({
    FlutterLocalNotificationsPlugin? plugin,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String reminderChannelId = 'zikr_reminder_channel';
  static const String reminderChannelName = 'সাধারণ জিকির রিমাইন্ডার';
  static const String reminderChannelDesc =
      'দৈনিক ও নির্ধারিত সময়ে সাধারণ জিকির নোটিফিকেশন';

  static const String alarmChannelId = 'zikr_alarm_channel';
  static const String alarmChannelName = 'জিকির অ্যালার্ম';
  static const String alarmChannelDesc =
      'শব্দ ও ভাইব্রেশনসহ উচ্চ-অগ্রাধিকার জিকির অ্যালার্ম';

  static const String actionOpenZikr = 'open_zikr';
  static const String actionSnooze = 'snooze';
  static const String iosCategoryWithSnooze = 'zikr_alarm_snooze';
  static const String iosCategoryOpenOnly = 'zikr_alarm_open';

  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<ZikrAlarmResponseEvent> _responseCtrl =
      StreamController<ZikrAlarmResponseEvent>.broadcast();

  bool _initialized = false;
  static bool _tzInitialized = false;

  @override
  Stream<ZikrAlarmResponseEvent> get responses => _responseCtrl.stream;

  static Future<void> _ensureTimezoneInitialized() async {
    if (!_tzInitialized) {
      tz_data.initializeTimeZones();
      _tzInitialized = true;
    }
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
    }
  }

  static InitializationSettings _buildInitSettings() {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');

    final darwinCategories = <DarwinNotificationCategory>[
      DarwinNotificationCategory(
        iosCategoryWithSnooze,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(
            actionOpenZikr,
            'জিকির খুলুন',
            options: const <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
          DarwinNotificationAction.plain(
            actionSnooze,
            'স্নুজ করুন',
          ),
        ],
      ),
      DarwinNotificationCategory(
        iosCategoryOpenOnly,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(
            actionOpenZikr,
            'জিকির খুলুন',
            options: const <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
        ],
      ),
    ];

    final darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: darwinCategories,
    );

    return InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );
  }

  @override
  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    await _ensureTimezoneInitialized();

    await _plugin.initialize(
      settings: _buildInitSettings(),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          _responseCtrl.add(
            ZikrAlarmResponseEvent(
              payload: payload,
              actionId: response.actionId,
            ),
          );
        }
      },
      onDidReceiveBackgroundNotificationResponse:
          zikrNotificationBackgroundHandler,
    );

    await _ensureAndroidChannels();
    _initialized = true;
  }

  Future<void> _ensureAndroidChannels() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return;

    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        reminderChannelId,
        reminderChannelName,
        description: reminderChannelDesc,
        importance: Importance.high,
        audioAttributesUsage: AudioAttributesUsage.notification,
      ),
    );

    await android.createNotificationChannel(
      AndroidNotificationChannel(
        alarmChannelId,
        alarmChannelName,
        description: alarmChannelDesc,
        importance: Importance.max,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 350, 200, 350, 200, 500]),
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );
  }

  @override
  Future<String?> getLaunchPayload() async {
    if (kIsWeb) return null;
    try {
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (details?.didNotificationLaunchApp == true) {
        return details?.notificationResponse?.payload;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<ZikrAlarmPermissionStatus> getPermissionStatus() async {
    if (kIsWeb) {
      return const ZikrAlarmPermissionStatus(
        notificationsGranted: false,
        exactAlarmsGranted: false,
        isAndroid: false,
        isIos: false,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final notif = await android?.areNotificationsEnabled() ?? true;
      final exact = await android?.canScheduleExactNotifications() ?? true;
      return ZikrAlarmPermissionStatus(
        notificationsGranted: notif,
        exactAlarmsGranted: exact,
        isAndroid: true,
        isIos: false,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final options = await ios?.checkPermissions();
      return ZikrAlarmPermissionStatus(
        notificationsGranted: options?.isEnabled ?? false,
        exactAlarmsGranted: true,
        isAndroid: false,
        isIos: true,
      );
    }

    return const ZikrAlarmPermissionStatus(
      notificationsGranted: true,
      exactAlarmsGranted: true,
      isAndroid: false,
      isIos: false,
    );
  }

  @override
  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    await init();

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission() ?? true;
      return granted;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final granted = await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
      return granted;
    }

    return true;
  }

  @override
  Future<bool> requestExactAlarmsPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestExactAlarmsPermission() ?? true;
  }

  /// Computes a deterministic base notification ID for [alarmId] (`< 2^31`).
  static int baseNotificationId(String alarmId) {
    var hash = 0x811c9dc5;
    for (final unit in alarmId.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return ((hash & 0x07ffffff) * 10) + 100;
  }

  static bool _isSnoozeNotificationId(int id) => id >= 100 && id % 10 == 8;

  static String encodePayload(
    ZikrAlarm alarm, {
    required String targetTitle,
    String? resolvedTitle,
    bool isEnglish = false,
  }) {
    return jsonEncode({
      'alarm_id': alarm.id,
      'title': resolvedTitle ?? alarm.titleBn,
      'target_title': targetTitle,
      'target_type': alarm.targetType,
      'target_key': alarm.targetKey,
      'mode': alarm.mode == ZikrAlarmMode.alarm ? 'alarm' : 'reminder',
      'snooze_minutes': alarm.snoozeMinutes,
      'is_english': isEnglish,
    });
  }

  static Map<String, dynamic>? decodePayload(String raw) {
    try {
      final parsed = jsonDecode(raw);
      if (parsed is Map) return Map<String, dynamic>.from(parsed);
    } catch (_) {}
    return null;
  }

  static NotificationDetails _buildNotificationDetails({
    required ZikrAlarmMode mode,
    required int snoozeMinutes,
    required bool useBengaliDigits,
    bool isEnglish = false,
  }) {
    final isAlarm = mode == ZikrAlarmMode.alarm;
    final snoozeLabel = useBengaliDigits
        ? _toBnDigits('$snoozeMinutes')
        : '$snoozeMinutes';

    final actions = <AndroidNotificationAction>[
      AndroidNotificationAction(
        actionOpenZikr,
        isEnglish ? 'Open Zikr' : 'জিকির খুলুন',
        showsUserInterface: true,
      ),
      if (snoozeMinutes > 0)
        AndroidNotificationAction(
          actionSnooze,
          isEnglish ? 'Snooze ($snoozeLabel min)' : 'স্নুজ ($snoozeLabel মিঃ)',
          showsUserInterface: false,
          cancelNotification: true,
        ),
    ];

    final androidDetails = AndroidNotificationDetails(
      isAlarm ? alarmChannelId : reminderChannelId,
      isAlarm ? alarmChannelName : reminderChannelName,
      channelDescription: isAlarm ? alarmChannelDesc : reminderChannelDesc,
      importance: isAlarm ? Importance.max : Importance.high,
      priority: isAlarm ? Priority.max : Priority.high,
      category: isAlarm
          ? AndroidNotificationCategory.alarm
          : AndroidNotificationCategory.reminder,
      playSound: true,
      enableVibration: true,
      vibrationPattern: isAlarm
          ? Int64List.fromList([0, 350, 200, 350, 200, 500])
          : null,
      audioAttributesUsage: isAlarm
          ? AudioAttributesUsage.alarm
          : AudioAttributesUsage.notification,
      actions: actions,
    );

    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBanner: true,
      presentList: true,
      presentSound: true,
      interruptionLevel: isAlarm
          ? InterruptionLevel.timeSensitive
          : InterruptionLevel.active,
      categoryIdentifier:
          snoozeMinutes > 0 ? iosCategoryWithSnooze : iosCategoryOpenOnly,
    );

    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
    );
  }

  static String _toBnDigits(String input) {
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    final out = StringBuffer();
    for (final code in input.codeUnits) {
      if (code >= 48 && code <= 57) {
        out.write(bn[code - 48]);
      } else {
        out.writeCharCode(code);
      }
    }
    return out.toString();
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute, {int? weekday}) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (weekday == null) {
      if (!scheduled.isAfter(now)) {
        scheduled = scheduled.add(const Duration(days: 1));
      }
      return scheduled;
    }

    while (scheduled.weekday != weekday || !scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  Future<AndroidScheduleMode> _resolveAndroidScheduleMode() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return AndroidScheduleMode.exactAllowWhileIdle;
    }
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await android?.canScheduleExactNotifications() ?? false;
    return canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
  }

  @override
  Future<void> syncAlarms({
    required List<ZikrAlarm> alarms,
    required String Function(ZikrAlarm alarm) targetTitleResolver,
    required bool useBengaliDigits,
    bool isEnglish = false,
    String Function(ZikrAlarm alarm)? alarmTitleResolver,
  }) async {
    if (kIsWeb) return;
    await init();

    // Cancel all previously scheduled recurring slots (preserve active snooze slot 8).
    final pending = await _plugin.pendingNotificationRequests();
    for (final req in pending) {
      if (!_isSnoozeNotificationId(req.id)) {
        await _plugin.cancel(id: req.id);
      }
    }

    final scheduleMode = await _resolveAndroidScheduleMode();

    for (final alarm in alarms) {
      if (!alarm.enabled) continue;
      final baseId = baseNotificationId(alarm.id);
      final targetTitle = targetTitleResolver(alarm);
      final resolvedTitle =
          alarmTitleResolver != null ? alarmTitleResolver(alarm) : alarm.titleBn;
      final payload = encodePayload(
        alarm,
        targetTitle: targetTitle,
        resolvedTitle: resolvedTitle,
        isEnglish: isEnglish,
      );
      final details = _buildNotificationDetails(
        mode: alarm.mode,
        snoozeMinutes: alarm.snoozeMinutes,
        useBengaliDigits: useBengaliDigits,
        isEnglish: isEnglish,
      );
      final body = isEnglish
          ? 'Time for $targetTitle'
          : '$targetTitle পড়ার সময় হয়েছে';

      if (alarm.isEveryday) {
        await _plugin.zonedSchedule(
          id: baseId,
          title: resolvedTitle,
          body: body,
          scheduledDate: _nextInstanceOfTime(alarm.hour, alarm.minute),
          notificationDetails: details,
          androidScheduleMode: scheduleMode,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: payload,
        );
      } else {
        for (final weekday in alarm.normalizedRepeatDays) {
          await _plugin.zonedSchedule(
            id: baseId + weekday,
            title: resolvedTitle,
            body: body,
            scheduledDate: _nextInstanceOfTime(
              alarm.hour,
              alarm.minute,
              weekday: weekday,
            ),
            notificationDetails: details,
            androidScheduleMode: scheduleMode,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
            payload: payload,
          );
        }
      }
    }
  }

  @override
  Future<void> scheduleSnooze({
    required String payloadJson,
    required int minutes,
    required bool useBengaliDigits,
    bool isEnglish = false,
  }) async {
    if (kIsWeb || minutes <= 0) return;
    await init();

    final map = decodePayload(payloadJson);
    if (map == null) return;

    final alarmId = (map['alarm_id'] as String?) ?? 'snooze';
    final title = (map['title'] as String?) ??
        (isEnglish ? 'Zikr Alarm' : 'জিকির অ্যালার্ম');
    final targetTitle =
        (map['target_title'] as String?) ?? (isEnglish ? 'Zikr' : 'জিকির');
    final mode = map['mode'] == 'alarm'
        ? ZikrAlarmMode.alarm
        : ZikrAlarmMode.reminder;
    final snoozeMinutes = ((map['snooze_minutes'] as num?)?.toInt() ?? minutes)
        .clamp(1, 60);

    final scheduleMode = await _resolveAndroidScheduleMode();
    final when = tz.TZDateTime.now(tz.local).add(Duration(minutes: minutes));
    final snoozeId = baseNotificationId(alarmId) + 8;

    await _plugin.zonedSchedule(
      id: snoozeId,
      title: isEnglish ? '$title (Snooze)' : '$title (স্নুজ)',
      body: isEnglish
          ? 'Time for $targetTitle'
          : '$targetTitle পড়ার সময় হয়েছে',
      scheduledDate: when,
      notificationDetails: _buildNotificationDetails(
        mode: mode,
        snoozeMinutes: snoozeMinutes,
        useBengaliDigits: useBengaliDigits,
        isEnglish: isEnglish,
      ),
      androidScheduleMode: scheduleMode,
      payload: payloadJson,
    );
  }

  /// Schedules a snooze notification from a background isolate without touching Hive.
  static Future<void> scheduleSnoozeFromBackground(String payloadJson) async {
    final map = decodePayload(payloadJson);
    if (map == null) return;

    final minutes = (map['snooze_minutes'] as num?)?.toInt() ?? 5;
    if (minutes <= 0) return;
    final isEnglish = (map['is_english'] as bool?) ?? false;

    await _ensureTimezoneInitialized();
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.initialize(settings: _buildInitSettings());

    final alarmId = (map['alarm_id'] as String?) ?? 'snooze';
    final title = (map['title'] as String?) ??
        (isEnglish ? 'Zikr Alarm' : 'জিকির অ্যালার্ম');
    final targetTitle =
        (map['target_title'] as String?) ?? (isEnglish ? 'Zikr' : 'জিকির');
    final mode = map['mode'] == 'alarm'
        ? ZikrAlarmMode.alarm
        : ZikrAlarmMode.reminder;

    var scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (await android?.canScheduleExactNotifications() ?? false) {
        scheduleMode = AndroidScheduleMode.exactAllowWhileIdle;
      }
    }

    final when = tz.TZDateTime.now(tz.local).add(Duration(minutes: minutes));
    await plugin.zonedSchedule(
      id: baseNotificationId(alarmId) + 8,
      title: isEnglish ? '$title (Snooze)' : '$title (স্নুজ)',
      body: isEnglish
          ? 'Time for $targetTitle'
          : '$targetTitle পড়ার সময় হয়েছে',
      scheduledDate: when,
      notificationDetails: _buildNotificationDetails(
        mode: mode,
        snoozeMinutes: minutes,
        useBengaliDigits: !isEnglish,
        isEnglish: isEnglish,
      ),
      androidScheduleMode: scheduleMode,
      payload: payloadJson,
    );
  }

  @override
  Future<void> cancelAll() async {
    if (kIsWeb) return;
    await _plugin.cancelAll();
  }
}
