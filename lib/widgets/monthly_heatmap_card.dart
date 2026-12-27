import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/zikr_models.dart';
import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'sheets_and_dialogs.dart';

/// Interactive Monthly Activity Calendar & Heatmap card for `এই মাস`.
class MonthlyHeatmapCard extends StatefulWidget {
  const MonthlyHeatmapCard({super.key, required this.controller});

  final ZikrController controller;

  @override
  State<MonthlyHeatmapCard> createState() => _MonthlyHeatmapCardState();
}

class _MonthlyHeatmapCardState extends State<MonthlyHeatmapCard> {
  DateTime? _selectedDate;

  DateTime _resolveSelectedDate(DateTime monthAnchor) {
    final current = _selectedDate;
    if (current != null &&
        current.year == monthAnchor.year &&
        current.month == monthAnchor.month) {
      return current;
    }

    final ctrl = widget.controller;
    final today = ZikrFormatters.dateOnly(ctrl.now);
    if (today.year == monthAnchor.year && today.month == monthAnchor.month) {
      return today;
    }
    return ctrl.monthBestDay(monthAnchor).date ??
        DateTime(monthAnchor.year, monthAnchor.month, 1);
  }

  static int _heatLevel(int count, int maxCount) {
    if (count <= 0) return 0;
    if (maxCount <= 0) return 1;
    final ratio = count / maxCount;
    if (ratio <= 0.25) return 1;
    if (ratio <= 0.50) return 2;
    if (ratio <= 0.75) return 3;
    return 4;
  }

