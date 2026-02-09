import 'api_keys.dart';

/// Application configuration and constants
class AppConfig {
  AppConfig._();

  // API Configuration (values from api_keys.dart; add that file to .gitignore)
  static String get geminiApiKey => ApiKeys.geminiApiKey;

  // Optional: Google Custom Search API (for web search functionality)
  static String? get googleSearchApiKey => ApiKeys.googleSearchApiKey;
  static String? get googleSearchEngineId => ApiKeys.googleSearchEngineId;
  
  // AI Model Configuration
  static const String geminiModel = 'gemini-3-pro-preview';
  static const String imagenModel = 'imagen-4.0-generate-001';
  
  // Default Values
  static const String defaultStudyLevel = 'intermediate';
  static const int defaultTestQuestionCount = 5;
  static const int defaultExampleCount = 5;
  
  // Animation Durations
  static const Duration defaultStepDuration = Duration(milliseconds: 800);
  static const Duration fillTransitionDuration = Duration(milliseconds: 350);
  
  // UI Constants
  static const int mindMapStepCount = 5;
  static const int buildingUnderstandingStepCount = 5;
}
