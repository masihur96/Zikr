import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/zikr_models.dart';
import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/tap_circle_counter.dart';
import '../widgets/tasbih_bead_lane.dart';
import '../widgets/vibration_toggle_button.dart';

/// Distraction-free full-screen Focus Mode matching kaziazim.com/zikr.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key, required this.controller});

  final ZikrController controller;

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen>
    with TickerProviderStateMixin {
  late final AnimationController _bumpCtrl;
  late final AnimationController _pulseCtrl;
  int _lastObservedCount = -1;
  int _lastPulseRev = 0;

  @override
  void initState() {
    super.initState();
    _bumpCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _lastObservedCount = widget.controller.currentCount;
    _lastPulseRev = widget.controller.targetPulseRevision;
    widget.controller.addListener(_onControllerChange);
  }

  void _onControllerChange() {
    final next = widget.controller.currentCount;
    if (next != _lastObservedCount) {
      _lastObservedCount = next;
      if (mounted) _bumpCtrl.forward(from: 0);
    }
    final nextPulse = widget.controller.targetPulseRevision;
    if (nextPulse != _lastPulseRev) {
      _lastPulseRev = nextPulse;
      if (mounted) _pulseCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChange);
    _bumpCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  double _circleProgress() {
    final ctrl = widget.controller;
    final target = ctrl.currentTarget;
    final count = ctrl.currentCount;
    if (target <= 0) return 0;
    if (ctrl.isComboMode) return (count / target).clamp(0.0, 1.0);
    if (count > 0 && count % target == 0) return 1.0;
    return (count % target) / target;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final ctrl = widget.controller;
    final combo = ctrl.activeCombo;
    final zikr = ctrl.currentZikr;
    final count = ctrl.currentCount;
    final target = ctrl.currentTarget;

    final titleText = ctrl.zikrTitle(zikr);
    final headerTitle = combo != null
        ? '$titleText · ${ctrl.fmtInt(ctrl.comboStepIndex + 1)}/${ctrl.fmtInt(combo.steps.length)}'
        : titleText;

    return Semantics(
      container: true,
      label: ctrl.tr.focusScreenSemantics,
      child: Container(
        color: colors.bg,
        child: SafeArea(
          child: Column(
            children: [
              // Top bar: Back button + centered title
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: Row(
                  children: [
                    Tooltip(
                      message: ctrl.tr.backToMainTooltip,
                      child: Material(
                        color: colors.surface,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: () => ctrl.setFocusMode(false),
                          customBorder: const CircleBorder(),
                          child: SizedBox(
                            width: 42,
                            height: 42,
                            child: Icon(
                              Icons.arrow_back_rounded,
                              size: 20,
                              color: colors.text,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          headerTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                            color: colors.text,
                          ),
                        ),
                      ),
                    ),
                    VibrationToggleButton(
                      controller: ctrl,
                      size: 42,
                    ),
                  ],
                ),
              ),

              // Main Focus Area
              Expanded(
                child: ctrl.counterStyle == CounterStyle.circle
                    ? GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => ctrl.applyDelta(1),
                        child: Center(
                          child: TapCircleCounter(
                            isFocus: true,
                            count: count,
                            formattedCount: ctrl.fmtInt(count),
                            progress: _circleProgress(),
                            subtitle: combo == null
                                ? ''
                                : (ctrl.isComboCompleted
                                    ? ctrl.tr.setCompleted
                                    : ctrl.tr.setSummary(
                                        ctrl.fmtInt(ctrl.comboCompletedCount),
                                        ctrl.fmtInt(ctrl.comboTotalTarget),
                                      )),
                            targetLabel: '/ ${ctrl.fmtInt(target)}',
                            semanticsLabel: ctrl.tr.tapSemantics,
                            targetPulseRevision: ctrl.targetPulseRevision,
                            onTap: () => ctrl.applyDelta(1),
                          ),
                        ),
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: Semantics(
                              button: true,
                              label: ctrl.tr.tapSemantics,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => ctrl.applyDelta(1),
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 20),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AnimatedBuilder(
                                        animation: Listenable.merge(
                                            [_bumpCtrl, _pulseCtrl]),
                                        builder: (context, child) {
                                          final bump = 0.06 *
                                              math.sin(
                                                  _bumpCtrl.value * math.pi);
                                          final pulse = 0.045 *
                                              math.sin(
                                                  _pulseCtrl.value * math.pi);
                                          return Transform.scale(
                                            scale: 1.0 + bump + pulse,
                                            alignment: Alignment.centerLeft,
                                            child: child,
                                          );
                                        },
                                        child: Text(
                                          ctrl.fmtInt(count),
                                          style: TextStyle(
                                            fontSize: 84,
                                            fontWeight: FontWeight.w700,
                                            height: 1.0,
                                            color: colors.text,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '/ ${ctrl.fmtInt(target)}',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color: colors.textMuted,
                                        ),
                                      ),
                                      if (combo != null) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          ctrl.isComboCompleted
                                              ? ctrl.tr.setCompleted
                                              : ctrl.tr.setSummary(
                                                  ctrl.fmtInt(
                                                      ctrl.comboCompletedCount),
                                                  ctrl.fmtInt(
                                                      ctrl.comboTotalTarget),
                                                ),
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: colors.textSubtle,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: 20),
                            child: Center(
                              child: TasbihBeadLane(
                                isFocus: true,
                                count: count,
                                target: target,
                                slideDir: ctrl.tasbihSlideDir,
                                semanticsLabel: ctrl.tr.tasbihSemantics,
                                contextKey:
                                    '${ctrl.activeComboKey ?? ''}:${ctrl.currentZikr.key}:${ctrl.comboStepIndex}',
                                onCountIncrement: () => ctrl.applyDelta(1),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),

              // Eyes-Free Volume Button Counting Pill inside Focus Mode
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                child: Material(
                  color: ctrl.volumeButtonCounting
                      ? colors.accent
                      : colors.surface,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: ctrl.toggleVolumeButtonCounting,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            ctrl.volumeButtonCounting
                                ? Icons.volume_up_rounded
                                : Icons.volume_off_rounded,
                            size: 16,
                            color: ctrl.volumeButtonCounting
                                ? colors.accentText
                                : colors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              ctrl.tr.volumeFocusPill(
                                ctrl.volumeButtonCounting,
                                ctrl.volumeDownCounts,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: ctrl.volumeButtonCounting
                                    ? colors.accentText
                                    : colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
