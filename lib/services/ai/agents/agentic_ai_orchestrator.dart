import 'package:firebase_ai/firebase_ai.dart';
import '../config/ai_config.dart';
import '../../../models/agent_tool.dart';
import '../../../models/study_content.dart';
import '../imagen_service.dart';
import 'topic_name_agent.dart';
import 'notes_agent.dart';
import 'mind_map_agent.dart';
import 'brain_dump_agent.dart';
import 'flashcards_agent.dart';
import 'examples_agent.dart';
import 'test_agent.dart';
import 'data_extraction_agent.dart';
import 'web_search_agent.dart';

/// Orchestrator for managing multiple AI agents
class AgenticAIOrchestrator {
  late final GenerativeModel _model;
  late final ImagenService? _imagenService;
  late final WebSearchAgent _webSearchAgent;

  AgenticAIOrchestrator({String? apiKey}) {
    final key = apiKey ?? AIConfig.apiKey;
    // Create a GenerativeModel instance with a model that supports your use case (requires Firebase.initializeApp() first)
    _model = FirebaseAI.googleAI().generativeModel(model: AIConfig.geminiModel);
    _imagenService = ImagenService(apiKey: key);
    _webSearchAgent = WebSearchAgent(
      _model,
      googleSearchApiKey: AIConfig.googleSearchApiKey,
      googleSearchEngineId: AIConfig.googleSearchEngineId,
    );
  }

