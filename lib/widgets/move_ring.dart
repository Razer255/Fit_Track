import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Daily KCAL Ring: stays Crimson Red below 80%, flips to Neon Green at >= 80%.
class MoveRing extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final isGreen = progress >= greenThreshold;
    final activeColor = isGreen ? AppColors.green : AppColors.crimson;
    final glowColor = isGreen ? AppColors.greenGlow : AppColors.crimsonGlow;
    final trackColor = isGreen ? AppColors.greenTrack : AppColors.crimsonTrack;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: progress.clamp(0.0, 2.0)),
      duration: const Duration(milliseconds: 850),
      curve: Curves.easeOutCubic,
      builder: (context, animatedProgress, _) {
        final animGreen = animatedProgress >= greenThreshold;
        final animActive = animGreen ? AppColors.green : activeColor;
        final animGlow = animGreen ? AppColors.greenGlow : glowColor;
        final animTrack = animGreen ? AppColors.greenTrack : trackColor;

        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(size, size),
                painter: _MoveRingPainter(
                  progress: animatedProgress,
                  strokeWidth: strokeWidth,
                  showArrow: showArrow,
                  trackColor: animTrack,
                  activeColor: animActive,
                  glowColor: animGlow,
                ),
              ),
              ?centerChild,
            ],
          ),
        );
      },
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

      final glowPaint = Paint()
        ..color = activeColor.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 6
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);

      final activePaint = Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + 2 * math.pi,
          colors: [activeColor, glowColor, activeColor],
          transform: const GradientRotation(-math.pi / 2),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle, sweepAngle, false, activePaint);
    } else if (showArrow) {
      final capCenter = Offset(center.dx, center.dy - radius);
      final capPaint = Paint()
        ..color = activeColor.withValues(alpha: 0.9)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(capCenter, strokeWidth / 2, capPaint);
    }

    if (progress > 1.0) {
      final extraFraction = (progress - 1.0).clamp(0.0, 1.0);
      final extraSweep = 2 * math.pi * extraFraction;
      final rect = Rect.fromCircle(center: center, radius: radius);

      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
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
