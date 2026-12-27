import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../models/zikr_models.dart';
import '../theme/app_theme.dart';

/// Physics and geometry config for [TasbihBeadLane].
class _BeadConfig {
  const _BeadConfig({
    required this.beadSize,
    required this.spacing,
    required this.gap,
    required this.collarHeight,
    required this.activeOffset,
  });

  final double beadSize;
  final double spacing;
  final double gap;
  final double collarHeight;
  final double activeOffset;

  double get pitch => beadSize + spacing;

  static const normal = _BeadConfig(
    beadSize: 36,
    spacing: 4,
    gap: 36,
    collarHeight: 4,
    activeOffset: 6,
  );

  static const focus = _BeadConfig(
    beadSize: 48,
    spacing: 5,
    gap: 48,
    collarHeight: 5,
    activeOffset: 0,
  );
}

enum _AnimPhase { idle, dragging, drop, feed, springBack }

/// Interactive vertical 3D matte Tasbih bead strand matching kaziazim.com/zikr.
///
/// Supports both tapping anywhere on the lane and dragging/flicking beads
/// in [slideDir] (`down` or `up`) with physical stack spacing, marker beads
/// at every [target] interval, and smooth feed/recoil animations.
class TasbihBeadLane extends StatefulWidget {
  const TasbihBeadLane({
    super.key,
    required this.count,
    required this.target,
    required this.slideDir,
    required this.onCountIncrement,
    this.contextKey,
    this.semanticsLabel = 'তাসবিহ দানা কাউন্টার',
    this.isFocus = false,
    this.width,
    this.height,
  });

  final int count;
  final int target;
  final TasbihSlideDir slideDir;
  final VoidCallback onCountIncrement;
  final Object? contextKey;
  final String semanticsLabel;
  final bool isFocus;
  final double? width;
  final double? height;

  @override
  State<TasbihBeadLane> createState() => _TasbihBeadLaneState();
}