  /// Get all available tools
  List<ToolDefinition> getAvailableTools() {
    return [
      ToolDefinition(
        tool: AgentTool.topicNameGenerator,
        name: 'generate_topic_name',
        description:
            'Generates an appropriate topic name based on user input or context',
        parameters: {
          'type': 'object',
          'properties': {
            'subject': {'type': 'string', 'description': 'Subject area'},
            'context': {'type': 'string', 'description': 'Additional context'},
          },
        },
      ),
      ToolDefinition(
        tool: AgentTool.notesGenerator,
        name: 'generate_study_notes',
        description:
            'Generates comprehensive study notes for a topic at the specified study level',
        parameters: {
          'type': 'object',
          'properties': {
            'topic': {'type': 'string', 'description': 'Topic name'},
            'studyLevel': {
              'type': 'string',
              'description':
                  'Study level (e.g., beginner, intermediate, advanced)',
            },
          },
          'required': ['topic', 'studyLevel'],
        },
      ),
      ToolDefinition(
        tool: AgentTool.mindMapGenerator,
        name: 'generate_mind_map',
        description:
            'Generates a visual mind map structure for a topic with hierarchical organization',
        parameters: {
          'type': 'object',
          'properties': {
            'topic': {'type': 'string', 'description': 'Topic name'},
            'notes': {
              'type': 'string',
              'description': 'Study notes to create mind map from',
            },
            'studyLevel': {
              'type': 'string',
              'description':
                  'Study level (e.g., beginner, intermediate, advanced)',
            },
            'educationType': {
              'type': 'string',
              'description': 'Education type or curriculum',
            },
          },
          'required': ['topic', 'notes'],
        },
      ),
      ToolDefinition(
        tool: AgentTool.brainDumpGenerator,
        name: 'generate_brain_dump',
        description:
            'Generates top 10 key facts for a topic with image prompts to cement each concept (brain dump revision aid)',
        parameters: {
          'type': 'object',
          'properties': {
            'topic': {'type': 'string', 'description': 'Topic name'},
            'notes': {
              'type': 'string',
              'description': 'Study notes to extract facts from',
            },
            'studyLevel': {'type': 'string', 'description': 'Study level'},
            'educationType': {
              'type': 'string',
              'description': 'Education type or curriculum',
            },
          },
          'required': ['topic', 'notes'],
        },
      ),
      ToolDefinition(
        tool: AgentTool.flashcardsGenerator,
        name: 'generate_flashcards',
        description:
            'Creates flashcards from study notes for effective revision',
        parameters: {
          'type': 'object',
          'properties': {
            'notes': {
              'type': 'string',
              'description': 'Study notes to convert to flashcards',
            },
            'topic': {'type': 'string', 'description': 'Topic name'},
            'studyLevel': {
              'type': 'string',
              'description':
                  'Study level (e.g., beginner, intermediate, advanced)',
            },
            'educationType': {
              'type': 'string',
              'description': 'Education type or curriculum',
            },
          },
          'required': ['notes', 'topic'],
        },
      ),
      ToolDefinition(
        tool: AgentTool.realLifeExamples,
        name: 'generate_real_life_examples',
        description:
            'Generates real-world examples and applications of the topic',
        parameters: {
          'type': 'object',
          'properties': {
            'topic': {'type': 'string', 'description': 'Topic name'},
            'notes': {'type': 'string', 'description': 'Related study notes'},
            'count': {
              'type': 'number',
              'description': 'Number of examples to generate',
            },
          },
          'required': ['topic'],
        },
      ),
      ToolDefinition(
        tool: AgentTool.testGenerator,
        name: 'generate_test_questions',
        description:
            'Generates test questions (multiple choice or long answer) for a topic',
        parameters: {
          'type': 'object',
          'properties': {
            'topic': {'type': 'string', 'description': 'Topic name'},
            'notes': {'type': 'string', 'description': 'Study notes'},
            'questionType': {
              'type': 'string',
              'enum': ['multiple_choice', 'long_answer', 'both'],
              'description': 'Type of questions to generate',
            },
            'count': {'type': 'number', 'description': 'Number of questions'},
          },
          'required': ['topic', 'questionType'],
        },
      ),
      ToolDefinition(
        tool: AgentTool.testGrader,
        name: 'grade_test_answer',
        description: 'Grades a test answer and provides feedback',
        parameters: {
          'type': 'object',
          'properties': {
            'question': {'type': 'string', 'description': 'The test question'},
            'correctAnswer': {
              'type': 'string',
              'description': 'The correct answer',
            },
            'userAnswer': {
              'type': 'string',
              'description': "User's answer to grade",
            },
            'questionType': {
              'type': 'string',
              'enum': ['multiple_choice', 'long_answer'],
            },
          },
          'required': ['question', 'userAnswer', 'questionType'],
        },
      ),
      ToolDefinition(
        tool: AgentTool.urlExtractor,
        name: 'extract_from_url',
        description: 'Extracts and processes educational content from a URL',
        parameters: {
          'type': 'object',
          'properties': {
            'url': {
              'type': 'string',
              'description': 'URL to extract content from',
            },
          },
          'required': ['url'],
        },
      ),
      ToolDefinition(
        tool: AgentTool.pdfExtractor,
        name: 'extract_from_pdf',
        description:
            'Extracts and processes educational content from a PDF file',
        parameters: {
          'type': 'object',
          'properties': {
            'pdfPath': {'type': 'string', 'description': 'Path to PDF file'},
            'extractedText': {
              'type': 'string',
              'description': 'Text extracted from PDF (if already extracted)',
            },
          },
          'required': ['pdfPath'],
        },
      ),
      ToolDefinition(
        tool: AgentTool.textExtractor,
        name: 'extract_from_text',
        description: 'Extracts and processes educational content from raw text',
        parameters: {
          'type': 'object',
          'properties': {
            'text': {
              'type': 'string',
              'description': 'Text content to extract information from',
            },
          },
          'required': ['text'],
        },
      ),
    ];
  }

