import '../../../core/config/app_config.dart';

/// AI service configuration
class AIConfig {
  AIConfig._();

  /// Get Gemini API key
  static String get apiKey => AppConfig.geminiApiKey;
  
  /// Get Gemini model name
  static String get geminiModel => AppConfig.geminiModel;
  
  /// Get Imagen model name
  static String get imagenModel => AppConfig.imagenModel;
  
  /// Default study level
  static String get defaultStudyLevel => AppConfig.defaultStudyLevel;
  
  /// Default test question count
  static int get defaultTestQuestionCount => AppConfig.defaultTestQuestionCount;
  
  /// Default example count
  static int get defaultExampleCount => AppConfig.defaultExampleCount;
  
  /// Get Google Search API key (optional)
  static String? get googleSearchApiKey => AppConfig.googleSearchApiKey;
  
  /// Get Google Search Engine ID (optional)
  static String? get googleSearchEngineId => AppConfig.googleSearchEngineId;
}
