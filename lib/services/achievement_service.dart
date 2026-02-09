import '../theme/synaptiq_theme.dart';

/// Generates achievement text (and later image) for sharing.
/// Integrate with Gemini API to generate personalised achievement copy or image description.
class AchievementService {
  AchievementService._();

  /// Returns a short achievement message for the topic.
  /// When Gemini is integrated: call Gemini with topic, category, and optional progress
  /// to generate personalised text (e.g. "Just mastered Polymorphism in Synaptiq!").
  static Future<String> getAchievementMessage({
    required String topic,
    String category = '',
  }) async {
    // Placeholder. Replace with Gemini API call when integrated.
    if (category.isNotEmpty) {
      return 'I just explored "$topic" ($category) on ${SynaptiqTheme.appName}. '
          'Where concepts connect.';
    }
    return 'I just explored "$topic" on ${SynaptiqTheme.appName}. '
        'Where concepts connect.';
  }

  /// Optional: when Gemini supports image generation, return a prompt or image bytes
  /// for an achievement graphic to post on social media.
  static Future<String?> getAchievementImagePrompt({
    required String topic,
    String category = '',
  }) async {
    // Placeholder for Gemini image generation.
    return null;
  }
}