  /// Execute a specific agent tool
  Future<dynamic> executeTool(
    AgentTool tool,
    Map<String, dynamic> parameters,
  ) async {
    final dataExtractor = DataExtractionAgent(_model);

    switch (tool) {
      case AgentTool.topicNameGenerator:
        return await TopicNameAgent(_model).generateTopicName(parameters);
      case AgentTool.notesGenerator:
        return await NotesAgent(_model).generateNotes(parameters);
      case AgentTool.mindMapGenerator:
        return await MindMapAgent(
          _model,
          imagenService: _imagenService,
        ).generateMindMap(parameters);
      case AgentTool.brainDumpGenerator:
        return await BrainDumpAgent(_model).generateBrainDump(parameters);
      case AgentTool.flashcardsGenerator:
        return await FlashcardsAgent(_model).generateFlashcards(parameters);
      case AgentTool.realLifeExamples:
        return await ExamplesAgent(_model).generateExamples(parameters);
      case AgentTool.testGenerator:
        return await TestAgent(_model).generateTestQuestions(parameters);
      case AgentTool.testGrader:
        return await TestAgent(_model).gradeAnswer(parameters);
      case AgentTool.urlExtractor:
        return await dataExtractor.extractFromUrl(parameters['url'] as String);
      case AgentTool.pdfExtractor:
        return await dataExtractor.extractFromPdf(
          parameters['pdfPath'] as String,
        );
      case AgentTool.textExtractor:
        return await dataExtractor.extractFromText(
          parameters['text'] as String,
        );
      case AgentTool.webSearch:
        return await WebSearchAgent(
          _model,
          googleSearchApiKey: AIConfig.googleSearchApiKey,
          googleSearchEngineId: AIConfig.googleSearchEngineId,
        ).searchWeb(
          topic: parameters['topic'] as String,
          studyLevel: parameters['studyLevel'] as String,
          educationType: parameters['educationType'] as String?,
          maxResults: (parameters['maxResults'] as int?) ?? 5,
        );
    }
  }

  /// Generate a topic-specific hero image for the overview tab. Returns data URL or null.
  Future<String?> generateOverviewImage(
    String topic, {
    String? category,
  }) async {
    final imagen = _imagenService;
    if (imagen == null) return null;
    return imagen.generateTopicOverviewImage(topic: topic, category: category);
  }

  /// Generate a single image for a prompt (e.g. brain dump fact). Uses direct Imagen + REST fallback.
  /// Returns data URL or null. Used for on-demand brain dump images when opening existing topics.
  Future<String?> generateImageForPrompt(String prompt) async {
    if (prompt.isEmpty) return null;
    final imagen = _imagenService;
    if (imagen == null) return null;
    final result = await imagen.generateImageDirect(prompt: prompt);
    return result['imageUrl'] as String?;
  }

