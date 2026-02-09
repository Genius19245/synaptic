import 'package:flutter/material.dart';

import '../services/ai/ai_services.dart';
import '../services/ai/config/ai_config.dart';

/// Screen for using the agentic AI system with multiple tools
class AgenticAIScreen extends StatefulWidget {
  const AgenticAIScreen({super.key});

  @override
  State<AgenticAIScreen> createState() => _AgenticAIScreenState();
}

class _AgenticAIScreenState extends State<AgenticAIScreen> {
  final TextEditingController _topicController = TextEditingController();
  final TextEditingController _studyLevelController = TextEditingController();

  late AgenticAIOrchestrator _orchestrator;
  StudyContent? _studyContent;
  bool _isLoading = false;
  String _status = 'Enter topic and study level to generate content';
  String? _error;

  @override
  void initState() {
    super.initState();
    _orchestrator = AgenticAIOrchestrator(apiKey: AIConfig.apiKey);
    _studyLevelController.text = AIConfig.defaultStudyLevel;
  }

  @override
  void dispose() {
    _topicController.dispose();
    _studyLevelController.dispose();
    super.dispose();
  }

  Future<void> _generateContent() async {
    final topic = _topicController.text.trim();
    final studyLevel = _studyLevelController.text.trim();

    if (topic.isEmpty) {
      setState(() {
        _error = 'Please enter a topic';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _status = 'Generating study content...';
      _error = null;
      _studyContent = null;
    });

    try {
      final content = await _orchestrator.generateCompleteStudyContent(
        topicInput: topic,
        studyLevel: studyLevel.isEmpty ? AIConfig.defaultStudyLevel : studyLevel,
        includeNotes: true,
        includeMindMap: true,
        includeFlashcards: true,
        includeExamples: true,
        includeTests: true,
        questionType: 'both',
        questionCount: AIConfig.defaultTestQuestionCount,
      );

      setState(() {
        _studyContent = content;
        _isLoading = false;
        _status = 'Content generated successfully!';
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Error: $e';
        _status = 'Failed to generate content';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agentic AI - Study Content Generator'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildInputSection(),
            const SizedBox(height: 16),
            if (_status.isNotEmpty) _buildStatusSection(),
            const SizedBox(height: 16),
            if (_studyContent != null) ..._buildContentSections(),
          ],
        ),
      ),
    );
  }

  Widget _buildInputSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Generate Study Content',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _topicController,
              decoration: const InputDecoration(
                labelText: 'Topic',
                hintText: 'e.g., Photosynthesis, Quantum Physics',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _studyLevelController,
              decoration: const InputDecoration(
                labelText: 'Study Level',
                hintText: 'beginner, intermediate, advanced',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _generateContent,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Generate Content'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusSection() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _error != null
            ? Colors.red.shade50
            : _isLoading
                ? Colors.blue.shade50
                : Colors.green.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        _error ?? _status,
        style: TextStyle(
          color: _error != null
              ? Colors.red.shade700
              : _isLoading
                  ? Colors.blue.shade700
                  : Colors.green.shade700,
        ),
      ),
    );
  }

  List<Widget> _buildContentSections() {
    final c = _studyContent!;
    return [
      _buildSection('Topic Name', c.topicName, Icons.title),
      if (c.notes != null) _buildSection('Study Notes', c.notes!, Icons.note),
      if (c.realLifeExamples != null && c.realLifeExamples!.isNotEmpty)
        _buildExamplesSection(c.realLifeExamples!),
      if (c.testQuestions != null && c.testQuestions!.isNotEmpty)
        _buildTestSection(c.testQuestions!),
    ];
  }

  Widget _buildSection(String title, String content, IconData icon) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Colors.deepPurple),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(content, style: const TextStyle(fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildExamplesSection(List<String> examples) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lightbulb, color: Colors.deepPurple),
                SizedBox(width: 8),
                Text(
                  'Real-Life Examples',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...examples.asMap().entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${entry.key + 1}.',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.deepPurple,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        entry.value,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildTestSection(List<TestQuestion> questions) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.quiz, color: Colors.deepPurple),
                SizedBox(width: 8),
                Text(
                  'Test Questions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...questions.map((question) {
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Chip(
                          label: Text(
                            question.type == QuestionType.multipleChoice
                                ? 'Multiple Choice'
                                : 'Long Answer',
                            style: const TextStyle(fontSize: 12),
                          ),
                          backgroundColor: Colors.deepPurple.shade50,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${question.points} points',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      question.question,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (question.options != null) ...[
                      const SizedBox(height: 8),
                      ...question.options!.asMap().entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '${String.fromCharCode(65 + entry.key)}. ${entry.value}',
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      'Correct Answer: ${question.correctAnswer ?? "N/A"}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
