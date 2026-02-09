import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';

/// Agent for generating flashcards from study notes
class FlashcardsAgent {
  final GenerativeModel _model;

  FlashcardsAgent(this._model);

  Future<Map<String, dynamic>> generateFlashcards(
    Map<String, dynamic> parameters,
  ) async {
    final topic = parameters['topic'] as String? ?? '';
    final notes = parameters['notes'] as String? ?? '';
    final studyLevel = parameters['studyLevel'] as String? ?? 'intermediate';
    final educationType = parameters['educationType'] as String? ?? '';

    final educationContext = educationType.isNotEmpty
        ? 'Education Context: $educationType\n'
        : '';

    final systemInstructions = '''
# System Instructions — Flashcards Generator Tool

You are an educational tool designed to create effective flashcards for studying a specific topic.

## Core Objective

Generate high-quality flashcards that:
• Cover key concepts from the study notes
• Use clear, concise language appropriate for the education level
• Are grammatically correct and well-structured
• Test understanding and recall effectively

⸻

## Inputs You Will Receive
• Topic: "$topic"
• Study Notes: $notes
• Education level: $studyLevel
${educationContext.isNotEmpty ? '• Education Context: $educationType' : ''}

⸻

## Output Requirements

Your output must be a valid JSON array of flashcards with the following structure:

```json
{
  "flashcards": [
    {
      "id": "fc1",
      "front": "Question or term on the front of the card",
      "back": "Answer or definition on the back of the card",
      "category": "Key Concept" // Optional: category like "Definition", "Formula", "Example", etc.
    }
  ]
}
```

## Flashcard Quality Guidelines

1. **Front Side (Question/Term)**
   • Use clear, specific questions or terms
   • One concept per card
   • Appropriate for the education level

2. **Back Side (Answer/Definition)**
   • Provide complete, accurate answers
   • Use proper grammar and spelling
   • Include examples where helpful
   • Match the complexity of the education level

3. **Coverage**
   • Generate at least 20 flashcards covering the most important concepts
   • Include definitions, key formulas, processes, and examples
   • Ensure comprehensive coverage of the topic

4. **Language Quality**
   • All text must be grammatically correct
   • Use proper punctuation and capitalization
   • Avoid informal language or slang
   • Use subject-specific terminology appropriately

⸻

## Constraints

• Do not mention that you are an AI
• Do not include meta-commentary
• Ensure all flashcards are relevant to the topic
• Make sure answers are complete and accurate

⸻

## Success Criterion

A student should be able to:
• Use these flashcards for effective revision
• Test their understanding of key concepts
• Recall important information accurately
''';

    try {
      final response = await _model.generateContent([
        Content.text(systemInstructions),
      ]);
      final text = response.text ?? '';

      // Parse JSON from response
      List<Map<String, dynamic>> flashcards = [];
      
      try {
        // Try to find JSON in the response
        final jsonBlockMatch = RegExp(r'```(?:json)?\s*(\{[\s\S]*?\})\s*```', dotAll: true).firstMatch(text);
        final jsonString = jsonBlockMatch?.group(1) ?? text;
        
        // Find JSON object
        final jsonStart = jsonString.indexOf('{');
        final jsonEnd = jsonString.lastIndexOf('}');
        
        if (jsonStart != -1 && jsonEnd != -1 && jsonEnd > jsonStart) {
          final extractedJson = jsonString.substring(jsonStart, jsonEnd + 1);
          final parsed = json.decode(extractedJson) as Map<String, dynamic>;
          
          if (parsed.containsKey('flashcards')) {
            flashcards = List<Map<String, dynamic>>.from(
              parsed['flashcards'] as List,
            );
          } else if (parsed.containsKey('cards')) {
            flashcards = List<Map<String, dynamic>>.from(
              parsed['cards'] as List,
            );
          }
        }
      } catch (e) {
        // Fallback: try to extract flashcards from text
        flashcards = _parseFlashcardsFromText(text);
      }

      // Ensure all flashcards have required fields
      flashcards = flashcards.map((fc) {
        return {
          'id': fc['id'] ?? 'fc_${flashcards.indexOf(fc) + 1}',
          'front': fc['front'] ?? fc['question'] ?? '',
          'back': fc['back'] ?? fc['answer'] ?? '',
          'category': fc['category'] ?? 'General',
        };
      }).where((fc) => 
        (fc['front'] as String).isNotEmpty && 
        (fc['back'] as String).isNotEmpty
      ).toList();

      return {
        'flashcards': flashcards,
      };
    } catch (e) {
      return {
        'flashcards': [],
        'error': e.toString(),
      };
    }
  }

  List<Map<String, dynamic>> _parseFlashcardsFromText(String text) {
    final flashcards = <Map<String, dynamic>>[];
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    
    String? currentFront;
    String? currentBack;
    String? currentCategory;
    
    for (final line in lines) {
      final trimmed = line.trim();
      
      // Look for question/term patterns
      if (trimmed.toLowerCase().startsWith('q:') || 
          trimmed.toLowerCase().startsWith('question:') ||
          trimmed.toLowerCase().startsWith('front:')) {
        if (currentFront != null && currentBack != null) {
          flashcards.add({
            'id': 'fc_${flashcards.length + 1}',
            'front': currentFront,
            'back': currentBack,
            'category': currentCategory ?? 'General',
          });
        }
        currentFront = trimmed.split(':').skip(1).join(':').trim();
        currentBack = null;
      } 
      // Look for answer/definition patterns
      else if (trimmed.toLowerCase().startsWith('a:') || 
               trimmed.toLowerCase().startsWith('answer:') ||
               trimmed.toLowerCase().startsWith('back:')) {
        currentBack = trimmed.split(':').skip(1).join(':').trim();
      }
      // Accumulate text
      else if (currentFront != null && currentBack == null) {
        currentBack = trimmed;
      } else if (currentBack != null) {
        currentBack = '$currentBack $trimmed';
      }
    }
    
    // Add last flashcard
    if (currentFront != null && currentBack != null) {
      flashcards.add({
        'id': 'fc_${flashcards.length + 1}',
        'front': currentFront,
        'back': currentBack,
        'category': currentCategory ?? 'General',
      });
    }
    
    return flashcards;
  }
}