  /// Generate complete study content using multiple agents
  Future<StudyContent> generateCompleteStudyContent({
    required String topicInput,
    required String studyLevel,
    String? educationType,
    String? category,
    bool includeNotes = true,
    bool includeMindMap = true,
    bool includeFlashcards = true,
    bool includeExamples = true,
    bool includeTests =
        false, // Tests are generated separately after user configuration
    String questionType = 'both',
    int questionCount = 5,
  }) async {
    // Combine education context
    final educationContext = _buildEducationContext(
      studyLevel,
      educationType,
      category,
    );

    // Step 1: Generate topic name
    final topicNameResult = await executeTool(AgentTool.topicNameGenerator, {
      'subject': topicInput,
      'context': 'Study material',
      'educationType': educationContext,
    });
    final topicName = topicNameResult['topicName'] as String? ?? topicInput;

    String? notes;
    Map<String, dynamic>? mindMap;
    List<BrainDumpFact>? brainDump;
    List<Flashcard>? flashcards;
    List<String>? examples;
    List<TestQuestion>? testQuestions;

    // Step 2: Generate notes (with web search for enhanced accuracy)
    if (includeNotes) {
      // Get web search results first (prioritizes SaveMyExams for UK curriculum)
      String? webSearchSummary;
      try {
        final webSearchResult = await _webSearchAgent.searchWeb(
          topic: topicName,
          studyLevel: studyLevel,
          educationType: educationContext,
          maxResults: 5,
        );
        webSearchSummary = webSearchResult['summary'] as String?;
      } catch (e) {
        // Continue without web search if it fails
      }

      final notesResult = await executeTool(AgentTool.notesGenerator, {
        'topic': topicName,
        'studyLevel': studyLevel,
        'educationType': educationContext,
        if (webSearchSummary != null) 'webSearchResults': webSearchSummary,
      });
      notes = notesResult['notes'] as String?;
    }

    // Step 3: Generate mind map (requires notes)
    if (includeMindMap && notes != null) {
      try {
        final mindMapResult = await executeTool(AgentTool.mindMapGenerator, {
          'topic': topicName,
          'notes': notes,
          'studyLevel': studyLevel,
          'educationType': educationContext,
        });
        mindMap = mindMapResult['mindMap'] as Map<String, dynamic>?;
      } catch (e) {
        // Continue without mind map if generation fails
      }
    }

    // Step 3b: Generate brain dump — top 10 key facts with image prompts
    if (notes != null) {
      try {
        final brainDumpResult =
            await executeTool(AgentTool.brainDumpGenerator, {
              'topic': topicName,
              'notes': notes,
              'studyLevel': studyLevel,
              'educationType': educationContext,
            });
        final list = brainDumpResult['brainDump'] as List?;
        if (list != null && list.isNotEmpty) {
          brainDump = list
              .map((e) => BrainDumpFact.fromJson(e as Map<String, dynamic>))
              .toList();
          // Generate images for each brain dump fact so "Visual to cement concept" shows an image.
          // Use direct Imagen (no Gemini step) + REST fallback so images work when Firebase Imagen isn't enabled.
          if (brainDump.isNotEmpty && _imagenService != null) {
            final updated = <BrainDumpFact>[];
            for (final f in brainDump) {
              final prompt = f.imagePrompt.isNotEmpty
                  ? f.imagePrompt
                  : 'Educational illustration for: ${f.fact}';
              final result = await _imagenService.generateImageDirect(
                prompt: prompt,
              );
              final imageUrl =
                  (result['imageUrl'] as String?)?.isNotEmpty == true
                  ? result['imageUrl'] as String
                  : null;
              updated.add(
                BrainDumpFact(
                  order: f.order,
                  fact: f.fact,
                  imagePrompt: f.imagePrompt,
                  imageUrl: imageUrl,
                ),
              );
            }
            brainDump = updated;
          }
        }
      } catch (e) {
        // Continue without brain dump if generation fails
      }
    }

    // Step 4: Generate flashcards
    if (includeFlashcards && notes != null) {
      final flashcardsResult =
          await executeTool(AgentTool.flashcardsGenerator, {
            'topic': topicName,
            'notes': notes,
            'studyLevel': studyLevel,
            'educationType': educationContext,
          });
      final flashcardsList = flashcardsResult['flashcards'] as List?;
      if (flashcardsList != null) {
        flashcards = flashcardsList
            .map((f) => Flashcard.fromJson(f as Map<String, dynamic>))
            .toList();
      }
    }

    // Step 5: Generate real-life examples
    if (includeExamples) {
      final examplesResult = await executeTool(AgentTool.realLifeExamples, {
        'topic': topicName,
        'notes': notes ?? '',
        'count': AIConfig.defaultExampleCount,
        'educationType': educationContext,
      });
      examples = (examplesResult['examples'] as List?)?.cast<String>();
    }

    // Step 6: Generate test questions
    if (includeTests) {
      final testResult = await executeTool(AgentTool.testGenerator, {
        'topic': topicName,
        'notes': notes ?? '',
        'questionType': questionType,
        'count': questionCount,
        'studyLevel': studyLevel,
        'educationType': educationContext,
      });
      testQuestions = (testResult['questions'] as List?)
          ?.map((q) => TestQuestion.fromJson(q as Map<String, dynamic>))
          .toList();
    }

    return StudyContent(
      topicName: topicName,
      notes: notes,
      mindMap: mindMap,
      brainDump: brainDump,
      flashcards: flashcards,
      realLifeExamples: examples,
      testQuestions: testQuestions,
      studyLevel: studyLevel,
    );
  }

  /// Build education context string from study level, education type, and category
  String _buildEducationContext(
    String studyLevel,
    String? educationType,
    String? category,
  ) {
    final parts = <String>[];

    // Add education level (e.g., elementary, middle school, high school, college, graduate)
    if (educationType != null && educationType.isNotEmpty) {
      parts.add(educationType);
    }

    // Add category/subject area (e.g., Programming, Math, Science)
    if (category != null && category.isNotEmpty) {
      parts.add(category);
    }

    // Add study level (e.g., beginner, intermediate, advanced)
    parts.add(studyLevel);

    return parts.join(' - ');
  }
}
