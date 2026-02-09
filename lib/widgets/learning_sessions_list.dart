import 'package:flutter/material.dart';

import '../models/saved_topic.dart';
import '../theme/synaptiq_theme.dart';
import '../utils/app_utils.dart';

/// List of saved learning sessions (Your Learning Sessions).
class LearningSessionsList extends StatelessWidget {
  const LearningSessionsList({
    super.key,
    required this.topics,
    required this.onTopicTap,
    this.onDelete,
  });

  final List<SavedTopic> topics;
  final ValueChanged<SavedTopic> onTopicTap;
  final ValueChanged<SavedTopic>? onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Your Learning Sessions',
          style: SynaptiqTheme.titleStyle.copyWith(
            color: SynaptiqTheme.primary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        ...topics.map((t) {
          final createdAt = DateTime.fromMillisecondsSinceEpoch(t.createdAtMillis);
          final dateLabel = AppUtils.formatSessionDate(createdAt);
          final subtitle =
              t.category.isNotEmpty ? '${t.category} · $dateLabel' : dateLabel;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => onTopicTap(t),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: SynaptiqTheme.borderSubtle,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: SynaptiqTheme.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          AppUtils.iconForTopic(t.topic),
                          color: SynaptiqTheme.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              t.topic,
                              style: SynaptiqTheme.titleStyle.copyWith(
                                color: SynaptiqTheme.textPrimary,
                                fontSize: 15,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: SynaptiqTheme.labelStyle.copyWith(
                                color: SynaptiqTheme.textSecondary,
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (onDelete != null)
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            color: SynaptiqTheme.textMuted,
                            size: 20,
                          ),
                          onPressed: () => onDelete!(t),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(36, 36),
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: SynaptiqTheme.textMuted,
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
