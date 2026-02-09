import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../theme/synaptiq_theme.dart';

/// Progress over time as a line chart. Shows actual progress line + dashed predicted line.
class ProgressLineChart extends StatelessWidget {
  const ProgressLineChart({
    super.key,
    this.height = 200,
    this.title = 'Progress over time',
    this.progressSpots,
    this.predictedSpots,
    this.showPredictedLine = true,
    this.showExponentialTrend = true,
    this.isDark = false,
  });

  final double height;
  final String title;
  final bool isDark;
  final List<FlSpot>? progressSpots;
  final List<FlSpot>? predictedSpots;
  final bool showPredictedLine;
  final bool showExponentialTrend;


  static ({double slope, double intercept}) _linearRegression(List<FlSpot> spots) {
    if (spots.isEmpty) return (slope: 0, intercept: 0);
    final n = spots.length.toDouble();
    double sumX = 0, sumY = 0, sumXY = 0, sumXX = 0;
    for (final s in spots) {
      sumX += s.x;
      sumY += s.y;
      sumXY += s.x * s.y;
      sumXX += s.x * s.x;
    }
    final denom = n * sumXX - sumX * sumX;
    final slope = denom.abs() < 1e-10 ? 0.0 : ((n * sumXY - sumX * sumY) / denom).toDouble();
    final intercept = ((sumY - slope * sumX) / n).toDouble();
    return (slope: slope, intercept: intercept);
  }

  static List<FlSpot> _regressionLineSpots(List<FlSpot> progress, {double maxX = 6}) {
    final reg = _linearRegression(progress);
    final spots = <FlSpot>[];
    for (double x = 0; x <= maxX; x += 0.5) {
      final y = (reg.slope * x + reg.intercept).clamp(0.0, 100.0);
      spots.add(FlSpot(x, y));
    }
    return spots;
  }

  static ({double a, double b}) _exponentialRegression(List<FlSpot> spots) {
    if (spots.isEmpty) return (a: 1, b: 0);
    const minY = 0.5;
    double sumX = 0, sumLogY = 0, sumXLogY = 0, sumXX = 0;
    int n = 0;
    for (final s in spots) {
      final y = s.y <= 0 ? minY : s.y;
      final logY = math.log(y);
      sumX += s.x;
      sumLogY += logY;
      sumXLogY += s.x * logY;
      sumXX += s.x * s.x;
      n++;
    }
    if (n == 0) return (a: 1, b: 0);
    final nD = n.toDouble();
    final denom = nD * sumXX - sumX * sumX;
    final b = denom.abs() < 1e-10 ? 0.0 : ((nD * sumXLogY - sumX * sumLogY) / denom).toDouble();
    final logA = (sumLogY - b * sumX) / nD;
    final a = math.exp(logA);
    return (a: a, b: b);
  }

  static List<FlSpot> _exponentialTrendSpots(List<FlSpot> progress, {double maxX = 6}) {
    final reg = _exponentialRegression(progress);
    final spots = <FlSpot>[];
    for (double x = 0; x <= maxX; x += 0.5) {
      final y = (reg.a * math.exp(reg.b * x)).clamp(0.0, 100.0);
      spots.add(FlSpot(x, y));
    }
    return spots;
  }

