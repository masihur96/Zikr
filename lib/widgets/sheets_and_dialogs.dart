import 'package:flutter/material.dart';

import '../data/default_zikrs.dart';
import '../models/zikr_models.dart';
import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Monochrome in-app confirmation dialog.
Future<bool> showZikrConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String cancelLabel = 'থাক, বাদ',
  String confirmLabel = 'হ্যাঁ',
}) async {
  final colors = context.zikrColors;
  final result = await showDialog<bool>(
    context: context,
    barrierColor: colors.overlay,
    builder: (ctx) => AlertDialog(
      backgroundColor: colors.bg,
      title: Text(
        title,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: colors.text,
        ),
      ),
      content: Text(
        message,
        style: TextStyle(
          fontSize: 14,
          height: 1.5,
          color: colors.textMuted,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(
            cancelLabel,
            style: TextStyle(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: colors.accentText,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(
            confirmLabel,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<T?> _showMonochromeSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final colors = context.zikrColors;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: colors.overlay,
    backgroundColor: colors.bg,
    constraints: const BoxConstraints(maxWidth: 430),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: builder,
  );
}

class _SheetHeader extends StatelessWidget {
  const _SheetHeader({
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: colors.text,
            ),
          ),
        ),
        if (trailing != null) ...[
          trailing!,
          const SizedBox(width: 4),
        ],
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'বন্ধ করুন',
          icon: Icon(Icons.close_rounded, size: 20, color: colors.textMuted),
          style: IconButton.styleFrom(
            backgroundColor: colors.surface,
            fixedSize: const Size(34, 34),
            padding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 1. Zikr Picker Sheet (`জিকির বাছাই করুন`)
// =============================================================================

Future<void> showZikrPickerSheet(
  BuildContext context,
  ZikrController controller,
) {
  return _showMonochromeSheet(
    context,
    builder: (ctx) => _ZikrPickerSheet(controller: controller),
  );
}

class _ZikrPickerSheet extends StatefulWidget {
  const _ZikrPickerSheet({required this.controller});
  final ZikrController controller;

  @override
  State<_ZikrPickerSheet> createState() => _ZikrPickerSheetState();
}

class _ZikrPickerSheetState extends State<_ZikrPickerSheet> {
  String _query = '';
  bool _favoritesOnly = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final colors = context.zikrColors;
        final ctrl = widget.controller;
        final q = _query.trim().toLowerCase();

        bool matchesZikr(ZikrItem z) {
          if (q.isEmpty) return true;
          return z.titleBn.toLowerCase().contains(q) ||
              z.meaningBn.toLowerCase().contains(q) ||
              z.arabic.contains(q);
        }

        final combos = ctrl.allCombos.where((c) {
          if (q.isEmpty) return true;
          return c.titleBn.toLowerCase().contains(q);
        }).toList();

        final allFavorites = ctrl.favoriteZikrs;
        final filteredFavorites = allFavorites.where(matchesZikr).toList();
        final zikrs = ctrl.activeZikrs.where(matchesZikr).toList();

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          maxChildSize: 0.92,
          minChildSize: 0.5,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                children: [
                  _SheetHeader(
                    title: 'জিকির বাছাই করুন',
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            showArrangeZikrSheet(context, ctrl);
                          },
                          style: TextButton.styleFrom(
                            backgroundColor: colors.surface,
                            foregroundColor: colors.text,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'সাজান',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            showCustomZikrFormSheet(context, ctrl);
                          },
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
                          child: const Text(
                            '+ নতুন',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'জিকির বা অর্থ লিখুন...',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: colors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // All vs Favourite filter tabs
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        _PickerFilterTab(
                          label: 'সব জিকির',
                          selected: !_favoritesOnly,
                          onTap: () => setState(() => _favoritesOnly = false),
                        ),
                        _PickerFilterTab(
                          label: 'Favourite (${ctrl.fmtInt(allFavorites.length)})',
                          selected: _favoritesOnly,
                          onTap: () => setState(() => _favoritesOnly = true),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView(
                      controller: scrollController,
                      children: _favoritesOnly
                          ? [
                              if (filteredFavorites.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 34,
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    allFavorites.isEmpty
                                        ? 'এখনো কোনো পছন্দের জিকির পিন করা হয়নি।\nতারকা (★) বাটনে ট্যাপ করে পিন করুন।'
                                        : 'কোনো Favourite জিকির পাওয়া যায়নি',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      height: 1.5,
                                      color: colors.textMuted,
                                    ),
                                  ),
                                )
                              else
                                for (final z in filteredFavorites)
                                  _PickerZikrTile(
                                    zikr: z,
                                    targetText: ctrl
                                        .fmtInt(ctrl.getTargetForZikr(z.key)),
                                    isSelected: !ctrl.isComboMode &&
                                        ctrl.activeZikrKey == z.key,
                                    isFavorite: true,
                                    onToggleFavorite: () =>
                                        ctrl.toggleFavoriteZikr(z.key),
                                    onTap: () {
                                      ctrl.selectZikr(z.key);
                                      Navigator.of(context).pop();
                                    },
                                  ),
                            ]
                          : [
                              if (filteredFavorites.isNotEmpty) ...[
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.star_rounded,
                                        size: 15,
                                        color: colors.textMuted,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'পছন্দের জিকির (Pinned)',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: colors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                for (final z in filteredFavorites)
                                  _PickerZikrTile(
                                    zikr: z,
                                    targetText: ctrl
                                        .fmtInt(ctrl.getTargetForZikr(z.key)),
                                    isSelected: !ctrl.isComboMode &&
                                        ctrl.activeZikrKey == z.key,
                                    isFavorite: true,
                                    onToggleFavorite: () =>
                                        ctrl.toggleFavoriteZikr(z.key),
                                    onTap: () {
                                      ctrl.selectZikr(z.key);
                                      Navigator.of(context).pop();
                                    },
                                  ),
                                const SizedBox(height: 12),
                              ],
                              if (combos.isNotEmpty) ...[
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    'জিকির সেট (পরপর পড়া)',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ),
                                for (final combo in combos)
                                  _PickerComboTile(
                                    combo: combo,
                                    controller: ctrl,
                                    isSelected:
                                        ctrl.activeComboKey == combo.key,
                                    onTap: () {
                                      ctrl.selectCombo(combo.key);
                                      Navigator.of(context).pop();
                                    },
                                  ),
                                const SizedBox(height: 12),
                              ],
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'সবার জন্য সাধারণ জিকির',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: colors.textMuted,
                                  ),
                                ),
                              ),
                              if (zikrs.isEmpty)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 28),
                                  child: Center(
                                    child: Text(
                                      'কোনো জিকির পাওয়া যায়নি',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        color: colors.textMuted,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                for (final z in zikrs)
                                  _PickerZikrTile(
                                    zikr: z,
                                    targetText: ctrl
                                        .fmtInt(ctrl.getTargetForZikr(z.key)),
                                    isSelected: !ctrl.isComboMode &&
                                        ctrl.activeZikrKey == z.key,
                                    isFavorite: ctrl.isFavoriteZikr(z.key),
                                    onToggleFavorite: () =>
                                        ctrl.toggleFavoriteZikr(z.key),
                                    onTap: () {
                                      ctrl.selectZikr(z.key);
                                      Navigator.of(context).pop();
                                    },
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

class _PickerFilterTab extends StatelessWidget {
  const _PickerFilterTab({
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
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: selected ? colors.accentText : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerComboTile extends StatelessWidget {
  const _PickerComboTile({
    required this.combo,
    required this.controller,
    required this.isSelected,
    required this.onTap,
  });

  final ZikrCombo combo;
  final ZikrController controller;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final stepsSummary = combo.steps
        .map((s) =>
            '${controller.getZikrByKey(s.zikrKey).titleBn} (${controller.fmtInt(s.target)})')
        .join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected ? colors.accent : colors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              combo.titleBn,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? colors.accentText
                                    : colors.text,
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
                              color: isSelected
                                  ? colors.accentText.withValues(alpha: 0.16)
                                  : colors.surfaceAlt,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'সেট · ${controller.fmtInt(combo.totalTarget)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? colors.accentText
                                    : colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        stepsSummary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: isSelected
                              ? colors.accentText.withValues(alpha: 0.78)
                              : colors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_rounded,
                    size: 20,
                    color: colors.accentText,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerZikrTile extends StatelessWidget {
  const _PickerZikrTile({
    required this.zikr,
    required this.targetText,
    required this.isSelected,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onTap,
  });

  final ZikrItem zikr;
  final String targetText;
  final bool isSelected;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected ? colors.accent : colors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        zikr.titleBn,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? colors.accentText : colors.text,
                        ),
                      ),
                      if (zikr.meaningBn.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          zikr.meaningBn,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: isSelected
                                ? colors.accentText.withValues(alpha: 0.78)
                                : colors.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.accentText.withValues(alpha: 0.16)
                        : colors.surfaceAlt,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    targetText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? colors.accentText : colors.textMuted,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: isFavorite
                      ? 'Favourite থেকে সরান'
                      : 'Favourite পিন করুন',
                  onPressed: onToggleFavorite,
                  constraints: const BoxConstraints(
                    minWidth: 34,
                    minHeight: 34,
                  ),
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 20,
                    color: isSelected
                        ? colors.accentText
                        : (isFavorite ? colors.text : colors.textSubtle),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 2. Arrange Zikr List Sheet (`জিকির লিস্ট সাজান`)
// =============================================================================

Future<void> showArrangeZikrSheet(
  BuildContext context,
  ZikrController controller,
) {
  return _showMonochromeSheet(
    context,
    builder: (ctx) => _ArrangeZikrSheet(controller: controller),
  );
}

class _ArrangeZikrSheet extends StatelessWidget {
  const _ArrangeZikrSheet({required this.controller});
  final ZikrController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final colors = context.zikrColors;
        final visible = controller.activeZikrs;
        final hidden = controller.hiddenBuiltinZikrs;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.82,
          maxChildSize: 0.94,
          minChildSize: 0.55,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SheetHeader(
                    title: 'জিকির লিস্ট সাজান',
                    trailing: TextButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        showCustomZikrFormSheet(context, controller);
                      },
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
                      child: const Text(
                        '+ নতুন',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '⠿ ধরে ড্র্যাগ করে জিকিরের ক্রম সাজান',
                    style: TextStyle(fontSize: 12.5, color: colors.textMuted),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ReorderableListView.builder(
                      scrollController: scrollController,
                      buildDefaultDragHandles: false,
                      itemCount: visible.length,
                      onReorder: controller.reorderActiveZikrs,
                      itemBuilder: (context, index) {
                        final z = visible[index];
                        return Container(
                          key: ValueKey(z.key),
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              ReorderableDragStartListener(
                                index: index,
                                child: Padding(
                                  padding: const EdgeInsets.only(right: 10),
                                  child: Text(
                                    '⠿',
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: colors.textSubtle,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      z.titleBn,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: colors.text,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      z.isBuiltin
                                          ? 'আগের জিকির · লেখা লকড'
                                          : 'নিজের জিকির · টার্গেট ${controller.fmtInt(z.defaultTarget)}',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: colors.textSubtle,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: controller.isFavoriteZikr(z.key)
                                    ? 'Favourite থেকে সরান'
                                    : 'Favourite পিন করুন',
                                onPressed: () =>
                                    controller.toggleFavoriteZikr(z.key),
                                icon: Icon(
                                  controller.isFavoriteZikr(z.key)
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 19,
                                  color: controller.isFavoriteZikr(z.key)
                                      ? colors.text
                                      : colors.textSubtle,
                                ),
                              ),
                              if (!z.isBuiltin)
                                IconButton(
                                  tooltip: 'এডিট',
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    showCustomZikrFormSheet(
                                      context,
                                      controller,
                                      existing: z,
                                    );
                                  },
                                  icon: Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: colors.textMuted,
                                  ),
                                ),
                              IconButton(
                                tooltip: z.isBuiltin
                                    ? 'তালিকা থেকে সরান'
                                    : 'মুছুন',
                                onPressed: () async {
                                  if (z.isBuiltin) {
                                    await controller.hideBuiltinZikr(z.key);
                                  } else {
                                    final impact = controller
                                        .impactedCombosForCustomZikr(z.key);
                                    final buffer = StringBuffer(
                                      '"${z.titleBn}" আপনার লিস্ট থেকে মুছে যাবে। তবে আগের হিসাব থেকে যাবে।',
                                    );
                                    if (impact.modified.isNotEmpty) {
                                      final names = impact.modified
                                          .map((c) => '"${c.titleBn}"')
                                          .join(', ');
                                      buffer.write(
                                        '\n\nসংশ্লিষ্ট জিকির সেট ($names) থেকেও এই জিকিরটি বাদ যাবে।',
                                      );
                                    }
                                    if (impact.removed.isNotEmpty) {
                                      final names = impact.removed
                                          .map((c) => '"${c.titleBn}"')
                                          .join(', ');
                                      buffer.write(
                                        '\n\nকমপক্ষে ২টি ধাপ না থাকায় জিকির সেট ($names) সম্পূর্ণ মুছে যাবে।',
                                      );
                                    }
                                    final ok = await showZikrConfirmDialog(
                                      context,
                                      title: 'জিকির মুছবেন?',
                                      message: buffer.toString(),
                                      confirmLabel: 'হ্যাঁ, মুছুন',
                                    );
                                    if (ok) {
                                      await controller.deleteCustomZikr(z.key);
                                    }
                                  }
                                },
                                icon: Text(
                                  '−',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                    color: colors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  if (hidden.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      'তালিকা থেকে সরানো জিকির (${controller.fmtInt(hidden.length)})',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: colors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: hidden.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (context, index) {
                          final h = hidden[index];
                          return ActionChip(
                            backgroundColor: colors.surface,
                            side: BorderSide(color: colors.border),
                            label: Text(
                              '+ ${h.titleBn}',
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.text,
                              ),
                            ),
                            onPressed: () =>
                                controller.restoreBuiltinZikr(h.key),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// =============================================================================
// 3. Custom Zikr Create / Edit Sheet
// =============================================================================

Future<void> showCustomZikrFormSheet(
  BuildContext context,
  ZikrController controller, {
  ZikrItem? existing,
}) {
  return _showMonochromeSheet(
    context,
    builder: (ctx) => _CustomZikrFormSheet(
      controller: controller,
      existing: existing,
    ),
  );
}

class _CustomZikrFormSheet extends StatefulWidget {
  const _CustomZikrFormSheet({
    required this.controller,
    this.existing,
  });

  final ZikrController controller;
  final ZikrItem? existing;

  @override
  State<_CustomZikrFormSheet> createState() => _CustomZikrFormSheetState();
}

class _CustomZikrFormSheetState extends State<_CustomZikrFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _arabicCtrl;
  late final TextEditingController _meaningCtrl;
  late final TextEditingController _virtueCtrl;
  late final TextEditingController _targetCtrl;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.titleBn ?? '');
    _arabicCtrl = TextEditingController(text: e?.arabic ?? '');
    _meaningCtrl = TextEditingController(text: e?.meaningBn ?? '');
    _virtueCtrl = TextEditingController(text: e?.virtueBn ?? '');
    _targetCtrl = TextEditingController(
      text: widget.controller.fmtInt(e?.defaultTarget ?? 100),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _arabicCtrl.dispose();
    _meaningCtrl.dispose();
    _virtueCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'জিকিরের নাম লিখুন');
      return;
    }
    final target = (ZikrFormatters.parseInt(_targetCtrl.text) ?? 100)
        .clamp(1, 1000000);

    if (widget.existing == null) {
      await widget.controller.addCustomZikr(
        titleBn: name,
        arabic: _arabicCtrl.text,
        meaningBn: _meaningCtrl.text,
        virtueBn: _virtueCtrl.text,
        defaultTarget: target,
      );
    } else {
      await widget.controller.updateCustomZikr(
        key: widget.existing!.key,
        titleBn: name,
        arabic: _arabicCtrl.text,
        meaningBn: _meaningCtrl.text,
        virtueBn: _virtueCtrl.text,
        defaultTarget: target,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _SheetHeader(
              title: isEdit ? 'কাস্টম জিকির এডিট করুন' : 'নতুন কাস্টম জিকির',
            ),
            const SizedBox(height: 14),
            Text(
              'জিকিরের নাম *',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(hintText: 'যেমন: সুবহানাল্লাহ'),
            ),
            const SizedBox(height: 12),
            Text(
              'আরবি (ঐচ্ছিক)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _arabicCtrl,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontFamily: kFontArabic, fontSize: 20),
              decoration: const InputDecoration(hintText: 'سُبْحَانَ اللَّهِ'),
            ),
            const SizedBox(height: 12),
            Text(
              'অর্থ (ঐচ্ছিক)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _meaningCtrl,
              decoration: const InputDecoration(hintText: 'বাংলা অর্থ লিখুন'),
            ),
            const SizedBox(height: 12),
            Text(
              'ফজিলত (ঐচ্ছিক)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _virtueCtrl,
              decoration: const InputDecoration(hintText: 'ফজিলত লিখুন'),
            ),
            const SizedBox(height: 12),
            Text(
              'ডিফল্ট টার্গেট',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colors.text,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _targetCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                ZikrDigitInputFormatter(
                  useBengaliDigits: widget.controller.useBengaliDigits,
                ),
              ],
              decoration: InputDecoration(
                hintText: widget.controller.fmtInt(100),
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorText!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                backgroundColor: colors.accent,
                foregroundColor: colors.accentText,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'সেভ করুন',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 4. Zikr Sets (Combos) List & Editor Sheets
// =============================================================================

Future<void> showCombosListSheet(
  BuildContext context,
  ZikrController controller,
) {
  return _showMonochromeSheet(
    context,
    builder: (ctx) => _CombosListSheet(controller: controller),
  );
}

class _CombosListSheet extends StatelessWidget {
  const _CombosListSheet({required this.controller});
  final ZikrController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final colors = context.zikrColors;
        final combos = controller.allCombos;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SheetHeader(
                title: 'জিকির সেট (পরপর পড়া)',
                trailing: TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    showCustomComboFormSheet(context, controller);
                  },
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
                  child: const Text(
                    '+ নতুন সেট',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: combos.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final c = combos[index];
                    final isActive = controller.activeComboKey == c.key;
                    final summary = c.steps
                        .map((s) =>
                            '${controller.getZikrByKey(s.zikrKey).titleBn} (${controller.fmtInt(s.target)})')
                        .join(' → ');

                    return Material(
                      color: isActive ? colors.accent : colors.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        onTap: () {
                          controller.selectCombo(c.key);
                          Navigator.of(context).pop();
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            c.titleBn,
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              color: isActive
                                                  ? colors.accentText
                                                  : colors.text,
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
                                            color: isActive
                                                ? colors.accentText
                                                    .withValues(alpha: 0.16)
                                                : colors.surfaceAlt,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            c.isBuiltin
                                                ? 'ডিফল্ট · ${controller.fmtInt(c.totalTarget)}'
                                                : controller
                                                    .fmtInt(c.totalTarget),
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                              color: isActive
                                                  ? colors.accentText
                                                  : colors.textMuted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      summary,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: isActive
                                            ? colors.accentText
                                                .withValues(alpha: 0.8)
                                            : colors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!c.isBuiltin) ...[
                                IconButton(
                                  tooltip: 'সেট এডিট',
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    showCustomComboFormSheet(
                                      context,
                                      controller,
                                      existing: c,
                                    );
                                  },
                                  icon: Icon(
                                    Icons.edit_outlined,
                                    size: 18,
                                    color: isActive
                                        ? colors.accentText
                                        : colors.textMuted,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'সেট মুছুন',
                                  onPressed: () async {
                                    final ok = await showZikrConfirmDialog(
                                      context,
                                      title: 'জিকির সেট মুছবেন?',
                                      message:
                                          '"${c.titleBn}" সেটটি মুছে যাবে। তবে আগের জিকিরের হিসাব থেকে যাবে।',
                                      confirmLabel: 'হ্যাঁ, মুছুন',
                                    );
                                    if (ok) {
                                      await controller.deleteCustomCombo(c.key);
                                    }
                                  },
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: isActive
                                        ? colors.accentText
                                        : colors.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Future<void> showCustomComboFormSheet(
  BuildContext context,
  ZikrController controller, {
  ZikrCombo? existing,
}) {
  return _showMonochromeSheet(
    context,
    builder: (ctx) => _CustomComboFormSheet(
      controller: controller,
      existing: existing,
    ),
  );
}

class _CustomComboFormSheet extends StatefulWidget {
  const _CustomComboFormSheet({
    required this.controller,
    this.existing,
  });

  final ZikrController controller;
  final ZikrCombo? existing;

  @override
  State<_CustomComboFormSheet> createState() => _CustomComboFormSheetState();
}

class _EditableComboStep {
  _EditableComboStep({
    required this.id,
    required this.zikrKey,
    required this.target,
    required String initialText,
  }) : targetCtrl = TextEditingController(text: initialText);

  final String id;
  final String zikrKey;
  int target;
  final TextEditingController targetCtrl;

  ZikrComboStep toStep() => ZikrComboStep(zikrKey: zikrKey, target: target);

  void dispose() => targetCtrl.dispose();
}

class _CustomComboFormSheetState extends State<_CustomComboFormSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _addTargetCtrl;
  late List<_EditableComboStep> _steps;
  late String _selectedAddZikrKey;
  int _nextStepId = 0;
  String? _errorText;

  _EditableComboStep _createRow(String zikrKey, int target) {
    return _EditableComboStep(
      id: 'combo_step_${_nextStepId++}',
      zikrKey: zikrKey,
      target: target,
      initialText: widget.controller.fmtInt(target),
    );
  }

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.titleBn ?? '');
    _addTargetCtrl = TextEditingController(text: widget.controller.fmtInt(33));
    final initialSteps = widget.existing?.steps ??
        const [
          ZikrComboStep(zikrKey: 'subhanallah', target: 33),
          ZikrComboStep(zikrKey: 'alhamdulillah', target: 33),
        ];
    _steps = initialSteps.map((s) => _createRow(s.zikrKey, s.target)).toList();
    _selectedAddZikrKey = widget.controller.activeZikrs.first.key;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _addTargetCtrl.dispose();
    for (final row in _steps) {
      row.dispose();
    }
    super.dispose();
  }

  void _addStep() {
    if (_steps.length >= 20) {
      setState(() => _errorText = 'সর্বোচ্চ ২০টি ধাপ যোগ করা যাবে');
      return;
    }
    final target =
        (ZikrFormatters.parseInt(_addTargetCtrl.text) ?? 33).clamp(1, 1000000);
    setState(() {
      _errorText = null;
      _steps.add(_createRow(_selectedAddZikrKey, target));
    });
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _errorText = 'সেটের নাম লিখুন');
      return;
    }
    if (_steps.length < 2) {
      setState(() => _errorText = 'কমপক্ষে ২টি জিকির যোগ করুন');
      return;
    }
    final steps = _steps.map((r) => r.toStep()).toList();
    if (widget.existing == null) {
      await widget.controller.addCustomCombo(titleBn: name, steps: steps);
    } else {
      await widget.controller.updateCustomCombo(
        key: widget.existing!.key,
        titleBn: name,
        steps: steps,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final zikrs = widget.controller.activeZikrs;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.6,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + bottomInset),
          child: ListView(
            controller: scrollController,
            children: [
              _SheetHeader(
                title: widget.existing != null
                    ? 'জিকির সেট এডিট করুন'
                    : 'নতুন জিকির সেট তৈরি করুন',
              ),
              const SizedBox(height: 12),
              Text(
                'সেটের নাম',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _nameCtrl,
                decoration:
                    const InputDecoration(hintText: 'যেমন: সকালের তাসবিহ'),
              ),
              const SizedBox(height: 14),
              Text(
                'ধাপসমূহ (⠿ ধরে সাজান)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 8),
              if (_steps.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'কমপক্ষে ২টি জিকির যোগ করুন।',
                    style: TextStyle(fontSize: 13, color: colors.textMuted),
                  ),
                )
              else
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: _steps.length,
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (newIndex > oldIndex) newIndex--;
                      final item = _steps.removeAt(oldIndex);
                      _steps.insert(newIndex, item);
                    });
                  },
                  itemBuilder: (context, index) {
                    final row = _steps[index];
                    final zikr = widget.controller.getZikrByKey(row.zikrKey);
                    return Container(
                      key: ValueKey(row.id),
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          ReorderableDragStartListener(
                            index: index,
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Text(
                                '⠿',
                                style: TextStyle(
                                  fontSize: 17,
                                  color: colors.textSubtle,
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  zikr.titleBn,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: colors.text,
                                  ),
                                ),
                                Text(
                                  'ধাপ ${widget.controller.fmtInt(index + 1)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: colors.textSubtle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: 68,
                            child: TextField(
                              controller: row.targetCtrl,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              inputFormatters: [
                                ZikrDigitInputFormatter(
                                  useBengaliDigits:
                                      widget.controller.useBengaliDigits,
                                ),
                              ],
                              decoration: const InputDecoration(
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                isDense: true,
                              ),
                              onChanged: (val) {
                                final parsed = ZikrFormatters.parseInt(val);
                                if (parsed != null && parsed >= 1) {
                                  row.target = parsed.clamp(1, 1000000);
                                }
                              },
                            ),
                          ),
                          IconButton(
                            tooltip: 'ধাপ সরান',
                            onPressed: () {
                              setState(() {
                                final removed = _steps.removeAt(index);
                                removed.dispose();
                              });
                            },
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              const SizedBox(height: 10),
              Text(
                'নতুন ধাপ যোগ করুন',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: zikrs.any((z) => z.key == _selectedAddZikrKey)
                    ? _selectedAddZikrKey
                    : zikrs.first.key,
                isExpanded: true,
                items: zikrs
                    .map(
                      (z) => DropdownMenuItem<String>(
                        value: z.key,
                        child: Text(
                          z.titleBn,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedAddZikrKey = val);
                  }
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _addTargetCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        ZikrDigitInputFormatter(
                          useBengaliDigits: widget.controller.useBengaliDigits,
                        ),
                      ],
                      decoration: InputDecoration(
                        hintText:
                            'টার্গেট (${widget.controller.fmtInt(33)})',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _addStep,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.surfaceAlt,
                      foregroundColor: colors.text,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      '+ ধাপ যোগ',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              if (_errorText != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorText!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: colors.text,
                  ),
                ),
              ],
              const SizedBox(height: 16),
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
                child: const Text(
                  'সেভ করুন',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// =============================================================================
// 5. Target Modal (`আজকের টার্গেট`), Bulk Add (`একসাথে যোগ করুন`), Past Day
// =============================================================================

Future<void> showTargetSheet(
  BuildContext context,
  ZikrController controller,
) {
  return _showMonochromeSheet(
    context,
    builder: (ctx) => _TargetSheet(controller: controller),
  );
}

class _TargetSheet extends StatefulWidget {
  const _TargetSheet({required this.controller});
  final ZikrController controller;

  @override
  State<_TargetSheet> createState() => _TargetSheetState();
}

class _TargetSheetState extends State<_TargetSheet> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.controller.fmtInt(widget.controller.currentTarget),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _apply(int value) async {
    await widget.controller.setSessionTarget(
      widget.controller.activeZikrKey,
      value.clamp(1, 1000000),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    const presets = [7, 33, 100, 1000];
    final current = widget.controller.currentTarget;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SheetHeader(title: 'আজকের টার্গেট'),
          const SizedBox(height: 14),
          Row(
            children: presets.map((p) {
              final selected = p == current;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: p == presets.last ? 0 : 8),
                  child: InkWell(
                    onTap: () => _apply(p),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: selected ? colors.accent : colors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? colors.accent : colors.border,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          widget.controller.fmtInt(p),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: selected ? colors.accentText : colors.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Text(
            'নিজের টার্গেট',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.text,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _ctrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              ZikrDigitInputFormatter(
                useBengaliDigits: widget.controller.useBengaliDigits,
              ),
            ],
            decoration: InputDecoration(
              hintText: widget.controller.fmtDigits('যেমন: 500'),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () {
              final parsed = ZikrFormatters.parseInt(_ctrl.text);
              if (parsed != null && parsed >= 1) {
                _apply(parsed);
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: colors.accentText,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'সেভ করুন',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showBulkAddSheet(
  BuildContext context,
  ZikrController controller,
) {
  return _showMonochromeSheet(
    context,
    builder: (ctx) => _BulkAddSheet(controller: controller),
  );
}

class _BulkAddSheet extends StatefulWidget {
  const _BulkAddSheet({required this.controller});
  final ZikrController controller;

  @override
  State<_BulkAddSheet> createState() => _BulkAddSheetState();
}

class _BulkAddSheetState extends State<_BulkAddSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final parsed = ZikrFormatters.parseInt(_ctrl.text);
    if (parsed == null || parsed < 1) return;
    final capped = parsed.clamp(1, 100000);
    await widget.controller.applyDelta(capped, showFeedbackToast: true);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SheetHeader(title: 'একসাথে যোগ করুন'),
          const SizedBox(height: 14),
          Text(
            'কতবার যোগ করবেন?',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.text,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              ZikrDigitInputFormatter(
                useBengaliDigits: widget.controller.useBengaliDigits,
              ),
            ],
            decoration: InputDecoration(
              hintText: widget.controller.fmtDigits('যেমন: 50 বা 100'),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: colors.accentText,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'যোগ করুন',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showPastDaySheet(
  BuildContext context,
  ZikrController controller, {
  DateTime? initialDate,
}) {
  return _showMonochromeSheet(
    context,
    builder: (ctx) => _PastDaySheet(
      controller: controller,
      initialDate: initialDate,
    ),
  );
}

class _PastDaySheet extends StatefulWidget {
  const _PastDaySheet({
    required this.controller,
    this.initialDate,
  });
  final ZikrController controller;
  final DateTime? initialDate;

  @override
  State<_PastDaySheet> createState() => _PastDaySheetState();
}

class _PastDaySheetState extends State<_PastDaySheet> {
  late DateTime _selectedDate;
  late String _selectedZikrKey;
  final _countCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate != null
        ? ZikrFormatters.dateOnly(widget.initialDate!)
        : ZikrFormatters.dateOnly(widget.controller.now)
            .subtract(const Duration(days: 1));
    _selectedZikrKey = widget.controller.activeZikrKey;
  }

  @override
  void dispose() {
    _countCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = ZikrFormatters.dateOnly(widget.controller.now);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: today,
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submit() async {
    final count = ZikrFormatters.parseInt(_countCtrl.text);
    if (count == null || count < 1) return;
    final ok = await widget.controller.addPastDayEntry(
      date: _selectedDate,
      zikrKey: _selectedZikrKey,
      count: count.clamp(1, 100000),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final zikrs = widget.controller.activeZikrs;
    final dateText = widget.controller.fmtDigits(
      '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SheetHeader(title: 'আগের দিনের হিসাব যোগ'),
          const SizedBox(height: 14),
          Text(
            'তারিখ',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.text,
            ),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: _pickDate,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      dateText,
                      style: TextStyle(fontSize: 14.5, color: colors.text),
                    ),
                  ),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: colors.textMuted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'জিকির',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.text,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: zikrs.any((z) => z.key == _selectedZikrKey)
                ? _selectedZikrKey
                : zikrs.first.key,
            isExpanded: true,
            items: zikrs
                .map(
                  (z) => DropdownMenuItem<String>(
                    value: z.key,
                    child: Text(z.titleBn, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedZikrKey = v);
            },
          ),
          const SizedBox(height: 12),
          Text(
            'কতবার পড়েছেন?',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.text,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _countCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              ZikrDigitInputFormatter(
                useBengaliDigits: widget.controller.useBengaliDigits,
              ),
            ],
            decoration: InputDecoration(
              hintText: widget.controller.fmtDigits('যেমন: 100'),
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: colors.accentText,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'যোগ করুন',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows and allows editing/deleting every Zikr count logged for a specific [date].
Future<void> showDayLogDetailSheet(
  BuildContext context,
  ZikrController controller,
  DateTime date,
) {
  return _showMonochromeSheet(
    context,
    builder: (ctx) => _DayLogDetailSheet(
      controller: controller,
      date: ZikrFormatters.dateOnly(date),
    ),
  );
}

class _DayLogDetailSheet extends StatelessWidget {
  const _DayLogDetailSheet({
    required this.controller,
    required this.date,
  });

  final ZikrController controller;
  final DateTime date;

  Future<void> _editEntry(
    BuildContext context,
    ZikrBreakdownEntry entry,
  ) async {
    final colors = context.zikrColors;
    final updated = await showDialog<int>(
      context: context,
      barrierColor: colors.overlay,
      builder: (ctx) => _EditDayEntryDialog(
        controller: controller,
        entry: entry,
      ),
    );
    if (updated != null) {
      await controller.setDayEntry(
        date: date,
        zikrKey: entry.zikr.key,
        count: updated,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final colors = context.zikrColors;
        final entries = controller.breakdownForDate(date);
        final total = controller.dayTotal(date);
        final dateLabel = controller.fmtDigits(
          '${date.day}/${date.month}/${date.year}',
        );
        final weekday = ZikrFormatters.weekdayShortBn(date.weekday);

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.62,
          maxChildSize: 0.9,
          minChildSize: 0.42,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _SheetHeader(
                    title: '$dateLabel · $weekday',
                    trailing: entries.isNotEmpty
                        ? TextButton(
                            onPressed: () async {
                              final ok = await showZikrConfirmDialog(
                                context,
                                title: 'এই দিনের সব হিসাব মুছবেন?',
                                message:
                                    '$dateLabel তারিখের মোট ${controller.fmtInt(total)} বারের হিসাব মুছে যাবে।',
                                confirmLabel: 'হ্যাঁ, মুছুন',
                              );
                              if (ok) {
                                await controller.deleteDayLogs(date);
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              }
                            },
                            style: TextButton.styleFrom(
                              backgroundColor: colors.surface,
                              foregroundColor: colors.text,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'সব মুছুন',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'মোট: ${controller.fmtInt(total)} বার',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: entries.isEmpty
                        ? Center(
                            child: Text(
                              'এই তারিখে কোনো হিসাব নেই।',
                              style: TextStyle(
                                fontSize: 13.5,
                                color: colors.textMuted,
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: entries.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final item = entries[index];
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.zikr.titleBn,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: colors.text,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${controller.fmtInt(item.count)} বার',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: colors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'এডিট',
                                      onPressed: () => _editEntry(context, item),
                                      icon: Icon(
                                        Icons.edit_outlined,
                                        size: 19,
                                        color: colors.textMuted,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'মুছুন',
                                      onPressed: () async {
                                        final ok = await showZikrConfirmDialog(
                                          context,
                                          title: 'হিসাব মুছবেন?',
                                          message:
                                              '"${item.zikr.titleBn}" (${controller.fmtInt(item.count)} বার) এই তারিখ থেকে মুছে যাবে।',
                                          confirmLabel: 'হ্যাঁ, মুছুন',
                                        );
                                        if (ok) {
                                          await controller.deleteDayEntry(
                                            date: date,
                                            zikrKey: item.zikr.key,
                                          );
                                        }
                                      },
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 19,
                                        color: colors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      showPastDaySheet(
                        context,
                        controller,
                        initialDate: date,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.text,
                      side: BorderSide(color: colors.borderStrong),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      '+ এই দিনে জিকির যোগ করুন',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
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

class _EditDayEntryDialog extends StatefulWidget {
  const _EditDayEntryDialog({
    required this.controller,
    required this.entry,
  });

  final ZikrController controller;
  final ZikrBreakdownEntry entry;

  @override
  State<_EditDayEntryDialog> createState() => _EditDayEntryDialogState();
}

class _EditDayEntryDialogState extends State<_EditDayEntryDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.controller.fmtInt(widget.entry.count),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = ZikrFormatters.parseInt(_ctrl.text);
    if (parsed != null) {
      Navigator.of(context).pop(parsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return AlertDialog(
      backgroundColor: colors.bg,
      title: Text(
        widget.entry.zikr.titleBn,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 16.5,
          fontWeight: FontWeight.w700,
          color: colors.text,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'সঠিক সংখ্যা লিখুন (মুছতে ${widget.controller.fmtInt(0)} দিন)',
            style: TextStyle(fontSize: 13, color: colors.textMuted),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [
              ZikrDigitInputFormatter(
                useBengaliDigits: widget.controller.useBengaliDigits,
              ),
            ],
            decoration: InputDecoration(
              hintText: widget.controller.fmtDigits('যেমন: 100'),
            ),
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'বাতিল',
            style: TextStyle(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: colors.accentText,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: _submit,
          child: const Text(
            'সেভ করুন',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 6. Combo Completed Modal & About Sheet
// =============================================================================

Future<void> showComboCompletedModal(
  BuildContext context,
  ZikrController controller,
  String comboTitle,
) async {
  final colors = context.zikrColors;
  final chooseAnother = await showDialog<bool>(
    context: context,
    barrierColor: colors.overlay,
    builder: (ctx) => AlertDialog(
      backgroundColor: colors.bg,
      title: Text(
        '$comboTitle সম্পন্ন!',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: colors.text,
        ),
      ),
      content: Text(
        'এখন কি অন্য কোনো জিকির করবেন?',
        style: TextStyle(fontSize: 14.5, color: colors.textMuted),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(
            'না, আবার শুরু',
            style: TextStyle(
              color: colors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: colors.accentText,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text(
            'হ্যাঁ, তালিকা দেখুন',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  if (chooseAnother == true && context.mounted) {
    await showZikrPickerSheet(context, controller);
  } else if (chooseAnother == false) {
    await controller.resetComboProgress();
  }
}

Future<void> showAboutSheet(BuildContext context) {
  return _showMonochromeSheet(
    context,
    builder: (ctx) {
      final colors = context.zikrColors;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.82,
        maxChildSize: 0.94,
        minChildSize: 0.55,
        builder: (context, scrollController) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: Column(
              children: [
                const _SheetHeader(title: 'Zikr সম্পর্কে'),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: colors.accent,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'ذِكر',
                                style: TextStyle(
                                  fontFamily: kFontArabic,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: colors.accentText,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Zikr',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: colors.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              kAppVersionBn,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: colors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              kAboutDescriptionBn,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.55,
                                color: colors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'ধন্যবাদ · Kazi Azim',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: colors.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'নতুন কী এসেছে',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: colors.text,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final release in kChangelogReleases)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    release.version,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: colors.text,
                                    ),
                                  ),
                                  if (release.isNew) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.accent,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        'নতুন',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: colors.accentText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 8),
                              for (final item in release.items)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 5),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '•  ',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: colors.textMuted,
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          item,
                                          style: TextStyle(
                                            fontSize: 12.8,
                                            height: 1.45,
                                            color: colors.textMuted,
                                          ),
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
                ),
              ],
            ),
          );
        },
      );
    },
  );
}
