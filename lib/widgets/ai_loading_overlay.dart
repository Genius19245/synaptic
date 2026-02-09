import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/synaptiq_theme.dart';
import 'water/water_fill_painter.dart';
import 'water/wave_background_painter.dart';

/// Loading overlay widget that shows AI generation progress with animated water effect
class AILoadingOverlay extends StatefulWidget {
  final String currentStep;
  final double progress;
  final bool isVisible;

  const AILoadingOverlay({
    super.key,
    required this.currentStep,
    required this.progress,
    this.isVisible = true,
  });

  @override
  State<AILoadingOverlay> createState() => _AILoadingOverlayState();
}

class _AILoadingOverlayState extends State<AILoadingOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _swayController;

  @override
  void initState() {
    super.initState();
    _swayController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
      lowerBound: 0,
      upperBound: 1,
    )..repeat();
  }

  @override
  void dispose() {
    _swayController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible) return const SizedBox.shrink();

    // Calculate slosh intensity based on progress
    // More sloshing when progress is changing (active loading)
    final sloshIntensity = math.min(widget.progress * 1.2, 1.0);

    return Container(
      color: SynaptiqTheme.backgroundDark.withValues(alpha: 0.92),
      child: Stack(
        children: [
          // Energy wave background
          Positioned.fill(
            child: CustomPaint(
              painter: WaveBackgroundPainter(),
            ),
          ),
          // Energy fill with sloshing effect
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _swayController,
              builder: (context, child) {
                return CustomPaint(
                  painter: WaterFillPainter(
                    progress: widget.progress,
                    phase: _swayController.value * 2 * math.pi,
                    sloshIntensity: sloshIntensity,
                  ),
                );
              },
            ),
          ),
          // Content overlay – glass-style card
          Center(
            child: Card(
              elevation: 0,
              color: SynaptiqTheme.surfaceDark.withValues(alpha: 0.95),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: SynaptiqTheme.borderGlow.withValues(alpha: 0.5)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(SynaptiqTheme.primary),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      widget.currentStep,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: SynaptiqTheme.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: 250,
                      child: LinearProgressIndicator(
                        value: widget.progress,
                        backgroundColor: SynaptiqTheme.surfaceElevated,
                        valueColor: const AlwaysStoppedAnimation<Color>(SynaptiqTheme.primary),
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(widget.progress * 100).toInt()}%',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SynaptiqTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
