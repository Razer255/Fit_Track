import 'package:flutter/material.dart';

enum RingEmblemType { flame, runner }

/// Bold angular geometric silhouette rendered inside the main Summary rings.
class RingCenterEmblem extends StatelessWidget {
  const RingCenterEmblem({
    super.key,
    required this.type,
    this.size = 68,
    this.color = const Color(0xFF15862E),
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
      ..style = PaintingStyle.fill;

    switch (type) {
      case RingEmblemType.flame:
        _paintAngularFlame(canvas, size, paint);
      case RingEmblemType.runner:
        _paintAngularSprinter(canvas, size, paint);
    }
  }

  void _paintAngularFlame(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..fillType = PathFillType.evenOdd
      // Outer sharp athletic flame silhouette
      ..moveTo(w * 0.52, h * 0.08)
      ..lineTo(w * 0.63, h * 0.30)
      ..lineTo(w * 0.74, h * 0.25)
      ..lineTo(w * 0.78, h * 0.56)
      ..lineTo(w * 0.66, h * 0.84)
      ..lineTo(w * 0.49, h * 0.92)
      ..lineTo(w * 0.30, h * 0.82)
      ..lineTo(w * 0.22, h * 0.56)
      ..lineTo(w * 0.32, h * 0.31)
      ..lineTo(w * 0.41, h * 0.41)
      ..close()
      // Inner cut-out core
      ..moveTo(w * 0.51, h * 0.45)
      ..lineTo(w * 0.61, h * 0.63)
      ..lineTo(w * 0.56, h * 0.80)
      ..lineTo(w * 0.44, h * 0.80)
      ..lineTo(w * 0.39, h * 0.64)
      ..close();

    canvas.drawPath(path, paint);
  }

  void _paintAngularSprinter(Canvas canvas, Size size, Paint paint) {
    final w = size.width;
    final h = size.height;

    // Faceted athletic head leaning forward
    final head = Path()
      ..moveTo(w * 0.63, h * 0.14)
      ..lineTo(w * 0.73, h * 0.16)
      ..lineTo(w * 0.71, h * 0.31)
      ..lineTo(w * 0.64, h * 0.27)
      ..lineTo(w * 0.62, h * 0.21)
      ..close();
    canvas.drawPath(head, paint);

    // Dynamic sharp-edged sprinter torso, arms, speed-collar & striding legs
    final body = Path()
      ..moveTo(w * 0.56, h * 0.22) // back collar flare
      ..lineTo(w * 0.63, h * 0.28) // neck front
      ..lineTo(w * 0.67, h * 0.36) // upper chest
      ..lineTo(w * 0.74, h * 0.44) // front elbow outer
      ..lineTo(w * 0.81, h * 0.33) // front forearm outer
      ..lineTo(w * 0.86, h * 0.35) // fist top
      ..lineTo(w * 0.84, h * 0.41) // fist lower
      ..lineTo(w * 0.75, h * 0.53) // front elbow inner
      ..lineTo(w * 0.61, h * 0.41) // front ribcage
      ..lineTo(w * 0.53, h * 0.52) // front hip
      ..lineTo(w * 0.72, h * 0.62) // front knee outer
      ..lineTo(w * 0.55, h * 0.80) // front shin to ankle
      ..lineTo(w * 0.48, h * 0.86) // front foot point
      ..lineTo(w * 0.46, h * 0.90) // front sole tip
      ..lineTo(w * 0.42, h * 0.77) // front heel
      ..lineTo(w * 0.58, h * 0.65) // front knee inner
      ..lineTo(w * 0.47, h * 0.61) // pelvis inner
      ..lineTo(w * 0.37, h * 0.75) // back shin front
      ..lineTo(w * 0.15, h * 0.95) // back toe point
      ..lineTo(w * 0.29, h * 0.75) // back calf upper
      ..lineTo(w * 0.39, h * 0.59) // back thigh
      ..lineTo(w * 0.36, h * 0.56) // glute corner
      ..lineTo(w * 0.46, h * 0.46) // lower back
      ..lineTo(w * 0.40, h * 0.47) // mid-back wing tip
      ..lineTo(w * 0.50, h * 0.35) // upper back
      ..lineTo(w * 0.43, h * 0.25) // back arm inner shoulder
      ..lineTo(w * 0.35, h * 0.32) // back hand inner
      ..lineTo(w * 0.39, h * 0.35) // back fist barb
      ..lineTo(w * 0.28, h * 0.34) // back hand tip
      ..lineTo(w * 0.43, h * 0.19) // back elbow sharp peak
      ..lineTo(w * 0.59, h * 0.27) // upper shoulder
      ..lineTo(w * 0.56, h * 0.22)
      ..close();

    canvas.drawPath(body, paint);
  }

  @override
  bool shouldRepaint(covariant _RingEmblemPainter oldDelegate) {
    return oldDelegate.type != type || oldDelegate.color != color;
  }
}
