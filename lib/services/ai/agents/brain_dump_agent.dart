import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import '../../../models/study_content.dart';

/// Agent that generates top 10 key facts for a topic with image prompts to cement each concept.
class BrainDumpAgent {
  final GenerativeModel _model;

  BrainDumpAgent(this._model);

  Future<Map<String, dynamic>> generateBrainDump(
    Map<String, dynamic> parameters,
  ) async {
    final notes = parameters['notes'] as String? ?? '';
    final topic = parameters['topic'] as String? ?? '';
    final educationType = parameters['educationType'] as String? ?? '';
    final studyLevel = parameters['studyLevel'] as String? ?? educationType;

    final educationContext = educationType.isNotEmpty
        ? 'Education Context: $educationType. '
        : '';

    final prompt = '''
You are an expert educator creating a "Brain Dump" revision aid. Your job is to extract the TOP 10 most important, memorable facts for the topic "$topic" at $studyLevel level.
$educationContext

Study notes (use these to derive facts):
---
$notes
---

For each of the 10 facts you must provide:
1. **fact**: One clear, concise sentence that states the key point. Use simple language. Make it something a student would want to remember for an exam.
2. **imagePrompt**: A short, detailed prompt (1-2 sentences) describing an image that would help cement this fact visually—e.g. a diagram, scene, or metaphor. The image should be educational and memorable, not decorative.

Rules:
- Facts must be directly supported by or derived from the notes.
- Order facts from foundational to more advanced.
- Image prompts should be specific enough for an image generator (describe scene, style: clean educational illustration, no text in image).
- No duplicate or overlapping facts.

Return ONLY a valid JSON object in this exact format (no markdown, no code fence):
{
  "facts": [
    {
      "order": 1,
      "fact": "First key fact sentence.",
      "imagePrompt": "Description of an image that illustrates this fact: ..."
    },
    {
      "order": 2,
      "fact": "Second key fact sentence.",
      "imagePrompt": "Description of an image: ..."
    }
  ]
}

Include exactly 10 items in the "facts" array.
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';

      final jsonMatch = RegExp(r'\{[\s\S]*\}', dotAll: true).firstMatch(text);
      final jsonString = jsonMatch?.group(0) ?? text;
      final start = jsonString.indexOf('{');
      final end = jsonString.lastIndexOf('}');
      if (start == -1 || end <= start) {
        return _fallbackBrainDump(topic, notes);
      }

      final parsed = json.decode(jsonString.substring(start, end + 1))
          as Map<String, dynamic>;
      final factsList = parsed['facts'] as List?;
      if (factsList == null || factsList.isEmpty) {
        return _fallbackBrainDump(topic, notes);
      }

      final facts = factsList
          .take(10)
          .map((e) => BrainDumpFact.fromJson(e as Map<String, dynamic>))
          .toList();

      return {
        'brainDump': facts.map((f) => f.toJson()).toList(),
      };
    } catch (e) {
      return _fallbackBrainDump(topic, notes);
    }
  }

  Map<String, dynamic> _fallbackBrainDump(String topic, String notes) {
    final lines = notes
        .split('\n')
        .where((l) =>
            l.trim().length > 20 &&
            !l.trim().startsWith('#') &&
            !l.trim().startsWith('```'))
        .take(10)
        .toList();
    final facts = <Map<String, dynamic>>[];
    for (var i = 0; i < lines.length; i++) {
      final trimmed = lines[i].trim();
      if (trimmed.length > 10) {
        facts.add({
          'order': i + 1,
          'fact': trimmed.length > 120 ? '${trimmed.substring(0, 117)}...' : trimmed,
          'imagePrompt': 'Educational illustration for: $topic concept.',
        });
      }
    }
    if (facts.isEmpty) {
      facts.addAll([
        {'order': 1, 'fact': '$topic is a key concept in this subject.', 'imagePrompt': 'Simple diagram showing $topic.'},
        {'order': 2, 'fact': 'Understanding $topic helps with deeper learning.', 'imagePrompt': 'Visual metaphor for learning.'},
      ]);
    }
    return {'brainDump': facts};
  }
}
