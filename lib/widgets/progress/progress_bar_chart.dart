import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../theme/synaptiq_theme.dart';

/// Bar chart for breakdown (e.g. tabs completed, test scores).
class ProgressBarChart extends StatelessWidget {
  const ProgressBarChart({
    super.key,
    this.height = 180,
    this.title = 'Activity breakdown',
    this.labels,
    this.values,
    this.isDark = false,
  });

  final double height;
  final String title;
  final List<String>? labels;
  final List<double>? values;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final hasData = labels != null && values != null && labels!.isNotEmpty && values!.isNotEmpty;
    final lbs = labels ?? <String>[];
    final vals = values ?? <double>[];
    final maxY = (vals.isEmpty ? 100.0 : vals.reduce((a, b) => a > b ? a : b)).clamp(1.0, 200.0);
    final cardBg = isDark ? SynaptiqTheme.chipBackground : Colors.white;
    final cardBorder = isDark ? SynaptiqTheme.white.withValues(alpha: 0.2) : SynaptiqTheme.cardBorder;
    final titleColor = isDark ? SynaptiqTheme.white : SynaptiqTheme.primary;
    final axisColor = isDark ? SynaptiqTheme.white.withValues(alpha: 0.7) : Colors.grey.shade600;
    final gridColor = isDark ? SynaptiqTheme.white.withValues(alpha: 0.2) : Colors.grey.shade200;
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
                  'Complete tests to see your score breakdown.',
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
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i >= 0 && i < lbs.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              lbs[i],
                              style: TextStyle(color: axisColor, fontSize: 10),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      interval: maxY / 4,
                      getTitlesWidget: (value, meta) => Text(
                        maxY <= 100 ? '${value.round()}%' : '${value.round()}',
                        style: TextStyle(color: axisColor, fontSize: 11),
                      ),
                    ),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(color: gridColor, strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(
                  vals.length,
                  (i) => BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: vals[i],
                        color: SynaptiqTheme.accent.withValues(
                          alpha: 0.5 + (vals[i] / 100) * 0.5,
                        ),
                        width: 16,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ],
                    showingTooltipIndicators: [],
                  ),
                ),
              ),
              duration: const Duration(milliseconds: 350),
            ),
          ),
          if (hasData) ...[
            const SizedBox(height: 8),
            Text(
              'Your test score for each attempt.',
              style: TextStyle(color: captionColor, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}
