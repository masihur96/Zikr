import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/zikr_models.dart';
import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/sheets_and_dialogs.dart';

/// Reports & Analytics view (`হিসাব ও রিপোর্ট`) matching kaziazim.com/zikr.
class ReportsView extends StatelessWidget {
  const ReportsView({super.key, required this.controller});

  final ZikrController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final ctrl = controller;
    final range = ctrl.reportRange;

    final totalCount = ctrl.rangeTotal(range);
    final avg = ctrl.rangeDailyAverage(range);
    final weekBars = ctrl.chartWeekBars;
    final weekRangeLabel = ZikrFormatters.formatWeekRange(
      ctrl.chartWeekAnchor,
      ctrl.useBengaliDigits,
    );
    final breakdown = ctrl.breakdownForRange(
      range,
      includeAll: ctrl.reportShowAllZikrs,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header + Add Past Day CTA
          Row(
            children: [
              Expanded(
                child: Text(
                  'হিসাব ও রিপোর্ট',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: colors.text,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => showPastDaySheet(context, ctrl),
                style: TextButton.styleFrom(
                  backgroundColor: colors.surface,
                  foregroundColor: colors.text,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                child: const Text(
                  '+ আগের দিন',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4 Range Tabs
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _RangeTab(
                  label: 'আজকে',
                  selected: range == ReportRange.today,
                  onTap: () => ctrl.setReportRange(ReportRange.today),
                ),
                _RangeTab(
                  label: 'এই সপ্তাহ',
                  selected: range == ReportRange.thisWeek,
                  onTap: () => ctrl.setReportRange(ReportRange.thisWeek),
                ),
                _RangeTab(
                  label: 'গত সপ্তাহ',
                  selected: range == ReportRange.lastWeek,
                  onTap: () => ctrl.setReportRange(ReportRange.lastWeek),
                ),
                _RangeTab(
                  label: 'সব সময়',
                  selected: range == ReportRange.allTime,
                  onTap: () => ctrl.setReportRange(ReportRange.allTime),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2-Column KPI Cards
          Row(
            children: [
              _KpiCard(
                label: 'মোট জিকির',
                value: '${ctrl.fmtInt(totalCount)} বার',
              ),
              const SizedBox(width: 10),
              _KpiCard(
                label: 'প্রতিদিনের গড়',
                value: '${ctrl.fmtAvg(avg)} / দিন',
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Streak & Best Day Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'টানা পড়েছেন: ${ctrl.fmtInt(ctrl.currentStreakDays)} দিন',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.text,
                    ),
                  ),
                ),
                Text(
                  '|',
                  style: TextStyle(color: colors.border),
                ),
                Expanded(
                  child: Text(
                    'সেরা দিন: ${ctrl.fmtInt(ctrl.bestDayTotal)}',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Weekly Bar Chart Card (Sat - Fri)
          _WeeklyBarChartCard(
            controller: ctrl,
            weekRangeLabel: weekRangeLabel,
            bars: weekBars,
          ),
          const SizedBox(height: 12),

          // Zikr Breakdown Card
          _ZikrBreakdownCard(
            controller: ctrl,
            rows: breakdown,
          ),
        ],
      ),
    );
  }
}

class _RangeTab extends StatelessWidget {
  const _RangeTab({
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
            color: selected ? colors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? colors.accentText : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: colors.textMuted),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 19,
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

class _WeeklyBarChartCard extends StatelessWidget {
  const _WeeklyBarChartCard({
    required this.controller,
    required this.weekRangeLabel,
    required this.bars,
  });

  final ZikrController controller;
  final String weekRangeLabel;
  final List<MapEntry<DateTime, int>> bars;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final todayKey = ZikrFormatters.dateKey(controller.now);
    final maxVal = bars.fold<int>(0, (m, e) => math.max(m, e.value));

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                'সপ্তাহের হিসাব',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: colors.text,
                ),
              ),
              const Spacer(),
              Text(
                weekRangeLabel,
                style: TextStyle(fontSize: 12, color: colors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 142,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: bars.map((entry) {
                final date = entry.key;
                final v = entry.value;
                final isToday = ZikrFormatters.dateKey(date) == todayKey;
                final isPeak = maxVal > 0 && v == maxVal;
                final barHeight = v > 0 && maxVal > 0
                    ? math.max(10.0, ((v / maxVal) * 90.0).roundToDouble())
                    : 4.0;

                Color barColor;
                if (v == 0) {
                  barColor = isToday ? colors.accent : colors.barLow;
                } else if (isPeak || isToday) {
                  barColor = colors.accent;
                } else if (v >= maxVal * 0.5) {
                  barColor = colors.barMid;
                } else {
                  barColor = colors.barLow;
                }

                final dayMonth = ZikrFormatters.formatDayMonth(
                  date,
                  controller.useBengaliDigits,
                );
                final countStr = controller.fmtInt(v);

                return Expanded(
                  child: Tooltip(
                    message: '$dayMonth: $countStr',
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (v > 0)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              countStr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                        Container(
                          width: 28,
                          height: barHeight,
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(5),
                              topRight: Radius.circular(5),
                              bottomLeft: Radius.circular(2),
                              bottomRight: Radius.circular(2),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ZikrFormatters.weekdayShortBn(date.weekday),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight:
                                isToday ? FontWeight.w700 : FontWeight.w400,
                            color: isToday ? colors.text : colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZikrBreakdownCard extends StatelessWidget {
  const _ZikrBreakdownCard({
    required this.controller,
    required this.rows,
  });

  final ZikrController controller;
  final List<ZikrBreakdownEntry> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final topCount = rows.isNotEmpty ? rows.first.count : 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'কোন জিকির কতবার',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: colors.text,
                  ),
                ),
              ),
              InkWell(
                onTap: controller.toggleReportShowAll,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  child: Text(
                    controller.reportShowAllZikrs
                        ? 'শুধু পড়াগুলো'
                        : 'সব দেখান',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colors.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Text(
                'এই সময়ে এখনো কোনো জিকির গণনা করা হয়নি।',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: colors.textMuted),
              ),
            )
          else
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: 11),
              _BreakdownRow(
                title: rows[i].zikr.titleBn,
                countText: controller.fmtInt(rows[i].count),
                fraction: rows[i].count > 0 && topCount > 0
                    ? math.max(0.04, rows[i].count / topCount)
                    : 0.0,
              ),
            ],
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({
    required this.title,
    required this.countText,
    required this.fraction,
  });

  final String title;
  final String countText;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              countText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: colors.text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 6,
            child: Stack(
              children: [
                Container(color: colors.track),
                if (fraction > 0)
                  FractionallySizedBox(
                    widthFactor: fraction.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: colors.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
