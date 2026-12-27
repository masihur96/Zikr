import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/zikr_models.dart';
import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/sheets_and_dialogs.dart';
import 'alarm_sheet.dart';
import 'auth_screen.dart';
import 'counter_view.dart';
import 'focus_screen.dart';
import 'reports_view.dart';
import 'settings_sheet.dart';

/// Root responsive mobile-first shell (`max-width: 430`) with TopBar,
/// Guest Banner, Bottom Navigation, Focus Mode overlay, Undo Toast, and Keyboard shortcuts.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final ZikrController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  final FocusNode _keyboardFocusNode = FocusNode();
  Timer? _toastTimer;
  int _lastToastRev = 0;
  int _lastCompletedComboRev = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastToastRev = widget.controller.toastRevision;
    _lastCompletedComboRev = widget.controller.completedComboRevision;
    widget.controller.addListener(_onControllerUpdated);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    widget.controller.setVolumeRouteActive(isCurrent);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    widget.controller.setAppForegroundActive(resumed);
    if (resumed) {
      unawaited(widget.controller.reconcilePendingWidgetIncrements());
    }
  }

  void _onControllerUpdated() {
    final ctrl = widget.controller;

    if (ctrl.toastRevision != _lastToastRev) {
      _lastToastRev = ctrl.toastRevision;
      _toastTimer?.cancel();
      if (ctrl.toastMessage != null) {
        _toastTimer = Timer(const Duration(seconds: 4), () {
          if (mounted) ctrl.dismissToast();
        });
      }
    }

    if (ctrl.completedComboRevision != _lastCompletedComboRev) {
      _lastCompletedComboRev = ctrl.completedComboRevision;
      final title = ctrl.completedComboTitle;
      if (title != null && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) showComboCompletedModal(context, ctrl, title);
        });
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_onControllerUpdated);
    _toastTimer?.cancel();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (ModalRoute.of(context)?.isCurrent != true) {
      return KeyEventResult.ignored;
    }
    final ctrl = widget.controller;
    if (!ctrl.hasStarted) return KeyEventResult.ignored;
    final onCounterOrFocus = ctrl.focusModeOpen || ctrl.currentTabIndex == 0;
    if (!onCounterOrFocus) return KeyEventResult.ignored;

    if (event.logicalKey == LogicalKeyboardKey.space) {
      ctrl.applyDelta(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      ctrl.applyDelta(-1, showFeedbackToast: true);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final ctrl = widget.controller;
    final screenW = MediaQuery.sizeOf(context).width;
    final wideViewport = screenW >= 450;

    final overlayStyle = ctrl.isDarkMode
        ? SystemUiOverlayStyle.light.copyWith(
            statusBarColor: ctrl.isOledMode ? colors.bg : Colors.transparent,
            systemNavigationBarColor: colors.bg,
            systemNavigationBarIconBrightness: Brightness.light,
          )
        : SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: colors.bg,
            systemNavigationBarIconBrightness: Brightness.dark,
          );

    return PopScope(
      canPop: !ctrl.focusModeOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && ctrl.focusModeOpen) {
          ctrl.setFocusMode(false);
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlayStyle,
        child: Focus(
          focusNode: _keyboardFocusNode,
          autofocus: true,
          onKeyEvent: _handleKeyEvent,
          child: Scaffold(
          backgroundColor: wideViewport ? colors.outerBg : colors.bg,
          body: Center(
            child: Container(
              width: wideViewport ? 430 : double.infinity,
              height: double.infinity,
              decoration: BoxDecoration(
                color: colors.bg,
                boxShadow: wideViewport
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: colors.isDark ? 0.45 : 0.08,
                          ),
                          blurRadius: 28,
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                children: [
                  // Main App Shell
                  SafeArea(
                    child: Column(
                      children: [
                        _TopBar(controller: ctrl),
                        if (ctrl.activeSnoozePrompt != null &&
                            ctrl.currentTabIndex == 0)
                          _AlarmSnoozeBanner(
                            controller: ctrl,
                            prompt: ctrl.activeSnoozePrompt!,
                          ),
                        if (ctrl.isGuest && ctrl.currentTabIndex == 0)
                          _GuestBanner(controller: ctrl),
                        Expanded(
                          child: IndexedStack(
                            index: ctrl.currentTabIndex,
                            children: [
                              CounterView(controller: ctrl),
                              ReportsView(controller: ctrl),
                            ],
                          ),
                        ),
                        _BottomNavBar(controller: ctrl),
                      ],
                    ),
                  ),

                  // Focus Mode Fullscreen Overlay
                  if (ctrl.focusModeOpen)
                    Positioned.fill(
                      child: FocusScreen(controller: ctrl),
                    ),

                  // Bottom Undo Toast Pill
                  if (ctrl.toastMessage != null)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: ctrl.focusModeOpen ? 68 : 76,
                      child: _UndoToastPill(
                        message: ctrl.toastMessage!,
                        hasUndo: ctrl.toastHasUndo,
                        undoLabel: ctrl.tr.undo,
                        onUndo: ctrl.undoLastAction,
                        onDismiss: ctrl.dismissToast,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller});
  final ZikrController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 14, 6),
      child: Row(
        children: [
          Text(
            'Zikr',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              color: colors.text,
            ),
          ),
          const Spacer(),
          Tooltip(
            message: controller.tr.alarmTooltip,
            child: Material(
              color: colors.surface,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: () => showZikrAlarmsSheet(context, controller),
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        controller.enabledAlarmCount > 0
                            ? Icons.alarm_on_rounded
                            : Icons.alarm_rounded,
                        size: 19,
                        color: colors.text,
                      ),
                      if (controller.enabledAlarmCount > 0)
                        Positioned(
                          top: 7,
                          right: 7,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: colors.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: colors.surface,
                                width: 1.2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: switch (controller.themePreference) {
              ThemePreference.light => controller.tr.themeTooltipLight(),
              ThemePreference.dark => controller.tr.themeTooltipDark(),
              ThemePreference.oled => controller.tr.themeTooltipOled(),
            },
            child: Material(
              color: colors.surface,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: controller.toggleTheme,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(
                    switch (controller.themePreference) {
                      ThemePreference.light => Icons.dark_mode_outlined,
                      ThemePreference.dark => Icons.contrast_rounded,
                      ThemePreference.oled => Icons.wb_sunny_outlined,
                    },
                    size: 19,
                    color: colors.text,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Tooltip(
            message: controller.tr.settingsTooltip,
            child: Material(
              color: colors.surface,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: () => showSettingsSheet(context, controller),
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: 20,
                    color: colors.text,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlarmSnoozeBanner extends StatelessWidget {
  const _AlarmSnoozeBanner({
    required this.controller,
    required this.prompt,
  });

  final ZikrController controller;
  final ActiveAlarmSnoozePrompt prompt;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 2),
      padding: const EdgeInsets.fromLTRB(13, 8, 8, 8),
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStrong),
      ),
      child: Row(
        children: [
          Icon(Icons.alarm_on_rounded, size: 17, color: colors.text),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${prompt.title} · ${prompt.targetTitle}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: colors.text,
              ),
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: controller.snoozeActivePrompt,
            style: TextButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: colors.accentText,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: Text(
              controller.tr.snoozeMinutesBtn(
                controller.fmtInt(prompt.snoozeMinutes),
              ),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            tooltip: controller.tr.closeTooltip,
            onPressed: controller.dismissSnoozePrompt,
            icon: Icon(Icons.close_rounded, size: 17, color: colors.textMuted),
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}

class _GuestBanner extends StatelessWidget {
  const _GuestBanner({required this.controller});
  final ZikrController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 2),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              controller.tr.guestBannerText,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.35,
                color: colors.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => AuthScreen(
                    controller: controller,
                    isModal: true,
                  ),
                ),
              );
            },
            style: TextButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: colors.accentText,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: Text(
              controller.tr.openAccountBtn,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNavBar extends StatelessWidget {
  const _BottomNavBar({required this.controller});
  final ZikrController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: colors.bg,
        border: Border(top: BorderSide(color: colors.divider)),
      ),
      child: Row(
        children: [
          _NavTab(
            icon: Icons.radio_button_unchecked_rounded,
            label: controller.tr.navCounter,
            selected: controller.currentTabIndex == 0,
            onTap: () => controller.setTabIndex(0),
          ),
          _NavTab(
            icon: Icons.bar_chart_rounded,
            label: controller.tr.navReports,
            selected: controller.currentTabIndex == 1,
            onTap: () => controller.setTabIndex(1),
          ),
          _NavTab(
            icon: Icons.crop_free_rounded,
            label: controller.tr.navFocus,
            selected: false,
            onTap: () => controller.setFocusMode(true),
          ),
        ],
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
              decoration: BoxDecoration(
                color: selected ? colors.surfaceAlt : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(
                icon,
                size: 21,
                color: selected ? colors.text : colors.textSubtle,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: selected ? colors.text : colors.textSubtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UndoToastPill extends StatelessWidget {
  const _UndoToastPill({
    required this.message,
    required this.hasUndo,
    required this.undoLabel,
    required this.onUndo,
    required this.onDismiss,
  });

  final String message;
  final bool hasUndo;
  final String undoLabel;
  final VoidCallback onUndo;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Material(
      color: colors.accent,
      borderRadius: BorderRadius.circular(999),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: onDismiss,
                child: Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.accentText,
                  ),
                ),
              ),
            ),
            if (hasUndo)
              TextButton(
                onPressed: onUndo,
                style: TextButton.styleFrom(
                  foregroundColor: colors.accentText,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  undoLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
