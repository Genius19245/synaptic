import 'package:flutter/material.dart';

import '../theme/synaptiq_theme.dart';

/// Placeholder line chart area. When data is collected, real progress over time will be shown.
class ProgressChartPlaceholder extends StatelessWidget {
  const ProgressChartPlaceholder({
    super.key,
    this.height = 160,
    this.title = 'Progress over time',
  });

  final double height;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: SynaptiqTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: SynaptiqTheme.primary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: height,
            width: double.infinity,
            child: CustomPaint(
              painter: _ChartPlaceholderPainter(),
              size: Size.infinite,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'When data is collected, your progress line will appear here.',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartPlaceholderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;

    // Grid lines (horizontal)
    final gridPaint = Paint()
      ..color = Colors.grey.shade200
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (int i = 1; i <= 4; i++) {
      final y = h * (i / 5);
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }
    // Vertical grid
    for (int i = 1; i <= 4; i++) {
      final x = w * (i / 5);
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }

    // Placeholder "progress" line (gentle curve suggesting growth)
    final path = Path();
    path.moveTo(0, h * 0.85);
    path.quadraticBezierTo(w * 0.25, h * 0.7, w * 0.5, h * 0.55);
    path.quadraticBezierTo(w * 0.75, h * 0.4, w, h * 0.25);
    final linePaint = Paint()
      ..color = SynaptiqTheme.accent.withValues(alpha: 0.6)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    // Dashed "predicted" horizontal line at ~70%
    final predY = h * 0.3;
    final dashPaint = Paint()
      ..color = SynaptiqTheme.primary.withValues(alpha: 0.5)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    for (double x = 0; x < w; x += 12) {
      canvas.drawLine(Offset(x, predY), Offset(x + 6, predY), dashPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Placeholder for current % and predicted %. When data is collected, real values will show.
class PredictedPercentagePlaceholder extends StatelessWidget {
  const PredictedPercentagePlaceholder({
    super.key,
    this.currentLabel = 'Current',
    this.predictedLabel = 'Predicted',
    this.isDark = false,
    this.currentScore,
    this.averageScore,
  });

  final String currentLabel;
  final String predictedLabel;
  /// When true, uses dark card styling (e.g. on Overall Progress screen).
  final bool isDark;
  /// Current test score percentage (0-100)
  final int? currentScore;
  /// Average test score percentage (0-100)
  final int? averageScore;

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? SynaptiqTheme.chipBackground : Colors.white;
    final border = isDark ? SynaptiqTheme.white.withValues(alpha: 0.2) : SynaptiqTheme.cardBorder;
    final titleColor = isDark ? SynaptiqTheme.white : SynaptiqTheme.primary;
    final mutedColor = isDark ? SynaptiqTheme.white70 : Colors.grey.shade700;
    final captionColor = isDark ? SynaptiqTheme.white.withValues(alpha: 0.8) : Colors.grey.shade600;
    final barBg = isDark ? SynaptiqTheme.white.withValues(alpha: 0.2) : Colors.grey.shade200;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isDark ? null : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Percentage',
            style: TextStyle(
              color: titleColor,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 80,
                height: 80,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: currentScore != null ? currentScore! / 100 : 0.4,
                      strokeWidth: 6,
                      backgroundColor: barBg,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        currentScore != null
                            ? (currentScore! >= 70
                                ? Colors.green
                                : currentScore! >= 50
                                    ? Colors.orange
                                    : Colors.red)
                            : SynaptiqTheme.accent,
                      ),
                    ),
                    Text(
                      currentScore != null ? '$currentScore%' : '—%',
                      style: TextStyle(
                        color: mutedColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(currentLabel, style: TextStyle(color: mutedColor, fontSize: 12, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    Text(
                      currentScore != null ? '$currentScore% (Test Score)' : '—%',
                      style: TextStyle(color: captionColor, fontSize: 11),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      averageScore != null ? 'Average' : predictedLabel,
                      style: TextStyle(
                        color: isDark ? SynaptiqTheme.accentLight : SynaptiqTheme.primary.withValues(alpha: 0.9),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      averageScore != null
                          ? '$averageScore% (Average Test Score)'
                          : '—% (when data is collected)',
                      style: TextStyle(color: captionColor, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Predicted line', style: TextStyle(color: captionColor, fontSize: 11, fontStyle: FontStyle.italic)),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              final barW = constraints.maxWidth;
              final currentFraction = currentScore != null ? currentScore! / 100 : 0.4;
              final predFraction = averageScore != null ? averageScore! / 100 : 0.72;
              return SizedBox(
                height: 24,
                width: barW,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Container(
                      height: 12,
                      width: barW,
                      decoration: BoxDecoration(color: barBg, borderRadius: BorderRadius.circular(6)),
                    ),
                    FractionallySizedBox(
                      widthFactor: currentFraction,
                      child: Container(
                        height: 12,
                        decoration: BoxDecoration(
                          color: currentScore != null
                              ? (currentScore! >= 70
                                  ? Colors.green.withValues(alpha: 0.6)
                                  : currentScore! >= 50
                                      ? Colors.orange.withValues(alpha: 0.6)
                                      : Colors.red.withValues(alpha: 0.6))
                              : SynaptiqTheme.accent.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    Positioned(
                      left: barW * predFraction - 1,
                      child: Container(
                        width: 2,
                        height: 20,
                        color: SynaptiqTheme.primary.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 4),
                    Text(
                      averageScore != null && currentScore != null
                          ? '← Current ($currentScore%)    Average ($averageScore%) →'
                          : (currentScore != null
                              ? 'Latest test score: $currentScore%'
                              : 'Complete a test to see your score here.'),
                      style: TextStyle(color: captionColor, fontSize: 10),
                    ),
        ],
      ),
    );
  }
}
