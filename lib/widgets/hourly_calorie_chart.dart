import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class HourlyCalorieChart extends StatelessWidget {
  const HourlyCalorieChart({
    super.key,
    required this.hourlyCalories,
    this.barColor = AppColors.crimson,
    this.ghostColor = AppColors.crimsonTrack,
    this.unitLabel = 'KCAL',
    this.minPeakValue = 100.0,
    this.height = 88,
  });

  final List<double> hourlyCalories;
  final Color barColor;
  final Color ghostColor;
  final String unitLabel;
  final double minPeakValue;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxVal = hourlyCalories.isEmpty
        ? minPeakValue
        : math.max(minPeakValue, hourlyCalories.reduce(math.max));
    final peakLabel = '${maxVal.ceil()}$unitLabel';

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: height,
            width: double.infinity,
            child: CustomPaint(
              painter: _HourlyBarPainter(
                values: hourlyCalories,
                maxValue: maxVal,
                peakLabel: peakLabel,
                barColor: barColor,
                ghostColor: ghostColor,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '12:00',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '6AM',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '12PM',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                '6PM',
                style: TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HourlyBarPainter extends CustomPainter {
  _HourlyBarPainter({
    required this.values,
    required this.maxValue,
    required this.peakLabel,
    required this.barColor,
    required this.ghostColor,
  });

  final List<double> values;
  final double maxValue;
  final String peakLabel;
  final Color barColor;
  final Color ghostColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;

    for (final yFrac in [0.08, 0.52, 0.96]) {
      final y = size.height * yFrac;
      const dashWidth = 2.0;
      const dashSpace = 3.0;
      double x = 0;
      while (x < size.width) {
        canvas.drawLine(Offset(x, y), Offset(x + dashWidth, y), gridPaint);
        x += dashWidth + dashSpace;
      }
    }

    final textPainter = TextPainter(
      text: TextSpan(
        text: peakLabel,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, const Offset(0, 0));

    const count = 24;
    final slotWidth = size.width / count;
    final barWidth = math.max(3.0, slotWidth * 0.42);
    final usableHeight = size.height * 0.86;
    final baselineY = size.height * 0.96;

    final barPaint = Paint()
      ..color = barColor
      ..style = PaintingStyle.fill;

    final stubPaint = Paint()
      ..color = ghostColor.withValues(alpha: 0.65)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < count; i++) {
      final val = i < values.length ? values[i] : 0.0;
      final left = i * slotWidth + (slotWidth - barWidth) / 2;

      if (val <= 0) {
        final stubRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, baselineY - 2, barWidth, 2),
          const Radius.circular(1),
        );
        canvas.drawRRect(stubRect, stubPaint);
        continue;
      }

      final normalized = (val / maxValue).clamp(0.08, 1.0);
      final barHeight = normalized * usableHeight;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, baselineY - barHeight, barWidth, barHeight),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HourlyBarPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.peakLabel != peakLabel ||
        oldDelegate.barColor != barColor ||
        oldDelegate.ghostColor != ghostColor;
  }
}
