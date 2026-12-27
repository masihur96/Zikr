import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'package:zikr/data/default_zikrs.dart';
import 'package:zikr/data/zikr_hive_store.dart';
import 'package:zikr/main.dart';
import 'package:zikr/models/zikr_models.dart';
import 'package:zikr/screens/auth_screen.dart';
import 'package:zikr/services/home_widget_service.dart';
import 'package:zikr/services/report_export_service.dart';
import 'package:zikr/services/volume_button_service.dart';
import 'package:zikr/services/zikr_alarm_service.dart';
import 'package:zikr/state/zikr_controller.dart';
import 'package:zikr/theme/app_theme.dart';
import 'package:zikr/utils/formatters.dart';
import 'package:zikr/widgets/monthly_heatmap_card.dart';
import 'package:zikr/widgets/report_export_sheets.dart';
import 'package:zikr/widgets/tap_circle_counter.dart';
import 'package:zikr/widgets/tasbih_bead_lane.dart';
import 'package:zikr/widgets/vibration_toggle_button.dart';

class _FakeVolumeButtonListener implements VolumeButtonListener {
  final StreamController<VolumeButtonDirection> _ctrl =
      StreamController<VolumeButtonDirection>.broadcast();
  final List<({bool active, bool countOnVolumeDown})> configs = [];

  void press(VolumeButtonDirection dir) => _ctrl.add(dir);

  @override
  Stream<VolumeButtonDirection> get presses => _ctrl.stream;

  @override
  Future<void> updateConfig({
    required bool active,
    required bool countOnVolumeDown,
  }) async {
    configs.add((active: active, countOnVolumeDown: countOnVolumeDown));
  }

  @override
  Future<void> dispose() => _ctrl.close();
}

class _FakeAlarmScheduler implements ZikrAlarmScheduler {
  _FakeAlarmScheduler({
    this.exactAlarmsGranted = true,
    this.launchPayload,
  });

  bool notificationsGranted = true;
  bool exactAlarmsGranted;
  String? launchPayload;

  final StreamController<ZikrAlarmResponseEvent> _controller =
      StreamController<ZikrAlarmResponseEvent>.broadcast();
  final List<List<ZikrAlarm>> syncedSnapshots = [];
  final List<({String payloadJson, int minutes})> snoozes = [];
  int cancelAllCalls = 0;

  void emitResponse(ZikrAlarmResponseEvent event) => _controller.add(event);

  @override
  Stream<ZikrAlarmResponseEvent> get responses => _controller.stream;

  @override
  Future<void> init() async {}

  @override
  Future<String?> getLaunchPayload() async => launchPayload;

  @override
  Future<ZikrAlarmPermissionStatus> getPermissionStatus() async {
    return ZikrAlarmPermissionStatus(
      notificationsGranted: notificationsGranted,
      exactAlarmsGranted: exactAlarmsGranted,
      isAndroid: true,
      isIos: false,
    );
  }

  @override
  Future<bool> requestPermissions() async => notificationsGranted;

  @override
  Future<bool> requestExactAlarmsPermission() async {
    exactAlarmsGranted = true;
    return true;
  }

  @override
  Future<void> syncAlarms({
    required List<ZikrAlarm> alarms,
    required String Function(ZikrAlarm alarm) targetTitleResolver,
    required bool useBengaliDigits,
    bool isEnglish = false,
    String Function(ZikrAlarm alarm)? alarmTitleResolver,
  }) async {
    syncedSnapshots.add(List<ZikrAlarm>.from(alarms));
  }

  @override
  Future<void> scheduleSnooze({
    required String payloadJson,
    required int minutes,
    required bool useBengaliDigits,
    bool isEnglish = false,
  }) async {
    snoozes.add((payloadJson: payloadJson, minutes: minutes));
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
  }

  Future<void> dispose() => _controller.close();
}

class _FakeReportExporter implements ReportExporter {
  final List<({String filename, String mimeType, Uint8List bytes, String? subject, String? text})>
      sharedFiles = [];
  final List<({String filename, String mimeType, Uint8List bytes})> savedFiles = [];
  final List<({String text, String? subject})> sharedTexts = [];

  @override
  Future<ReportExportResult> shareFile({
    required String filename,
    required String mimeType,
    required Uint8List bytes,
    String? subject,
    String? text,
  }) async {
    sharedFiles.add((
      filename: filename,
      mimeType: mimeType,
      bytes: bytes,
      subject: subject,
      text: text,
    ));
    return const ReportExportResult(success: true, sharedViaSheet: true);
  }

  @override
  Future<ReportExportResult> saveFile({
    required String filename,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    savedFiles.add((filename: filename, mimeType: mimeType, bytes: bytes));
    return ReportExportResult(success: true, savedPath: '/tmp/$filename');
  }

  @override
  Future<bool> shareText({
    required String text,
    String? subject,
  }) async {
    sharedTexts.add((text: text, subject: subject));
    return true;
  }
}

Future<(ZikrHiveStore, Directory)> _openTempStore() async {
  final dir = await Directory.systemTemp.createTemp('zikr_hive_test_');
  Hive.init(dir.path);
  final store = await ZikrHiveStore.openBoxes();
  return (store, dir);
}

Future<ZikrController> _createController({
  DateTime? now,
  void Function(ZikrVibrationKind kind)? onVibrate,
  ZikrAlarmScheduler? alarmScheduler,
  ReportExporter? reportExporter,
  HomeWidgetBridge? homeWidgetBridge,
}) async {
  final (store, dir) = await _openTempStore();
  addTearDown(() async {
    await store.close();
    if (dir.existsSync()) {
      await dir.delete(recursive: true);
    }
  });
  final controller = ZikrController(
    store: store,
    clock: now != null ? () => now : null,
    enablePlatformPlugins: false,
    onVibrate: onVibrate,
    alarmScheduler: alarmScheduler,
    reportExporter: reportExporter,
    homeWidgetBridge: homeWidgetBridge,
  );
  await controller.init();
  return controller;
}

class _FakeHomeWidgetBridge implements HomeWidgetBridge {
  final StreamController<void> _updatesCtrl = StreamController<void>.broadcast();
  final List<HomeWidgetSnapshot> pushedSnapshots = [];
  final List<HomeWidgetIncrementEvent> queuedIncrements = [];

  void emitWidgetUpdate() => _updatesCtrl.add(null);

  @override
  Stream<void> get widgetUpdates => _updatesCtrl.stream;

  @override
  Future<void> pushSnapshot(HomeWidgetSnapshot snapshot) async {
    pushedSnapshots.add(snapshot);
  }

  @override
  Future<List<HomeWidgetIncrementEvent>> consumePendingIncrements() async {
    if (queuedIncrements.isEmpty) return const [];
    final copy = List<HomeWidgetIncrementEvent>.from(queuedIncrements);
    queuedIncrements.clear();
    return copy;
  }

