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
                          'সেটিংস',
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
                                    user?.name ?? 'গেস্ট ইউজার',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: colors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    user?.email ??
                                        'ডাটা এই ডিভাইসে অফলাইনে সেভ হচ্ছে',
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
                                user == null ? 'লগইন / সাইনআপ' : 'লগআউট',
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
                      _SectionTitle('কাউন্টার স্টাইল'),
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
                              'কোনভাবে গুনতে চান?',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: colors.text,
                              ),
                            ),
                            Text(
                              'যেকোনো সময় বদলে নিতে পারবেন',
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                _StyleChoiceCard(
                                  title: 'ট্যাপ সার্কেল',
                                  subtitle: 'বড় গোল বাটন',
                                  icon: Icons.radio_button_unchecked_rounded,
                                  selected:
                                      ctrl.counterStyle == CounterStyle.circle,
                                  onTap: () => ctrl
                                      .setCounterStyle(CounterStyle.circle),
                                ),
                                const SizedBox(width: 10),
                                _StyleChoiceCard(
                                  title: 'তাসবিহ দানা',
                                  subtitle: 'হাতে স্লাইড করে',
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
                                    'তাসবিহ স্লাইডের দিক',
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
                                  leftLabel: 'নিচে ↓',
                                  rightValue: TasbihSlideDir.up,
                                  rightLabel: 'উপরে ↑',
                                  onChanged: ctrl.setTasbihSlideDir,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // General Settings
                      _SectionTitle('সাধারণ সেটিংস'),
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
                                    child: Text(
                                      'থিম',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: colors.text,
                                      ),
                                    ),
                                  ),
                                  _SegmentedPair<ThemePreference>(
                                    value: ctrl.themePreference,
                                    leftValue: ThemePreference.light,
                                    leftLabel: 'সাদা',
                                    rightValue: ThemePreference.dark,
                                    rightLabel: 'কালো',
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
                                      'সংখ্যা',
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
                                    leftLabel: 'বাংলা',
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
                                'ভাইব্রেশন',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: colors.text,
                                ),
                              ),
                              subtitle: Text(
                                'টার্গেট পূরণ হলে একবার ভাইব্রেশন',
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
                                'স্ক্রিন অন রাখুন',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: colors.text,
                                ),
                              ),
                              subtitle: Text(
                                'জিকিরের সময় স্ক্রিন অফ হবে না',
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
                                'ভলিউম বাটনে গণনা (Eyes-Free)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: colors.text,
                                ),
                              ),
                              subtitle: Text(
                                'স্ক্রিনে না তাকিয়ে Volume Up চেপে জিকির গুনুন',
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
                                  'Volume Down দিয়েও বাড়ান',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: colors.text,
                                  ),
                                ),
                                subtitle: Text(
                                  'Volume Down চাপলেও কাউন্টার ১ বাড়বে',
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
                      _SectionTitle('জিকির অ্যালার্ম'),
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: _ActionRow(
                          title: 'Zikr Alarm ও সময়সূচি',
                          subtitle:
                              'চালু অ্যালার্ম: ${ctrl.fmtInt(ctrl.enabledAlarmCount)} / ${ctrl.fmtInt(ctrl.alarms.length)} · সকাল, সন্ধ্যা, রাত ও কাস্টম',
                          onTap: () => showZikrAlarmsSheet(context, ctrl),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Zikr List Section
                      _SectionTitle('জিকির লিস্ট'),
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            _ActionRow(
                              title: 'জিকির লিস্ট সাজান',
                              subtitle:
                                  'নিজের জিকির: ${ctrl.fmtInt(ctrl.customZikrs.length)} · সরানো: ${ctrl.fmtInt(ctrl.hiddenBuiltinKeys.length)}',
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
                              title: '+ নিজের জিকির যোগ করুন',
                              subtitle: 'অফলাইনে সরাসরি নিজের জিকির যোগ করুন',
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
                              title: 'জিকির সেট (পরপর পড়া)',
                              subtitle:
                                  'মোট সেট: ${ctrl.fmtInt(ctrl.allCombos.length)} · নিজের সেট তৈরি করুন',
                              onTap: () =>
                                  showCombosListSheet(context, ctrl),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Reset Section
                      _SectionTitle('রিসেট ও অ্যাকাউন্ট'),
                      Container(
                        decoration: BoxDecoration(
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: [
                            _ActionRow(
                              title: 'সব কাউন্ট মুছে ফেলুন',
                              subtitle: 'দিন ও সপ্তাহের কাউন্ট ০ হয়ে যাবে',
                              onTap: () async {
                                final ok = await showZikrConfirmDialog(
                                  context,
                                  title: 'সব কাউন্ট মুছে ফেলবেন?',
                                  message:
                                      'আপনার সব দিন ও সপ্তাহের কাউন্ট ০ হয়ে যাবে, তবে জিকির লিস্ট আর নিজের জিকির থেকে যাবে।',
                                  confirmLabel: 'হ্যাঁ, রিসেট',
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
                              title: 'সব ডাটা রিসেট করুন',
                              subtitle: 'কাউন্ট, কাস্টম জিকির ও সেট মুছে যাবে',
                              onTap: () async {
                                final ok = await showZikrConfirmDialog(
                                  context,
                                  title: 'সব ডাটা রিসেট করবেন?',
                                  message:
                                      'আপনার সব কাউন্ট, নিজের যোগ করা জিকির আর সাজানো লিস্ট একেবারে মুছে যাবে। পরে ফেরত পাবেন না।',
                                  confirmLabel: 'হ্যাঁ, রিসেট',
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
                          title: 'অ্যাপ সম্পর্কে ও নতুন আপডেট',
                          subtitle: 'Zikr · ভার্সন ১.৯.১',
                          onTap: () => showAboutSheet(context),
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
          _buildItem(colors, leftValue, leftLabel),
          _buildItem(colors, rightValue, rightLabel),
        ],
      ),
    );
  }

  Widget _buildItem(ZikrColors colors, T itemValue, String label) {
    final selected = value == itemValue;
    return GestureDetector(
      onTap: () => onChanged(itemValue),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
