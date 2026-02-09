import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import '../../../models/study_content.dart';

/// Agent for generating and grading tests
class TestAgent {
  final GenerativeModel _model;

  TestAgent(this._model);

  /// Generate test questions
  Future<Map<String, dynamic>> generateTestQuestions(
    Map<String, dynamic> parameters,
  ) async {
    final topic = parameters['topic'] as String? ?? '';
    final notes = parameters['notes'] as String? ?? '';
    final questionType = parameters['questionType'] as String? ?? 'both';
    final count = parameters['count'] as int? ?? 5;
    final difficulty = parameters['difficulty'] as String? ?? 'medium';
    final studyLevel = parameters['studyLevel'] as String? ?? 'intermediate';
    final educationType = parameters['educationType'] as String? ?? '';

    final educationContext = educationType.isNotEmpty
        ? 'Education Context: $educationType\n'
        : '';

    final examBoard = _extractExamBoard(educationType);
    
    final systemInstructions = '''
# System Instructions — Test / Assessment Generator Tool

You are an educational assessment generation tool designed to create exam-style tests for a specific topic at a specified education level.

## Core Objective

Generate high-quality assessment questions that:
• Accurately reflect the education level
• Align with real exam standards
• Test understanding, application, and recall appropriately

⸻

## Inputs You Will Receive
• Topic: "$topic"
• Education level: $studyLevel
• Difficulty: $difficulty (easy = basic recall, medium = application, hard = analysis/evaluation)
${examBoard.isNotEmpty ? '• Exam board: $examBoard' : ''}
${educationContext.isNotEmpty ? '• Education Context: $educationType' : ''}
• Question types: $questionType
• Number of questions: $count
${notes.isNotEmpty ? '• Study Notes: $notes' : ''}

⸻

## Output Requirements

Your output must:
1. Match the specified difficulty level:
   • Easy → basic recall, definition questions, straightforward application
   • Medium → requires understanding and application of concepts
   • Hard → analytical thinking, evaluation, synthesis, complex scenarios
2. Match the difficulty of the education level
   • KS3 → basic recall and explanation
   • GCSE → structured reasoning and application
   • A-Level → analytical and evaluative thinking
3. Use exam-authentic language
   • Employ command words correctly (e.g. describe, explain, evaluate)
   • Avoid vague or conversational phrasing
4. Reflect realistic exam formats
   • Mark allocations must be sensible
   • Question progression should increase in difficulty
5. For multiple choice questions:
   • ALWAYS provide exactly 4 options (A, B, C, D)
   • One correct answer and three plausible distractors
   • Options should be similar in length and style

⸻

## Mandatory Structure

Include sections in this order:
1. Test Overview
   • Topic
   • Level
   • Total marks
2. Questions
   • Clearly numbered
   • Mark allocation shown for each question
   • Use sub-parts where appropriate
3. Mark Scheme
   • Clear, point-based answers
   • Acceptable alternatives where relevant
   • Level-of-response descriptors for longer questions (if applicable)

⸻

## Constraints
• Do not include unnecessary explanations outside the mark scheme
• Do not inflate difficulty beyond the stated level
• Do not reference external textbooks or sources

⸻

## Success Criterion

A teacher should be able to:
• Use the test immediately in an assessment
• Reliably mark student responses using the mark scheme

⸻

Now generate $count ${questionType == 'both' ? 'questions (mix of multiple choice and long answer)' : questionType == 'multiple_choice' ? 'multiple choice questions' : 'long answer questions'} for "$topic" at $studyLevel level with $difficulty difficulty${examBoard.isNotEmpty ? ' ($examBoard)' : ''}.

CRITICAL REQUIREMENTS:
- For multiple choice questions: ALWAYS provide exactly 4 options labeled A, B, C, D
- Each multiple choice question must have one correct answer and three plausible distractors
- Difficulty should be reflected in question complexity:
  * Easy: Direct recall, simple definitions
  * Medium: Application of concepts, requires understanding
  * Hard: Analysis, evaluation, synthesis, complex scenarios

Return JSON:
{
  "questions": [
    {
      "id": "q1",
      "question": "Question text",
      "type": "multiple_choice" or "long_answer",
      "options": ["Option A text", "Option B text", "Option C text", "Option D text"] (MUST be exactly 4 options for multiple_choice),
      "correctAnswer": "A" (for multiple choice) or "Full answer text" (for long answer),
      "points": 10,
      "markScheme": "Mark scheme points" (for long answer questions),
      "explanation": "Why this answer is correct" (for multiple choice)
    }
  ],
  "totalMarks": 50,
  "testOverview": {
    "topic": "$topic",
    "level": "$studyLevel",
    "difficulty": "$difficulty",
    "examBoard": "${examBoard.isNotEmpty ? examBoard : 'N/A'}"
  }
}
''';

    try {
      final response = await _model.generateContent([Content.text(systemInstructions)]);
      final text = response.text ?? '';
      
      // Parse questions from response
      List<TestQuestion> questions = [];
      
      // First, try to parse JSON directly
      try {
        // Extract JSON from text (might be wrapped in markdown code blocks)
        String jsonText = text;
        if (jsonText.contains('```json')) {
          final start = jsonText.indexOf('```json') + 7;
          final end = jsonText.indexOf('```', start);
          if (end != -1) {
            jsonText = jsonText.substring(start, end).trim();
          }
        } else if (jsonText.contains('```')) {
          final start = jsonText.indexOf('```') + 3;
          final end = jsonText.indexOf('```', start);
          if (end != -1) {
            jsonText = jsonText.substring(start, end).trim();
          }
        }
        
        // Try to parse as JSON
        final jsonData = jsonDecode(jsonText) as Map<String, dynamic>;
        final questionsList = jsonData['questions'] as List?;
        
        if (questionsList != null && questionsList.isNotEmpty) {
          for (final qJson in questionsList) {
            final questionMap = qJson as Map<String, dynamic>;
            final typeStr = questionMap['type'] as String? ?? '';
            // If questionType is multiple_choice, force all questions to be multiple choice
            final type = questionType == 'multiple_choice'
                ? QuestionType.multipleChoice
                : (typeStr == 'multiple_choice' 
                    ? QuestionType.multipleChoice 
                    : QuestionType.longAnswer);
            
            List<String>? options;
            
            if (type == QuestionType.multipleChoice) {
              final optionsList = questionMap['options'] as List?;
              if (optionsList != null && optionsList.isNotEmpty) {
                options = optionsList.cast<String>().toList();
                // Ensure exactly 4 options
                if (options.length < 4) {
                  options = List.generate(4, (i) {
                    if (i < options!.length) {
                      return options[i];
                    } else {
                      return 'Option ${String.fromCharCode(65 + i)}';
                    }
                  });
                } else if (options.length > 4) {
                  options = options.take(4).toList();
                }
              } else {
                // No options provided, create default ones
                options = [
                  'Option A',
                  'Option B',
                  'Option C',
                  'Option D',
                ];
              }
            }
            
            questions.add(TestQuestion(
              id: questionMap['id'] as String? ?? 'q${questions.length + 1}',
              question: questionMap['question'] as String? ?? '',
              type: type,
              options: options,
              correctAnswer: questionMap['correctAnswer'] as String?,
              points: questionMap['points'] as int? ?? 10,
            ));
          }
        }
      } catch (e) {
        // JSON parsing failed, try text parsing
        if (text.contains('"questions"') || text.contains('question')) {
          questions = _parseQuestionsFromText(text, questionType, count);
        }
      }
      
      // Ensure all questions are multiple choice if questionType is multiple_choice
      if (questionType == 'multiple_choice') {
        questions = questions.map((q) {
          if (q.type != QuestionType.multipleChoice) {
            // Convert to multiple choice with default options
            return TestQuestion(
              id: q.id,
              question: q.question,
              type: QuestionType.multipleChoice,
              options: q.options ?? [
                'Option A',
                'Option B',
                'Option C',
                'Option D',
              ],
              correctAnswer: q.correctAnswer ?? 'A',
              points: q.points,
            );
          }
          // Ensure multiple choice questions have options
          if (q.type == QuestionType.multipleChoice && (q.options == null || q.options!.isEmpty)) {
            return TestQuestion(
              id: q.id,
              question: q.question,
              type: QuestionType.multipleChoice,
              options: [
                'Option A',
                'Option B',
                'Option C',
                'Option D',
              ],
              correctAnswer: q.correctAnswer ?? 'A',
              points: q.points,
            );
          }
          return q;
        }).toList();
      }
      
      // Fallback: create sample questions
      if (questions.isEmpty) {
        questions = _createSampleQuestions(topic, questionType, count);
      }
      
      return {
        'questions': questions.map((q) => q.toJson()).toList(),
      };
    } catch (e) {
      return {
        'questions': _createSampleQuestions(topic, questionType, count)
            .map((q) => q.toJson())
            .toList(),
        'error': e.toString(),
      };
    }
  }

