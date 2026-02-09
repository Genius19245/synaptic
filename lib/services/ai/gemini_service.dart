import 'package:google_generative_ai/google_generative_ai.dart';

/// Service for interacting with Gemini 3 AI models
class GeminiService {
  late final GenerativeModel _model;
  final String apiKey;

  GeminiService({required this.apiKey}) {
    // Initialize Gemini model
    // Available models: gemini-pro, gemini-1.5-pro, gemini-3-flash-preview, gemini-3-pro-preview
    _model = GenerativeModel(
      model: 'gemini-3-pro-preview', // Gemini 3 Pro Preview
      apiKey: apiKey,
    );
  }

  /// Test Gemini 3 with a simple prompt
  Future<String> testGemini(String prompt) async {
    try {
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);

      return response.text ?? 'No response from Gemini';
    } catch (e) {
      throw Exception('Error calling Gemini API: $e');
    }
  }

  /// Generate content with streaming response
  Stream<String> generateStream(String prompt) async* {
    try {
      final content = [Content.text(prompt)];
      final response = _model.generateContentStream(content);

      await for (final chunk in response) {
        if (chunk.text != null) {
          yield chunk.text!;
        }
      }
    } catch (e) {
      throw Exception('Error streaming from Gemini API: $e');
    }
  }

  /// Chat with conversation history
  Future<String> chat(
    List<Content> conversationHistory,
    String newMessage,
  ) async {
    try {
      final chat = _model.startChat(history: conversationHistory);
      final response = await chat.sendMessage(Content.text(newMessage));

      return response.text ?? 'No response from Gemini';
    } catch (e) {
      throw Exception('Error in chat: $e');
    }
  }
}
