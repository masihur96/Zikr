import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'package:zikr/data/default_zikrs.dart';
import 'package:zikr/data/zikr_hive_store.dart';
import 'package:zikr/main.dart';
import 'package:zikr/models/zikr_models.dart';
import 'package:zikr/state/zikr_controller.dart';
import 'package:zikr/utils/formatters.dart';
import 'package:zikr/widgets/tap_circle_counter.dart';
import 'package:zikr/widgets/tasbih_bead_lane.dart';
import 'package:zikr/widgets/vibration_toggle_button.dart';

Future<(ZikrHiveStore, Directory)> _openTempStore() async {
  final dir = await Directory.systemTemp.createTemp('zikr_hive_test_');
  Hive.init(dir.path);
  final store = await ZikrHiveStore.openBoxes();
  return (store, dir);
}

Future<ZikrController> _createController({
  DateTime? now,
  void Function(ZikrVibrationKind kind)? onVibrate,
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
  );
  await controller.init();
  return controller;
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
    testWidgets('guest onboarding -> counter -> arabic -> focus -> reports -> settings',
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

      // Onboarding Auth screen shown initially
      expect(find.text('লগইন ছাড়াই শুরু করুন'), findsOneWidget);
      await tester.tap(find.text('লগইন ছাড়াই শুরু করুন'));
      await tester.pumpAndSettle();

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

      // Switch to Reports tab: edit today's log via Daily History sheet, then delete & undo
      await tester.tap(find.text('হিসাব'));
      await tester.pumpAndSettle();
      expect(find.text('হিসাব ও রিপোর্ট'), findsOneWidget);
      expect(find.text('সপ্তাহের হিসাব'), findsOneWidget);
      expect(find.text('দৈনিক হিসাব'), findsOneWidget);
      expect(find.text('কোন জিকির কতবার'), findsOneWidget);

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
  });
}