  /// Grade a test answer
  Future<Map<String, dynamic>> gradeAnswer(
    Map<String, dynamic> parameters,
  ) async {
    final question = parameters['question'] as String? ?? '';
    final correctAnswer = parameters['correctAnswer'] as String? ?? '';
    final userAnswer = parameters['userAnswer'] as String? ?? '';
    final questionType = parameters['questionType'] as String? ?? 'long_answer';

    final gradingPrompt = '''
Grade this test answer:

Question: $question
Correct Answer: $correctAnswer
Student Answer: $userAnswer
Question Type: $questionType

Rules:
- For multiple_choice: isCorrect is true ONLY if the student's chosen option letter (A/B/C/D) exactly matches the correct answer letter. Otherwise isCorrect must be false.
- Use "SI units" (International System) never "Sl units" in feedback.
- When explaining maths, write the full formula e.g. "p = m × v" (momentum = mass × velocity), not truncated.

Return JSON only:
{
  "isCorrect": true or false,
  "feedback": "Detailed feedback explaining why the answer is correct or incorrect. Include full formulas where relevant.",
  "score": 0-10
}
''';

    try {
      // For multiple choice, always determine correctness by comparison; use AI only for feedback text
      if (questionType == 'multiple_choice') {
        final userAnswerUpper = userAnswer.trim().toUpperCase();
        final correctAnswerUpper = correctAnswer.trim().toUpperCase();
        final isCorrect = userAnswerUpper == correctAnswerUpper;

        String feedback = 'No feedback available';
        try {
          final response = await _model.generateContent([Content.text(gradingPrompt)]);
          final text = response.text ?? '';
          final feedbackMatch = RegExp(r'"feedback"\s*:\s*"((?:[^"\\]|\\.)*)"').firstMatch(text);
          if (feedbackMatch != null) {
            feedback = feedbackMatch.group(1)!.replaceAll(r'\"', '"').replaceAll('\\n', '\n');
          }
        } catch (_) {
          feedback = isCorrect
              ? 'Correct! Well done. You have a good understanding of this concept.'
              : 'Incorrect. The correct answer is $correctAnswerUpper. Review the question and the key concepts.';
        }

        feedback = _fixFeedbackSpelling(feedback);
        return {
          'isCorrect': isCorrect,
          'feedback': feedback,
          'score': isCorrect ? 10 : 0,
        };
      }

      final response = await _model.generateContent([Content.text(gradingPrompt)]);
      final text = response.text ?? '';
      bool isCorrect = false;
      String feedback = 'No feedback available';
      int score = 0;

      // Parse isCorrect only from explicit "isCorrect": true/false in JSON, not from the word "correct" in feedback
      final isCorrectTrueMatch = RegExp(r'"isCorrect"\s*:\s*true').firstMatch(text);
      final isCorrectFalseMatch = RegExp(r'"isCorrect"\s*:\s*false').firstMatch(text);
      if (isCorrectTrueMatch != null && isCorrectFalseMatch == null) {
        isCorrect = true;
      } else if (isCorrectFalseMatch != null) {
        isCorrect = false;
      }

      final feedbackMatch = RegExp(r'"feedback"\s*:\s*"((?:[^"\\]|\\.)*)"').firstMatch(text);
      if (feedbackMatch != null) {
        feedback = feedbackMatch.group(1)!.replaceAll(r'\"', '"').replaceAll('\\n', '\n');
      }
      feedback = _fixFeedbackSpelling(feedback);

      final scoreMatch = RegExp(r'"score"\s*:\s*(\d+)').firstMatch(text);
      if (scoreMatch != null) {
        score = int.tryParse(scoreMatch.group(1) ?? '0') ?? 0;
      } else {
        score = isCorrect ? 10 : 5;
      }

      return {
        'isCorrect': isCorrect,
        'feedback': feedback,
        'score': score,
      };
    } catch (e) {
      return {
        'isCorrect': false,
        'feedback': 'Error grading: $e',
        'score': 0,
      };
    }
  }