  static Color _heatFill(ZikrColors colors, int level, {required bool isFuture}) {
    switch (level) {
      case 0:
        return isFuture ? colors.bg.withValues(alpha: 0.45) : colors.bg;
      case 1:
        return Color.lerp(
          colors.surfaceAlt,
          colors.accent,
          colors.isDark ? 0.22 : 0.16,
        )!;
      case 2:
        return Color.lerp(
          colors.surfaceAlt,
          colors.accent,
          colors.isDark ? 0.44 : 0.36,
        )!;
      case 3:
        return Color.lerp(
          colors.surfaceAlt,
          colors.accent,
          colors.isDark ? 0.70 : 0.66,
        )!;
      default:
        return colors.accent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final ctrl = widget.controller;
    final monthAnchor = ctrl.effectiveReportMonth;
    final monthDays = ctrl.monthCalendarDays(monthAnchor);
    final maxInMonth = monthDays.fold<int>(0, (m, e) => math.max(m, e.value));
    final today = ZikrFormatters.dateOnly(ctrl.now);
    final selectedDate = _resolveSelectedDate(monthAnchor);
    final activeDays = ctrl.monthActiveDaysCount(monthAnchor);
    final bestDay = ctrl.monthBestDay(monthAnchor);

    // Saturday-first calendar cells
    final firstOffset =
        ZikrFormatters.saturdayFirstColumnIndex(monthDays.first.key.weekday);
    final totalCells = firstOffset + monthDays.length;
    final weekCount = (totalCells / 7).ceil();
    final weekdayHeaders = [
      for (final d in kWeekdaysSatToFri)
        ZikrFormatters.weekdayShort(d, english: ctrl.isEnglish),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header + Month Navigator
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ctrl.tr.monthlyHeatmapTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: colors.text,
                      ),
                    ),
                    if (!ctrl.isViewingCurrentReportMonth)
                      GestureDetector(
                        onTap: () {
                          ctrl.resetReportMonthToCurrent();
                          setState(() => _selectedDate = today);
                        },
                        child: Text(
                          ctrl.tr.backToCurrentMonth,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: colors.textMuted,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                decoration: BoxDecoration(
                  color: colors.bg,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: ctrl.tr.prevMonthTooltip,
                      onPressed: ctrl.canGoToPrevReportMonth
                          ? () {
                              ctrl.shiftReportMonth(-1);
                              setState(() => _selectedDate = null);
                            }
                          : null,
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        size: 19,
                        color: ctrl.canGoToPrevReportMonth
                            ? colors.text
                            : colors.textSubtle,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        ZikrFormatters.formatMonthYear(
                          monthAnchor,
                          ctrl.useBengaliDigits,
                          english: ctrl.isEnglish,
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: colors.text,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: ctrl.tr.nextMonthTooltip,
                      onPressed: ctrl.canGoToNextReportMonth
                          ? () {
                              ctrl.shiftReportMonth(1);
                              setState(() => _selectedDate = null);
                            }
                          : null,
                      constraints: const BoxConstraints(
                        minWidth: 30,
                        minHeight: 30,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.chevron_right_rounded,
                        size: 19,
                        color: ctrl.canGoToNextReportMonth
                            ? colors.text
                            : colors.textSubtle.withValues(alpha: 0.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Saturday-first weekday labels
          Row(
            children: weekdayHeaders
                .map(
                  (label) => Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 6),

          // Calendar Heatmap Grid
          for (var w = 0; w < weekCount; w++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: _buildGridSlot(
                        context,
                        colors: colors,
                        ctrl: ctrl,
                        slotIndex: w * 7 + col,
                        firstOffset: firstOffset,
                        monthDays: monthDays,
                        maxInMonth: maxInMonth,
                        today: today,
                        selectedDate: selectedDate,
                      ),
                    ),
                ],
              ),
            ),

          const SizedBox(height: 8),

          // Legend + Month Activity Highlight
          Row(
            children: [
              Text(
                ctrl.tr.lessLabel,
                style: TextStyle(fontSize: 10.5, color: colors.textSubtle),
              ),
              const SizedBox(width: 4),
              for (var level = 0; level <= 4; level++)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(right: 2.5),
                  decoration: BoxDecoration(
                    color: _heatFill(colors, level, isFuture: false),
                    borderRadius: BorderRadius.circular(3),
                    border: level == 0
                        ? Border.all(color: colors.border, width: 0.8)
                        : null,
                  ),
                ),
              const SizedBox(width: 2),
              Text(
                ctrl.tr.moreLabel,
                style: TextStyle(fontSize: 10.5, color: colors.textSubtle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      ctrl.tr.heatmapHighlight(
                        ctrl.fmtInt(activeDays),
                        ctrl.fmtInt(bestDay.count),
                        hasBest: bestDay.count > 0,
                      ),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Selected Day Summary + Quick Edit / Delete / Add Bar
          _SelectedHeatmapDayPanel(
            controller: ctrl,
            date: selectedDate,
            isToday: selectedDate == today,
          ),
        ],
      ),
    );
  }

  Widget _buildGridSlot(
    BuildContext context, {
    required ZikrColors colors,
    required ZikrController ctrl,
    required int slotIndex,
    required int firstOffset,
    required List<MapEntry<DateTime, int>> monthDays,
    required int maxInMonth,
    required DateTime today,
    required DateTime selectedDate,
  }) {
    final dayIndex = slotIndex - firstOffset;
    if (dayIndex < 0 || dayIndex >= monthDays.length) {
      return const SizedBox(height: 44);
    }

    final entry = monthDays[dayIndex];
    final date = entry.key;
    final count = entry.value;
    final isFuture = date.isAfter(today);
    final isToday = date == today;
    final isSelected = date == selectedDate;
    final level = isFuture ? 0 : _heatLevel(count, maxInMonth);
    final fillColor = _heatFill(colors, level, isFuture: isFuture);
    final highContrast = level >= 3;

    final primaryTextColor = highContrast
        ? colors.accentText
        : (isFuture ? colors.textSubtle.withValues(alpha: 0.45) : colors.text);
    final secondaryTextColor = highContrast
        ? colors.accentText.withValues(alpha: 0.9)
        : colors.textMuted;

    final dayStr = ctrl.fmtInt(date.day);
    final compactCount = count > 0
        ? ZikrFormatters.formatCompactCount(count, ctrl.useBengaliDigits)
        : '';
    final fullDayMonth =
        ZikrFormatters.formatDayMonth(date, ctrl.useBengaliDigits);

    Border? cellBorder;
    if (isSelected) {
      cellBorder = Border.all(
        color: highContrast ? colors.bg : colors.borderStrong,
        width: 1.8,
      );
    } else if (isToday) {
      cellBorder = Border.all(color: colors.borderStrong, width: 1.2);
    } else if (level == 0) {
      cellBorder = Border.all(
        color: colors.border.withValues(alpha: isFuture ? 0.45 : 0.9),
        width: 0.8,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Tooltip(
        message: isFuture
            ? fullDayMonth
            : '$fullDayMonth: ${ctrl.tr.timesCount(ctrl.fmtInt(count))}',
        child: Material(
          color: fillColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
            side: cellBorder?.top ?? BorderSide.none,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: isFuture
                ? null
                : () => setState(() => _selectedDate = date),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
              decoration: isSelected && highContrast
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: colors.borderStrong, width: 1.4),
                    )
                  : null,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    dayStr,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.05,
                      fontWeight:
                          (isToday || isSelected || count > 0)
                              ? FontWeight.w700
                              : FontWeight.w500,
                      color: primaryTextColor,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (count > 0)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        compactCount,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 9.5,
                          height: 1.0,
                          fontWeight: FontWeight.w700,
                          color: secondaryTextColor,
                        ),
                      ),
                    )
                  else
                    Container(
                      width: 3,
                      height: 3,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isToday
                            ? colors.borderStrong
                            : colors.textSubtle.withValues(
                                alpha: isFuture ? 0.15 : 0.35,
                              ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedHeatmapDayPanel extends StatelessWidget {
  const _SelectedHeatmapDayPanel({
    required this.controller,
    required this.date,
    required this.isToday,
  });

  final ZikrController controller;
  final DateTime date;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final total = controller.dayTotal(date);
    final entries = controller.breakdownForDate(date);
    final dateText = controller.fmtDigits(
      '${date.day} ${ZikrFormatters.monthName(date.month, english: controller.isEnglish)} ${date.year}',
    );
    final weekday = ZikrFormatters.weekdayShort(
      date.weekday,
      english: controller.isEnglish,
    );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '$dateText · $weekday',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: colors.text,
                            ),
                          ),
                        ),
                        if (isToday) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceAlt,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              controller.tr.todayShort,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      total > 0
                          ? controller.tr.selectedDayStats(
                              controller.fmtInt(total),
                              controller.fmtInt(entries.length),
                            )
                          : controller.tr.noLogsOnDate,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (total > 0) ...[
                TextButton.icon(
                  onPressed: () =>
                      showDayLogDetailSheet(context, controller, date),
                  style: TextButton.styleFrom(
                    backgroundColor: colors.surface,
                    foregroundColor: colors.text,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 15),
                  label: Text(
                    controller.tr.editTooltip,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: controller.tr.deleteSelectedDayTooltip,
                  onPressed: () async {
                    final dateShort = controller.fmtDigits(
                      '${date.day}/${date.month}/${date.year}',
                    );
                    final ok = await showZikrConfirmDialog(
                      context,
                      title: controller.tr.deleteDayTitle,
                      message: controller.tr.deleteDayMsg(
                        dateShort,
                        controller.fmtInt(total),
                      ),
                      cancelLabel: controller.tr.cancelDefaultBtn,
                      confirmLabel: controller.tr.confirmDeleteBtn,
                    );
                    if (ok) {
                      await controller.deleteDayLogs(date);
                    }
                  },
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: colors.textMuted,
                  ),
                ),
              ] else
                TextButton.icon(
                  onPressed: () => showPastDaySheet(
                    context,
                    controller,
                    initialDate: date,
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: colors.accent,
                    foregroundColor: colors.accentText,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 15),
                  label: Text(
                    controller.tr.addBtn,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final item in entries.take(3))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${controller.zikrTitle(item.zikr)}: ${controller.fmtInt(item.count)}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.text,
                      ),
                    ),
                  ),
                if (entries.length > 3)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      controller.tr.moreItemsChip(
                        controller.fmtInt(entries.length - 3),
                      ),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
