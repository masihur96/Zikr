import 'package:flutter/material.dart';

import '../models/zikr_models.dart';
import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/sheets_and_dialogs.dart';
import 'alarm_sheet.dart';
import 'auth_screen.dart';

/// Opens the full Settings modal/sheet matching kaziazim.com/zikr.
Future<void> showSettingsSheet(
  BuildContext context,
  ZikrController controller,
) {
  final colors = context.zikrColors;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: colors.overlay,
    backgroundColor: colors.bg,
    constraints: const BoxConstraints(maxWidth: 430),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _SettingsSheet(controller: controller),
  );
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet({required this.controller});

  final ZikrController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final colors = context.zikrColors;
        final ctrl = controller;
        final user = ctrl.currentUser;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.9,
          maxChildSize: 0.96,
          minChildSize: 0.6,
          builder: (context, scrollController) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 8),
                  child: Row(
                    children: [
                        Expanded(
                          child: Text(
                            ctrl.tr.settingsTitle,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: colors.text,
                            ),
                          ),
                        ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: colors.textMuted,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: colors.surface,
                          fixedSize: const Size(34, 34),
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                    children: [
                      // User Profile Card
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: colors.accent,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                user?.initial ?? 'G',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: colors.accentText,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    user?.name ?? ctrl.tr.guestUser,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: colors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user?.email ?? ctrl.tr.offlineDeviceSubtitle,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () {
                                if (user == null) {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => AuthScreen(
                                        controller: ctrl,
                                        isModal: true,
                                      ),
                                    ),
                                  );
                                } else {
                                  ctrl.logoutToGuest();
                                }
                              },
                              style: TextButton.styleFrom(
                                backgroundColor: colors.accent,
                                foregroundColor: colors.accentText,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              child: Text(
                                user == null
                                    ? ctrl.tr.loginSignupBtn
                                    : ctrl.tr.logoutBtn,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Counter Style Section
                      _SectionTitle(ctrl.tr.counterStyleSection),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ctrl.tr.howToCountTitle,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: colors.text,
                              ),
                            ),
                            Text(
                              ctrl.tr.switchAnytimeSubtitle,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _StyleChoiceCard(
                                  title: ctrl.tr.tapCircleTitle,
                                  subtitle: ctrl.tr.tapCircleSubtitle,
                                  icon: Icons.radio_button_unchecked_rounded,
                                  selected:
                                      ctrl.counterStyle == CounterStyle.circle,
                                  onTap: () => ctrl
                                      .setCounterStyle(CounterStyle.circle),
                                ),
                                const SizedBox(width: 10),
                                _StyleChoiceCard(
                                  title: ctrl.tr.tasbihBeadTitle,
                                  subtitle: ctrl.tr.tasbihBeadSubtitle,
                                  icon: Icons.linear_scale_rounded,
                                  selected:
                                      ctrl.counterStyle == CounterStyle.tasbih,
                                  onTap: () => ctrl
                                      .setCounterStyle(CounterStyle.tasbih),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Divider(height: 1, color: colors.divider),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    ctrl.tr.tasbihSlideDirLabel,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: colors.text,
                                    ),
                                  ),
                                ),
                                _SegmentedPair<TasbihSlideDir>(
                                  value: ctrl.tasbihSlideDir,
                                  leftValue: TasbihSlideDir.down,
                                  leftLabel: ctrl.tr.slideDownLabel,
                                  rightValue: TasbihSlideDir.up,
                                  rightLabel: ctrl.tr.slideUpLabel,
                                  onChanged: ctrl.setTasbihSlideDir,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // General Settings
                      _SectionTitle(ctrl.tr.generalSection),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          ctrl.tr.themeLabel,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: colors.text,
                                          ),
                                        ),
                                        if (ctrl.isOledMode)
                                          Text(
                                            'Pure Black OLED (#000000)',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: colors.textMuted,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  _SegmentedOptions<ThemePreference>(
                                    value: ctrl.themePreference,
                                    options: [
                                      (
                                        value: ThemePreference.light,
                                        label: ctrl.tr.themeLight,
                                      ),
                                      (
                                        value: ThemePreference.dark,
                                        label: ctrl.tr.themeDark,
                                      ),
                                      (
                                        value: ThemePreference.oled,
                                        label: ctrl.tr.themeOled,
                                      ),
                                    ],
                                    onChanged: ctrl.setTheme,
                                  ),
                                ],
                              ),
                            ),
                            Divider(height: 1, color: colors.divider),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ctrl.tr.languageLabel,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: colors.text,
                                      ),
                                    ),
                                  ),
                                  _SegmentedPair<AppLanguage>(
                                    value: ctrl.appLanguage,
                                    leftValue: AppLanguage.bn,
                                    leftLabel: 'বাংলা',
                                    rightValue: AppLanguage.en,
                                    rightLabel: 'English',
                                    onChanged: ctrl.setLanguage,
                                  ),
                                ],
                              ),
                            ),
                            Divider(height: 1, color: colors.divider),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ctrl.tr.numeralsLabel,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: colors.text,
                                      ),
                                    ),
                                  ),
                                  _SegmentedPair<NumeralStyle>(
                                    value: ctrl.numeralStyle,
                                    leftValue: NumeralStyle.bengali,
                                    leftLabel: ctrl.tr.numeralsBn,
                                    rightValue: NumeralStyle.latin,
                                    rightLabel: '123',
                                    onChanged: ctrl.setNumeralStyle,
                                  ),
                                ],
                              ),
                            ),
                            Divider(height: 1, color: colors.divider),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              activeThumbColor: colors.accentText,
                              activeTrackColor: colors.accent,
                              title: Text(
                                ctrl.tr.vibrationTitle,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: colors.text,
                                ),
                              ),
                              subtitle: Text(
                                ctrl.tr.vibrationSubtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.textMuted,
                                ),
                              ),
                              value: ctrl.vibrationEnabled,
                              onChanged: ctrl.setVibrationEnabled,
                            ),
                            Divider(height: 1, color: colors.divider),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              activeThumbColor: colors.accentText,
                              activeTrackColor: colors.accent,
                              title: Text(
                                ctrl.tr.perTapHapticTitle,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: colors.text,
                                ),
                              ),
                              subtitle: Text(
                                ctrl.perTapHaptic && !ctrl.vibrationEnabled
                                    ? ctrl.tr.perTapMutedNote
                                    : ctrl.tr.perTapSubtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.textMuted,
                                ),
                              ),
                              value: ctrl.perTapHaptic,
                              onChanged: ctrl.setPerTapHaptic,
                            ),
                            Divider(height: 1, color: colors.divider),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              activeThumbColor: colors.accentText,
                              activeTrackColor: colors.accent,
                              title: Text(
                                ctrl.tr.keepScreenOnTitle,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: colors.text,
                                ),
                              ),
                              subtitle: Text(
                                ctrl.tr.keepScreenOnSubtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.textMuted,
                                ),
                              ),
                              value: ctrl.keepScreenOn,
                              onChanged: ctrl.setKeepScreenOn,
                            ),
                            Divider(height: 1, color: colors.divider),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              activeThumbColor: colors.accentText,
                              activeTrackColor: colors.accent,
                              title: Text(
                                ctrl.tr.volumeCountingTitle,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: colors.text,
                                ),
                              ),
                              subtitle: Text(
                                ctrl.tr.volumeCountingSubtitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colors.textMuted,
                                ),
                              ),
                              value: ctrl.volumeButtonCounting,
                              onChanged: ctrl.setVolumeButtonCounting,
                            ),
                            if (ctrl.volumeButtonCounting) ...[
                              Divider(height: 1, color: colors.divider),
                              SwitchListTile.adaptive(
                                contentPadding: EdgeInsets.zero,
                                activeThumbColor: colors.accentText,
                                activeTrackColor: colors.accent,
                                title: Text(
                                  ctrl.tr.volumeDownTitle,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: colors.text,
                                  ),
                                ),
                                subtitle: Text(
                                  ctrl.tr.volumeDownSubtitle,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colors.textMuted,
                                  ),
                                ),
                                value: ctrl.volumeDownCounts,
                                onChanged: ctrl.setVolumeDownCounts,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Zikr Alarm & Schedule Section
                      _SectionTitle(ctrl.tr.alarmSection),
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: _ActionRow(
                          title: ctrl.tr.alarmRowTitle,
                          subtitle: ctrl.tr.alarmRowSubtitle(
                            ctrl.fmtInt(ctrl.enabledAlarmCount),
                            ctrl.fmtInt(ctrl.alarms.length),
                          ),
                          onTap: () => showZikrAlarmsSheet(context, ctrl),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Zikr List Section
                      _SectionTitle(ctrl.tr.zikrListSection),
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            _ActionRow(
                              title: ctrl.tr.arrangeZikrTitle,
                              subtitle: ctrl.tr.arrangeZikrSubtitle(
                                ctrl.fmtInt(ctrl.customZikrs.length),
                                ctrl.fmtInt(ctrl.hiddenBuiltinKeys.length),
                              ),
                              onTap: () =>
                                  showArrangeZikrSheet(context, ctrl),
                            ),
                            Divider(
                              height: 1,
                              indent: 14,
                              endIndent: 14,
                              color: colors.divider,
                            ),
                            _ActionRow(
                              title: ctrl.tr.addCustomZikrRow,
                              subtitle: ctrl.tr.addCustomZikrSubtitle,
                              onTap: () =>
                                  showCustomZikrFormSheet(context, ctrl),
                            ),
                            Divider(
                              height: 1,
                              indent: 14,
                              endIndent: 14,
                              color: colors.divider,
                            ),
                            _ActionRow(
                              title: ctrl.tr.combosRowTitle,
                              subtitle: ctrl.tr.combosRowSubtitle(
                                ctrl.fmtInt(ctrl.allCombos.length),
                              ),
                              onTap: () =>
                                  showCombosListSheet(context, ctrl),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Reset Section
                      _SectionTitle(ctrl.tr.resetAccountSection),
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            _ActionRow(
                              title: ctrl.tr.resetCountsTitle,
                              subtitle: ctrl.tr.resetCountsSubtitle,
                              onTap: () async {
                                final ok = await showZikrConfirmDialog(
                                  context,
                                  title: ctrl.tr.resetCountsDialogTitle,
                                  message: ctrl.tr.resetCountsDialogMsg,
                                  cancelLabel: ctrl.tr.cancelDefaultBtn,
                                  confirmLabel: ctrl.tr.confirmResetBtn,
                                );
                                if (ok) await ctrl.resetCountsOnly();
                              },
                            ),
                            Divider(
                              height: 1,
                              indent: 14,
                              endIndent: 14,
                              color: colors.divider,
                            ),
                            _ActionRow(
                              title: ctrl.tr.resetAllTitle,
                              subtitle: ctrl.tr.resetAllSubtitle,
                              onTap: () async {
                                final ok = await showZikrConfirmDialog(
                                  context,
                                  title: ctrl.tr.resetAllDialogTitle,
                                  message: ctrl.tr.resetAllDialogMsg,
                                  cancelLabel: ctrl.tr.cancelDefaultBtn,
                                  confirmLabel: ctrl.tr.confirmResetBtn,
                                );
                                if (ok) await ctrl.resetAllData();
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // About & Updates
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: _ActionRow(
                          title: ctrl.tr.aboutRowTitle,
                          subtitle: ctrl.tr.aboutRowSubtitle,
                          onTap: () => showAboutSheet(
                            context,
                            isEnglish: ctrl.isEnglish,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: colors.textMuted,
        ),
      ),
    );
  }
}

class _StyleChoiceCard extends StatelessWidget {
  const _StyleChoiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? colors.bg : colors.surfaceAlt,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? colors.borderStrong : colors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 22, color: colors.text),
                  const Spacer(),
                  if (selected)
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: colors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: colors.accentText,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: colors.text,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11.5, color: colors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentedPair<T> extends StatelessWidget {
  const _SegmentedPair({
    required this.value,
    required this.leftValue,
    required this.leftLabel,
    required this.rightValue,
    required this.rightLabel,
    required this.onChanged,
  });

  final T value;
  final T leftValue;
  final String leftLabel;
  final T rightValue;
  final String rightLabel;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return _SegmentedOptions<T>(
      value: value,
      options: [
        (value: leftValue, label: leftLabel),
        (value: rightValue, label: rightLabel),
      ],
      onChanged: onChanged,
    );
  }
}

class _SegmentedOptions<T> extends StatelessWidget {
  const _SegmentedOptions({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final T value;
  final List<({T value, String label})> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final opt in options) _buildItem(colors, opt.value, opt.label),
        ],
      ),
    );
  }

  Widget _buildItem(ZikrColors colors, T itemValue, String label) {
    final selected = value == itemValue;
    return GestureDetector(
      onTap: () => onChanged(itemValue),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? colors.accentText : colors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: colors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: colors.textMuted),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: colors.textSubtle,
            ),
          ],
        ),
      ),
    );
  }
}
