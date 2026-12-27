import 'package:flutter/material.dart';

import '../state/zikr_controller.dart';
import '../theme/app_theme.dart';

/// Quick circular toggle button for enabling or disabling completion vibration.
class VibrationToggleButton extends StatelessWidget {
  const VibrationToggleButton({
    super.key,
    required this.controller,
    this.size = 38,
  });

  final ZikrController controller;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final enabled = controller.vibrationEnabled;

    return Tooltip(
      message: enabled
          ? 'ভাইব্রেশন চালু (বন্ধ করতে ট্যাপ করুন)'
          : 'ভাইব্রেশন বন্ধ (চালু করতে ট্যাপ করুন)',
      child: Material(
        color: enabled ? colors.accent : colors.surface,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: controller.toggleVibration,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              enabled
                  ? Icons.vibration_rounded
                  : Icons.phone_android_rounded,
              size: size * 0.48,
              color: enabled ? colors.accentText : colors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
