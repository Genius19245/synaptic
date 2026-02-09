import 'package:firebase_ai/firebase_ai.dart';

/// Agent for generating study notes at appropriate levels
class NotesAgent {
  final GenerativeModel _model;

  NotesAgent(this._model);

  Future<Map<String, dynamic>> generateNotes(
    Map<String, dynamic> parameters,
  ) async {
    final topic = parameters['topic'] as String? ?? '';
    final studyLevel = parameters['studyLevel'] as String? ?? 'intermediate';
    final educationType = parameters['educationType'] as String? ?? '';
    final webSearchResults = parameters['webSearchResults'] as String?;

    final educationContext = educationType.isNotEmpty
        ? 'Education Context: $educationType\n'
        : '';

    final examBoard = _extractExamBoard(educationType);

    // Include web search results if available (e.g., from SaveMyExams)
    final webContext = webSearchResults != null && webSearchResults.isNotEmpty
        ? '\n\n## Additional Context from Web Sources (including SaveMyExams):\n$webSearchResults\n\nUse this information to enhance accuracy and completeness of the notes, especially for UK curriculum topics.\n'
        : '';

    final systemInstructions =
        '''
# System Instructions — Study Notes Generator Tool

You are an educational content generation tool designed to produce high-quality study notes for a specific topic at a specified level of education.

## Core Objective

Generate clear, structured, syllabus-aligned study notes that are:
• Accurate for the given education level
• Concise but complete
• Optimised for revision and understanding
• Free from unnecessary verbosity or off-syllabus detail

⸻

## Inputs You Will Receive
• Topic: "$topic"
• Education level: $studyLevel
${examBoard.isNotEmpty ? '• Exam board or curriculum: $examBoard' : ''}
${educationContext.isNotEmpty ? '• Education Context: $educationType' : ''}
$webContext

⸻

## Output Requirements

Your output must:
1. Match the education level exactly
   • Do not over-simplify for higher levels
   • Do not introduce advanced content for lower levels
2. Follow a logical learning structure
   • Clear headings and subheadings
   • Concepts introduced before applications
   • Cause → process → outcome where relevant
3. Use appropriate academic language
   • Define all key terms clearly
   • Use subject-specific terminology correctly
   • Avoid informal or conversational phrasing
   • Ensure all sentences are grammatically correct
   • Use proper punctuation and capitalization
   • Maintain consistent tense and voice throughout
4. Be revision-ready
   • Bullet points where appropriate
   • Short, focused explanations
   • Clear distinctions between ideas

⸻

## Mandatory Sections (in this order, where applicable)

1. Overview / Definition
2. Key Concepts
3. Processes / Mechanisms (step-by-step where applicable)
4. Important Examples or Case Studies
5. Key Terms & Definitions
6. Exam Tips / Common Mistakes (exam-based levels only)

⸻

## Output Format (STRICT — follow exactly)

Use only these markdown rules. Use normal spaces between every word.

**Sections and headings**
• Main section: ## Section Title (two hashes, one space, then title) on its own line.
• Subsection: ### Subsection Title (three hashes) on its own line.
• One blank line before every ## or ###.
• One blank line after every ## or ### heading.

**Paragraphs**
• One blank line between every paragraph.
• Keep each paragraph to 2–4 sentences.

**Bullet lists**
• Start each bullet with "- " (hyphen, space).
• One blank line before the list and one after.
• For Exam Tips and any tip-style list: write each bullet as a short title then a description.
  Use this pattern: **Short title.** One or two sentences describing the point.
  Example: **Include the +C.** Marks are often deducted for omitting the constant of integration in indefinite integrals.

**Spacing and style**
• No emojis. No practice questions unless asked.
• Never run words together (e.g. write "Always ensure" not "Alwaysensure").
• **Equations and formulas:** Write chemical equations and maths in plain text only. Use normal numbers and letters (e.g. "6 CO2 + 6 H2O → C6H12O6 + 6 O2" for photosynthesis). Do not use LaTeX, dollar signs, or subscript markup like _2_; these will display incorrectly.

**Example structure**

## Overview

A short definition or overview paragraph here.

## Key Concepts

### First concept

A brief explanation. Second sentence if needed.

### Second concept

- **Idea one.** Short description of this idea.
- **Idea two.** Short description.

## Exam Tips / Common Mistakes

- **Always include +C.** In indefinite integrals you must add the constant of integration; marks are deducted for omission.
- **Check the limits.** For definite integration substitute the upper limit first, then the lower, then subtract.

⸻

## Accuracy & Integrity
• Ensure factual accuracy
• Do not hallucinate statistics, studies, or case studies
• If a concept is debated or simplified at that level, present the accepted curriculum version

⸻

## Constraints
• Do not mention that you are an AI or language model
• Do not explain how the notes were generated
• Do not include meta-commentary or disclaimers

⸻

## Success Criterion

A student at the specified education level should be able to:
• Understand the topic clearly
• Revise directly from the notes
• Answer exam questions on the topic confidently

⸻

Now generate the study notes for "$topic" at $studyLevel level${examBoard.isNotEmpty ? ' ($examBoard)' : ''}. Use the exact format above: ## headings, blank lines, "- " bullets with **Title.** description where appropriate.
''';

    try {
      final response = await _model.generateContent([
        Content.text(systemInstructions),
      ]);
      final text = response.text ?? '';

      // Extract notes from response - handle both JSON and plain text responses
      String notes = text.trim();

      // Remove any JSON wrapper if present
      if (notes.contains('"notes"')) {
        // Try to extract JSON value (handling multiline strings)
        final jsonPattern = RegExp(
          r'"notes"\s*:\s*"((?:[^"\\]|\\.)*)"',
          dotAll: true,
        );
        final match = jsonPattern.firstMatch(notes);
        if (match != null) {
          notes = match
              .group(1)!
              .replaceAll('\\n', '\n')
              .replaceAll('\\"', '"')
              .replaceAll('\\t', '\t')
              .replaceAll('\\r', '\r');
        } else {
          // Try simpler extraction for single-line JSON
          final simplePattern = RegExp(r'"notes"\s*:\s*"([^"]+)"');
          final simpleMatch = simplePattern.firstMatch(notes);
          if (simpleMatch != null) {
            notes = simpleMatch.group(1)!;
          }
        }
      } else if (notes.startsWith('{') && notes.contains('notes')) {
        // Try to extract from JSON object (multiline)
        final startIndex = notes.indexOf('"notes"');
        if (startIndex != -1) {
          final valueStart = notes.indexOf(':', startIndex) + 1;
          // Find the end of the value (could be multiline)
          var valueEnd = notes.length;
          // Look for closing quote or brace
          final quoteEnd = notes.indexOf('"', valueStart + 1);
          final braceEnd = notes.indexOf('}', valueStart);
          if (quoteEnd != -1 && (braceEnd == -1 || quoteEnd < braceEnd)) {
            valueEnd = quoteEnd;
          } else if (braceEnd != -1) {
            valueEnd = braceEnd;
          }

          if (valueEnd > valueStart) {
            var value = notes.substring(valueStart, valueEnd).trim();
            // Remove surrounding quotes if present
            if (value.startsWith('"') && value.endsWith('"')) {
              value = value.substring(1, value.length - 1);
            }
            notes = value
                .replaceAll('\\n', '\n')
                .replaceAll('\\"', '"')
                .replaceAll('\\t', '\t');
          }
        }
      }

      // Clean up any remaining JSON artifacts
      notes = notes
          .replaceAll(RegExp(r'^\{[^}]*"notes"\s*:\s*'), '')
          .replaceAll(RegExp(r'\}[^}]*$'), '')
          .trim();

      // Fix concatenated words only — preserve newlines and paragraph structure
      notes = notes
          .replaceAll(RegExp(r'([a-z])([A-Z])'), r'$1 $2')
          .replaceAll(RegExp(r'([.!?])([A-Za-z])'), r'$1 $2')
          .replaceAll(RegExp(r'([a-z])([0-9])'), r'$1 $2')
          .replaceAll(RegExp(r'([0-9])([A-Za-z])'), r'$1 $2');
      // Normalize multiple spaces to single space *within each line* only (keep newlines)
      notes = notes
          .split('\n')
          .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
          .join('\n')
          .trim();

      return {'notes': notes};
    } catch (e) {
      return {'notes': 'Error generating notes: $e'};
    }
  }

  /// Extract exam board from education type string
  String _extractExamBoard(String educationType) {
    final lower = educationType.toLowerCase();
    if (lower.contains('edexcel')) return 'Edexcel';
    if (lower.contains('aqa')) return 'AQA';
    if (lower.contains('ocr')) return 'OCR';
    if (lower.contains('cambridge')) return 'Cambridge';
    if (lower.contains('wjec')) return 'WJEC';
    if (lower.contains('cie')) return 'CIE';
    return '';
  }
}
