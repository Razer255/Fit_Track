import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Daily ring: stays Crimson Red below 80%, flips to Neon Green at >= 80%.
/// Uses an explicit AnimationController + RepaintBoundary without expensive
/// offscreen MaskFilter blurs for smooth 60/120fps swiping and rendering.
class MoveRing extends StatefulWidget {
  const MoveRing({
    super.key,
    required this.progress,
    this.size = 216,
    this.strokeWidth = 30,
    this.showArrow = true,
    this.greenThreshold = 0.80,
    this.centerChild,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final bool showArrow;
  final double greenThreshold;
  final Widget? centerChild;

  @override
  State<MoveRing> createState() => _MoveRingState();
}

class _MoveRingState extends State<MoveRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _progressAnim;
  double _currentVal = 0;

  @override
  void initState() {
    super.initState();
    final target = widget.progress.clamp(0.0, 2.0);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _progressAnim = Tween<double>(begin: 0, end: target).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    )..addListener(() {
        _currentVal = _progressAnim.value;
      });
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant MoveRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextTarget = widget.progress.clamp(0.0, 2.0);
    if ((nextTarget - oldWidget.progress.clamp(0.0, 2.0)).abs() > 0.0005) {
      _progressAnim = Tween<double>(begin: _currentVal, end: nextTarget).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
      );
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final val = _progressAnim.value;
                final isGreen = val >= widget.greenThreshold;
                return CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _MoveRingPainter(
                    progress: val,
                    strokeWidth: widget.strokeWidth,
                    showArrow: widget.showArrow,
                    trackColor:
                        isGreen ? AppColors.greenTrack : AppColors.crimsonTrack,
                    activeColor:
                        isGreen ? AppColors.green : AppColors.crimson,
                    glowColor:
                        isGreen ? AppColors.greenGlow : AppColors.crimsonGlow,
                  ),
                );
              },
            ),
            ?widget.centerChild,
          ],
        ),
      ),
    );
  }
}

class _MoveRingPainter extends CustomPainter {
  _MoveRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.showArrow,
    required this.trackColor,
    required this.activeColor,
    required this.glowColor,
  });

  final double progress;
  final double strokeWidth;
  final bool showArrow;
  final Color trackColor;
  final Color activeColor;
  final Color glowColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    const startAngle = -math.pi / 2;
    final primaryFraction = progress.clamp(0.0, 1.0);

    if (primaryFraction > 0.002) {
      final sweepAngle = 2 * math.pi * primaryFraction;
      final rect = Rect.fromCircle(center: center, radius: radius);

      // Lightweight halo stroke (avoids slow offscreen MaskFilter.blur layers).
      final haloPaint = Paint()
        ..color = activeColor.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 6
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, sweepAngle, false, haloPaint);

      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle, sweepAngle, false, activePaint);
    } else if (showArrow) {
      final capCenter = Offset(center.dx, center.dy - radius);
      final capPaint = Paint()
        ..color = activeColor.withValues(alpha: 0.92)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(capCenter, strokeWidth / 2, capPaint);
    }

    if (progress > 1.0) {
      final extraFraction = (progress - 1.0).clamp(0.0, 1.0);
      final extraSweep = 2 * math.pi * extraFraction;
      final rect = Rect.fromCircle(center: center, radius: radius);

      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 2
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, extraSweep, false, shadowPaint);

      final extraPaint = Paint()
        ..color = glowColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, startAngle, extraSweep, false, extraPaint);
    }

    if (showArrow) {
      _drawDirectionalArrow(canvas, Offset(center.dx, center.dy - radius));
    }
  }

  void _drawDirectionalArrow(Canvas canvas, Offset capCenter) {
    final arrowRadius = strokeWidth * 0.24;
    final arrowPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, strokeWidth * 0.085)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final left = Offset(capCenter.dx - arrowRadius, capCenter.dy);
    final right = Offset(capCenter.dx + arrowRadius, capCenter.dy);
    final topHead = Offset(
      capCenter.dx + arrowRadius * 0.28,
      capCenter.dy - arrowRadius * 0.68,
    );
    final bottomHead = Offset(
      capCenter.dx + arrowRadius * 0.28,
      capCenter.dy + arrowRadius * 0.68,
    );

    canvas.drawLine(left, right, arrowPaint);
    canvas.drawLine(topHead, right, arrowPaint);
    canvas.drawLine(bottomHead, right, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant _MoveRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.showArrow != showArrow ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.trackColor != trackColor;
  }
}