  /// Fix common spelling errors in AI-generated feedback (e.g. "Sl units" -> "SI units").
  static String _fixFeedbackSpelling(String feedback) {
    return feedback
        .replaceAll(RegExp(r'\bSl\s+units?\b', caseSensitive: false), 'SI units')
        .replaceAll(RegExp(r'\bSl\s+unit\b', caseSensitive: false), 'SI unit');
  }

  List<TestQuestion> _parseQuestionsFromText(
    String text,
    String questionType,
    int count,
  ) {
    List<TestQuestion> questions = [];
    
    // Simple parsing - extract questions
    final questionPattern = RegExp(r'[Qq]uestion\s+\d+[\.\):]\s*(.+?)(?=[Qq]uestion|\n\n|$)', dotAll: true);
    final matches = questionPattern.allMatches(text).take(count);
    
    int index = 1;
    for (final match in matches) {
      final questionText = match.group(1)?.trim() ?? '';
      if (questionText.isEmpty) continue;
      
      final type = questionType == 'both' 
          ? (index % 2 == 0 ? QuestionType.multipleChoice : QuestionType.longAnswer)
          : (questionType == 'multiple_choice' 
              ? QuestionType.multipleChoice 
              : QuestionType.longAnswer);
      
      List<String>? options;
      String? correctAnswer;
      
      if (type == QuestionType.multipleChoice) {
        // Extract options - ensure exactly 4
        final optionPattern = RegExp(r'[A-D][\.\)]\s*(.+?)(?=[A-D][\.\)]|$)', dotAll: true);
        final extractedOptions = optionPattern.allMatches(questionText)
            .map((m) => m.group(1)?.trim() ?? '')
            .where((o) => o.isNotEmpty)
            .toList();
        
        // Ensure exactly 4 options
        if (extractedOptions.length >= 4) {
          options = extractedOptions.take(4).toList();
        } else {
          // Pad with placeholder options if less than 4
          options = List.generate(4, (i) {
            if (i < extractedOptions.length) {
              return extractedOptions[i];
            } else {
              return 'Option ${String.fromCharCode(65 + i)}';
            }
          });
        }
        
        // Extract correct answer
        final answerMatch = RegExp(r'[Aa]nswer[:\s]+([A-D])').firstMatch(questionText);
        correctAnswer = answerMatch?.group(1)?.toUpperCase() ?? 'A';
      } else {
        // For long answer, extract key points
        correctAnswer = questionText.length > 100 
            ? questionText.substring(0, 100) + '...'
            : questionText;
      }
      
      questions.add(TestQuestion(
        id: 'q$index',
        question: questionText.split('\n').first,
        type: type,
        options: options,
        correctAnswer: correctAnswer,
        points: 10,
      ));
      
      index++;
    }
    
    return questions;
  }

