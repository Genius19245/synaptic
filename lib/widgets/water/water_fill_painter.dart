import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../theme/synaptiq_theme.dart';
import 'water_surface.dart';

/// Paints an "energy" fill rising from the bottom with a smooth, glowing wave edge.
/// Matches Synaptiq's futuristic theme: primary/accent gradients and a bright cap line.
/// [progress] 0..1: fill height from bottom. [phase] 0..2π: time-based wave phase for sway.
/// [sloshIntensity] 0..1: intensity of sloshing (e.g. correlates with loading progress).
class WaterFillPainter extends CustomPainter {
  WaterFillPainter({
    required this.progress,
    this.phase = 0,
    this.sloshIntensity = 0.0,
  });

  final double progress;
  final double phase;
  final double sloshIntensity;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final h = size.height;
    final w = size.width;

    double waveY(double x) {
      final baseY = waterSurfaceY(x, size, progress, phase);
      final normalizedX = x / w;
      final sloshOffset = _calculateSloshOffset(normalizedX, phase, sloshIntensity);
      return baseY + sloshOffset;
    }

    const step = 1.5;
    final path = Path();
    path.moveTo(0, h);
    path.lineTo(0, waveY(0));
    for (double x = step; x <= w + 100; x += step) {
      path.lineTo(x, waveY(x));
    }
    path.lineTo(w + 100, h);
    path.close();

    // Futuristic gradient: deep primary at bottom → accent → soft cyan at surface
    final gradient = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: [
        SynaptiqTheme.primary.withValues(alpha: 0.85),
        SynaptiqTheme.primary.withValues(alpha: 0.5),
        SynaptiqTheme.accent.withValues(alpha: 0.35),
        SynaptiqTheme.accentCyan.withValues(alpha: 0.2),
      ],
      stops: const [0.0, 0.35, 0.7, 1.0],
    );
    final rect = Offset.zero & size;
    final fillPaint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // Soft inner glow layer (slightly smaller path, more transparent)
    final glowPath = Path();
    glowPath.moveTo(0, h);
    glowPath.lineTo(0, waveY(0));
    for (double x = step; x <= w + 100; x += step) {
      glowPath.lineTo(x, waveY(x));
    }
    glowPath.lineTo(w + 100, h);
    glowPath.close();
    final glowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          SynaptiqTheme.accentCyan.withValues(alpha: 0.12),
          SynaptiqTheme.accentCyan.withValues(alpha: 0.04),
        ],
      ).createShader(rect)
      ..style = PaintingStyle.fill;
    canvas.drawPath(glowPath, glowPaint);

    // Electric cap line along the wave (bright edge)
    final capPath = Path();
    capPath.moveTo(0, waveY(0));
    for (double x = step; x <= w + 100; x += step) {
      capPath.lineTo(x, waveY(x));
    }
    final capPaint = Paint()
      ..color = SynaptiqTheme.accentCyan.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(capPath, capPaint);
    // Softer outer glow for the cap
    final capGlowPaint = Paint()
      ..color = SynaptiqTheme.primary.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawPath(capPath, capGlowPaint);
  }

  double _calculateSloshOffset(double normalizedX, double phase, double intensity) {
    if (intensity <= 0) return 0;
    final edgeFactor = math.sin(normalizedX * math.pi);
    final sloshWave = math.sin(phase * 2 + normalizedX * math.pi * 2) * edgeFactor;
    final maxSlosh = 12.0 * intensity * progress;
    return sloshWave * maxSlosh;
  }

  @override
  bool shouldRepaint(covariant WaterFillPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.phase != phase ||
      oldDelegate.sloshIntensity != sloshIntensity;
}
