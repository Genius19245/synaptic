import 'package:flutter/material.dart';

import '../models/saved_topic.dart';
import '../services/topic_repository.dart';
import '../theme/synaptiq_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/progress_graphs.dart';
import 'topic_home_screen.dart';

/// Overall progress across all topics (opened from start screen 3-button menu).
/// Placeholder until Gemini/analytics integration; shows sessions and aggregate stats.
class OverallProgressScreen extends StatefulWidget {
  const OverallProgressScreen({super.key});

  @override
  State<OverallProgressScreen> createState() => _OverallProgressScreenState();
}

class _OverallProgressScreenState extends State<OverallProgressScreen> {
  List<SavedTopic> _topics = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTopics();
  }

  Future<void> _loadTopics() async {
    final list = await TopicRepository.getTopics();
    if (mounted) {
      setState(() {
        _topics = list;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SynaptiqTheme.primaryBackground,
      appBar: AppBar(
        backgroundColor: SynaptiqTheme.headerBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: SynaptiqTheme.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Overall progress',
          style: TextStyle(
            color: SynaptiqTheme.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: SynaptiqTheme.white,
                ),
              )
            : RefreshIndicator(
                onRefresh: _loadTopics,
                color: SynaptiqTheme.accent,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Summary card (placeholder: topics studied)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: SynaptiqTheme.chipBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: SynaptiqTheme.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Topics studied',
                              style: TextStyle(
                                color: SynaptiqTheme.white.withValues(alpha: 0.9),
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${_topics.length}',
                              style: const TextStyle(
                                color: SynaptiqTheme.white,
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'When Gemini is integrated, overall percentage and per-topic progress will appear here.',
                              style: TextStyle(
                                color: SynaptiqTheme.white.withValues(alpha: 0.75),
                                fontSize: 12,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      ProgressInsightsSection(
                        title: 'Progress insights',
                        subtitle: 'On track and more use of the app — across your sessions.',
                        isDark: true,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'All sessions',
                        style: TextStyle(
                          color: SynaptiqTheme.white.withValues(alpha: 0.95),
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_topics.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Text(
                            'No sessions yet. Start by generating understanding for a topic.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: SynaptiqTheme.white.withValues(alpha: 0.8),
                              fontSize: 14,
                            ),
                          ),
                        )
                      else
                        ..._topics.map((t) {
                          final createdAt =
                              DateTime.fromMillisecondsSinceEpoch(t.createdAtMillis);
                          final dateLabel = AppUtils.formatSessionDate(createdAt);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: SynaptiqTheme.chipBackground,
                              borderRadius: BorderRadius.circular(12),
                              child: ListTile(
                                leading: Icon(
                                  AppUtils.iconForTopic(t.topic),
                                  color: SynaptiqTheme.white,
                                  size: 24,
                                ),
                                title: Text(
                                  t.topic,
                                  style: const TextStyle(
                                    color: SynaptiqTheme.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  t.category.isNotEmpty
                                      ? '${t.category} · $dateLabel'
                                      : dateLabel,
                                  style: TextStyle(
                                    color: SynaptiqTheme.white.withValues(alpha: 0.8),
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right,
                                  color: SynaptiqTheme.white70,
                                  size: 20,
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (context) => TopicHomeScreen(
                                        topic: t.topic,
                                        category: t.category,
                                        topicId: t.id,
                                        initialTabIndex: 6,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
