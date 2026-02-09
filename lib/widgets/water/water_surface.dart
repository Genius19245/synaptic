import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Shared water surface Y (pixels) at x for hit detection and drawing.
/// Must match the wave formula used in [WaterFillPainter] and [FallingDropsPainter].
double waterSurfaceY(double xPx, Size size, double progress, double phase) {
  final h = size.height;
  final w = size.width;
  if (progress <= 0) return h;
  final topY = h - h * progress;
  const slosh = 14.0, swellAmp = 24.0, waveAmp2 = 16.0, waveAmp3 = 10.0;
  const swellFreq = 0.028, waveFreq2 = 0.038, waveFreq3 = 0.058;
  final sloshY = math.sin(xPx * 0.012 + phase * 0.5) * slosh;
  final swell = math.sin(xPx * swellFreq + phase) * swellAmp;
  final wave2 = math.sin(xPx * waveFreq2 + phase * 0.75 + 1.0) * waveAmp2;
  final wave3 = math.sin(xPx * waveFreq3 + phase * 1.2 + 0.3) * waveAmp3;
  final pourTilt = (xPx / (w + 1)) * math.sin(phase * 0.6) * 18;
  return topY + sloshY + swell + wave2 + wave3 + pourTilt;
}
