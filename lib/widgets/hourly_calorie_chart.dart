import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class HourlyCalorieChart extends StatelessWidget {
  const HourlyCalorieChart({
    super.key,
    required this.hourlyCalories,
    this.height = 88,
  });

  final List<double> hourlyCalories;
  final double height;

  @override
  Widget build(BuildContext context) {
    final maxVal = hourlyCalories.isEmpty
        ? 5.0
        : math.max(5.0, hourlyCalories.reduce(math.max));
    final peakLabel = '${maxVal.ceil()}KCAL';

    return Column(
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
    );
  }
}

class _HourlyBarPainter extends CustomPainter {
  _HourlyBarPainter({
    required this.values,
    required this.maxValue,
    required this.peakLabel,
  });

  final List<double> values;
  final double maxValue;
  final String peakLabel;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;

    // Horizontal dotted reference lines (top, mid, baseline).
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

    // Peak KCAL label at top-left matching reference screenshot.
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

    final count = 24;
    final slotWidth = size.width / count;
    final barWidth = math.max(3.0, slotWidth * 0.42);
    final usableHeight = size.height * 0.86;
    final baselineY = size.height * 0.96;

    final barPaint = Paint()
      ..color = AppColors.crimson
      ..style = PaintingStyle.fill;

    final ghostPaint = Paint()
      ..color = AppColors.crimsonTrack.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;

    for (var i = 0; i < count; i++) {
      final val = i < values.length ? values[i] : 0.0;
      final left = i * slotWidth + (slotWidth - barWidth) / 2;

      if (val <= 0) {
        final stubRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, baselineY - 2, barWidth, 2),
          const Radius.circular(1),
        );
        canvas.drawRRect(stubRect, ghostPaint);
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
    return oldDelegate.values != values || oldDelegate.maxValue != maxValue;
  }
}