  static Widget _legendDot(Color color, bool dashed) {
    return SizedBox(
      width: 16,
      height: 3,
      child: CustomPaint(
        painter: _LegendDotPainter(color: color, dashed: dashed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasData = progressSpots != null && progressSpots!.isNotEmpty;
    final progress = hasData ? progressSpots! : <FlSpot>[];
    final useComputed = predictedSpots == null && hasData;
    final linearSpots = useComputed ? _regressionLineSpots(progress, maxX: progress.isEmpty ? 6 : (progress.length - 1).toDouble()) : null;
    final exponentialSpots = useComputed && showExponentialTrend ? _exponentialTrendSpots(progress, maxX: progress.isEmpty ? 6 : (progress.length - 1).toDouble()) : null;
    final predicted = predictedSpots ?? (linearSpots ?? <FlSpot>[]);
    final chartMaxX = progress.isEmpty ? 6.0 : (progress.length - 1).toDouble().clamp(1.0, 20.0);
    final cardBg = isDark ? SynaptiqTheme.chipBackground : Colors.white;
    final cardBorder = isDark ? SynaptiqTheme.white.withValues(alpha: 0.2) : SynaptiqTheme.cardBorder;
    final titleColor = isDark ? SynaptiqTheme.white : SynaptiqTheme.primary;
    final gridColor = isDark ? SynaptiqTheme.white.withValues(alpha: 0.2) : Colors.grey.shade200;
    final axisColor = isDark ? SynaptiqTheme.white.withValues(alpha: 0.7) : Colors.grey.shade600;
    final captionColor = isDark ? SynaptiqTheme.white.withValues(alpha: 0.8) : Colors.grey.shade600;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isDark ? null : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: titleColor,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          if (!hasData)
            SizedBox(
              height: height,
              width: double.infinity,
              child: Center(
                child: Text(
                  'Complete a test to see your progress over time.',
                  style: TextStyle(
                    color: captionColor,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
          SizedBox(
            height: height,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return LineChart(
                  LineChartData(
                    minX: 0,
                    maxX: chartMaxX,
                    minY: 0,
                    maxY: 100,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: true,
                      horizontalInterval: 25,
                      verticalInterval: chartMaxX / 5,
                      getDrawingHorizontalLine: (value) => FlLine(color: gridColor, strokeWidth: 1),
                      getDrawingVerticalLine: (value) => FlLine(color: gridColor, strokeWidth: 1),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          interval: 25,
                          getTitlesWidget: (value, meta) => Text(
                            '${value.round()}%',
                            style: TextStyle(color: axisColor, fontSize: 11),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 24,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            final n = value.round();
                            final label = n == 0 ? 'Test 1' : 'Test ${n + 1}';
                            return Text(
                              label,
                              style: TextStyle(color: axisColor, fontSize: 10),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            );
                          },
                        ),
                      ),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipItems: (touchedSpots) {
                          const labels = ['Progress', 'On track', 'More use of app'];
                          return touchedSpots.map((spot) {
                            final name = spot.barIndex < labels.length ? labels[spot.barIndex] : 'Line';
                            final session = spot.x.round();
                            final pct = spot.y.round();
                            return LineTooltipItem(
                              '$name: $pct%\nSession ${session + 1}',
                              TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            );
                          }).toList();
                        },
                        tooltipBorderRadius: BorderRadius.circular(8),
                        tooltipPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        getTooltipColor: (_) => SynaptiqTheme.primary,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: progress,
                        isCurved: true,
                        color: SynaptiqTheme.accent,
                        barWidth: 2.5,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: SynaptiqTheme.accent.withValues(alpha: 0.12),
                        ),
                      ),
                      if (showPredictedLine && predicted.isNotEmpty)
                        LineChartBarData(
                          spots: predicted,
                          isCurved: false,
                          color: SynaptiqTheme.primary.withValues(alpha: 0.6),
                          barWidth: 2,
                          isStrokeCapRound: true,
                          dashArray: const [6, 4],
                          dotData: const FlDotData(show: false),
                        ),
                      if (showExponentialTrend && exponentialSpots != null && exponentialSpots.isNotEmpty)
                        LineChartBarData(
                          spots: exponentialSpots,
                          isCurved: false,
                          color: SynaptiqTheme.accentLight.withValues(alpha: 0.8),
                          barWidth: 2,
                          isStrokeCapRound: true,
                          dashArray: const [3, 5],
                          dotData: const FlDotData(show: false),
                        ),
                    ],
                  ),
                  duration: const Duration(milliseconds: 350),
                );
              },
            ),
          ),
          if (hasData) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _legendDot(SynaptiqTheme.accent, false),
              const SizedBox(width: 4),
              Text('Progress', style: TextStyle(color: captionColor, fontSize: 10)),
              if (showPredictedLine && useComputed && predicted.isNotEmpty) ...[
                _legendDot(SynaptiqTheme.primary.withValues(alpha: 0.6), true),
                const SizedBox(width: 4),
                Text('Trend', style: TextStyle(color: captionColor, fontSize: 10)),
              ],
            ],
          ),
            const SizedBox(height: 8),
            Text(
              showPredictedLine && predicted.isNotEmpty
                  ? 'Solid line = your test scores. Dashed = trend.'
                  : 'Your test scores over time.',
              style: TextStyle(color: captionColor, fontSize: 11, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendDotPainter extends CustomPainter {
  _LegendDotPainter({required this.color, required this.dashed});
  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    if (dashed) {
      for (double x = 0; x < size.width; x += 6) {
        canvas.drawLine(Offset(x, size.height / 2), Offset(x + 3, size.height / 2), paint);
      }
    } else {
      canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
