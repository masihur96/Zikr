import 'package:flutter/material.dart';

import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';

/// Top Zikr selector card with optional set step pills, expandable Arabic,
/// Bengali meaning, and Fazilat (virtue).
class ZikrCard extends StatelessWidget {
  const ZikrCard({
    super.key,
    required this.controller,
    required this.onOpenPicker,
  });

  final ZikrController controller;
  final VoidCallback onOpenPicker;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final zikr = controller.currentZikr;
    final combo = controller.activeCombo;
    final shortScreen = MediaQuery.sizeOf(context).height < 700;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          // Selector Pill + Favourite Pin Toggle
          Row(
            children: [
              Expanded(
                child: Material(
                  color: colors.surfaceAlt,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: onOpenPicker,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              combo != null
                                  ? controller.tr
                                      .setPrefix(controller.comboTitle(combo))
                                  : controller.zikrTitle(zikr),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: colors.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: colors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (combo == null) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: controller.isCurrentZikrFavorite
                      ? controller.tr.unpinFavoriteTooltip
                      : controller.tr.pinFavoriteTooltip,
                  child: Material(
                    color: controller.isCurrentZikrFavorite
                        ? colors.accent
                        : colors.surfaceAlt,
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: () => controller.toggleFavoriteZikr(zikr.key),
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          controller.isCurrentZikrFavorite
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 20,
                          color: controller.isCurrentZikrFavorite
                              ? colors.accentText
                              : colors.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),

          // Combo step pills (only in Zikr Set mode)
          if (combo != null) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(combo.steps.length, (index) {
                  final step = combo.steps[index];
                  final stepZikr = controller.getZikrByKey(step.zikrKey);
                  final done = index < controller.comboStepProgress.length
                      ? controller.comboStepProgress[index]
                      : 0;
                  final isActive = index == controller.comboStepIndex;
                  final isCompleted = done >= step.target;

                  return Padding(
                    padding: EdgeInsets.only(
                      right: index == combo.steps.length - 1 ? 0 : 6,
                    ),
                    child: InkWell(
                      onTap: () => controller.selectComboStep(index),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isActive ? colors.accent : colors.surfaceAlt,
                          borderRadius: BorderRadius.circular(999),
                          border: isCompleted && !isActive
                              ? Border.all(
                                  color: colors.textMuted.withValues(alpha: 0.4),
                                )
                              : null,
                        ),
                        child: Text(
                          '${controller.zikrTitle(stepZikr)} ${controller.fmtInt(done)}/${controller.fmtInt(step.target)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isActive ? colors.accentText : colors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],

          // Expandable Arabic Text
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 12),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(6, 14, 6, 8),
              child: zikr.arabic.trim().isNotEmpty
                  ? Text(
                      zikr.arabic,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: kFontArabic,
                        fontSize: shortScreen ? 22 : 28,
                        height: shortScreen ? 1.5 : 1.72,
                        color: colors.text,
                      ),
                    )
                  : Text(
                      controller.zikrTitle(zikr),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: colors.text,
                      ),
                    ),
            ),
            crossFadeState: controller.showArabic
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 180),
          ),

          // Meaning
          if (controller.zikrMeaning(zikr).trim().isNotEmpty)
            Text(
              controller.zikrMeaning(zikr),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: colors.textMuted,
              ),
            ),

          // Divider + Fazilat
          if (controller.zikrVirtue(zikr).trim().isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(
                height: 1,
                thickness: 1,
                color: colors.divider,
              ),
            ),
            Text(
              controller.tr.virtueLine(controller.zikrVirtue(zikr)),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: colors.textSubtle,
              ),
            ),
          ],

          // Bottom Chevron Toggle (Arabic expand/collapse)
          const SizedBox(height: 2),
          InkWell(
            onTap: controller.toggleShowArabic,
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: double.infinity,
              height: 24,
              child: Center(
                child: AnimatedRotation(
                  turns: controller.showArabic ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: colors.textSubtle,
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
