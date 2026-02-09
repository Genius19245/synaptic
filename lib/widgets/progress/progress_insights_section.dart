import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../theme/synaptiq_theme.dart';
import '../progress_chart_placeholder.dart';
import 'progress_bar_chart.dart';
import 'progress_line_chart.dart';

/// Single section: current/average test score + line chart + bar chart from saved test progress.
class ProgressInsightsSection extends StatelessWidget {
  const ProgressInsightsSection({
    super.key,
    this.title,
    this.subtitle,
    this.topicName,
    this.isDark = false,
    this.currentScore,
    this.averageScore,
    this.testScoresHistory = const [],
  });

  final String? title;
  final String? subtitle;
  final String? topicName;
  final bool isDark;
  /// Current test score percentage (0-100)
  final int? currentScore;
  /// Average test score percentage (0-100)
  final int? averageScore;
  /// Saved test scores for charts: list of {'score': int, 'timestamp': int}
  final List<Map<String, dynamic>> testScoresHistory;

  /// Convert saved history to line chart spots (x = attempt index, y = score %)
  static List<FlSpot> _historyToSpots(List<Map<String, dynamic>> history) {
    if (history.isEmpty) return [];
    final sorted = List<Map<String, dynamic>>.from(history)
      ..sort((a, b) =>
          (a['timestamp'] as int? ?? 0).compareTo(b['timestamp'] as int? ?? 0));
    return sorted.asMap().entries.map((e) {
      final score = (e.value['score'] as num?)?.toDouble() ?? 0;
      return FlSpot(e.key.toDouble(), score.clamp(0.0, 100.0));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTitle = title ?? (topicName != null ? 'My progress · $topicName' : 'Progress insights');
    final spots = _historyToSpots(testScoresHistory);
    final barLabels = spots.isEmpty
        ? <String>[]
        : List.generate(spots.length, (i) => 'Test ${i + 1}');
    final barValues = spots.map((s) => s.y).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          effectiveTitle,
          style: TextStyle(
            color: isDark ? SynaptiqTheme.white : SynaptiqTheme.primary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: TextStyle(
              color: isDark ? SynaptiqTheme.white.withValues(alpha: 0.85) : Colors.grey.shade600,
              fontSize: 13,
              height: 1.3,
            ),
          ),
        ],
        const SizedBox(height: 16),
        PredictedPercentagePlaceholder(
          currentLabel: 'Current',
          predictedLabel: 'Average',
          isDark: isDark,
          currentScore: currentScore,
          averageScore: averageScore,
        ),
        const SizedBox(height: 16),
        ProgressLineChart(
          title: 'Test scores over time',
          height: 200,
          showPredictedLine: spots.length >= 2,
          showExponentialTrend: false,
          isDark: isDark,
          progressSpots: spots.isEmpty ? null : spots,
        ),
        const SizedBox(height: 16),
        ProgressBarChart(
          title: 'Test score by attempt',
          height: 180,
          isDark: isDark,
          labels: barLabels.isEmpty ? null : barLabels,
          values: barValues.isEmpty ? null : barValues,
        ),
      ],
    );
  }
}
