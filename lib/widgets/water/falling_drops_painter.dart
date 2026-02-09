import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/synaptiq_theme.dart';
import 'water_surface.dart';

/// Single impact at (x, y) at startTime; drawn as expanding glow rings.
class WaterSplash {
  WaterSplash({required this.x, required this.y, required this.startTime});
  final double x;
  final double y;
  final double startTime;
}

/// Paints falling "energy" particles with trails and impact pulses.
/// Futuristic: motion trails, core glow, color variation, pulse rings on impact.
class FallingDropsPainter extends CustomPainter {
  FallingDropsPainter({
    required this.time,
    required this.progress,
    required this.phase,
    required this.splashes,
    required this.size,
  });

  final double time;
  final double progress;
  final double phase;
  final List<WaterSplash> splashes;
  final Size size;

  static const double _spawnInterval = 0.42;
  static const double _fallG = 0.028;
  static const double _trailLength = 18.0;
  static const double _coreRadius = 2.2;
  static const double _glowRadiusX = 4.0;
  static const double _glowRadiusY = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final h = size.height;
    final w = size.width;

    // —— Impact: soft glow only — no expanding rings or vibration
    for (final s in splashes) {
      final age = time - s.startTime;
      if (age <= 0 || age > 0.5) continue;
      final t = age / 0.5;
      final opacity = (1 - t) * 0.4;
      // Single soft glow at impact point (no circles/ripples)
      canvas.drawCircle(
        Offset(s.x, s.y),
        12,
        Paint()
          ..color = SynaptiqTheme.accentCyan.withValues(alpha: opacity.clamp(0.0, 1.0))
          ..style = PaintingStyle.fill
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(
        Offset(s.x, s.y),
        6,
        Paint()
          ..color = SynaptiqTheme.accentCyan.withValues(alpha: (opacity * 0.7).clamp(0.0, 1.0))
          ..style = PaintingStyle.fill
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }

    // —— Falling particles: energy orbs with motion trail and glow
    int spawnIndex = 0;
    for (double spawnTime = _spawnInterval; spawnTime <= time; spawnTime += _spawnInterval) {
      final xNorm = (spawnTime * 17.3).floor() % 100 / 100;
      final xPx = (xNorm * 0.8 + 0.1) * w;
      final dropY = _fallG * (time - spawnTime) * (time - spawnTime) * h;
      final surfaceY = waterSurfaceY(xPx, this.size, progress, phase);
      if (dropY >= surfaceY - 10) continue;

      // Slight horizontal drift (phase-based) for a tech feel
      final drift = math.sin(phase + spawnTime * 4) * 3;
      final cx = xPx + drift;
      final cy = dropY;

      // Color variation: alternate primary / accentCyan / subtle purple
      final colorChoice = spawnIndex % 3;
      Color particleColor;
      Color trailColor;
      switch (colorChoice) {
        case 0:
          particleColor = SynaptiqTheme.accentCyan;
          trailColor = SynaptiqTheme.accentCyan;
          break;
        case 1:
          particleColor = SynaptiqTheme.primary;
          trailColor = SynaptiqTheme.primary;
          break;
        default:
          particleColor = SynaptiqTheme.accentCyan;
          trailColor = SynaptiqTheme.accentPurple.withValues(alpha: 0.6);
      }

      // Motion trail (elongated glow above the particle)
      final trailRect = Rect.fromCenter(
        center: Offset(cx, cy - _trailLength / 2),
        width: _glowRadiusX * 1.2,
        height: _trailLength,
      );
      final trailPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            trailColor.withValues(alpha: 0.0),
            trailColor.withValues(alpha: 0.15),
            trailColor.withValues(alpha: 0.35),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(trailRect)
        ..style = PaintingStyle.fill;
      canvas.drawOval(trailRect, trailPaint);
      final trailBlur = Paint()
        ..color = trailColor.withValues(alpha: 0.2)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawOval(trailRect, trailBlur);

      // Outer glow
      final glowRect = Rect.fromCenter(
        center: Offset(cx, cy),
        width: _glowRadiusX * 2,
        height: _glowRadiusY * 2,
      );
      final glowPaint = Paint()
        ..color = particleColor.withValues(alpha: 0.4)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawOval(glowRect, glowPaint);

      // Particle body (slightly elongated)
      final bodyRect = Rect.fromCenter(
        center: Offset(cx, cy),
        width: _glowRadiusX * 1.4,
        height: _glowRadiusY * 1.2,
      );
      final bodyPaint = Paint()
        ..color = particleColor.withValues(alpha: 0.95)
        ..style = PaintingStyle.fill;
      canvas.drawOval(bodyRect, bodyPaint);

      // Bright core
      canvas.drawCircle(
        Offset(cx, cy),
        _coreRadius,
        Paint()
          ..color = particleColor
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        Offset(cx - 0.8, cy - 1.0),
        0.9,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.9)
          ..style = PaintingStyle.fill,
      );

      spawnIndex++;
    }
  }

  @override
  bool shouldRepaint(covariant FallingDropsPainter oldDelegate) =>
      oldDelegate.time != time ||
      oldDelegate.progress != progress ||
      oldDelegate.phase != phase ||
      oldDelegate.splashes.length != splashes.length ||
      oldDelegate.size != size;
}
