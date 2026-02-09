import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/synaptiq_theme.dart';

/// Sleek futuristic loader: rotating gradient ring with soft core glow.
/// No crescent/orbiting dots — clean, tech look that matches Synaptiq.
class CrescentMoonLoader extends StatefulWidget {
  const CrescentMoonLoader({super.key});

  @override
  State<CrescentMoonLoader> createState() => _CrescentMoonLoaderState();
}

class _CrescentMoonLoaderState extends State<CrescentMoonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: CustomPaint(
        painter: _RingLoaderPainter(
          progress: _controller.value,
        ),
      ),
    );
  }
}

class _RingLoaderPainter extends CustomPainter {
  _RingLoaderPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(size.width, size.height) * 0.36;

    // Soft glowing core (static, no black circle)
    final coreGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          SynaptiqTheme.accentCyan.withValues(alpha: 0.5),
          SynaptiqTheme.primary.withValues(alpha: 0.2),
          Colors.transparent,
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r * 0.8))
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy), r * 0.8, coreGlow);

    final core = Paint()
      ..color = SynaptiqTheme.accentCyan.withValues(alpha: 0.4)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy), r * 0.22, core);

    // Single rotating ring with gradient sweep (no orbiting dots)
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    final sweepAngle = 2 * math.pi * 0.75; // 270° arc
    final startAngle = -math.pi / 2 + progress * 2 * math.pi;

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;
    ringPaint.shader = SweepGradient(
      startAngle: startAngle,
      endAngle: startAngle + sweepAngle,
      colors: [
        SynaptiqTheme.accentCyan,
        SynaptiqTheme.primary,
        SynaptiqTheme.accentCyan.withValues(alpha: 0.6),
      ],
    ).createShader(rect);
    canvas.drawArc(rect, startAngle, sweepAngle, false, ringPaint);

    // Outer glow for the arc
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
      ..color = SynaptiqTheme.accentCyan.withValues(alpha: 0.25);
    canvas.drawArc(rect, startAngle, sweepAngle, false, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _RingLoaderPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
