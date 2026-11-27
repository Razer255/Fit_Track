import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Brand wordmark matching `.CoreArc` (white dot, neon green `Core`, white `Arc`).
class CoreArcLogo extends StatelessWidget {
  const CoreArcLogo({super.key, this.fontSize = 24});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.8,
          height: 1.0,
        ),
        children: const [
          TextSpan(
            text: '.',
            style: TextStyle(color: Colors.white),
          ),
          TextSpan(
            text: 'Core',
            style: TextStyle(color: AppColors.green),
          ),
          TextSpan(
            text: 'Arc',
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
