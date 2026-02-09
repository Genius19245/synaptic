import 'package:flutter/material.dart';

import '../models/saved_topic.dart';
import '../services/topic_repository.dart';
import '../theme/synaptiq_theme.dart';
import '../utils/app_utils.dart';
import 'topic_home_screen.dart';

/// Full-screen list of learning sessions (opened from start screen menu).
class SessionsHistoryScreen extends StatefulWidget {
  const SessionsHistoryScreen({super.key});

  @override
  State<SessionsHistoryScreen> createState() => _SessionsHistoryScreenState();
}

class _SessionsHistoryScreenState extends State<SessionsHistoryScreen> {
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

  void _openTopic(SavedTopic t) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => TopicHomeScreen(
          topic: t.topic,
          category: t.category,
          topicId: t.id,
        ),
      ),
    ).then((_) => _loadTopics());
  }

  Future<void> _deleteTopic(SavedTopic t) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete session?'),
        content: Text(
          'Remove "${t.topic}" from your learning sessions?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await TopicRepository.deleteTopic(t.id);
      _loadTopics();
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
          'Sessions / History',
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
            : _topics.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'No learning sessions yet.\nStart by entering a topic and generating understanding.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: SynaptiqTheme.white.withValues(alpha: 0.9),
                          fontSize: 16,
                          height: 1.4,
                        ),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadTopics,
                    color: SynaptiqTheme.accent,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Text(
                          'Your Learning Sessions',
                          style: TextStyle(
                            color: SynaptiqTheme.white.withValues(alpha: 0.95),
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ..._topics.map((t) {
                          final createdAt =
                              DateTime.fromMillisecondsSinceEpoch(t.createdAtMillis);
                          final dateLabel = AppUtils.formatSessionDate(createdAt);
                          final subtitle = t.category.isNotEmpty
                              ? '${t.category} · $dateLabel'
                              : dateLabel;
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
                                  subtitle,
                                  style: TextStyle(
                                    color: SynaptiqTheme.white.withValues(alpha: 0.8),
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: SynaptiqTheme.white70,
                                        size: 20,
                                      ),
                                      onPressed: () => _deleteTopic(t),
                                      style: IconButton.styleFrom(
                                        minimumSize: const Size(36, 36),
                                        padding: EdgeInsets.zero,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right,
                                      color: SynaptiqTheme.white70,
                                      size: 20,
                                    ),
                                  ],
                                ),
                                onTap: () => _openTopic(t),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
      ),
    );
  }
}
