import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../models/zikr_models.dart';
import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Opens the CSV Export preview & share/save/copy bottom sheet.
Future<void> showCsvExportSheet(
  BuildContext context,
  ZikrController controller,
) {
  final colors = context.zikrColors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: colors.bg,
    barrierColor: colors.overlay,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _CsvExportSheet(controller: controller),
  );
}

/// Opens the Shareable Summary Card preview & image/text share bottom sheet.
Future<void> showSummaryCardSheet(
  BuildContext context,
  ZikrController controller,
) {
  final colors = context.zikrColors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: colors.bg,
    barrierColor: colors.overlay,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _SummaryCardSheet(controller: controller),
  );
}

class _CsvExportSheet extends StatefulWidget {
  const _CsvExportSheet({required this.controller});
  final ZikrController controller;

  @override
  State<_CsvExportSheet> createState() => _CsvExportSheetState();
}

class _CsvExportSheetState extends State<_CsvExportSheet> {
  late bool _allTimeScope;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _allTimeScope = widget.controller.reportRange == ReportRange.allTime;
  }

  ReportRange get _effectiveRange =>
      _allTimeScope ? ReportRange.allTime : widget.controller.reportRange;

  Future<void> _copyCsv(String csv) async {
    await Clipboard.setData(ClipboardData(text: csv));
    widget.controller.showToast(
      widget.controller.isEnglish
          ? 'CSV text copied'
          : 'CSV টেক্সট কপি করা হয়েছে',
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _shareCsv() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.controller.shareCsvExport(range: _effectiveRange);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveCsv() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.controller.saveCsvExport(range: _effectiveRange);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final ctrl = widget.controller;
    final activeRange = _effectiveRange;
    final stats = ctrl.csvExportStats(range: activeRange);
    final csv = ctrl.buildCsvExport(range: activeRange);
    final allLines = csv.split('\n');
    final previewLines = allLines.take(10).join('\n');
    final hasCurrentNonAll = ctrl.reportRange != ReportRange.allTime;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ctrl.tr.csvExportTitle,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: colors.text,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: colors.textMuted),
              ),
            ],
          ),
          if (hasCurrentNonAll) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _ScopeChip(
                    label: ctrl.reportPeriodTitle(ctrl.reportRange),
                    selected: !_allTimeScope,
                    onTap: () => setState(() => _allTimeScope = false),
                  ),
                  _ScopeChip(
                    label: ctrl.tr.allTimeTab,
                    selected: _allTimeScope,
                    onTap: () => setState(() => _allTimeScope = true),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              stats.entries == 0
                  ? ctrl.tr.noCsvData
                  : ctrl.tr.csvStatsLine(
                      ctrl.fmtInt(stats.days),
                      ctrl.fmtInt(stats.entries),
                      ctrl.fmtInt(stats.total),
                    ),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            constraints: const BoxConstraints(maxHeight: 150),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.bg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
            ),
            child: SingleChildScrollView(
              child: Text(
                allLines.length > 10
                    ? '$previewLines\n${ctrl.tr.moreRowsLabel(ctrl.fmtInt(allLines.length - 10))}'
                    : previewLines,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11.5,
                  height: 1.4,
                  color: colors.textMuted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: stats.entries == 0 || _busy ? null : _shareCsv,
            style: FilledButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: colors.accentText,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.ios_share_rounded, size: 18),
            label: Text(
              ctrl.tr.shareCsvBtn,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: stats.entries == 0 || _busy ? null : _saveCsv,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.text,
                    side: BorderSide(color: colors.border),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.save_alt_rounded, size: 17),
                  label: Text(
                    ctrl.tr.saveFileBtn,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed:
                      stats.entries == 0 || _busy ? null : () => _copyCsv(csv),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.text,
                    side: BorderSide(color: colors.border),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.copy_rounded, size: 17),
                  label: Text(
                    ctrl.tr.copyCsvBtn,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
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

class _SummaryCardSheet extends StatefulWidget {
  const _SummaryCardSheet({required this.controller});
  final ZikrController controller;

  @override
  State<_SummaryCardSheet> createState() => _SummaryCardSheetState();
}

class _SummaryCardSheetState extends State<_SummaryCardSheet> {
  final GlobalKey _cardKey = GlobalKey();
  late bool _darkCard;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _darkCard = widget.controller.isDarkMode;
  }

  Future<Uint8List?> _capturePngBytes() async {
    final renderObject = _cardKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) return null;
    final image = await renderObject.toImage(pixelRatio: 3.0);
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _shareAsImage() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await _capturePngBytes();
      if (bytes == null) {
        await widget.controller.shareSummaryText(widget.controller.reportRange);
        if (mounted) Navigator.of(context).pop();
        return;
      }
      await widget.controller.shareSummaryCardImage(
        pngBytes: bytes,
        range: widget.controller.reportRange,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveAsImage() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final bytes = await _capturePngBytes();
      if (bytes == null) {
        widget.controller.showToast(
          widget.controller.isEnglish
              ? 'Unable to render card image'
              : 'কার্ড ছবি তৈরি করা যায়নি',
        );
        return;
      }
      await widget.controller.saveSummaryCardImage(
        pngBytes: bytes,
        range: widget.controller.reportRange,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _shareAsText() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.controller.shareSummaryText(widget.controller.reportRange);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final ctrl = widget.controller;
    final range = ctrl.reportRange;
    final cardColors = _darkCard
        ? (ctrl.isOledMode ? ZikrColors.oled : ZikrColors.dark)
        : ZikrColors.light;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ctrl.tr.summaryCardTitle,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: colors.text,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, color: colors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Card appearance toggle
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _ScopeChip(
                  label: ctrl.tr.lightCardLabel,
                  selected: !_darkCard,
                  onTap: () => setState(() => _darkCard = false),
                ),
                _ScopeChip(
                  label: ctrl.tr.darkCardLabel,
                  selected: _darkCard,
                  onTap: () => setState(() => _darkCard = true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // RepaintBoundary wrapping the visual Summary Card
          RepaintBoundary(
            key: _cardKey,
            child: ZikrSummaryCard(
              controller: ctrl,
              range: range,
              cardColors: cardColors,
            ),
          ),
          const SizedBox(height: 14),

          FilledButton.icon(
            onPressed: _busy ? null : _shareAsImage,
            style: FilledButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: colors.accentText,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.share_rounded, size: 18),
            label: Text(
              ctrl.tr.shareCardImageBtn,
              style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _saveAsImage,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.text,
                    side: BorderSide(color: colors.border),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.download_rounded, size: 17),
                  label: Text(
                    ctrl.tr.saveImageBtn,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : _shareAsText,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.text,
                    side: BorderSide(color: colors.border),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.notes_rounded, size: 17),
                  label: Text(
                    ctrl.tr.shareTextBtn,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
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

/// Pure monochrome Shareable Summary Card rendered inside [RepaintBoundary] for PNG capture.
class ZikrSummaryCard extends StatelessWidget {
  const ZikrSummaryCard({
    super.key,
    required this.controller,
    required this.range,
    required this.cardColors,
  });

  final ZikrController controller;
  final ReportRange range;
  final ZikrColors cardColors;

  @override
  Widget build(BuildContext context) {
    final c = cardColors;
    final periodTitle = controller.reportPeriodTitle(range);
    final total = controller.rangeTotal(range);
    final avg = controller.rangeDailyAverage(range);
    final topZikrs = controller.breakdownForRange(range, includeAll: false)
        .take(3)
        .toList();

    final s = controller.tr;
    final isMonthly = range == ReportRange.thisMonth;
    final thirdStatLabel =
        isMonthly ? s.cardActiveDaysLabel : s.cardBestDayLabel;
    final thirdStatValue = isMonthly
        ? '${controller.fmtInt(controller.monthActiveDaysCount(controller.effectiveReportMonth))}/${controller.fmtInt(ZikrFormatters.daysInMonth(controller.effectiveReportMonth.year, controller.effectiveReportMonth.month))}'
        : controller.tr.timesCount(controller.fmtInt(controller.bestDayTotal));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.borderStrong.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand & Period Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: c.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  s.cardBrandTag,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: c.accentText,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                periodTitle,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: c.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Hero Total
          Text(
            s.totalZikrKpi,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: c.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            s.timesCount(controller.fmtInt(total)),
            style: TextStyle(
              fontSize: 30,
              height: 1.15,
              fontWeight: FontWeight.w700,
              color: c.text,
            ),
          ),
          const SizedBox(height: 14),

          // 3 Mini Stat Pills
          Row(
            children: [
              _CardMiniStat(
                colors: c,
                label: s.cardAvgLabel,
                value: s.avgUnit(controller.fmtAvg(avg)),
              ),
              const SizedBox(width: 8),
              _CardMiniStat(
                colors: c,
                label: s.cardStreakLabel,
                value: s.daysUnit(controller.fmtInt(controller.currentStreakDays)),
              ),
              const SizedBox(width: 8),
              _CardMiniStat(
                colors: c,
                label: thirdStatLabel,
                value: thirdStatValue,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Activity Visual (Monthly Mini Heatmap or Weekly/4-Week Bars)
          if (range == ReportRange.thisMonth) ...[
            _MiniMonthHeatmapStrip(
              colors: c,
              controller: controller,
              monthAnchor: controller.effectiveReportMonth,
            ),
            const SizedBox(height: 14),
          ] else if (range == ReportRange.thisWeek ||
              range == ReportRange.lastWeek) ...[
            _MiniWeekBarsStrip(
              colors: c,
              controller: controller,
              bars: controller.chartWeekBars,
            ),
            const SizedBox(height: 14),
          ],

          // Top Zikrs
          if (topZikrs.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.cardTopZikrsLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < topZikrs.length; i++) ...[
                    if (i > 0) const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          '${controller.fmtInt(i + 1)}.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.textMuted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            controller.zikrTitle(topZikrs[i].zikr),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: c.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          s.timesCount(controller.fmtInt(topZikrs[i].count)),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: c.text,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Card Footer
          Row(
            children: [
              Expanded(
                child: Text(
                  controller.currentUser != null
                      ? controller.currentUser!.name
                      : s.cardDefaultFooter,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: c.textSubtle,
                  ),
                ),
              ),
              Text(
                s.alhamdulillahWord,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: c.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardMiniStat extends StatelessWidget {
  const _CardMiniStat({
    required this.colors,
    required this.label,
    required this.value,
  });

  final ZikrColors colors;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, color: colors.textMuted),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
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

class _MiniMonthHeatmapStrip extends StatelessWidget {
  const _MiniMonthHeatmapStrip({
    required this.colors,
    required this.controller,
    required this.monthAnchor,
  });

  final ZikrColors colors;
  final ZikrController controller;
  final DateTime monthAnchor;

  @override
  Widget build(BuildContext context) {
    final days = controller.monthCalendarDays(monthAnchor);
    final maxVal = days.fold<int>(0, (m, e) => math.max(m, e.value));
    final offset =
        ZikrFormatters.saturdayFirstColumnIndex(days.first.key.weekday);
    final rows = ((offset + days.length) / 7).ceil();

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            controller.tr.cardMiniHeatmapLabel,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          for (var r = 0; r < rows; r++)
            Padding(
              padding: EdgeInsets.only(bottom: r == rows - 1 ? 0 : 4),
              child: Row(
                children: [
                  for (var col = 0; col < 7; col++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: _buildMiniCell(
                          slotIndex: r * 7 + col,
                          offset: offset,
                          days: days,
                          maxVal: maxVal,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMiniCell({
    required int slotIndex,
    required int offset,
    required List<MapEntry<DateTime, int>> days,
    required int maxVal,
  }) {
    final idx = slotIndex - offset;
    if (idx < 0 || idx >= days.length) {
      return const SizedBox(height: 16);
    }
    final count = days[idx].value;
    final ratio = (maxVal > 0 && count > 0) ? count / maxVal : 0.0;
    final Color fill;
    if (count == 0) {
      fill = colors.bg;
    } else if (ratio <= 0.35) {
      fill = Color.lerp(colors.surfaceAlt, colors.accent, 0.28)!;
    } else if (ratio <= 0.7) {
      fill = Color.lerp(colors.surfaceAlt, colors.accent, 0.6)!;
    } else {
      fill = colors.accent;
    }

    return Container(
      height: 16,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(4),
        border: count == 0 ? Border.all(color: colors.border, width: 0.6) : null,
      ),
    );
  }
}

class _MiniWeekBarsStrip extends StatelessWidget {
  const _MiniWeekBarsStrip({
    required this.colors,
    required this.controller,
    required this.bars,
  });

  final ZikrColors colors;
  final ZikrController controller;
  final List<MapEntry<DateTime, int>> bars;

  @override
  Widget build(BuildContext context) {
    final maxVal = bars.fold<int>(0, (m, e) => math.max(m, e.value));
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: SizedBox(
        height: 58,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: bars.map((e) {
            final h = e.value > 0 && maxVal > 0
                ? math.max(8.0, (e.value / maxVal) * 34.0)
                : 4.0;
            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    width: 18,
                    height: h,
                    decoration: BoxDecoration(
                      color: e.value > 0 ? colors.accent : colors.barLow,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    ZikrFormatters.weekdayShort(
                      e.key.weekday,
                      english: controller.isEnglish,
                    ),
                    style: TextStyle(fontSize: 9.5, color: colors.textMuted),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({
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
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? colors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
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
