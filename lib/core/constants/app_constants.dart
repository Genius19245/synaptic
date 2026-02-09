/// Application-wide constants
class AppConstants {
  AppConstants._();

  // Storage Keys
  static const String keyTopics = 'synaptiq_saved_topics';
  static const String keyProgress = 'synaptiq_topic_progress';
  static const String keyParentEmail = 'synaptiq_parent_email';

  // Default Values
  static const String defaultTopic = 'My topic';
  static const String defaultCategory = '';
  
  // UI Constants
  static const double defaultPadding = 16.0;
  static const double defaultBorderRadius = 12.0;
  static const int defaultTabCount = 7;
}
