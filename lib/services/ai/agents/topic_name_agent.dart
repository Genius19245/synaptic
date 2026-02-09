import 'package:firebase_ai/firebase_ai.dart';

/// Agent for generating appropriate topic names
class TopicNameAgent {
  final GenerativeModel _model;

  TopicNameAgent(this._model);

  Future<Map<String, dynamic>> generateTopicName(
    Map<String, dynamic> parameters,
  ) async {
    final subject = parameters['subject'] as String? ?? '';
    final context = parameters['context'] as String? ?? '';
    final educationType = parameters['educationType'] as String? ?? '';

    final educationContext = educationType.isNotEmpty
        ? 'Education Context: $educationType\n'
        : '';

    final prompt = '''
Generate an appropriate, clear, and concise topic name for the following:
Subject: $subject
Context: $context
$educationContext

IMPORTANT: Consider the education type when generating the topic name:
- Use terminology appropriate for the education level
- Ensure the name is suitable for the target educational context
- Match the complexity to the education type

The topic name should be:
- Clear and specific
- Appropriate for educational content and education type
- Between 3-8 words
- Professional and academic
- Suitable for the education level
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '{"topicName": "$subject"}';
      
      // Parse JSON response
      final jsonMatch = RegExp(r'\{[^}]+\}').firstMatch(text);
      if (jsonMatch != null) {
        // Simple JSON parsing (in production, use proper JSON decoder)
        final topicName = jsonMatch.group(0)?.contains('"topicName"') ?? false
            ? text.split('"topicName"')[1].split('"')[1]
            : subject;
        return {'topicName': topicName};
      }
      
      return {'topicName': subject};
    } catch (e) {
      return {'topicName': subject, 'error': e.toString()};
    }
  }
}
