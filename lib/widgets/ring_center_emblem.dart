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

    final limbPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.13
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round;

    // Head
    canvas.drawCircle(Offset(w * 0.68, h * 0.17), w * 0.088, fillPaint);

    // Back arm + shoulder chevron
    final topChevron = Path()
      ..moveTo(w * 0.24, h * 0.36)
      ..lineTo(w * 0.42, h * 0.18)
      ..lineTo(w * 0.58, h * 0.34);
    canvas.drawPath(topChevron, limbPaint);

    // Front arm & upper chest block with rounded lower curve
    final frontArm = Path()
      ..moveTo(w * 0.52, h * 0.45)
      ..lineTo(w * 0.62, h * 0.35)
      ..lineTo(w * 0.68, h * 0.40)
      ..lineTo(w * 0.78, h * 0.30)
      ..lineTo(w * 0.86, h * 0.38)
      ..lineTo(w * 0.73, h * 0.51)
      ..quadraticBezierTo(w * 0.61, h * 0.55, w * 0.52, h * 0.45)
      ..close();
    canvas.drawPath(frontArm, fillPaint);

    // Front bent leg chevron
    final frontLeg = Path()
      ..moveTo(w * 0.40, h * 0.44)
      ..lineTo(w * 0.58, h * 0.62)
      ..lineTo(w * 0.41, h * 0.79);
    canvas.drawPath(frontLeg, limbPaint);

    // Trailing back leg bar
    canvas.drawLine(
      Offset(w * 0.39, h * 0.63),
      Offset(w * 0.20, h * 0.82),
      limbPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingEmblemPainter oldDelegate) {
    return oldDelegate.type != type || oldDelegate.color != color;
  }
}
