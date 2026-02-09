import 'package:flutter/material.dart';

import '../models/saved_topic.dart';
import '../services/topic_repository.dart';
import '../theme/synaptiq_theme.dart';
import '../utils/app_utils.dart';
import 'topic_home_screen.dart';

/// Lists all saved topics; tap one to open that topic's Flashcards tab.
class AllFlashcardsScreen extends StatefulWidget {
  const AllFlashcardsScreen({super.key});

  @override
  State<AllFlashcardsScreen> createState() => _AllFlashcardsScreenState();
}

class _AllFlashcardsScreenState extends State<AllFlashcardsScreen> {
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

  void _openTopicFlashcards(SavedTopic t) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => TopicHomeScreen(
          topic: t.topic,
          category: t.category,
          topicId: t.id,
          initialTabIndex: 2, // Flashcards tab
        ),
      ),
    ).then((_) => _loadTopics());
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
          'My Flashcards',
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
                  color: SynaptiqTheme.primary,
                ),
              )
            : _topics.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.style_outlined,
                            size: 64,
                            color: SynaptiqTheme.textMuted,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No topics yet',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: SynaptiqTheme.textPrimary.withValues(alpha: 0.9),
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Create a topic and generate content to see flashcards here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: SynaptiqTheme.textSecondary,
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadTopics,
                    color: SynaptiqTheme.primary,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        Text(
                          'Tap a topic to study its flashcards',
                          style: TextStyle(
                            color: SynaptiqTheme.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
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
                              color: SynaptiqTheme.surfaceElevated,
                              borderRadius: BorderRadius.circular(12),
                              child: ListTile(
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: SynaptiqTheme.primary.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.style_rounded,
                                    color: SynaptiqTheme.primary,
                                    size: 24,
                                  ),
                                ),
                                title: Text(
                                  t.topic,
                                  style: const TextStyle(
                                    color: SynaptiqTheme.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Text(
                                  subtitle,
                                  style: TextStyle(
                                    color: SynaptiqTheme.textMuted,
                                    fontSize: 12,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: SynaptiqTheme.primary,
                                  size: 24,
                                ),
                                onTap: () => _openTopicFlashcards(t),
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
