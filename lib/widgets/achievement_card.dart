import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/synaptiq_theme.dart';

/// Shareable achievement card. Rendered as a widget; can be captured to image for social posts.
/// When Gemini is integrated, achievement message can come from Gemini.
class AchievementCard extends StatelessWidget {
  const AchievementCard({
    super.key,
    required this.topic,
    required this.achievementMessage,
    this.category,
    this.dateLabel,
    this.showRepaintBoundary = true,
  });

  final String topic;
  final String achievementMessage;
  final String? category;
  final String? dateLabel;
  final bool showRepaintBoundary;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: 320,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: SynaptiqTheme.cardBorder, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.emoji_events, color: SynaptiqTheme.accent, size: 32),
              const SizedBox(width: 12),
              Text(
                SynaptiqTheme.appName,
                style: const TextStyle(
                  color: SynaptiqTheme.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            topic,
            style: const TextStyle(
              color: SynaptiqTheme.primary,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (category != null && category!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              category!,
              style: TextStyle(
                color: SynaptiqTheme.iconMuted,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            achievementMessage,
            style: TextStyle(
              color: Colors.grey.shade800,
              fontSize: 15,
              height: 1.4,
            ),
          ),
          if (dateLabel != null) ...[
            const SizedBox(height: 16),
            Text(
              dateLabel!,
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );

    if (showRepaintBoundary) {
      return RepaintBoundary(child: card);
    }
    return card;
  }
}

/// Captures the given [RepaintBoundary] key's widget to PNG bytes.
/// Use with AchievementCard wrapped in RepaintBoundary and a GlobalKey.
Future<Uint8List?> captureWidgetToPng(GlobalKey key, {double pixelRatio = 3.0}) async {
  final boundary = key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
  if (boundary == null) return null;
  final image = await boundary.toImage(pixelRatio: pixelRatio);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  return byteData?.buffer.asUint8List();
}
