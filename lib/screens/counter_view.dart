import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/zikr_models.dart';
import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/sheets_and_dialogs.dart';
import '../widgets/tap_circle_counter.dart';
import '../widgets/tasbih_bead_lane.dart';
import '../widgets/vibration_toggle_button.dart';
import '../widgets/zikr_card.dart';

/// Main Counter tab view: Zikr card, 3-card stat strip, Tasbih/Circle stage,
/// quick actions, and round/combo controls.
class CounterView extends StatefulWidget {
  const CounterView({super.key, required this.controller});

  final ZikrController controller;

  @override
  State<CounterView> createState() => _CounterViewState();
}

class _CounterViewState extends State<CounterView>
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
    if (ctrl.isComboMode) {
      return (count / target).clamp(0.0, 1.0);
    }
    if (count > 0 && count % target == 0) return 1.0;
    return (count % target) / target;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final ctrl = widget.controller;
    final combo = ctrl.activeCombo;
    final count = ctrl.currentCount;
    final target = ctrl.currentTarget;
    final favorites = ctrl.favoriteZikrs;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
      child: Column(
        children: [
          ZikrCard(
            controller: ctrl,
            onOpenPicker: () => showZikrPickerSheet(context, ctrl),
          ),
          if (favorites.isNotEmpty) ...[
            const SizedBox(height: 10),
            _FavouriteQuickStrip(
              controller: ctrl,
              favorites: favorites,
            ),
          ],
          const SizedBox(height: 12),

          // Summary Stat Strip
          Row(
            children: [
              _StatBox(
                label: ctrl.tr.today,
                value: ctrl.fmtInt(ctrl.todayTotal),
              ),
              const SizedBox(width: 10),
              _StatBox(
                label: ctrl.tr.thisWeek,
                value: ctrl.fmtInt(ctrl.thisWeekTotal),
              ),
              const SizedBox(width: 10),
              _StatBox(
                label: ctrl.tr.totalLabel,
                value: ctrl.fmtInt(ctrl.allTimeTotal),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Shared Quick Actions across both Tasbih and Tap Circle modes
          _buildQuickActionsRow(context, ctrl),
          const SizedBox(height: 16),

          // Counter Stage: Tasbih Bead vs Tap Circle
          if (ctrl.counterStyle == CounterStyle.tasbih)
            _buildTasbihStage(context, colors, ctrl, combo, count, target)
          else
            _buildCircleStage(context, colors, ctrl, combo, count, target),

          const SizedBox(height: 14),

          // Bottom Round / Combo Action Row
          _buildRoundRow(context, colors, ctrl, combo),

          if (ctrl.volumeButtonCounting) ...[
            const SizedBox(height: 10),
            Material(
              color: colors.surface,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                onTap: ctrl.toggleVolumeButtonCounting,
                borderRadius: BorderRadius.circular(999),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.volume_up_rounded,
                        size: 15,
                        color: colors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          ctrl.tr.volumePillActive(ctrl.volumeDownCounts),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQuickActionsRow(BuildContext context, ZikrController ctrl) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        _QuickPillButton(
          label: ctrl.fmtDigits('-1'),
          tooltip: ctrl.tr.minusOneTooltip,
          onTap: () => ctrl.applyDelta(-1, showFeedbackToast: true),
        ),
        _QuickPillButton(
          label: ctrl.fmtDigits('+10'),
          onTap: () => ctrl.applyDelta(10, showFeedbackToast: true),
        ),
        _QuickPillButton(
          label: ctrl.fmtDigits('+33'),
          onTap: () => ctrl.applyDelta(33, showFeedbackToast: true),
        ),
        _QuickPillButton(
          label: ctrl.tr.addCountBtn,
          onTap: () => showBulkAddSheet(context, ctrl),
        ),
        VibrationToggleButton(controller: ctrl),
      ],
    );
  }

  String _stepSubtitle(ZikrController ctrl, ZikrCombo? combo, int count, int target) {
    if (combo == null) return ctrl.tr.tapPrompt;
    if (ctrl.isComboCompleted) return ctrl.tr.setCompleted;
    final stepRem = math.max(0, target - count);
    return ctrl.tr.stepProgress(
      ctrl.fmtInt(ctrl.comboStepIndex + 1),
      ctrl.fmtInt(combo.steps.length),
      ctrl.fmtInt(stepRem),
    );
  }

  String _targetSummaryLabel(ZikrController ctrl, ZikrCombo? combo, int target) {
    if (combo == null) return ctrl.tr.targetSummary(ctrl.fmtInt(target));
    return ctrl.tr.setSummary(
      ctrl.fmtInt(ctrl.comboCompletedCount),
      ctrl.fmtInt(ctrl.comboTotalTarget),
    );
  }

  Widget _buildTasbihStage(
    BuildContext context,
    ZikrColors colors,
    ZikrController ctrl,
    ZikrCombo? combo,
    int count,
    int target,
  ) {
    final stepSubtitle = _stepSubtitle(ctrl, combo, count, target);
    final targetLabel = _targetSummaryLabel(ctrl, combo, target);
    final contextKey =
        '${ctrl.activeComboKey ?? ''}:${ctrl.currentZikr.key}:${ctrl.comboStepIndex}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: ctrl.tr.tapSemantics,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => ctrl.applyDelta(1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedBuilder(
                        animation: Listenable.merge([_bumpCtrl, _pulseCtrl]),
                        builder: (context, child) {
                          final bump =
                              0.07 * math.sin(_bumpCtrl.value * math.pi);
                          final pulse =
                              0.05 * math.sin(_pulseCtrl.value * math.pi);
                          return Transform.scale(
                            scale: 1.0 + bump + pulse,
                            alignment: Alignment.centerLeft,
                            child: child,
                          );
                        },
                        child: Text(
                          ctrl.fmtInt(count),
                          style: TextStyle(
                            fontSize: 64,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: colors.text,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stepSubtitle,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _TargetPill(text: targetLabel),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          TasbihBeadLane(
            count: count,
            target: target,
            slideDir: ctrl.tasbihSlideDir,
            semanticsLabel: ctrl.tr.tasbihSemantics,
            contextKey: contextKey,
            onCountIncrement: () => ctrl.applyDelta(1),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleStage(
    BuildContext context,
    ZikrColors colors,
    ZikrController ctrl,
    ZikrCombo? combo,
    int count,
    int target,
  ) {
    final targetLabel = _targetSummaryLabel(ctrl, combo, target);
    final subtitle = _stepSubtitle(ctrl, combo, count, target);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: TapCircleCounter(
        count: count,
        formattedCount: ctrl.fmtInt(count),
        progress: _circleProgress(),
        subtitle: subtitle,
        targetLabel: targetLabel,
        semanticsLabel: ctrl.tr.tapSemantics,
        targetPulseRevision: ctrl.targetPulseRevision,
        onTap: () => ctrl.applyDelta(1),
      ),
    );
  }

  Widget _buildRoundRow(
    BuildContext context,
    ZikrColors colors,
    ZikrController ctrl,
    ZikrCombo? combo,
  ) {
    final style = TextStyle(fontSize: 13, color: colors.textMuted);
    final linkStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: colors.textMuted,
      decoration: TextDecoration.underline,
      decorationColor: colors.textSubtle,
    );

    if (combo == null) {
      return Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(
            ctrl.tr.roundLabel(ctrl.fmtInt(ctrl.currentCount)),
            style: style,
          ),
          Text('·', style: style),
          InkWell(
            onTap: ctrl.resetCurrentRound,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(ctrl.tr.resetRoundBtn, style: linkStyle),
            ),
          ),
          Text('·', style: style),
          InkWell(
            onTap: () => showTargetSheet(context, ctrl),
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(ctrl.tr.changeTargetBtn, style: linkStyle),
            ),
          ),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(
          ctrl.tr.stepLabel(
            ctrl.fmtInt(ctrl.comboStepIndex + 1),
            ctrl.fmtInt(combo.steps.length),
          ),
          style: style,
        ),
        Text('·', style: style),
        InkWell(
          onTap: ctrl.resetComboProgress,
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(ctrl.tr.restartSetBtn, style: linkStyle),
          ),
        ),
        Text('·', style: style),
        InkWell(
          onTap: () {
            if (combo.isBuiltin) {
              showCombosListSheet(context, ctrl);
            } else {
              showCustomComboFormSheet(context, ctrl, existing: combo);
            }
          },
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(
              combo.isBuiltin ? ctrl.tr.listSetBtn : ctrl.tr.editSetBtn,
              style: linkStyle,
            ),
          ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 11.5, color: colors.textMuted),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: colors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetPill extends StatelessWidget {
  const _TargetPill({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: colors.textMuted,
        ),
      ),
    );
  }
}

class _QuickPillButton extends StatelessWidget {
  const _QuickPillButton({
    required this.label,
    required this.onTap,
    this.tooltip,
  });

  final String label;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final button = Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: colors.text,
            ),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

class _FavouriteQuickStrip extends StatelessWidget {
  const _FavouriteQuickStrip({
    required this.controller,
    required this.favorites,
  });

  final ZikrController controller;
  final List<ZikrItem> favorites;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: favorites.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final z = favorites[index];
          final selected =
              !controller.isComboMode && controller.activeZikrKey == z.key;
          return Material(
            color: selected ? colors.accent : colors.surface,
            borderRadius: BorderRadius.circular(999),
            child: InkWell(
              onTap: () => controller.selectZikr(z.key),
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 11),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: 14,
                      color: selected ? colors.accentText : colors.textMuted,
                    ),
                    const SizedBox(width: 5),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 170),
                      child: Text(
                        controller.zikrTitle(z),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color:
                              selected ? colors.accentText : colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
