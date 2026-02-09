import 'package:firebase_ai/firebase_ai.dart';

/// Agent for generating real-life examples
class ExamplesAgent {
  final GenerativeModel _model;

  ExamplesAgent(this._model);

  Future<Map<String, dynamic>> generateExamples(
    Map<String, dynamic> parameters,
  ) async {
    final topic = parameters['topic'] as String? ?? '';
    final notes = parameters['notes'] as String? ?? '';
    final count = parameters['count'] as int? ?? 5;
    final educationType = parameters['educationType'] as String? ?? '';

    final educationContext = educationType.isNotEmpty
        ? 'Education Context: $educationType\n'
        : '';

    final prompt = '''
Generate $count real-life examples and applications for the topic: "$topic"

$educationContext
Context from notes: $notes

IMPORTANT: Consider the education type when creating examples:
- Use examples appropriate for the education level (e.g., elementary vs. college)
- Choose relatable contexts based on the target audience
- Adjust complexity and terminology to match the education type
- Use age-appropriate scenarios and analogies

Each example should:
- Be practical and relatable for the education type
- Clearly demonstrate the concept
- Be easy to understand for the target education level
- Be from everyday life or professional contexts appropriate to the education type
- Use language and scenarios suitable for the education context

Return ONLY a JSON array:
{
  "examples": [
    "Example 1 description",
    "Example 2 description",
    ...
  ]
}
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';
      
      // Extract examples from response
      List<String> examples = [];
      
      // Try to parse JSON array
      if (text.contains('"examples"')) {
        final examplesMatch = RegExp(r'"examples"\s*:\s*\[(.*?)\]', dotAll: true)
            .firstMatch(text);
        if (examplesMatch != null) {
          final examplesText = examplesMatch.group(1) ?? '';
          examples = examplesText
              .split(',')
              .map((e) => e.trim().replaceAll('"', '').replaceAll('\n', ' '))
              .where((e) => e.isNotEmpty)
              .toList();
        }
      }
      
      // Fallback: extract numbered examples
      if (examples.isEmpty) {
        final numberedExamples = RegExp(r'\d+[\.\)]\s*(.+?)(?=\d+[\.\)]|$)', dotAll: true)
            .allMatches(text)
            .map((m) => m.group(1)?.trim() ?? '')
            .where((e) => e.isNotEmpty)
            .take(count)
            .toList();
        examples = numberedExamples;
      }
      
      // Final fallback: split by newlines
      if (examples.isEmpty) {
        examples = text
            .split('\n')
            .where((l) => l.trim().isNotEmpty && l.trim().length > 20)
            .take(count)
            .toList();
      }
      
      return {'examples': examples};
    } catch (e) {
      return {'examples': ['Error generating examples: $e']};
    }
  }
}
