# Gemini AI Service

This directory contains the Gemini AI integration for testing and building agentic AI features.

## Files

- `gemini_service.dart` - Core service for interacting with Gemini 3 models
- Test UI: `lib/screens/gemini_test_screen.dart` - Simple test screen for Gemini integration

## Usage

### 1. Get Your API Key

1. Go to [Google AI Studio](https://makersuite.google.com/app/apikey)
2. Create a new API key
3. Copy the API key

### 2. Test Gemini

#### Option A: Using the Test Screen

Navigate to the test screen:
```dart
Navigator.pushNamed(context, '/gemini-test');
```

Or update `main.dart` to set it as the home screen temporarily:
```dart
home: const GeminiTestScreen(),
```

#### Option B: Using the Service Directly

```dart
// Initialize the service
final geminiService = GeminiService(apiKey: 'YOUR_API_KEY');

// Simple test
final response = await geminiService.testGemini('Hello, Gemini!');
print(response);

// Streaming test
final stream = geminiService.generateStream('Tell me a story');
await for (final chunk in stream) {
  print(chunk);
}

// Chat with history
final history = [
  Content.text('Hello'),
  Content.model('Hi there!'),
];
final response = await geminiService.chat(history, 'How are you?');
```

## Next Steps

1. Create different agents for different services
2. Implement agentic workflows
3. Add function calling capabilities
4. Integrate with your app's features
