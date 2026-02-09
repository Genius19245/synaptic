import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/synaptiq_theme.dart';

/// Paints subtle wave bands in the lower area using Synaptiq theme colors.
/// Matches the revamped UI: electric primary/accent waves on dark background.
class WaveBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;

    // Lower wave band – primary tint
    final path1 = Path();
    path1.moveTo(0, h);
    path1.lineTo(0, h * 0.55);
    for (double x = 0; x <= w + 80; x += 3) {
      final y = h * 0.55 +
          math.sin(x * 0.018) * 18 +
          math.sin(x * 0.008 + 0.5) * 8 +
          (x * 0.006);
      path1.lineTo(x, y);
    }
    path1.lineTo(w + 80, h);
    path1.close();
    canvas.drawPath(
      path1,
      Paint()
        ..style = PaintingStyle.fill
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            SynaptiqTheme.primary.withValues(alpha: 0.12),
            SynaptiqTheme.primary.withValues(alpha: 0.04),
          ],
        ).createShader(Offset.zero & size),
    );

    // Upper wave band – accent/cyan tint
    final path2 = Path();
    path2.moveTo(0, h);
    path2.lineTo(0, h * 0.65);
    for (double x = 0; x <= w + 100; x += 3) {
      final y = h * 0.65 +
          math.sin(x * 0.014 + 1.2) * 22 +
          math.sin(x * 0.006 + 0.8) * 10 +
          (x * 0.005);
      path2.lineTo(x, y);
    }
    path2.lineTo(w + 100, h);
    path2.close();
    canvas.drawPath(
      path2,
      Paint()
        ..style = PaintingStyle.fill
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            SynaptiqTheme.accent.withValues(alpha: 0.08),
            SynaptiqTheme.accentCyan.withValues(alpha: 0.03),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
