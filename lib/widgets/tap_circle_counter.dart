import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Circular Tap Counter with rounded progress arc, bump animation, and target pulse.
class TapCircleCounter extends StatefulWidget {
  const TapCircleCounter({
    super.key,
    required this.count,
    required this.formattedCount,
    required this.progress,
    required this.targetLabel,
    required this.onTap,
    this.subtitle = 'ট্যাপ করুন',
    this.semanticsLabel = 'ট্যাপ করে গুনুন',
    this.isFocus = false,
    this.targetPulseRevision = 0,
  });

  final int count;
  final String formattedCount;
  final double progress; // 0..1
  final String targetLabel;
  final VoidCallback onTap;
  final String subtitle;
  final String semanticsLabel;
  final bool isFocus;
  final int targetPulseRevision;

  @override
  State<TapCircleCounter> createState() => _TapCircleCounterState();
}

class _TapCircleCounterState extends State<TapCircleCounter>
    with TickerProviderStateMixin {
  late final AnimationController _bumpController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _bumpController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didUpdateWidget(covariant TapCircleCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count) {
      _bumpController.forward(from: 0);
    }
    if (oldWidget.targetPulseRevision != widget.targetPulseRevision) {
      _pulseController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bumpController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final screenW = MediaQuery.sizeOf(context).width;
    final diameter = widget.isFocus
        ? math.min(screenW * 0.82, 320.0)
        : 194.0;
    final strokeWidth = widget.isFocus ? 9.0 : 11.0;

    return AnimatedBuilder(
      animation: Listenable.merge([_bumpController, _pulseController]),
      builder: (context, child) {
        final pulseWave = math.sin(_pulseController.value * math.pi);
        final ringScale = 1.0 + (widget.isFocus ? 0.045 : 0.035) * pulseWave;
        final bumpWave = math.sin(_bumpController.value * math.pi);
        final numScale = 1.0 + (widget.isFocus ? 0.06 : 0.08) * bumpWave;

        return Transform.scale(
          scale: ringScale,
          child: Semantics(
            button: true,
            label: widget.semanticsLabel,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onTap,
              child: SizedBox(
                width: diameter,
                height: diameter,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: widget.progress.clamp(0.0, 1.0)),
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  builder: (context, animProgress, _) {
                    return CustomPaint(
                      painter: _CircleRingPainter(
                        progress: animProgress,
                        trackColor: colors.track,
                        accentColor: colors.accent,
                        strokeWidth: strokeWidth,
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Transform.scale(
                                scale: numScale,
                                child: Text(
                                  widget.formattedCount,
                                  style: TextStyle(
                                    fontSize: widget.isFocus ? 82 : 52,
                                    fontWeight: FontWeight.w700,
                                    height: 1.05,
                                    color: colors.text,
                                  ),
                                ),
                              ),
                              if (widget.isFocus) ...[
                                const SizedBox(height: 6),
                                Text(
                                  widget.targetLabel,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: colors.textMuted,
                                  ),
                                ),
                                if (widget.subtitle.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    widget.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: colors.textSubtle,
                                    ),
                                  ),
                                ],
                              ] else ...[
                                const SizedBox(height: 2),
                                Text(
                                  widget.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: colors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.surface,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    widget.targetLabel,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: colors.textMuted,
                                    ),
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
            ),
          ),
        );
      },
    );
  }
}

class _CircleRingPainter extends CustomPainter {
  _CircleRingPainter({
    required this.progress,
    required this.trackColor,
    required this.accentColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color accentColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.001) {
      final arcPaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CircleRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
