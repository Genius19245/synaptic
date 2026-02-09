/// Copy this file to api_keys.dart and fill in your keys.
/// Keep api_keys.dart in .gitignore so secrets are not committed.
class ApiKeys {
  ApiKeys._();

  // --- Gemini / Google AI ---
  static const String geminiApiKey = '';

  // --- Google Custom Search (optional, for web search) ---
  static const String? googleSearchApiKey = null;
  static const String? googleSearchEngineId = null;

  // --- SendGrid (parent notifications) ---
  static const String sendGridApiKey = '';
  static const String sendGridFrom = '';

  // --- Firebase (per-platform API keys) ---
  static const String firebaseWebApiKey = '';
  static const String firebaseAndroidApiKey = '';
  static const String firebaseIosApiKey = '';
  static const String firebaseMacosApiKey = '';
  static const String firebaseWindowsApiKey = '';
}
