import 'package:flutter/material.dart';

enum RingEmblemType { flame, runner }

/// Minimalist thin-stroke outlined emblem rendered inside the main Summary rings.
class RingCenterEmblem extends StatelessWidget {
  const RingCenterEmblem({
    super.key,
    required this.type,
    this.size = 56,
    this.color = const Color(0xFF168C32),
  });

  final RingEmblemType type;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingEmblemPainter(type: type, color: color),
      ),
    );
  }
}

class _RingEmblemPainter extends CustomPainter {
  _RingEmblemPainter({required this.type, required this.color});

  final RingEmblemType type;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.044
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (type) {
      case RingEmblemType.flame:
        _paintFlame(canvas, size, paint);
      case RingEmblemType.runner:
        _paintRunner(canvas, size, paint);
    }
  }

  void _paintFlame(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;

    final outer = Path()
      ..moveTo(w * 0.50, h * 0.10)
      ..cubicTo(w * 0.54, h * 0.27, w * 0.77, h * 0.40, w * 0.76, h * 0.63)
      ..cubicTo(w * 0.76, h * 0.80, w * 0.64, h * 0.90, w * 0.50, h * 0.90)
      ..cubicTo(w * 0.35, h * 0.90, w * 0.24, h * 0.79, w * 0.24, h * 0.62)
      ..cubicTo(w * 0.24, h * 0.48, w * 0.33, h * 0.38, w * 0.38, h * 0.32)
      ..cubicTo(w * 0.37, h * 0.41, w * 0.41, h * 0.46, w * 0.44, h * 0.46)
      ..cubicTo(w * 0.43, h * 0.31, w * 0.47, h * 0.18, w * 0.50, h * 0.10)
      ..close();

    final inner = Path()
      ..moveTo(w * 0.51, h * 0.52)
      ..cubicTo(w * 0.59, h * 0.60, w * 0.62, h * 0.68, w * 0.60, h * 0.75)
      ..cubicTo(w * 0.58, h * 0.82, w * 0.53, h * 0.84, w * 0.49, h * 0.84)
      ..cubicTo(w * 0.43, h * 0.84, w * 0.39, h * 0.78, w * 0.40, h * 0.70)
      ..cubicTo(w * 0.41, h * 0.62, w * 0.47, h * 0.56, w * 0.51, h * 0.52)
      ..close();

    canvas.drawPath(outer, paint);
    canvas.drawPath(inner, paint);
  }

  void _paintRunner(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Left footprint (slightly lower, angled slightly inward)
    _drawFootprint(
      canvas: canvas,
      center: Offset(w * 0.32, h * 0.58),
      footWidth: w * 0.28,
      footHeight: h * 0.60,
      angleRad: -0.12,
      mirrorX: false,
      paint: fillPaint,
    );

    // Right footprint (slightly higher, angled slightly outward)
    _drawFootprint(
      canvas: canvas,
      center: Offset(w * 0.68, h * 0.42),
      footWidth: w * 0.28,
      footHeight: h * 0.60,
      angleRad: 0.12,
      mirrorX: true,
      paint: fillPaint,
    );
  }

  void _drawFootprint({
    required Canvas canvas,
    required Offset center,
    required double footWidth,
    required double footHeight,
    required double angleRad,
    required bool mirrorX,
    required Paint paint,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleRad);
    if (mirrorX) {
      canvas.scale(-1, 1);
    }

    final hw = footWidth / 2;
    final hh = footHeight / 2;

    // Forefoot + midfoot sole
    final sole = Path()
      ..moveTo(0, -hh)
      ..cubicTo(hw * 0.78, -hh, hw * 1.05, -hh * 0.55, hw * 0.96, -hh * 0.16)
      ..cubicTo(hw * 0.88, hh * 0.08, hw * 0.66, hh * 0.24, hw * 0.62, hh * 0.34)
      ..lineTo(-hw * 0.60, hh * 0.38)
      ..cubicTo(-hw * 0.56, hh * 0.20, -hw * 0.74, hh * 0.02, -hw * 0.90, -hh * 0.22)
      ..cubicTo(-hw * 1.04, -hh * 0.58, -hw * 0.74, -hh, 0, -hh)
      ..close();

    // Heel pad separated by crisp arch gap
    final heel = Path()
      ..moveTo(-hw * 0.56, hh * 0.50)
      ..lineTo(hw * 0.60, hh * 0.46)
      ..cubicTo(hw * 0.68, hh * 0.72, hw * 0.48, hh, 0, hh)
      ..cubicTo(-hw * 0.48, hh, -hw * 0.64, hh * 0.74, -hw * 0.56, hh * 0.50)
      ..close();

    canvas.drawPath(sole, paint);
    canvas.drawPath(heel, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RingEmblemPainter oldDelegate) {
    return oldDelegate.type != type || oldDelegate.color != color;
  }
}