  @override
  Future<void> dispose() => _updatesCtrl.close();
}

void main() {
  group('ZikrFormatters', () {
    test('localizes Bengali and Latin digits', () {
      expect(ZikrFormatters.localizeDigits('0123456789', true), '০১২৩৪৫৬৭৮৯');
      expect(ZikrFormatters.localizeDigits('123', false), '123');
      expect(ZikrFormatters.normalizeDigits('০১২৩৪৫৬৭৮৯'), '0123456789');
      expect(ZikrFormatters.parseInt('২৫'), 25);
      expect(ZikrFormatters.parseInt(' 42 '), 42);
      expect(ZikrFormatters.parseInt('১2৩'), 123);
      expect(ZikrFormatters.parseInt(''), isNull);
      expect(ZikrFormatters.formatAverage(20.6, true), '২০.৬');
      expect(ZikrFormatters.formatAverage(144.0, true), '১৪৪');
      expect(ZikrFormatters.formatAverage(7.14, false), '7.1');
    });

    test('ZikrDigitInputFormatter accepts Bengali and English digits', () {
      final bnFormatter = ZikrDigitInputFormatter(useBengaliDigits: true);
      final enFormatter = ZikrDigitInputFormatter(useBengaliDigits: false);

      // Bengali mode keeps Bengali digits and converts ASCII digits to Bengali
      final bnTyped = bnFormatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '৫০'),
      );
      expect(bnTyped.text, '৫০');

      final asciiInBnMode = bnFormatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '12a3'),
      );
      expect(asciiInBnMode.text, '১২৩');

      // Latin mode accepts both English and Bengali digits
      final bnInLatinMode = enFormatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '৭৫'),
      );
      expect(bnInLatinMode.text, '৭৫');
      expect(ZikrFormatters.parseInt(bnInLatinMode.text), 75);
    });

    test('formats alarm time and Saturday-Friday repeat days', () {
      expect(ZikrFormatters.formatTime(6, 0, true), 'সকাল ৬:০০');
      expect(ZikrFormatters.formatTime(17, 30, true), 'বিকেল ৫:৩০');
      expect(ZikrFormatters.formatTime(21, 0, true), 'রাত ৯:০০');
      expect(ZikrFormatters.formatTime(17, 30, false), '5:30 PM');

      expect(ZikrFormatters.formatRepeatDays(kWeekdaysSatToFri), 'প্রতিদিন');
      expect(
        ZikrFormatters.formatRepeatDays([DateTime.monday, DateTime.saturday]),
        'শনি, সোম',
      );
    });

    test('calculates Saturday–Friday weeks accurately', () {
      // 2026-12-26 is Saturday
      final sat = DateTime(2026, 12, 26);
      expect(sat.weekday, DateTime.saturday);
      final week = ZikrFormatters.weekDates(sat);
      expect(week.length, 7);
      expect(week.first, DateTime(2026, 12, 26));
      expect(week.last, DateTime(2027, 1, 1));
      expect(ZikrFormatters.formatWeekRange(sat, true), '২৬/১২ – ১/১');

      // Sunday & Friday stay in the same Sat–Fri week
      expect(
        ZikrFormatters.weekStartSaturday(DateTime(2026, 12, 27)),
        DateTime(2026, 12, 26),
      );
      expect(
        ZikrFormatters.weekStartSaturday(DateTime(2027, 1, 1)),
        DateTime(2026, 12, 26),
      );
    });
  });

  group('Preset data integrity', () {
    test('contains 29 unique built-in zikrs and Fatemi combo set', () {
      expect(kBuiltinZikrs.length, 29);
      final keys = kBuiltinZikrs.map((z) => z.key).toSet();
      expect(keys.length, 29);
      expect(kDefaultFatemiCombo.totalTarget, 100);
      expect(kDefaultFatemiCombo.steps.length, 3);
    });
  });

  group('ZikrController', () {
    test('increments, guards negative, overflows past target, and undoes', () async {
      final ctrl = await _createController(now: DateTime(2026, 12, 26, 10, 0));

      expect(ctrl.currentCount, 0);
      // Decrement at 0 does nothing
      expect(await ctrl.applyDelta(-1, showFeedbackToast: true), isFalse);
      expect(ctrl.currentCount, 0);

      // Show Arabic then increment -> Arabic auto-hides
      ctrl.toggleShowArabic();
      expect(ctrl.showArabic, isTrue);
      await ctrl.applyDelta(1);
      expect(ctrl.showArabic, isFalse);
      expect(ctrl.currentCount, 1);

      // Overflow past target (33) seamlessly
      await ctrl.setSessionTarget('subhanallah', 7);
      await ctrl.applyDelta(10, showFeedbackToast: true);
      expect(ctrl.currentCount, 11);
      expect(ctrl.todayTotal, 11);
      expect(ctrl.toastHasUndo, isTrue);

      // Undo restores exact prior state
      await ctrl.undoLastAction();
      expect(ctrl.currentCount, 1);
      expect(ctrl.todayTotal, 1);

      // Reset round keeps daily/weekly/total intact
      await ctrl.resetCurrentRound();
      expect(ctrl.currentCount, 0);
      expect(ctrl.todayTotal, 1);
      expect(ctrl.allTimeTotal, 1);

      // Undo reset round restores round count
      await ctrl.undoLastAction();
      expect(ctrl.currentCount, 1);
    });

    test('Fatemi combo auto-advances across steps and completes', () async {
      final ctrl = await _createController(now: DateTime(2026, 12, 26, 10, 0));
      await ctrl.selectCombo('fatemi');
      expect(ctrl.isComboMode, isTrue);
      expect(ctrl.comboStepIndex, 0);

      final initialCompleteRev = ctrl.completedComboRevision;

      // Step 1 target is 33 -> advance to step 2
      await ctrl.applyDelta(33, showFeedbackToast: true);
      expect(ctrl.comboStepIndex, 1);
      expect(ctrl.comboStepProgress, [33, 0, 0]);

      // Spillover +40 fills step 2 (33) and puts 7 into step 3
      await ctrl.applyDelta(40, showFeedbackToast: true);
      expect(ctrl.comboStepIndex, 2);
      expect(ctrl.comboStepProgress, [33, 33, 7]);
      expect(ctrl.isComboCompleted, isFalse);

      // Remaining 27 completes the 100-count set
      await ctrl.applyDelta(27, showFeedbackToast: true);
      expect(ctrl.isComboCompleted, isTrue);
      expect(ctrl.comboCompletedCount, 100);
      expect(ctrl.completedComboRevision, initialCompleteRev + 1);
      expect(ctrl.todayTotal, 100);
    });

    test('past-day entry updates streak and last week totals, rejects future', () async {
      final ctrl = await _createController(now: DateTime(2026, 12, 26, 10, 0));
      await ctrl.applyDelta(144);
      expect(ctrl.currentStreakDays, 1);

      // Reject future date
      final rejected = await ctrl.addPastDayEntry(
        date: DateTime(2026, 12, 27),
        zikrKey: 'subhanallah',
        count: 10,
      );
      expect(rejected, isFalse);

      // Add yesterday (Friday, 2026-12-25 -> last week!)
      final added = await ctrl.addPastDayEntry(
        date: DateTime(2026, 12, 25),
        zikrKey: 'alhamdulillah',
        count: 50,
      );
      expect(added, isTrue);
      expect(ctrl.currentStreakDays, 2);
      expect(ctrl.lastWeekTotal, 50);
      expect(ctrl.thisWeekTotal, 144);
      expect(ctrl.allTimeTotal, 194);
      expect(ctrl.bestDayTotal, 144);

      // Edit past day entry and verify totals/streak recalculate
      final edited = await ctrl.setDayEntry(
        date: DateTime(2026, 12, 25),
        zikrKey: 'alhamdulillah',
        count: 80,
      );
      expect(edited, isTrue);
      expect(ctrl.lastWeekTotal, 80);
      expect(ctrl.allTimeTotal, 224);

      // Delete single entry and restore via undo
      await ctrl.deleteDayEntry(
        date: DateTime(2026, 12, 25),
        zikrKey: 'alhamdulillah',
      );
      expect(ctrl.lastWeekTotal, 0);
      expect(ctrl.currentStreakDays, 1);

      await ctrl.undoLastAction();
      expect(ctrl.lastWeekTotal, 80);
      expect(ctrl.currentStreakDays, 2);

      // Delete entire day's logs and undo
      final deletedDay = await ctrl.deleteDayLogs(DateTime(2026, 12, 25));
      expect(deletedDay, isTrue);
      expect(ctrl.dayTotal(DateTime(2026, 12, 25)), 0);
      expect(ctrl.loggedDatesForRange(ReportRange.lastWeek), isEmpty);

      await ctrl.undoLastAction();
      expect(ctrl.dayTotal(DateTime(2026, 12, 25)), 80);
      expect(ctrl.loggedDatesForRange(ReportRange.lastWeek).length, 1);
    });

    test('custom zikr, custom combo, reorder, hide/restore, and persistence work', () async {
      final (store, dir) = await _openTempStore();
      addTearDown(() async {
        await store.close();
        if (dir.existsSync()) {
          await dir.delete(recursive: true);
        }
      });
      final ctrl = ZikrController(
        store: store,
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
      );
      await ctrl.init();

      await ctrl.continueAsGuest();
      await ctrl.setTheme(ThemePreference.dark);
      await ctrl.setNumeralStyle(NumeralStyle.latin);
      await ctrl.setCounterStyle(CounterStyle.circle);
      await ctrl.setTasbihSlideDir(TasbihSlideDir.up);
      await ctrl.setSessionTarget('subhanallah', 40);
      await ctrl.addCustomZikr(
        titleBn: 'রব্বানা আতিনা',
        defaultTarget: 25,
      );
      expect(ctrl.customZikrs.length, 1);

      await ctrl.addCustomCombo(
        titleBn: 'সকালের সেট',
        steps: const [
          ZikrComboStep(zikrKey: 'subhanallah', target: 10),
          ZikrComboStep(zikrKey: 'alhamdulillah', target: 10),
        ],
      );
      expect(ctrl.allCombos.length, 2);

      await ctrl.hideBuiltinZikr('ya_hannan_ya_mannan');
      expect(ctrl.hiddenBuiltinKeys.contains('ya_hannan_ya_mannan'), isTrue);
      await ctrl.applyDelta(12);

      final regErr = await ctrl.registerLocalProfile(
        name: 'Test User',
        email: 'test@example.com',
        password: 'password123',
      );
      expect(regErr, isNull);

      // Reopen Hive boxes from disk to verify true persistence across restarts
      await store.close();
      Hive.init(dir.path);
      final reopenedStore = await ZikrHiveStore.openBoxes();
      addTearDown(reopenedStore.close);

      final reloaded = ZikrController(
        store: reopenedStore,
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
      );
      await reloaded.init();

      expect(reloaded.hasStarted, isTrue);
      expect(reloaded.isDarkMode, isTrue);
      expect(reloaded.numeralStyle, NumeralStyle.latin);
      expect(reloaded.counterStyle, CounterStyle.circle);
      expect(reloaded.tasbihSlideDir, TasbihSlideDir.up);
      expect(reloaded.getTargetForZikr('subhanallah'), 40);
      expect(reloaded.customZikrs.length, 1);
      expect(reloaded.customCombos.length, 1);
      expect(reloaded.hiddenBuiltinKeys.contains('ya_hannan_ya_mannan'), isTrue);
      expect(reloaded.todayTotal, 12);
      expect(reloaded.currentUser?.email, 'test@example.com');

      // Verify logout + login reads profile from Hive profiles box
      await reloaded.logoutToGuest();
      expect(reloaded.isGuest, isTrue);
      final loginErr = await reloaded.loginLocalProfile(
        email: 'test@example.com',
        password: 'password123',
      );
      expect(loginErr, isNull);
      expect(reloaded.currentUser?.name, 'Test User');

      // Reset counts only keeps custom zikrs, combos, and target overrides
      await reloaded.resetCountsOnly();
      expect(reloaded.todayTotal, 0);
      expect(reloaded.getTargetForZikr('subhanallah'), 40);
      expect(reloaded.customZikrs.length, 1);
      expect(reloaded.customCombos.length, 1);

      // Reset all data clears custom entries and target overrides too
      await reloaded.resetAllData();
      expect(reloaded.customZikrs, isEmpty);
      expect(reloaded.customCombos, isEmpty);
      expect(reloaded.hiddenBuiltinKeys, isEmpty);
      expect(reloaded.getTargetForZikr('subhanallah'), 33);
    });

    test('deleteCustomZikr reports impacted combos and trims or removes them cleanly',
        () async {
      final ctrl = await _createController(now: DateTime(2026, 12, 26, 10, 0));
      await ctrl.addCustomZikr(titleBn: 'বিশেষ জিকির', defaultTarget: 20);
      final customKey = ctrl.customZikrs.first.key;

      // 2-step combo (will be removed completely) + 3-step combo (will be trimmed)
      await ctrl.addCustomCombo(
        titleBn: 'দুই ধাপের সেট',
        steps: [
          ZikrComboStep(zikrKey: customKey, target: 20),
          const ZikrComboStep(zikrKey: 'subhanallah', target: 33),
        ],
      );
      await ctrl.addCustomCombo(
        titleBn: 'তিন ধাপের সেট',
        steps: [
          ZikrComboStep(zikrKey: customKey, target: 20),
          const ZikrComboStep(zikrKey: 'subhanallah', target: 33),
          const ZikrComboStep(zikrKey: 'alhamdulillah', target: 33),
        ],
      );

      final impact = ctrl.impactedCombosForCustomZikr(customKey);
      expect(impact.removed.map((c) => c.titleBn), ['দুই ধাপের সেট']);
      expect(impact.modified.map((c) => c.titleBn), ['তিন ধাপের সেট']);

      await ctrl.deleteCustomZikr(customKey);
      expect(ctrl.customZikrs, isEmpty);
      expect(ctrl.customCombos.length, 1);
      expect(ctrl.customCombos.first.titleBn, 'তিন ধাপের সেট');
      expect(ctrl.customCombos.first.steps.length, 2);
    });

    test('triggers vibration on every completed tasbih target and respects toggle', () async {
      final events = <ZikrVibrationKind>[];
      final ctrl = await _createController(
        now: DateTime(2026, 12, 26, 10, 0),
        onVibrate: events.add,
      );

      // Single zikr target completions (7, 14)
      await ctrl.setSessionTarget('subhanallah', 7);
      for (var i = 0; i < 6; i++) {
        await ctrl.applyDelta(1);
      }
      expect(events, isEmpty);

      await ctrl.applyDelta(1);
      expect(events, [ZikrVibrationKind.targetComplete]);

      await ctrl.applyDelta(7);
      expect(events, [
        ZikrVibrationKind.targetComplete,
        ZikrVibrationKind.targetComplete,
      ]);

      // Toggle OFF -> silent; Toggle ON -> short confirmation feedback
      events.clear();
      await ctrl.toggleVibration();
      expect(ctrl.vibrationEnabled, isFalse);
      await ctrl.applyDelta(7);
      expect(events, isEmpty);

      await ctrl.toggleVibration();
      expect(ctrl.vibrationEnabled, isTrue);
      expect(events, [ZikrVibrationKind.toggleFeedback]);

      // Fatemi combo: vibrates at step 1 (33), step 2 (33), combo completion at step 3 (34),
      // and subsequent round on last step (34)
      events.clear();
      await ctrl.selectCombo('fatemi');
      await ctrl.applyDelta(33);
      await ctrl.applyDelta(33);
      await ctrl.applyDelta(34);
      await ctrl.applyDelta(34);
      expect(events, [
        ZikrVibrationKind.targetComplete,
        ZikrVibrationKind.targetComplete,
        ZikrVibrationKind.comboComplete,
        ZikrVibrationKind.targetComplete,
      ]);
    });
  });

  group('Widget smoke & flow tests', () {
    testWidgets('direct launch -> counter -> arabic -> focus -> reports -> settings',
        (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // Use in-memory controller in widget test to avoid real disk I/O inside FakeAsync;
      // real Hive disk persistence is verified in the ZikrController unit tests above.
      final ctrl = ZikrController(
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
      );
      await tester.pumpWidget(ZikrApp(controller: ctrl));
      await tester.pumpAndSettle();

      // Opens directly to Main Counter screen without upfront Auth gate or guest banner
      expect(find.text('লগইন ছাড়াই শুরু করুন'), findsNothing);
      expect(find.text('অ্যাকাউন্ট খুলুন'), findsNothing);

      // Main Counter screen in Tasbih mode has identical Quick Actions + Tap-to-count
      expect(find.text('সুবহানাল্লাহ'), findsOneWidget);
      expect(find.byType(TasbihBeadLane), findsOneWidget);
      expect(find.text('+ সংখ্যা'), findsOneWidget);
      expect(find.text('ট্যাপ করুন'), findsOneWidget);
      expect(find.text('টার্গেট: ৩৩'), findsOneWidget);
      expect(find.byType(VibrationToggleButton), findsOneWidget);
      expect(ctrl.vibrationEnabled, isTrue);

      await tester.tap(find.byType(VibrationToggleButton));
      await tester.pumpAndSettle();
      expect(ctrl.vibrationEnabled, isFalse);

      // Tapping the count label area in Tasbih mode increments +1
      await tester.tap(find.text('ট্যাপ করুন'));
      await tester.pumpAndSettle();
      expect(ctrl.currentCount, 1);

      // Test Bengali & English numeral input in Bulk Add sheet while in Bengali mode
      await tester.tap(find.text('+ সংখ্যা'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '২৫');
      await tester.pumpAndSettle();
      await tester.tap(find.text('যোগ করুন'));
      await tester.pumpAndSettle();
      expect(ctrl.currentCount, 26);

      // Also verify English digits work in Bengali Numeral Mode
      await tester.tap(find.text('+ সংখ্যা'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '10');
      await tester.pumpAndSettle();
      expect(find.text('১০'), findsOneWidget);
      await tester.tap(find.text('যোগ করুন'));
      await tester.pumpAndSettle();
      expect(ctrl.currentCount, 36);

      // Quick +10 button updates count in Bengali numerals
      await tester.tap(find.text('+১০'));
      await tester.pumpAndSettle();
      expect(ctrl.currentCount, 46);
      expect(find.text('+১০ যোগ হয়েছে'), findsOneWidget);

      // Tap bead lane increments by +1
      await tester.tap(find.byType(TasbihBeadLane));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(ctrl.currentCount, 47);

      // Toggle Arabic via card chevron -> auto-hides on Space key
      await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded).last);
      await tester.pumpAndSettle();
      expect(ctrl.showArabic, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(ctrl.currentCount, 48);
      expect(ctrl.showArabic, isFalse);

      // Switch to Focus mode (Tasbih): tapping left area counts +1, toggle vibration back ON,
      // and system back closes Focus mode via PopScope before allowing normal back navigation
      await tester.tap(find.text('ফোকাস'));
      await tester.pumpAndSettle();
      expect(ctrl.focusModeOpen, isTrue);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      await tester.tap(find.text('/ ৩৩'));
      await tester.pumpAndSettle();
      expect(ctrl.currentCount, 49);
      await tester.tap(find.byType(VibrationToggleButton).last);
      await tester.pumpAndSettle();
      expect(ctrl.vibrationEnabled, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(ctrl.focusModeOpen, isFalse);
      expect(find.text('কাউন্টার'), findsOneWidget);
      final popScope = tester.widget<PopScope<dynamic>>(
        find.byWidgetPredicate((w) => w is PopScope),
      );
      expect(popScope.canPop, isTrue);

      // Switch to Reports tab: verify range-specific charts, edit & delete day log
      await tester.tap(find.text('হিসাব'));
      await tester.pumpAndSettle();
      expect(find.text('হিসাব ও রিপোর্ট'), findsOneWidget);
      expect(find.text('সপ্তাহের হিসাব'), findsOneWidget);
      expect(find.text('দৈনিক হিসাব'), findsOneWidget);
      expect(find.text('কোন জিকির কতবার'), findsOneWidget);

      // Today hides weekly bar chart; Last Week shows last week's chart; All Time shows 4-week chart
      await tester.tap(find.text('আজকে').first);
      await tester.pumpAndSettle();
      expect(find.text('সপ্তাহের হিসাব'), findsNothing);
      expect(find.text('গত ৪ সপ্তাহের হিসাব'), findsNothing);

      await tester.tap(find.text('গত সপ্তাহ').first);
      await tester.pumpAndSettle();
      expect(find.text('গত সপ্তাহের হিসাব'), findsOneWidget);

      await tester.tap(find.text('সব সময়').first);
      await tester.pumpAndSettle();
      expect(find.text('গত ৪ সপ্তাহের হিসাব'), findsOneWidget);

      await tester.tap(find.text('এই সপ্তাহ').first);
      await tester.pumpAndSettle();
      expect(find.text('সপ্তাহের হিসাব'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();
      expect(find.text('সব মুছুন'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.edit_outlined).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '৫০');
      await tester.pumpAndSettle();
      await tester.tap(find.text('সেভ করুন'));
      await tester.pumpAndSettle();
      expect(ctrl.todayTotal, 50);

      // Close detail sheet, then delete day log and undo
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('হ্যাঁ, মুছুন'));
      await tester.pumpAndSettle();
      expect(ctrl.todayTotal, 0);
      await tester.tap(find.text('ফিরিয়ে আনুন'));
      await tester.pumpAndSettle();
      expect(ctrl.todayTotal, 50);

      // Expand all 29 zikrs in breakdown
      await tester.tap(find.text('সব দেখান'));
      await tester.pumpAndSettle();
      expect(find.text('শুধু পড়াগুলো'), findsOneWidget);

      // Open Settings sheet, switch to Tap Circle + Latin numerals + Dark mode
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();
      expect(find.text('সেটিংস'), findsOneWidget);

      await tester.tap(find.text('ট্যাপ সার্কেল'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('123'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('কালো'));
      await tester.pumpAndSettle();

      // Close settings and go back to Counter tab -> identical Quick Actions & labels in Circle mode
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('কাউন্টার'));
      await tester.pumpAndSettle();

      expect(find.byType(TapCircleCounter), findsOneWidget);
      expect(find.text('+ সংখ্যা'), findsOneWidget);
      expect(find.text('ট্যাপ করুন'), findsOneWidget);
      expect(find.text('টার্গেট: 33'), findsOneWidget);
      expect(find.byType(VibrationToggleButton), findsOneWidget);
      expect(ctrl.isDarkMode, isTrue);
      expect(ctrl.useBengaliDigits, isFalse);
      expect(find.text('49'), findsWidgets);
    });

    testWidgets('opens AuthScreen on demand from Settings to sign up and sign out',
        (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ctrl = ZikrController(
        clock: () => DateTime(2026, 12, 27, 9, 0),
        enablePlatformPlugins: false,
      );
      await tester.pumpWidget(ZikrApp(controller: ctrl));
      await tester.pumpAndSettle();

      // Directly on Counter
      expect(find.text('সুবহানাল্লাহ'), findsOneWidget);

      // Open Settings -> Sign In / Sign Up opens modal AuthScreen
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('লগইন / সাইনআপ'));
      await tester.pumpAndSettle();

      expect(find.byType(AuthScreen), findsOneWidget);
      await tester.tap(find.text('অ্যাকাউন্ট খুলুন'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Kazi Azim');
      await tester.enterText(fields.at(1), 'azim@example.com');
      await tester.enterText(fields.at(2), 'secret123');
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'অ্যাকাউন্ট খুলুন'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'অ্যাকাউন্ট খুলুন'));
      await tester.pumpAndSettle();

      // Returns to Settings signed in cleanly, then can sign out to guest
      expect(find.byType(AuthScreen), findsNothing);
      expect(ctrl.isGuest, isFalse);
      expect(find.text('Kazi Azim'), findsOneWidget);
      expect(find.text('লগআউট'), findsOneWidget);

      await tester.tap(find.text('লগআউট'));
      await tester.pumpAndSettle();
      expect(ctrl.isGuest, isTrue);
      expect(find.text('লগইন / সাইনআপ'), findsOneWidget);
    });

    testWidgets('combo step editor keeps stable keys and custom zikr delete warns of combo impact',
        (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ctrl = ZikrController(
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
      );
      await ctrl.continueAsGuest();
      await ctrl.addCustomZikr(titleBn: 'কাস্টম দোয়া', defaultTarget: 25);
      final customKey = ctrl.customZikrs.first.key;
      await ctrl.addCustomCombo(
        titleBn: 'আমার সেট',
        steps: [
          ZikrComboStep(zikrKey: customKey, target: 25),
          const ZikrComboStep(zikrKey: 'subhanallah', target: 33),
        ],
      );

      await tester.pumpWidget(ZikrApp(controller: ctrl));
      await tester.pumpAndSettle();

      // Open Settings -> scroll to Arrange Zikr -> tap delete on custom zikr -> verify combo impact warning
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('জিকির লিস্ট সাজান'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.text('জিকির লিস্ট সাজান'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('জিকির লিস্ট সাজান'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('−').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('আমার সেট'), findsOneWidget);
      expect(find.textContaining('সম্পূর্ণ মুছে যাবে'), findsOneWidget);
      await tester.tap(find.text('হ্যাঁ, মুছুন'));
      await tester.pumpAndSettle();
      expect(ctrl.customZikrs, isEmpty);
      expect(ctrl.customCombos, isEmpty);

      // Close Arrange sheet (Settings sheet stays open underneath), open Combos -> New Combo -> verify stable step keys
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('জিকির সেট (পরপর পড়া)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('জিকির সেট (পরপর পড়া)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ নতুন সেট'));
      await tester.pumpAndSettle();

      // Edit step 2 target (currently ৩৩) to ৪৫, then remove step 1 -> step 2 keeps ৪৫
      final stepFields = find.byType(TextField);
      await tester.enterText(stepFields.at(2), '৪৫');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('ধাপ সরান').first);
      await tester.pumpAndSettle();
      expect(find.text('৪৫'), findsOneWidget);
    });

    test('zikr alarm presets, custom alarm, persistence, snooze, and deep-link open',
        () async {
      final scheduler = _FakeAlarmScheduler();
      addTearDown(scheduler.dispose);

      final (store, dir) = await _openTempStore();
      addTearDown(() async {
        await store.close();
        if (dir.existsSync()) {
          await dir.delete(recursive: true);
        }
      });

      final ctrl = ZikrController(
        store: store,
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
        alarmScheduler: scheduler,
      );
      await ctrl.init();

      expect(ctrl.alarms.length, 3);
      expect(ctrl.enabledAlarmCount, 0);

      // Permission denied prevents enabling
      scheduler.notificationsGranted = false;
      final denied = await ctrl.toggleAlarmEnabled('preset_morning', true);
      expect(denied, isFalse);
      expect(ctrl.enabledAlarmCount, 0);

      // Grant permission and enable morning alarm
      scheduler.notificationsGranted = true;
      expect(await ctrl.toggleAlarmEnabled('preset_morning', true), isTrue);
      expect(ctrl.enabledAlarmCount, 1);

      // Add custom alarm targeting Fatemi combo on Sat & Thu in Reminder mode with 10m snooze
      await ctrl.addAlarm(
        const ZikrAlarm(
          id: 'alm_custom_1',
          titleBn: 'দুপুরের তাসবিহ',
          hour: 13,
          minute: 15,
          enabled: true,
          targetType: 'combo',
          targetKey: 'fatemi',
          repeatDays: [DateTime.saturday, DateTime.thursday],
          mode: ZikrAlarmMode.reminder,
          snoozeMinutes: 10,
        ),
      );
      expect(ctrl.alarms.length, 4);
      expect(ctrl.enabledAlarmCount, 2);

      // Reopen Hive store and verify alarms persisted
      await store.close();
      Hive.init(dir.path);
      final reopenedStore = await ZikrHiveStore.openBoxes();
      addTearDown(reopenedStore.close);

      final nightPayload = LocalZikrAlarmScheduler.encodePayload(
        ctrl.alarms.last,
        targetTitle: 'সেট: তাসবিহে ফাতেমী',
      );
      final coldScheduler = _FakeAlarmScheduler(launchPayload: nightPayload);
      addTearDown(coldScheduler.dispose);

      final reloaded = ZikrController(
        store: reopenedStore,
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
        alarmScheduler: coldScheduler,
      );
      await reloaded.init();

      expect(reloaded.alarms.length, 4);
      expect(reloaded.enabledAlarmCount, 2);
      // Cold launch payload opened Fatemi combo & showed snooze prompt
      expect(reloaded.hasStarted, isTrue);
      expect(reloaded.activeComboKey, 'fatemi');
      expect(reloaded.activeSnoozePrompt?.snoozeMinutes, 10);

      // Snoozing from active prompt schedules 10-minute snooze
      await reloaded.snoozeActivePrompt();
      expect(coldScheduler.snoozes.length, 1);
      expect(coldScheduler.snoozes.first.minutes, 10);
      expect(reloaded.activeSnoozePrompt, isNull);

      // Background/notification-action snooze schedules snooze cleanly
      final morningPayload = LocalZikrAlarmScheduler.encodePayload(
        reloaded.alarms.first,
        targetTitle: 'সুবহানাল্লাহি ওয়া বিহামদিহি',
      );
      coldScheduler.emitResponse(
        ZikrAlarmResponseEvent(
          payload: morningPayload,
          actionId: LocalZikrAlarmScheduler.actionSnooze,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(coldScheduler.snoozes.length, 2);
      expect(coldScheduler.snoozes.last.minutes, 5);

      // Delete custom alarm
      await reloaded.deleteAlarm('alm_custom_1');
      expect(reloaded.alarms.length, 3);
    });

    testWidgets('Zikr Alarm sheet toggles presets, creates custom alarm, and snoozes',
        (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final scheduler = _FakeAlarmScheduler(exactAlarmsGranted: false);
      addTearDown(scheduler.dispose);

      final ctrl = ZikrController(
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
        alarmScheduler: scheduler,
      );
      await ctrl.continueAsGuest();

      await tester.pumpWidget(ZikrApp(controller: ctrl));
      await tester.pumpAndSettle();

      // Open Zikr Alarm sheet from TopBar icon
      await tester.tap(find.byTooltip('জিকির অ্যালার্ম'));
      await tester.pumpAndSettle();

      expect(find.text('Zikr Alarm'), findsOneWidget);
      expect(find.text('সকালের জিকির'), findsOneWidget);
      expect(find.text('সন্ধ্যার জিকির'), findsOneWidget);
      expect(find.text('রাতের জিকির'), findsOneWidget);
      expect(find.text('Custom Zikr Alarm'), findsOneWidget);
      expect(find.textContaining('Exact Alarm'), findsWidgets);

      // Toggle morning preset alarm ON
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(ctrl.enabledAlarmCount, 1);

      // Open Custom Zikr Alarm editor
      await tester.tap(find.text('+ নতুন অ্যালার্ম'));
      await tester.pumpAndSettle();
      expect(find.text('নতুন জিকির অ্যালার্ম'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'চাশতের জিকির');
      final scrollable = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('সাধারণ রিমাইন্ডার'),
        150,
        scrollable: scrollable,
      );
      await tester.tap(find.text('সাধারণ রিমাইন্ডার'));
      await tester.scrollUntilVisible(
        find.text('১০ মিঃ'),
        150,
        scrollable: scrollable,
      );
      await tester.tap(find.text('১০ মিঃ'));
      await tester.scrollUntilVisible(
        find.text('সেভ করুন'),
        150,
        scrollable: scrollable,
      );
      await tester.tap(find.text('সেভ করুন'));
      await tester.pumpAndSettle();

      expect(ctrl.alarms.length, 4);
      expect(ctrl.alarms.last.titleBn, 'চাশতের জিকির');
      expect(ctrl.alarms.last.mode, ZikrAlarmMode.reminder);
      expect(ctrl.alarms.last.snoozeMinutes, 10);

      // Close alarm sheet, simulate tapping notification -> opens Zikr & shows in-app snooze banner
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();

      await ctrl.handleAlarmResponse(
        ZikrAlarmResponseEvent(
          payload: LocalZikrAlarmScheduler.encodePayload(
            ctrl.alarms.last,
            targetTitle: 'সুবহানাল্লাহ',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('স্নুজ (১০ মিঃ)'), findsOneWidget);
      await tester.tap(find.text('স্নুজ (১০ মিঃ)'));
      await tester.pumpAndSettle();
      expect(scheduler.snoozes.length, 1);
      expect(scheduler.snoozes.first.minutes, 10);
    });

    test('volume button counting supports Up, optional Down, route/lifecycle guards, and Hive persistence',
        () async {
      final volume = _FakeVolumeButtonListener();
      final (store, dir) = await _openTempStore();
      addTearDown(() async {
        await store.close();
        if (dir.existsSync()) {
          await dir.delete(recursive: true);
        }
      });

      final ctrl = ZikrController(
        store: store,
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
        volumeListener: volume,
      );
      await ctrl.init();
      await ctrl.continueAsGuest();

      // Disabled initially -> presses ignored
      expect(ctrl.volumeButtonCounting, isFalse);
      volume.press(VolumeButtonDirection.up);
      await Future<void>.delayed(Duration.zero);
      expect(ctrl.currentCount, 0);

      // Enable volume button counting -> Volume Up increments, Volume Down ignored
      await ctrl.setVolumeButtonCounting(true);
      expect(ctrl.isVolumeCountingActive, isTrue);
      expect(volume.configs.last, (active: true, countOnVolumeDown: false));

      volume.press(VolumeButtonDirection.up);
      await Future<void>.delayed(Duration.zero);
      expect(ctrl.currentCount, 1);

      volume.press(VolumeButtonDirection.down);
      await Future<void>.delayed(Duration.zero);
      expect(ctrl.currentCount, 1);

      // Enable optional Volume Down counting -> Volume Down increments too
      await ctrl.setVolumeDownCounts(true);
      expect(volume.configs.last, (active: true, countOnVolumeDown: true));
      volume.press(VolumeButtonDirection.down);
      await Future<void>.delayed(Duration.zero);
      expect(ctrl.currentCount, 2);

      // Works in Focus Mode
      ctrl.setFocusMode(true);
      volume.press(VolumeButtonDirection.up);
      await Future<void>.delayed(Duration.zero);
      expect(ctrl.currentCount, 3);
      ctrl.setFocusMode(false);

      // Paused when on Reports tab, modal route, or app backgrounded
      ctrl.setTabIndex(1);
      expect(ctrl.isVolumeCountingActive, isFalse);
      volume.press(VolumeButtonDirection.up);
      await Future<void>.delayed(Duration.zero);
      expect(ctrl.currentCount, 3);

      ctrl.setTabIndex(0);
      ctrl.setVolumeRouteActive(false);
      expect(ctrl.isVolumeCountingActive, isFalse);
      ctrl.setVolumeRouteActive(true);
      ctrl.setAppForegroundActive(false);
      expect(ctrl.isVolumeCountingActive, isFalse);
      ctrl.setAppForegroundActive(true);
      expect(ctrl.isVolumeCountingActive, isTrue);

      // Reopen Hive store and verify preferences persisted
      await store.close();
      ctrl.dispose();
      Hive.init(dir.path);
      final reopenedStore = await ZikrHiveStore.openBoxes();
      addTearDown(reopenedStore.close);

      final volume2 = _FakeVolumeButtonListener();
      final reloaded = ZikrController(
        store: reopenedStore,
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
        volumeListener: volume2,
      );
      await reloaded.init();
      expect(reloaded.volumeButtonCounting, isTrue);
      expect(reloaded.volumeDownCounts, isTrue);
      expect(reloaded.isVolumeCountingActive, isTrue);
      expect(volume2.configs.last, (active: true, countOnVolumeDown: true));
      reloaded.dispose();
    });

    testWidgets('Eyes-Free volume counting works across Settings, Counter, and Focus Mode',
        (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final volume = _FakeVolumeButtonListener();
      addTearDown(volume.dispose);
      final ctrl = ZikrController(
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
        volumeListener: volume,
      );
      await ctrl.continueAsGuest();

      await tester.pumpWidget(ZikrApp(controller: ctrl));
      await tester.pumpAndSettle();

      // Enable Volume Button Counting & Volume Down option in Settings
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();
      final scrollable = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('ভলিউম বাটনে গণনা (Eyes-Free)'),
        150,
        scrollable: scrollable,
      );
      await tester.ensureVisible(find.text('ভলিউম বাটনে গণনা (Eyes-Free)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ভলিউম বাটনে গণনা (Eyes-Free)'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Volume Down দিয়েও বাড়ান'),
        150,
        scrollable: scrollable,
      );
      await tester.ensureVisible(find.text('Volume Down দিয়েও বাড়ান'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Volume Down দিয়েও বাড়ান'));
      await tester.pumpAndSettle();

      // While Settings modal is open, route guard pauses volume counting
      expect(ctrl.isVolumeCountingActive, isFalse);

      // Close Settings -> active on Counter screen
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(ctrl.isVolumeCountingActive, isTrue);
      expect(find.textContaining('ভলিউম গণনা চালু (Up / Down)'), findsOneWidget);

      volume.press(VolumeButtonDirection.up);
      volume.press(VolumeButtonDirection.down);
      await tester.pumpAndSettle();
      expect(ctrl.currentCount, 2);

      // Enter Focus Mode -> counts via Volume Up & toggles cleanly via Focus pill
      await tester.tap(find.text('ফোকাস'));
      await tester.pumpAndSettle();
      expect(find.text('ভলিউম গণনা চালু (Up / Down)'), findsOneWidget);

      volume.press(VolumeButtonDirection.up);
      await tester.pumpAndSettle();
      expect(ctrl.currentCount, 3);

      await tester.tap(find.text('ভলিউম গণনা চালু (Up / Down)'));
      await tester.pumpAndSettle();
      expect(ctrl.volumeButtonCounting, isFalse);
      expect(find.text('ভলিউম বাটনে গণনা (Eyes-Free)'), findsOneWidget);
    });

    test('favourite zikrs pin, unpin, clean up on hide/delete, and persist in Hive',
        () async {
      final (store, dir) = await _openTempStore();
      addTearDown(() async {
        await store.close();
        if (dir.existsSync()) {
          await dir.delete(recursive: true);
        }
      });

      final ctrl = ZikrController(
        store: store,
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
      );
      await ctrl.init();

      expect(ctrl.favoriteZikrs, isEmpty);
      expect(ctrl.isCurrentZikrFavorite, isFalse);

      // Pin active zikr (subhanallah) and a second zikr (astaghfirullah)
      await ctrl.toggleFavoriteZikr('subhanallah');
      expect(ctrl.isCurrentZikrFavorite, isTrue);
      await ctrl.toggleFavoriteZikr('astaghfirullah');
      expect(
        ctrl.favoriteZikrs.map((z) => z.key),
        ['astaghfirullah', 'subhanallah'],
      );

      // Add and pin custom zikr, then reopen Hive and verify order persisted
      await ctrl.addCustomZikr(titleBn: 'আমার বিশেষ জিকির');
      final customKey = ctrl.customZikrs.first.key;
      await ctrl.toggleFavoriteZikr(customKey);

      await store.close();
      Hive.init(dir.path);
      final reopenedStore = await ZikrHiveStore.openBoxes();
      addTearDown(reopenedStore.close);

      final reloaded = ZikrController(
        store: reopenedStore,
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
      );
      await reloaded.init();

      expect(
        reloaded.favoriteZikrs.map((z) => z.key),
        [customKey, 'astaghfirullah', 'subhanallah'],
      );

      // Hiding built-in or deleting custom removes from favorites cleanly
      await reloaded.hideBuiltinZikr('astaghfirullah');
      await reloaded.deleteCustomZikr(customKey);
      expect(reloaded.favoriteZikrs.map((z) => z.key), ['subhanallah']);

      // Unpin and verify empty
      await reloaded.toggleFavoriteZikr('subhanallah');
      expect(reloaded.favoriteZikrs, isEmpty);
    });

    testWidgets('favourite zikrs can be pinned from card/picker and viewed separately',
        (tester) async {
      tester.view.physicalSize = const Size(430, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ctrl = ZikrController(
        clock: () => DateTime(2026, 12, 26, 10, 0),
        enablePlatformPlugins: false,
      );
      await ctrl.continueAsGuest();

      await tester.pumpWidget(ZikrApp(controller: ctrl));
      await tester.pumpAndSettle();

      // Pin active Zikr directly from ZikrCard star button
      await tester.tap(find.byTooltip('Favourite পিন করুন'));
      await tester.pumpAndSettle();
      expect(ctrl.isCurrentZikrFavorite, isTrue);
      // Quick-switch favourite strip appears
      expect(find.byIcon(Icons.star_rounded), findsNWidgets(2));

      // Open Zikr Picker -> see Pinned section + pin second zikr (আলহামদুলিল্লাহ)
      await tester.tap(find.text('সুবহানাল্লাহ').first);
      await tester.pumpAndSettle();
      expect(find.text('পছন্দের জিকির (Pinned)'), findsOneWidget);
      expect(find.text('Favourite (১)'), findsOneWidget);

      await tester.tap(find.byTooltip('Favourite পিন করুন').first);
      await tester.pumpAndSettle();
      expect(find.text('Favourite (২)'), findsOneWidget);

      // Switch to separate Favourite tab -> shows only pinned items
      await tester.tap(find.text('Favourite (২)'));
      await tester.pumpAndSettle();
      expect(find.text('জিকির সেট (পরপর পড়া)'), findsNothing);
      expect(find.text('সবার জন্য সাধারণ জিকির'), findsNothing);
      final sheetFinder = find.byType(BottomSheet);
      expect(
        find.descendant(of: sheetFinder, matching: find.text('সুবহানাল্লাহ')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('আলহামদুলিল্লাহ')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('আল্লাহু আকবার')),
        findsNothing,
      );

      // Select আলহামদুলিল্লাহ from Favourite tab -> switches active Zikr
      await tester.tap(
        find.descendant(of: sheetFinder, matching: find.text('আলহামদুলিল্লাহ')),
      );
      await tester.pumpAndSettle();
      expect(ctrl.activeZikrKey, 'alhamdulillah');

      // Use quick strip chip on Counter screen to switch back to সুবহানাল্লাহ in 1 tap
      await tester.tap(find.text('সুবহানাল্লাহ').last);
      await tester.pumpAndSettle();
      expect(ctrl.activeZikrKey, 'subhanallah');
    });

    test('monthly formatters, calendar calculations, CSV export, and summary text work',
        () async {
      expect(ZikrFormatters.daysInMonth(2024, DateTime.february), 29);
      expect(ZikrFormatters.daysInMonth(2026, DateTime.december), 31);
      expect(
        ZikrFormatters.formatMonthYear(DateTime(2026, 12, 1), true),
        'ডিসেম্বর ২০২৬',
      );
      expect(
        ZikrFormatters.saturdayFirstColumnIndex(DateTime.saturday),
        0,
      );
      expect(
        ZikrFormatters.saturdayFirstColumnIndex(DateTime.friday),
        6,
      );
      expect(ZikrFormatters.formatCompactCount(1250, true), '১.৩k');
      expect(ZikrFormatters.escapeCsvField('সুবহানাল্লাহ, (১)'), '"সুবহানাল্লাহ, (১)"');
      expect(ZikrFormatters.escapeCsvField('Say "Alhamdulillah"'), '"Say ""Alhamdulillah"""');

      final exporter = _FakeReportExporter();
      final ctrl = await _createController(
        now: DateTime(2026, 12, 27, 9, 0),
        reportExporter: exporter,
      );

      // Seed November & December logs + custom Zikr with comma in title for CSV escaping
      await ctrl.addCustomZikr(titleBn: 'যিকির, ১', defaultTarget: 33);
      final customKey = ctrl.customZikrs.first.key;
      await ctrl.addPastDayEntry(
        date: DateTime(2026, 11, 15),
        zikrKey: 'alhamdulillah',
        count: 500,
      );
      await ctrl.addPastDayEntry(
        date: DateTime(2026, 12, 10),
        zikrKey: customKey,
        count: 120,
      );
      await ctrl.applyDelta(144); // Dec 27

      expect(ctrl.isViewingCurrentReportMonth, isTrue);
      expect(ctrl.canGoToNextReportMonth, isFalse);
      expect(ctrl.rangeTotal(ReportRange.thisMonth), 264);
      expect(ctrl.monthActiveDaysCount(ctrl.effectiveReportMonth), 2);
      expect(ctrl.monthBestDay(ctrl.effectiveReportMonth).count, 144);
      // 27 elapsed days in Dec 2026
      expect(ctrl.monthElapsedDays(ctrl.effectiveReportMonth), 27);
      expect(ctrl.monthDailyAverage(ctrl.effectiveReportMonth), closeTo(264 / 27, 0.01));
      expect(ctrl.loggedDatesForRange(ReportRange.thisMonth).length, 2);

      // Shift to November 2026 -> cannot shift past Dec 2026
      ctrl.shiftReportMonth(-1);
      expect(ctrl.isViewingCurrentReportMonth, isFalse);
      expect(ctrl.canGoToNextReportMonth, isTrue);
      expect(ctrl.rangeTotal(ReportRange.thisMonth), 500);
      ctrl.shiftReportMonth(5);
      expect(ctrl.isViewingCurrentReportMonth, isTrue);

      // CSV export checks chronological rows + proper quoting
      final monthCsv = ctrl.buildCsvExport(range: ReportRange.thisMonth);
      expect(monthCsv, startsWith('Date,Weekday,Zikr,Count\n'));
      expect(monthCsv, contains('2026-12-10,বৃহঃ,"যিকির, ১",120'));
      expect(monthCsv, contains('2026-12-27,রবি,সুবহানাল্লাহ,144'));
      expect(monthCsv, isNot(contains('2026-11-15')));

      final allCsv = ctrl.buildCsvExport(range: ReportRange.allTime);
      expect(allCsv, contains('2026-11-15,রবি,আলহামদুলিল্লাহ,500'));

      // Share & Save CSV trigger exporter with UTF-8 BOM
      final shareRes = await ctrl.shareCsvExport(range: ReportRange.thisMonth);
      expect(shareRes.success, isTrue);
      expect(exporter.sharedFiles.length, 1);
      expect(exporter.sharedFiles.first.filename, 'zikr_report_2026-12.csv');
      expect(exporter.sharedFiles.first.bytes.take(3), [0xEF, 0xBB, 0xBF]);

      final saveRes = await ctrl.saveCsvExport(range: ReportRange.allTime);
      expect(saveRes.success, isTrue);
      expect(exporter.savedFiles.length, 1);

      final summary = ctrl.buildSummaryShareText(ReportRange.thisMonth);
      expect(summary, contains('ডিসেম্বর ২০২৬'));
      expect(summary, contains('২৬৪ বার'));
      expect(summary, contains('মাসে সক্রিয় দিন: ২/৩১ দিন'));
    });

    testWidgets(
        'monthly report tab renders heatmap calendar, edit/delete, CSV export sheet, and summary card',
        (tester) async {
      tester.view.physicalSize = const Size(430, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final exporter = _FakeReportExporter();
      final ctrl = ZikrController(
        clock: () => DateTime(2026, 12, 27, 9, 0),
        enablePlatformPlugins: false,
        reportExporter: exporter,
      );
      await ctrl.continueAsGuest();
      await ctrl.addPastDayEntry(
        date: DateTime(2026, 11, 12),
        zikrKey: 'alhamdulillah',
        count: 500,
      );
      await ctrl.addPastDayEntry(
        date: DateTime(2026, 12, 10),
        zikrKey: 'subhanallah',
        count: 120,
      );
      await ctrl.applyDelta(144); // Dec 27

      await tester.pumpWidget(ZikrApp(controller: ctrl));
      await tester.pumpAndSettle();

      // Open Reports tab and switch to 'এই মাস'
      await tester.tap(find.text('হিসাব'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('এই মাস').first);
      await tester.pumpAndSettle();

      expect(find.byType(MonthlyHeatmapCard), findsOneWidget);
      expect(find.text('মাসিক ক্যালেন্ডার হিটম্যাপ'), findsOneWidget);
      expect(find.text('ডিসেম্বর ২০২৬'), findsOneWidget);
      expect(find.text('২৬৪ বার'), findsOneWidget);
      expect(find.text('সক্রিয়: ২/৩১ দিন'), findsOneWidget);
      expect(find.text('সক্রিয় ২ দিন · সেরা ১৪৪'), findsOneWidget);

      // Both Dec 10 (120) and Dec 27 (144) daily counts appear inside the heatmap
      expect(find.text('১২০'), findsOneWidget);
      expect(find.text('১৪৪'), findsWidgets);

      // Tap Dec 10 cell -> inline Selected Day panel updates & opens Edit Sheet
      await tester.ensureVisible(find.text('১২০'));
      await tester.tap(find.text('১২০'));
      await tester.pumpAndSettle();
      expect(find.text('১০ ডিসেম্বর ২০২৬ · বৃহঃ'), findsOneWidget);
      expect(find.text('মোট: ১২০ বার · ১টি জিকির'), findsOneWidget);

      await tester.ensureVisible(find.text('এডিট').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('এডিট').first);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('১০/১২/২০২৬ · বৃহঃ'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byIcon(Icons.edit_outlined).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '200');
      await tester.pumpAndSettle();
      await tester.tap(find.text('সেভ করুন'));
      await tester.pumpAndSettle();
      expect(ctrl.dayTotal(DateTime(2026, 12, 10)), 200);
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();

      // Tap empty past day (Dec 5) -> panel offers '+ যোগ করুন'
      final dec5Finder = find.descendant(
        of: find.byType(MonthlyHeatmapCard),
        matching: find.text('৫'),
      );
      await tester.ensureVisible(dec5Finder);
      await tester.tap(dec5Finder);
      await tester.pumpAndSettle();
      expect(find.text('এই তারিখে কোনো জিকিরের হিসাব নেই'), findsOneWidget);
      expect(find.text('যোগ করুন'), findsOneWidget);

      // Delete Dec 10 directly from Selected Day panel after selecting it again
      final cell200 = find.descendant(
        of: find.byType(MonthlyHeatmapCard),
        matching: find.text('২০০'),
      );
      await tester.ensureVisible(cell200);
      await tester.tap(cell200);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byTooltip('নির্বাচিত দিনের হিসাব মুছুন'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('নির্বাচিত দিনের হিসাব মুছুন'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('হ্যাঁ, মুছুন'));
      await tester.pumpAndSettle();
      expect(ctrl.dayTotal(DateTime(2026, 12, 10)), 0);

      // Navigate to previous month (Nov 2026) and return to current month
      await tester.ensureVisible(find.byTooltip('আগের মাস'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('আগের মাস'));
      await tester.pumpAndSettle();
      expect(find.text('নভেম্বর ২০২৬'), findsOneWidget);
      expect(find.text('৫০০ বার'), findsOneWidget);
      await tester.tap(find.text('এই মাসে ফিরে যান'));
      await tester.pumpAndSettle();
      expect(find.text('ডিসেম্বর ২০২৬'), findsOneWidget);

      // Open CSV Export sheet -> switch to All Time -> share CSV
      await tester.ensureVisible(find.text('CSV এক্সপোর্ট'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CSV এক্সপোর্ট'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Date,Weekday,Zikr,Count'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('সব সময়'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('CSV ফাইল শেয়ার করুন'));
      await tester.pumpAndSettle();
      expect(exporter.sharedFiles.length, 1);
      expect(exporter.sharedFiles.first.mimeType, 'text/csv');
      expect(
        String.fromCharCodes(exporter.sharedFiles.first.bytes.skip(3)),
        contains('2026-11-12'),
      );

      // Open Shareable Summary Card sheet -> toggle card theme -> share PNG + text
      await tester.ensureVisible(find.text('সামারি কার্ড'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('সামারি কার্ড'));
      await tester.pumpAndSettle();
      expect(find.text('শেয়ারযোগ্য সামারি কার্ড'), findsOneWidget);
      expect(find.byType(ZikrSummaryCard), findsOneWidget);
      expect(find.text('মাসিক অ্যাক্টিভিটি হিটম্যাপ'), findsOneWidget);

      await tester.tap(find.text('গাঢ় কার্ড'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('টেক্সট শেয়ার'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('টেক্সট শেয়ার'));
      await tester.pumpAndSettle();
      expect(exporter.sharedTexts.length, 1);
      expect(exporter.sharedTexts.first.text, contains('ডিসেম্বর ২০২৬'));

      // Also test PNG capture & share via fake exporter
      await tester.ensureVisible(find.text('সামারি কার্ড'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('সামারি কার্ড'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('কার্ড ছবি হিসেবে শেয়ার করুন'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('কার্ড ছবি হিসেবে শেয়ার করুন'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();
      expect(exporter.sharedFiles.any((f) => f.mimeType == 'image/png'), isTrue);
    });

    test(
        'per-tap haptic defaults off, fires tapHaptic per forward tap, prioritizes targetComplete, and persists OLED + perTapHaptic in Hive',
        () async {
      final events = <ZikrVibrationKind>[];
      final (store, dir) = await _openTempStore();
      addTearDown(() async {
        await store.close();
        if (dir.existsSync()) await dir.delete(recursive: true);
      });

      final ctrl = ZikrController(
        store: store,
        clock: () => DateTime(2026, 12, 27, 8, 30),
        enablePlatformPlugins: false,
        onVibrate: events.add,
      );
      await ctrl.init();

      // Defaults: target vibration ON, per-tap haptic OFF, light theme
      expect(ctrl.vibrationEnabled, isTrue);
      expect(ctrl.perTapHaptic, isFalse);
      expect(ctrl.themePreference, ThemePreference.light);
      expect(ZikrColors.oled.bg, const Color(0xFF000000));
      expect(ZikrColors.oled.outerBg, const Color(0xFF000000));

      await ctrl.setSessionTarget('subhanallah', 5);
      await ctrl.applyDelta(1);
      await ctrl.applyDelta(1);
      await ctrl.applyDelta(1);
      expect(events, isEmpty);

      // Completing target triggers only targetComplete
      await ctrl.applyDelta(2);
      expect(events, [ZikrVibrationKind.targetComplete]);

      // Enable per-tap haptic -> subtle preview fires, then per-tap fires until target
      events.clear();
      await ctrl.setPerTapHaptic(true);
      expect(ctrl.perTapHaptic, isTrue);
      expect(events, [ZikrVibrationKind.tapHaptic]);

      events.clear();
      await ctrl.applyDelta(1); // 6
      await ctrl.applyDelta(1); // 7
      await ctrl.applyDelta(1); // 8
      await ctrl.applyDelta(1); // 9
      await ctrl.applyDelta(1); // 10 (target!)
      expect(events, [
        ZikrVibrationKind.tapHaptic,
        ZikrVibrationKind.tapHaptic,
        ZikrVibrationKind.tapHaptic,
        ZikrVibrationKind.tapHaptic,
        ZikrVibrationKind.targetComplete,
      ]);

      // Decrement (-1) stays silent
      events.clear();
      await ctrl.applyDelta(-1);
      expect(events, isEmpty);

      // Master vibration mute silences taps while keeping perTapHaptic saved;
      // re-enabling perTapHaptic turns master vibration back on cleanly.
      await ctrl.setVibrationEnabled(false);
      await ctrl.applyDelta(1);
      expect(events, isEmpty);
      expect(ctrl.perTapHaptic, isTrue);

      await ctrl.setPerTapHaptic(false);
      expect(ctrl.perTapHaptic, isFalse);
      await ctrl.setPerTapHaptic(true);
      expect(ctrl.vibrationEnabled, isTrue);
      expect(events, [ZikrVibrationKind.tapHaptic]);

      // Cycle themes: light -> dark -> oled -> light, then select OLED
      await ctrl.toggleTheme();
      expect(ctrl.themePreference, ThemePreference.dark);
      expect(ctrl.isDarkMode, isTrue);
      expect(ctrl.isOledMode, isFalse);

      await ctrl.toggleTheme();
      expect(ctrl.themePreference, ThemePreference.oled);
      expect(ctrl.isDarkMode, isTrue);
      expect(ctrl.isOledMode, isTrue);

      await ctrl.toggleTheme();
      expect(ctrl.themePreference, ThemePreference.light);

      await ctrl.setTheme(ThemePreference.oled);

      // Reopen Hive store to verify persistence across restarts
      await store.close();
      Hive.init(dir.path);
      final reopenedStore = await ZikrHiveStore.openBoxes();
      addTearDown(reopenedStore.close);

      final reloaded = ZikrController(
        store: reopenedStore,
        clock: () => DateTime(2026, 12, 27, 8, 30),
        enablePlatformPlugins: false,
      );
      await reloaded.init();
      expect(reloaded.perTapHaptic, isTrue);
      expect(reloaded.themePreference, ThemePreference.oled);
      expect(reloaded.isOledMode, isTrue);
    });

    testWidgets(
        'settings toggles per-tap haptic and applies Pure Black OLED (#000000) theme',
        (tester) async {
      tester.view.physicalSize = const Size(430, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final events = <ZikrVibrationKind>[];
      final ctrl = ZikrController(
        clock: () => DateTime(2026, 12, 27, 8, 30),
        enablePlatformPlugins: false,
        onVibrate: events.add,
      );
      await ctrl.continueAsGuest();

      await tester.pumpWidget(ZikrApp(controller: ctrl));
      await tester.pumpAndSettle();

      // Default: tap does NOT trigger per-tap haptic
      await tester.tap(find.text('ট্যাপ করুন'));
      await tester.pumpAndSettle();
      expect(events, isEmpty);

      // Open Settings -> select OLED (#000000) & turn Per-Tap Haptic ON
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();

      await tester.tap(find.text('OLED'));
      await tester.pumpAndSettle();
      expect(ctrl.themePreference, ThemePreference.oled);
      expect(ctrl.isOledMode, isTrue);
      expect(find.text('Pure Black OLED (#000000)'), findsOneWidget);

      await tester.ensureVisible(find.text('প্রতি ট্যাপে হ্যাপটিক (Per-Tap)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('প্রতি ট্যাপে হ্যাপটিক (Per-Tap)'));
      await tester.pumpAndSettle();
      expect(ctrl.perTapHaptic, isTrue);
      expect(events, [ZikrVibrationKind.tapHaptic]);

      // Close settings -> verify Scaffold background is true #000000 black
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, const Color(0xFF000000));

      // Tapping Counter and Focus Mode triggers subtle tapHaptic
      events.clear();
      await tester.tap(find.text('ট্যাপ করুন'));
      await tester.pumpAndSettle();
      expect(events, [ZikrVibrationKind.tapHaptic]);

      await tester.tap(find.text('ফোকাস'));
      await tester.pumpAndSettle();
      events.clear();
      await tester.tap(find.text('/ ৩৩'));
      await tester.pumpAndSettle();
      expect(events, [ZikrVibrationKind.tapHaptic]);

      // Close Focus Mode -> TopBar theme button cycles OLED back to Light
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.wb_sunny_outlined));
      await tester.pumpAndSettle();
      expect(ctrl.themePreference, ThemePreference.light);
    });
  });

  group('Optional English UI Mode', () {
    test(
        'provides English translations for all 29 built-in Zikrs and persists language choice in Hive',
        () async {
      // Every built-in Zikr has English transliteration, meaning, and virtue
      expect(kBuiltinZikrs.length, 29);
      for (final item in kBuiltinZikrs) {
        final tr = kBuiltinZikrEn[item.key];
        expect(tr, isNotNull, reason: 'Missing English entry for ${item.key}');
        expect(tr!.title.trim(), isNotEmpty);
        expect(tr.meaning.trim(), isNotEmpty);
        expect(tr.virtue.trim(), isNotEmpty);
      }

      final (store, dir) = await _openTempStore();
      var alive = true;
      addTearDown(() async {
        if (alive) {
          await store.close();
        }
        if (dir.existsSync()) {
          await dir.delete(recursive: true);
        }
      });

      final bridge = _FakeHomeWidgetBridge();
      final ctrl = ZikrController(
        store: store,
        clock: () => DateTime(2026, 12, 27, 9, 0),
        enablePlatformPlugins: false,
        homeWidgetBridge: bridge,
      );
      await ctrl.init();
      expect(ctrl.appLanguage, AppLanguage.bn);
      expect(ctrl.numeralStyle, NumeralStyle.bengali);

      // Switching to English auto-switches numerals to Latin and localizes domain content
      await ctrl.setLanguage(AppLanguage.en);
      await ctrl.applyDelta(2);
      expect(ctrl.appLanguage, AppLanguage.en);
      expect(ctrl.isEnglish, isTrue);
      expect(ctrl.numeralStyle, NumeralStyle.latin);
      expect(ctrl.zikrTitle(ctrl.currentZikr), 'SubhanAllah');
      expect(ctrl.zikrMeaning(ctrl.currentZikr),
          'Glory be to Allah (He is free from every imperfection).');
      expect(ctrl.comboTitle(kDefaultFatemiCombo), 'Tasbih Fatimi');
      expect(ctrl.alarmTitle(ctrl.alarms.first), 'Morning Zikr');
      final csv = ctrl.buildCsvExport(range: ReportRange.today);
      expect(csv, contains('Date,Weekday,Zikr,Count'));
      expect(csv, contains('SubhanAllah'));
      expect(
        ctrl.buildSummaryShareText(ReportRange.today),
        contains('Zikr Summary'),
      );
      expect(bridge.pushedSnapshots.last.isEnglish, isTrue);
      expect(bridge.pushedSnapshots.last.activeTitle, 'SubhanAllah');

      // User can independently re-enable Bengali numerals while staying in English UI
      await ctrl.setNumeralStyle(NumeralStyle.bengali);
      expect(ctrl.isEnglish, isTrue);
      expect(ctrl.useBengaliDigits, isTrue);

      // Reopen Hive store to confirm persistence across restarts
      alive = false;
      await store.close();
      Hive.init(dir.path);
      final reopened = await ZikrHiveStore.openBoxes();
      addTearDown(reopened.close);

      final reloaded = ZikrController(
        store: reopened,
        clock: () => DateTime(2026, 12, 27, 9, 5),
        enablePlatformPlugins: false,
      );
      await reloaded.init();
      expect(reloaded.appLanguage, AppLanguage.en);
      expect(reloaded.numeralStyle, NumeralStyle.bengali);
    });

    testWidgets(
        'switching to English in Settings translates Counter, Reports, Heatmap & Alarms UI',
        (tester) async {
      tester.view.physicalSize = const Size(430, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final ctrl = ZikrController(
        clock: () => DateTime(2026, 12, 27, 9, 30),
        enablePlatformPlugins: false,
      );
      await ctrl.continueAsGuest();

      await tester.pumpWidget(ZikrApp(controller: ctrl));
      await tester.pumpAndSettle();

      // Open Settings and choose English
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      // Close Settings -> Counter view & Nav bar are in English
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
      expect(find.text('SubhanAllah'), findsWidgets);
      expect(find.text('Tap to count'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);
      expect(find.text('Focus'), findsOneWidget);

      await tester.tap(find.text('Tap to count'));
      await tester.pumpAndSettle();
      expect(ctrl.currentCount, 1);

      // Navigate to Reports & Monthly Heatmap
      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();
      expect(find.text('Analytics & Reports'), findsOneWidget);
      expect(find.text('CSV Export'), findsOneWidget);
      expect(find.text('Summary Card'), findsOneWidget);

      await tester.tap(find.text('This Month'));
      await tester.pumpAndSettle();
      expect(find.text('Monthly Activity Calendar'), findsOneWidget);

      // Open Alarms sheet -> verify English alarm titles
      await tester.tap(find.byTooltip('Zikr Alarms'));
      await tester.pumpAndSettle();
      expect(find.text('Zikr Alarm'), findsOneWidget);
      expect(find.text('Morning Zikr'), findsOneWidget);
      expect(find.text('Evening Zikr'), findsOneWidget);
    });
  });

  group('Home Screen Widget sync & +1 reconciliation', () {
    test(
        'pushes up-to-date HomeWidgetSnapshot with streakWithoutToday on state changes',
        () async {
      final (store, dir) = await _openTempStore();
      addTearDown(() async {
        await store.close();
        if (dir.existsSync()) {
          await dir.delete(recursive: true);
        }
      });

      // Seed yesterday with 10 counts so streak without today = 1
      await store.saveDailyLog('2026-12-26', {'subhanallah': 10});

      final bridge = _FakeHomeWidgetBridge();
      final ctrl = ZikrController(
        store: store,
        clock: () => DateTime(2026, 12, 27, 9, 0),
        enablePlatformPlugins: false,
        homeWidgetBridge: bridge,
      );
      await ctrl.init();

      final initial = bridge.pushedSnapshots.last;
      expect(initial.todayTotal, 0);
      expect(initial.todayDateKey, '2026-12-27');
      expect(initial.streakDays, 1);
      expect(initial.streakIfTodayZero, 1);
      expect(initial.activeZikrKey, 'subhanallah');
      expect(initial.activeTarget, 33);
      expect(initial.isDarkMode, isFalse);

      // Count +1 inside app -> snapshot updates today, activeCount, and streakDays (1 + 1 = 2)
      await ctrl.applyDelta(1);
      final afterTap = bridge.pushedSnapshots.last;
      expect(afterTap.activeCount, 1);
      expect(afterTap.todayTotal, 1);
      expect(afterTap.streakDays, 2);
      expect(afterTap.streakIfTodayZero, 1);

      // Switching theme & language pushes matching snapshot styling & title
      await ctrl.setTheme(ThemePreference.oled);
      await ctrl.setLanguage(AppLanguage.en);
      final themed = bridge.pushedSnapshots.last;
      expect(themed.isDarkMode, isTrue);
      expect(themed.isOledMode, isTrue);
      expect(themed.isEnglish, isTrue);
      expect(themed.useBengaliDigits, isFalse);
      expect(themed.activeTitle, 'SubhanAllah');
    });

    test(
        'reconciles queued widget +1 increments on startup and live stream across combo steps',
        () async {
      final (store, dir) = await _openTempStore();
      addTearDown(() async {
        await store.close();
        if (dir.existsSync()) {
          await dir.delete(recursive: true);
        }
      });

      final bridge = _FakeHomeWidgetBridge()
        ..queuedIncrements.add(
          const HomeWidgetIncrementEvent(
            dateKey: '2026-12-27',
            delta: 4,
            zikrKey: 'subhanallah',
          ),
        );

      final ctrl = ZikrController(
        store: store,
        clock: () => DateTime(2026, 12, 27, 10, 0),
        enablePlatformPlugins: false,
        homeWidgetBridge: bridge,
      );
      await ctrl.init();

      expect(bridge.queuedIncrements, isEmpty);
      expect(ctrl.currentCount, 4);
      expect(ctrl.todayTotal, 4);

      // Now select Fatemi combo, advance near step 0 target (30/33), and simulate +5 via widget
      await ctrl.selectCombo('fatemi');
      await ctrl.applyDelta(30);
      expect(ctrl.comboStepIndex, 0);
      expect(ctrl.comboStepProgress[0], 30);

      bridge.queuedIncrements.add(
        const HomeWidgetIncrementEvent(
          dateKey: '2026-12-27',
          delta: 5,
          zikrKey: 'subhanallah',
          comboKey: 'fatemi',
        ),
      );
      bridge.emitWidgetUpdate();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Step 0 finished (30 + 3 = 33) and remaining 2 rolled into step 1 (alhamdulillah)
      expect(ctrl.comboStepIndex, 1);
      expect(ctrl.comboStepProgress[0], 33);
      expect(ctrl.comboStepProgress[1], 2);
      expect(ctrl.todayTotal, 39);
      expect(bridge.pushedSnapshots.last.activeCount, 2);
      expect(bridge.pushedSnapshots.last.activeZikrKey, 'alhamdulillah');
    });
  });

  group('TasbihBeadLane clipping', () {
    testWidgets('clips beads cleanly inside lane bounds above and below',
        (tester) async {
      tester.view.physicalSize = const Size(448, 997);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final boundaryKey = GlobalKey();
      const laneW = 138.0;
      const laneH = 336.0;
      const margin = 60.0;

      for (final slideDir in TasbihSlideDir.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: buildZikrTheme(ZikrColors.light),
            home: Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(
                child: RepaintBoundary(
                  key: boundaryKey,
                  child: SizedBox(
                    width: laneW,
                    height: laneH + margin * 2,
                    child: Center(
                      child: TasbihBeadLane(
                        count: 5,
                        target: 33,
                        slideDir: slideDir,
                        width: laneW,
                        height: laneH,
                        onCountIncrement: () {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final boundary = boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
        final image = await tester.runAsync(() => boundary.toImage());
        final data = await tester.runAsync(
          () => image!.toByteData(format: ui.ImageByteFormat.rawRgba),
        );
        addTearDown(image!.dispose);

        final pixels = data!.buffer.asUint8List();
        final width = image.width;
        final height = image.height;
        int alphaAt(int x, int y) => pixels[(y * width + x) * 4 + 3];

        // No pixel should paint above y = margin or below y = margin + laneH.
        final topLimit = margin.toInt();
        final bottomStart = (margin + laneH).toInt();
        for (var x = 0; x < width; x++) {
          for (var y = 0; y < topLimit; y++) {
            expect(
              alphaAt(x, y),
              0,
              reason: 'Top overflow at ($x, $y) for $slideDir',
            );
          }
          for (var y = bottomStart; y < height; y++) {
            expect(
              alphaAt(x, y),
              0,
              reason: 'Bottom overflow at ($x, $y) for $slideDir',
            );
          }
        }
      }
    });
  });
}