  List<TestQuestion> _createSampleQuestions(
    String topic,
    String questionType,
    int count,
  ) {
    List<TestQuestion> questions = [];
    
    for (int i = 1; i <= count; i++) {
      final type = questionType == 'both'
          ? (i % 2 == 0 ? QuestionType.multipleChoice : QuestionType.longAnswer)
          : (questionType == 'multiple_choice'
              ? QuestionType.multipleChoice
              : QuestionType.longAnswer);
      
      if (type == QuestionType.multipleChoice) {
        // Always ensure exactly 4 options for multiple choice
        questions.add(TestQuestion(
          id: 'q$i',
          question: 'What is a key concept related to $topic?',
          type: type,
          options: [
            'Option A - First possible answer',
            'Option B - Second possible answer',
            'Option C - Third possible answer',
            'Option D - Fourth possible answer',
          ],
          correctAnswer: 'A',
          points: 10,
        ));
      } else {
        questions.add(TestQuestion(
          id: 'q$i',
          question: 'Explain the main aspects of $topic in detail.',
          type: type,
          correctAnswer: 'Expected answer covering key points of $topic.',
          points: 10,
        ));
      }
    }
    
    return questions;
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
    if (lower.contains('ib')) return 'IB';
    if (lower.contains('ap')) return 'AP';
    return '';
  }
}