class _TasbihBeadLaneState extends State<TasbihBeadLane>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;

  _AnimPhase _phase = _AnimPhase.idle;
  double _dragProgress = 0; // -0.9 .. 1.0
  double _pressSquash = 0; // 0 .. 4.5
  double _dropStartDrag = 0;
  double _animElapsedMs = 0;
  double _animDurationMs = 1;
  Duration? _lastTickTime;

  // Pointer tracking
  double _pointerStartY = 0;
  double _lastRawDy = 0;
  double _prevSampleY = 0;
  int _prevSampleMs = 0;
  int _pointerDownMs = 0;
  double _peakVelPxPerMs = 0;
  bool _hitBottomDuringDrag = false;
  int? _activePointerId;

  _BeadConfig get _cfg =>
      widget.isFocus ? _BeadConfig.focus : _BeadConfig.normal;

  bool get _isUp => widget.slideDir == TasbihSlideDir.up;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void didUpdateWidget(covariant TasbihBeadLane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_phase == _AnimPhase.idle &&
        widget.contextKey == oldWidget.contextKey &&
        widget.count > oldWidget.count) {
      _phase = _AnimPhase.feed;
      _dragProgress = 0;
      _pressSquash = 0;
      _animElapsedMs = 0;
      _animDurationMs = 175.0;
      _ensureTicker();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _ensureTicker() {
    if (!_ticker.isActive) {
      _lastTickTime = null;
      _ticker.start();
    }
  }

  void _stopTicker() {
    if (_ticker.isActive) {
      _ticker.stop();
    }
    _lastTickTime = null;
  }

  void _onTick(Duration elapsed) {
    final prev = _lastTickTime;
    _lastTickTime = elapsed;
    if (prev == null) return;
    final dtMs = (elapsed - prev).inMicroseconds / 1000.0;
    if (dtMs <= 0) return;

    setState(() {
      _animElapsedMs += dtMs;
      final t = (_animElapsedMs / _animDurationMs).clamp(0.0, 1.0);

      if (_phase == _AnimPhase.drop) {
        if (t >= 1.0) {
          _commitAndStartFeed();
        }
      } else if (_phase == _AnimPhase.feed || _phase == _AnimPhase.springBack) {
        if (t >= 1.0) {
          _phase = _AnimPhase.idle;
          _dragProgress = 0;
          _pressSquash = 0;
          _stopTicker();
        }
      }
    });
  }

  void _commitAndStartFeed() {
    _phase = _AnimPhase.feed;
    _dragProgress = 0;
    _pressSquash = 0;
    _animElapsedMs = 0;
    _animDurationMs = 175.0;
    _ensureTicker();
    widget.onCountIncrement();
  }

  void _startDropThenFeed(double fromDrag) {
    _phase = _AnimPhase.drop;
    _dropStartDrag = fromDrag.clamp(0.0, 1.0);
    _pressSquash = 0;
    _animElapsedMs = 0;
    _animDurationMs = math.max(45.0, (95.0 * (1.0 - _dropStartDrag)).roundToDouble());
    _ensureTicker();
  }

  void _startSpringBack(double fromDrag) {
    _phase = _AnimPhase.springBack;
    _dropStartDrag = fromDrag;
    _pressSquash = 0;
    _animElapsedMs = 0;
    _animDurationMs = 160.0;
    _ensureTicker();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (_activePointerId != null) return;
    _activePointerId = event.pointer;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    _pointerStartY = event.localPosition.dy;
    _lastRawDy = 0;
    _prevSampleY = event.localPosition.dy;
    _prevSampleMs = nowMs;
    _pointerDownMs = nowMs;
    _peakVelPxPerMs = 0;
    _hitBottomDuringDrag = false;

    setState(() {
      _phase = _AnimPhase.dragging;
      _dragProgress = 0;
      _pressSquash = 0;
      _stopTicker();
    });
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _activePointerId || _phase != _AnimPhase.dragging) {
      return;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final rawDy = _isUp
        ? (_pointerStartY - event.localPosition.dy)
        : (event.localPosition.dy - _pointerStartY);
    _lastRawDy = rawDy;

    final dt = nowMs - _prevSampleMs;
    if (dt > 0) {
      final stepDy = _isUp
          ? (_prevSampleY - event.localPosition.dy)
          : (event.localPosition.dy - _prevSampleY);
      final vel = stepDy / dt;
      if (vel > _peakVelPxPerMs) _peakVelPxPerMs = vel;
      _prevSampleY = event.localPosition.dy;
      _prevSampleMs = nowMs;
    }

    setState(() {
      if (rawDy >= 0) {
        _dragProgress = (rawDy / _cfg.gap).clamp(0.0, 1.0);
        if (!_hitBottomDuringDrag && rawDy >= _cfg.gap) {
          _hitBottomDuringDrag = true;
          widget.onCountIncrement();
        }
        if (_hitBottomDuringDrag) {
          _pressSquash = math.min(4.5, (rawDy - _cfg.gap) * 0.14);
        }
      } else {
        _dragProgress = math.max(-0.9, rawDy / 45.0);
        _pressSquash = 0;
      }
    });
  }

  void _onPointerEnd(int pointerId) {
    if (pointerId != _activePointerId) return;
    _activePointerId = null;

    if (_hitBottomDuringDrag) {
      setState(() {
        _phase = _AnimPhase.feed;
        _dragProgress = 0;
        _pressSquash = 0;
        _animElapsedMs = 0;
        _animDurationMs = 175.0;
        _ensureTicker();
      });
      return;
    }

    final elapsedMs = DateTime.now().millisecondsSinceEpoch - _pointerDownMs;
    final isQuickTap = _lastRawDy.abs() < 9.0 && elapsedMs < 260;
    final isCommitDrag = _dragProgress >= 0.42 ||
        (_dragProgress >= 0.16 && _peakVelPxPerMs > 0.28);

    setState(() {
      if (isQuickTap || isCommitDrag) {
        _startDropThenFeed(_dragProgress);
      } else {
        _startSpringBack(_dragProgress);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.zikrColors;
    final shortScreen = MediaQuery.sizeOf(context).height < 700;
    final laneW = widget.width ??
        (widget.isFocus ? 160.0 : (shortScreen ? 124.0 : 138.0));
    final laneH = widget.height ??
        (widget.isFocus
            ? math.min(MediaQuery.sizeOf(context).height * 0.72, 480.0)
            : (shortScreen
                ? (MediaQuery.sizeOf(context).height * 0.38).clamp(216.0, 256.0)
                : (MediaQuery.sizeOf(context).height * 0.38).clamp(238.0, 336.0)));

    final animT = (_animElapsedMs / _animDurationMs).clamp(0.0, 1.0);

    return Semantics(
      button: true,
      label: widget.semanticsLabel,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: (e) => _onPointerEnd(e.pointer),
        onPointerCancel: (e) => _onPointerEnd(e.pointer),
        child: SizedBox(
          width: laneW,
          height: laneH,
          child: ClipRect(
            child: ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.white,
                  Colors.white,
                  Colors.transparent,
                ],
                stops: [0.0, 0.15, 0.85, 1.0],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: CustomPaint(
                painter: _TasbihBeadPainter(
                  colors: colors,
                  cfg: _cfg,
                  baseCount: widget.count,
                  target: widget.target,
                  isUp: _isUp,
                  phase: _phase,
                  dragProgress: _dragProgress,
                  dropStartDrag: _dropStartDrag,
                  pressSquash: _pressSquash,
                  animT: animT,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TasbihBeadPainter extends CustomPainter {
  _TasbihBeadPainter({
    required this.colors,
    required this.cfg,
    required this.baseCount,
    required this.target,
    required this.isUp,
    required this.phase,
    required this.dragProgress,
    required this.dropStartDrag,
    required this.pressSquash,
    required this.animT,
  });

  final ZikrColors colors;
  final _BeadConfig cfg;
  final int baseCount;
  final int target;
  final bool isUp;
  final _AnimPhase phase;
  final double dragProgress;
  final double dropStartDrag;
  final double pressSquash;
  final double animT;

  static double _easeOutCubic(double t) => 1 - math.pow(1 - t, 3).toDouble();
  static double _easeInQuad(double t) => t * t;

  double _slotRestTop(int slot, double activeTop) {
    if (slot <= 0) {
      return activeTop + slot * cfg.pitch;
    }
    return activeTop + cfg.pitch + cfg.gap + (slot - 1) * cfg.pitch;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final centerX = size.width / 2;
    final activeTop =
        (size.height / 2 - (cfg.pitch + cfg.gap) / 2 + cfg.activeOffset)
            .roundToDouble();

    // 1. Braided vertical cord
    _paintCord(canvas, size, centerX);

    // 2. Gap chevron cue (fades while dragging)
    final cueOpacity = phase == _AnimPhase.dragging
        ? (1.0 - dragProgress.abs() * 2.5).clamp(0.0, 1.0)
        : 1.0;
    if (cueOpacity > 0.02) {
      final rawCueY = activeTop + cfg.beadSize + (cfg.spacing + cfg.gap) / 2;
      final cueY = isUp ? size.height - rawCueY : rawCueY;
      _paintGapCue(canvas, Offset(centerX, cueY), cueOpacity);
    }

    // 3. Compute active drag/animation values for each slot (-6..+6)
    double activeDrag = 0;
    double feedFrac = 1; // 1 = settled
    double dropEase = 0;

    switch (phase) {
      case _AnimPhase.idle:
        activeDrag = 0;
        break;
      case _AnimPhase.dragging:
        activeDrag = dragProgress;
        break;
      case _AnimPhase.drop:
        dropEase = _easeInQuad(animT);
        activeDrag = dropStartDrag + (1.0 - dropStartDrag) * dropEase;
        break;
      case _AnimPhase.feed:
        feedFrac = _easeOutCubic(animT);
        break;
      case _AnimPhase.springBack:
        activeDrag = dropStartDrag * (1.0 - _easeOutCubic(animT));
        break;
    }

    // Paint beads from far ends inward so active bead draws cleanly.
    for (var slot = -6; slot <= 6; slot++) {
      final ordinal = baseCount + 1 - slot;
      final isMarker = target > 1 && ordinal > 0 && ordinal % target == 0;

      double topY = _slotRestTop(slot, activeTop);
      double scale = slot == 0 ? 1.05 : 1.0;
      double countedTint = slot >= 1 ? 1.0 : 0.0;

      if (phase == _AnimPhase.feed) {
        if (slot == 1) {
          // Newly committed bead settles from (activeTop + gap) to slot 1 rest.
          final startY = activeTop + cfg.gap;
          topY = startY + (topY - startY) * feedFrac;
          scale = 1.01 - 0.01 * feedFrac;
          countedTint = 0.52 + 0.48 * feedFrac;
        } else if (slot <= 0) {
          // Upper stack feeds down by 1 pitch.
          final prevY = _slotRestTop(slot - 1, activeTop);
          topY = prevY + (topY - prevY) * feedFrac;
          if (slot == 0) {
            scale = 1.0 + 0.05 * feedFrac;
          }
        } else {
          // Lower stack recoil on impact.
          final recoil = feedFrac < 0.45
              ? math.sin((feedFrac / 0.45) * math.pi) * 3.5
              : 0.0;
          final prevY = _slotRestTop(slot - 1, activeTop);
          topY = prevY + (topY - prevY) * feedFrac + recoil;
        }
      } else if (activeDrag >= 0) {
        if (slot == 0) {
          topY = activeTop + activeDrag * cfg.gap;
          scale = 1.05 - 0.04 * activeDrag;
          countedTint = 0.52 * activeDrag;
        } else if (slot < 0) {
          topY += activeDrag * cfg.pitch * 0.24;
        } else {
          topY += pressSquash * (1.0 - (slot - 1) * 0.14).clamp(0.2, 1.0);
        }
      } else {
        // Elastic reverse pull resistance
        if (slot <= 0) {
          topY += activeDrag * 12.0 * (1.0 + slot * 0.1).clamp(0.3, 1.0);
        }
      }

      final centerY = isUp
          ? size.height - (topY + cfg.beadSize / 2)
          : topY + cfg.beadSize / 2;

      if (centerY < -cfg.beadSize || centerY > size.height + cfg.beadSize) {
        continue;
      }

      _paintBead(
        canvas: canvas,
        center: Offset(centerX, centerY),
        radius: (cfg.beadSize / 2) * scale,
        countedTint: countedTint,
        isMarker: isMarker,
      );
    }

    canvas.restore();
  }

  void _paintCord(Canvas canvas, Size size, double centerX) {
    final cordRect = Rect.fromCenter(
      center: Offset(centerX, size.height / 2),
      width: 3.0,
      height: size.height,
    );
    final cordGradient = LinearGradient(
      begin: Alignment.centerLeft,
      end: Alignment.centerRight,
      colors: colors.isDark
          ? const [Color(0xFF2E2E2E), Color(0xFF5A5A5A), Color(0xFF262626)]
          : const [Color(0xFFB0B0B0), Color(0xFFE0E0E0), Color(0xFFA4A4A4)],
    ).createShader(cordRect);
    canvas.drawRect(cordRect, Paint()..shader = cordGradient);

    // Subtle braided texture notches
    final notchPaint = Paint()
      ..color = colors.isDark
          ? const Color.fromRGBO(255, 255, 255, 0.08)
          : const Color.fromRGBO(0, 0, 0, 0.11);
    for (double y = 0; y < size.height; y += 7) {
      canvas.drawRect(Rect.fromLTWH(centerX - 1.5, y, 3.0, 2.5), notchPaint);
    }
  }

  void _paintGapCue(Canvas canvas, Offset center, double opacity) {
    final paint = Paint()
      ..color = colors.textSubtle.withValues(alpha: 0.45 * opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final dir = isUp ? -1.0 : 1.0;
    final path = Path()
      ..moveTo(center.dx - 5, center.dy - 2.5 * dir)
      ..lineTo(center.dx, center.dy + 2.5 * dir)
      ..lineTo(center.dx + 5, center.dy - 2.5 * dir);
    canvas.drawPath(path, paint);
  }

  void _paintBead({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double countedTint,
    required bool isMarker,
  }) {
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Drop shadow underneath bead
    final shadowPath = Path()
      ..addOval(rect.shift(const Offset(0, 3)).inflate(1.5));
    canvas.drawShadow(
      shadowPath,
      Colors.black.withValues(alpha: colors.isDark ? 0.55 : 0.25),
      4.0,
      false,
    );

    // Interpolate matte radial colors between uncounted (dark) and counted (stone-gray)
    final uncountedColors = colors.isDark
        ? const [Color(0xFF6B6B6B), Color(0xFF424242), Color(0xFF232323)]
        : const [Color(0xFF565656), Color(0xFF333333), Color(0xFF191919)];

    final countedColors = colors.isDark
        ? const [Color(0xFFDADADA), Color(0xFFA0A0A0), Color(0xFF6D6D6D)]
        : const [Color(0xFFEBEBEB), Color(0xFFB5B5B5), Color(0xFF838383)];

    final basePalette = List<Color>.generate(
      3,
      (i) => Color.lerp(uncountedColors[i], countedColors[i], countedTint)!,
    );

    // Marker beads get a slightly lighter matte finish
    final finalPalette = isMarker
        ? basePalette
            .map((c) => Color.lerp(c, Colors.white, 0.16)!)
            .toList()
        : basePalette;

    final spherePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.32, -0.35),
        radius: 0.95,
        colors: finalPalette,
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);

    canvas.drawCircle(center, radius, spherePaint);

    // Clip inner highlights and optional marker collar to sphere
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));

    if (isMarker) {
      final collarRect = Rect.fromCenter(
        center: center,
        width: radius * 2.1,
        height: cfg.collarHeight,
      );
      final collarPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.fromRGBO(255, 255, 255, 0.52),
            Color.fromRGBO(255, 255, 255, 0.86),
            Color.fromRGBO(0, 0, 0, 0.16),
          ],
        ).createShader(collarRect);
      canvas.drawRect(collarRect, collarPaint);
    }

    // Top-left specular highlight
    final specCenter = Offset(center.dx - radius * 0.34, center.dy - radius * 0.36);
    final specRect = Rect.fromCircle(center: specCenter, radius: radius * 0.44);
    final specPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.28 + 0.16 * countedTint),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(specRect);
    canvas.drawCircle(specCenter, radius * 0.44, specPaint);

    // Subtle rim shading for crisp separation without visible harsh border
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.black.withValues(alpha: colors.isDark ? 0.32 : 0.12);
    canvas.drawCircle(center, radius - 0.4, rimPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TasbihBeadPainter oldDelegate) {
    return oldDelegate.colors != colors ||
        oldDelegate.baseCount != baseCount ||
        oldDelegate.target != target ||
        oldDelegate.isUp != isUp ||
        oldDelegate.phase != phase ||
        oldDelegate.dragProgress != dragProgress ||
        oldDelegate.pressSquash != pressSquash ||
        oldDelegate.animT != animT;
  }
}
