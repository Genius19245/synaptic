import 'dart:convert';

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../models/saved_topic.dart';
import '../models/study_content.dart';
import '../services/achievement_service.dart';
import '../services/topic_repository.dart';
import '../theme/synaptiq_theme.dart';
import '../widgets/achievement_card.dart';
import '../widgets/progress_graphs.dart';
import '../widgets/topic/notes_section_card.dart';
import '../widgets/topic/enhanced_notes_display.dart';
import '../widgets/topic/overview_card.dart';
import '../core/constants/feature_flags.dart';
import '../widgets/notify_parent_email_dialog.dart';
import '../widgets/topic/flashcards_display.dart';
import '../widgets/topic/brain_dump_display.dart';
import '../widgets/topic/painter_mind_map.dart';
import '../services/ai/ai_services.dart';
import '../widgets/test/test_question_widget.dart';
import '../services/progress_storage.dart';

/// Homescreen for a topic. Overview / Brain Dump / Flashcards / Notes / Example / Test / My Progress.
/// Now integrated with Agentic AI agents for dynamic content generation.
class TopicHomeScreen extends StatefulWidget {
  const TopicHomeScreen({
    super.key,
    required this.topic,
    this.category = '',
    this.topicId,
    this.initialTabIndex = 0,
    this.initialContent,
  });

  /// Display name of the topic (e.g. "Polymorphism").
  final String topic;
  /// Category or level (e.g. "Programming"); may be empty.
  final String category;
  /// If null, a new topic is saved on first load. If set, we're opening a saved topic.
  final String? topicId;
  /// Tab to show first (0=Overview, 6=My Progress). Used when opening from menu (e.g. Flashcards=2, Test=5).
  final int initialTabIndex;
  /// Pre-generated content from BuildingUnderstandingScreen. If provided, skips generation.
  final StudyContent? initialContent;

  @override
  State<TopicHomeScreen> createState() => _TopicHomeScreenState();
}

class _TopicHomeScreenState extends State<TopicHomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  AgenticAIOrchestrator? _aiOrchestrator;
  
  // AI-generated content
  StudyContent? _studyContent;
  bool _isLoadingContent = false;
  bool _isGeneratingOverviewImage = false;
  String? _contentError;
  
  // Test state
  bool _testSubmitted = false;
  Map<String, String> _testAnswers = {}; // questionId -> answer
  int? _currentTestScore;
  int? _averageTestScore;
  List<Map<String, dynamic>> _testScoresHistory = [];
  
  // Test configuration
  int _testQuestionCount = 5;
  String _testDifficulty = 'medium'; // easy, medium, hard
  String _testQuestionType = 'multiple_choice'; // multiple_choice, long_answer, both
  

  String _definitionContent = 'Loading definition...';
  String _howItWorksContent = 'Loading how it works...';
  String _realLifeExampleContent = 'Loading real-life example...';

  /// Get preview text for overview cards (first 50 characters)
  String _getPreviewText(String content) {
    if (content.isEmpty || content == 'Loading...') {
      return 'Loading...';
    }
    // Remove markdown formatting and get first 50 characters
    final cleanText = content
        .replaceAll(RegExp(r'#+\s*'), '') // Remove markdown headers
        .replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1') // Remove bold
        .replaceAll(RegExp(r'\*([^*]+)\*'), r'$1') // Remove italic
        .trim();
    
    if (cleanText.length <= 50) {
      return cleanText;
    }
    // Find the last space before 50 chars to avoid cutting words
    final preview = cleanText.substring(0, 50);
    final lastSpace = preview.lastIndexOf(' ');
    if (lastSpace > 20) {
      return '${cleanText.substring(0, lastSpace)}...';
    }
    return '$preview...';
  }

  /// Formats AI-generated text into paragraphs and headings instead of a single dump.
  Widget _buildFormattedGeneratedText(String content) {
    if (content.trim().isEmpty) {
      return Text(
        'No content available.',
        style: SynaptiqTheme.bodyStyle.copyWith(color: SynaptiqTheme.textMuted),
      );
    }
    final blocks = content.split(RegExp(r'\n\n+'));
    final children = <Widget>[];
    for (final block in blocks) {
      final trimmed = block.trim();
      if (trimmed.isEmpty) continue;
      // Heading: ## or ### at start of block
      final headingMatch = RegExp(r'^#{1,3}\s*(.+)$').firstMatch(trimmed);
      if (headingMatch != null) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 6),
            child: Text(
              headingMatch.group(1)!.trim(),
              style: SynaptiqTheme.titleStyle.copyWith(
                color: SynaptiqTheme.primary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
        continue;
      }
      // Subheading: bold line (e.g. **Something:**) or short line
      final boldMatch = RegExp(r'^\*\*(.+?)\*\*\s*:?\s*').firstMatch(trimmed);
      if (boldMatch != null && trimmed.length < 120) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Text(
              boldMatch.group(1)!.trim(),
              style: SynaptiqTheme.bodyStyle.copyWith(
                color: SynaptiqTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
        final rest = trimmed.substring(boldMatch.end).trim();
        if (rest.isNotEmpty) {
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                rest,
                style: SynaptiqTheme.bodyStyle.copyWith(
                  color: SynaptiqTheme.textPrimary,
                  fontSize: 14,
                  height: 1.55,
                ),
              ),
            ),
          );
        }
        continue;
      }
      // Normal paragraph
      final cleanParagraph = trimmed
          .replaceAll(RegExp(r'\*\*(.+?)\*\*'), r'$1')
          .replaceAll(RegExp(r'\*(.+?)\*'), r'$1');
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            cleanParagraph,
            style: SynaptiqTheme.bodyStyle.copyWith(
              color: SynaptiqTheme.textPrimary,
              fontSize: 14,
              height: 1.55,
            ),
          ),
        ),
      );
    }
    if (children.isEmpty) {
      return Text(
        content,
        style: SynaptiqTheme.bodyStyle.copyWith(
          color: SynaptiqTheme.textPrimary,
          fontSize: 14,
          height: 1.55,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }

  /// Opens a dialog showing full content for a card (Definition, How it Works, or Real-Life Example).
  /// Generated text is formatted with paragraphs and headings, not dumped as one block.
  void _showReadMorePopup(BuildContext context, String title, String content) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          decoration: BoxDecoration(
            color: SynaptiqTheme.surfaceDark,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: SynaptiqTheme.borderGlow.withValues(alpha: 0.5),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: SynaptiqTheme.primary.withValues(alpha: 0.1),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400, maxHeight: 420),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                    Expanded(
                      child: Text(
                        title,
                        style: SynaptiqTheme.headlineStyle.copyWith(
                          color: SynaptiqTheme.primary,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: SynaptiqTheme.textMuted),
                      onPressed: () => Navigator.of(context).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: SingleChildScrollView(
                      child: _buildFormattedGeneratedText(content),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(foregroundColor: SynaptiqTheme.primary),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Shows a bottom sheet with options: Create achievement image, and (if enabled) Notify parent via email.
  void _showShareOptions() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: SynaptiqTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Share achievement',
                style: SynaptiqTheme.headlineStyle.copyWith(
                  color: SynaptiqTheme.textPrimary,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Create a shareable achievement or notify a parent.',
                style: SynaptiqTheme.bodyStyle.copyWith(
                  color: SynaptiqTheme.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 20),
              ListTile(
                leading: Icon(Icons.emoji_events_rounded, color: SynaptiqTheme.primary, size: 28),
                title: Text('Create achievement image', style: SynaptiqTheme.titleStyle.copyWith(color: SynaptiqTheme.textPrimary)),
                subtitle: Text('Share to social media', style: SynaptiqTheme.labelStyle.copyWith(color: SynaptiqTheme.textSecondary)),
                onTap: () {
                  Navigator.pop(context);
                  _createAndShareAchievement();
                },
              ),
              if (FeatureFlags.showNotifyParentOption)
                ListTile(
                  leading: Icon(Icons.email_rounded, color: SynaptiqTheme.primary, size: 28),
                  title: Text('Notify parent via email', style: SynaptiqTheme.titleStyle.copyWith(color: SynaptiqTheme.textPrimary)),
                  subtitle: Text('Uses your saved parent email for daily updates', style: SynaptiqTheme.labelStyle.copyWith(color: SynaptiqTheme.textSecondary)),
                  onTap: () {
                    Navigator.pop(context);
                    _showNotifyParentDialog();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Fetches achievement message, shows achievement card in a dialog, and lets user share to social (image + text).
  Future<void> _createAndShareAchievement() async {
    final message = await AchievementService.getAchievementMessage(
      topic: widget.topic,
      category: widget.category,
    );
    if (!mounted) return;
    final dateLabel = _formatDate(DateTime.now());
    final cardKey = GlobalKey();

    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RepaintBoundary(
                key: cardKey,
                child: AchievementCard(
                  topic: widget.topic,
                  achievementMessage: message,
                  category: widget.category.isNotEmpty ? widget.category : null,
                  dateLabel: dateLabel,
                  showRepaintBoundary: false,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () async {
                      final bytes = await captureWidgetToPng(cardKey);
                      final text = 'I just explored "${widget.topic}" on ${SynaptiqTheme.appName}. Where concepts connect.';
                      if (bytes != null && !kIsWeb) {
                        final file = XFile.fromData(bytes, name: 'synaptiq-achievement.png', mimeType: 'image/png');
                        await Share.shareXFiles([file], text: text);
                      } else {
                        await Share.share(text);
                      }
                      if (context.mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.share, size: 20),
                    label: const Text('Share to social'),
                    style: FilledButton.styleFrom(backgroundColor: SynaptiqTheme.accent),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Returns a short date string (e.g. "Jan 15, 2025") for display.
  String _formatDate(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  /// Opens the notify-parent email dialog (email field, save for daily use, Send).
  void _showNotifyParentDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => NotifyParentEmailDialog(
        topic: widget.topic,
        category: widget.category,
        onDismiss: () => Navigator.pop(dialogContext),
      ),
    );
  }

  /// Initializes tab controller to match [initialTabIndex], adds listener, and saves topic if new.
  @override
  void initState() {
    super.initState();
    final initial = widget.initialTabIndex.clamp(0, 6);
    _tabController = TabController(length: 7, vsync: this, initialIndex: initial);
    _tabController.addListener(() => setState(() {}));

    // Initialize AI orchestrator (always needed for regeneration)
    _aiOrchestrator = AgenticAIOrchestrator(apiKey: AIConfig.apiKey);

    // Use initial content if provided; else try loading stored content for saved topic; else generate
    if (widget.initialContent != null) {
      _extractContentFromStudyContent(widget.initialContent!);
      setState(() {
        _studyContent = widget.initialContent;
      });
      _generateOverviewImageInBackground(widget.initialContent!);
      if (widget.topicId == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _saveTopic(widget.initialContent));
      }
    } else if (widget.topicId != null) {
      _loadStoredContent();
    } else {
      _generateContent();
    }
    _loadProgressData();
  }

  /// Load stored study content for this topic; if none, generate.
  Future<void> _loadStoredContent() async {
    if (widget.topicId == null) return;
    if (mounted) setState(() => _isLoadingContent = true);
    final content = await TopicRepository.getTopicContent(widget.topicId!);
    if (!mounted) return;
    if (content != null) {
      _extractContentFromStudyContent(content);
      setState(() {
        _studyContent = content;
        _isLoadingContent = false;
      });
      _generateOverviewImageInBackground(content);
    } else {
      _generateContent();
    }
  }

  /// Extract content for overview cards from StudyContent
  void _extractContentFromStudyContent(StudyContent content) {
    // Extract content for overview cards
    if (content.notes != null) {
      final notesText = content.notes!;
      // Split notes into sections (simplified - in production, parse better)
      final sections = notesText.split(RegExp(r'\n\n+'));
      _definitionContent = sections.isNotEmpty 
          ? sections[0] 
          : 'Definition: ${content.topicName} is a key concept in this field.';
      _howItWorksContent = sections.length > 1 
          ? sections[1] 
          : 'How it works: This concept operates through specific mechanisms and principles.';
    } else {
      _definitionContent = 'Definition: ${content.topicName} is a key concept in this field.';
      _howItWorksContent = 'How it works: This concept operates through specific mechanisms and principles.';
    }
    
    if (content.realLifeExamples != null && content.realLifeExamples!.isNotEmpty) {
      _realLifeExampleContent = content.realLifeExamples!.join('\n\n');
    } else {
      _realLifeExampleContent = 'Real-life example: This concept appears in everyday situations.';
    }
  }

  /// Load progress data (test scores and history) for this topic
  Future<void> _loadProgressData() async {
    if (widget.topicId == null) return;

    final latestScore = await ProgressStorage.getLatestTestScore(widget.topicId!);
    final averageScore = await ProgressStorage.getAverageTestScore(widget.topicId!);
    final history = await ProgressStorage.getTestScoresHistory(widget.topicId!);

    if (mounted) {
      setState(() {
        _currentTestScore = latestScore;
        _averageTestScore = averageScore;
        _testScoresHistory = history;
      });
    }
  }

  /// Generate all study content using agentic AI (for manual regeneration)
  Future<void> _generateContent() async {
    if (_isLoadingContent) return;
    
    // Ensure orchestrator is initialized
    _aiOrchestrator ??= AgenticAIOrchestrator(apiKey: AIConfig.apiKey);
    
    setState(() {
      _isLoadingContent = true;
      _contentError = null;
    });

    try {
      final studyLevel = widget.category.isNotEmpty 
          ? widget.category.toLowerCase() 
          : AIConfig.defaultStudyLevel;
      
      // Build education context from category
      final educationContext = widget.category.isNotEmpty 
          ? widget.category 
          : null;
      
      // Step 1: Generate topic name
      
      final topicNameResult = await _aiOrchestrator!.executeTool(
        AgentTool.topicNameGenerator,
        {
          'subject': widget.topic,
          'context': 'Study material',
          'educationType': educationContext ?? '',
        },
      );
      final topicName = topicNameResult['topicName'] as String? ?? widget.topic;
      
      // Step 2: Generate notes
      
      final notesResult = await _aiOrchestrator!.executeTool(
        AgentTool.notesGenerator,
        {
          'topic': topicName,
          'studyLevel': studyLevel,
          'educationType': educationContext ?? '',
        },
      );
      final notes = notesResult['notes'] as String?;

      // Step 2b: Generate brain dump (top 10 key facts with image prompts)
      List<BrainDumpFact>? brainDump;
      if (notes != null) {
        try {
          final brainDumpResult = await _aiOrchestrator!.executeTool(
            AgentTool.brainDumpGenerator,
            {
              'topic': topicName,
              'notes': notes,
              'studyLevel': studyLevel,
              'educationType': educationContext ?? '',
            },
          );
          final list = brainDumpResult['brainDump'] as List?;
          if (list != null && list.isNotEmpty) {
            brainDump = list
                .map((e) => BrainDumpFact.fromJson(e as Map<String, dynamic>))
                .toList();
          }
        } catch (_) {}
      }
      
      // Step 3: Generate flashcards
      List<Flashcard>? flashcards;
      if (notes != null) {
        final flashcardsResult = await _aiOrchestrator!.executeTool(
          AgentTool.flashcardsGenerator,
          {
            'notes': notes,
            'topic': topicName,
            'studyLevel': studyLevel,
            'educationType': educationContext ?? '',
          },
        );
        final flashcardsList = flashcardsResult['flashcards'] as List?;
        if (flashcardsList != null) {
          flashcards = flashcardsList
              .map((f) => Flashcard.fromJson(f as Map<String, dynamic>))
              .toList();
        }
      }
      
      // Step 4: Generate examples
      
      final examplesResult = await _aiOrchestrator!.executeTool(
        AgentTool.realLifeExamples,
          {
            'topic': topicName,
            'notes': notes ?? '',
            'count': AIConfig.defaultExampleCount,
            'educationType': educationContext ?? '',
          },
      );
      final examples = (examplesResult['examples'] as List?)?.cast<String>();
      
      // Step 5: Generate test questions (using default settings for initial generation)
      
      final testResult = await _aiOrchestrator!.executeTool(
        AgentTool.testGenerator,
          {
            'topic': topicName,
            'notes': notes ?? '',
            'questionType': 'both',
            'count': AIConfig.defaultTestQuestionCount,
            'studyLevel': studyLevel,
            'educationType': educationContext ?? '',
          },
      );
      final testQuestions = (testResult['questions'] as List?)
          ?.map((q) => TestQuestion.fromJson(q as Map<String, dynamic>))
          .toList();
      
      // Step 6: Finalizing
      
      final content = StudyContent(
        topicName: topicName,
        notes: notes,
        mindMap: null,
        brainDump: brainDump,
        flashcards: flashcards,
        realLifeExamples: examples,
        testQuestions: testQuestions,
        studyLevel: studyLevel,
      );

      if (!mounted) return;
      setState(() {
        _studyContent = content;
        _isLoadingContent = false;
      });

      _extractContentFromStudyContent(content);
      _generateOverviewImageInBackground(content);

      // Persist topic and full generated content (notes, flashcards, etc.)
      if (widget.topicId == null) _saveTopic(content);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingContent = false;
          _contentError = 'Error generating content: $e';
          // Fallback content
          _definitionContent = 'Definition: ${widget.topic} is a key concept.';
          _howItWorksContent = 'How it works: This concept operates through specific mechanisms.';
          _realLifeExampleContent = 'Real-life example: This concept appears in everyday situations.';
        });
      }
    }
  }

  /// Generates a topic-specific overview image using AI (Gemini prompt + Imagen) and updates UI when ready.
  Future<void> _generateOverviewImageInBackground(StudyContent content) async {
    if (_aiOrchestrator == null) return;
    if (!mounted) return;
    setState(() => _isGeneratingOverviewImage = true);
    try {
      final url = await _aiOrchestrator!.generateOverviewImage(
        widget.topic,
        category: widget.category.isNotEmpty ? widget.category : null,
      );
      if (!mounted) return;
      setState(() {
        _isGeneratingOverviewImage = false;
        if (url != null) {
          _studyContent = StudyContent(
            topicName: content.topicName,
            notes: content.notes,
            mindMap: content.mindMap,
            brainDump: content.brainDump,
            flashcards: content.flashcards,
            realLifeExamples: content.realLifeExamples,
            testQuestions: content.testQuestions,
            studyLevel: content.studyLevel,
            overviewImageUrl: url,
          );
        }
      });
    } catch (_) {
      if (mounted) setState(() => _isGeneratingOverviewImage = false);
    }
  }

  /// Persists the current topic and optional AI-generated content (notes, flashcards, etc.).
  /// Only used when [widget.topicId] is null (new topic).
  Future<void> _saveTopic(StudyContent? content) async {
    if (widget.topicId != null) return;
    final safeTopic = widget.topic.replaceAll('/', '_');
    final id = '${safeTopic}_${DateTime.now().millisecondsSinceEpoch}';
    try {
      await TopicRepository.saveTopic(
        SavedTopic(
          id: id,
          topic: widget.topic,
          category: widget.category,
          createdAtMillis: DateTime.now().millisecondsSinceEpoch,
        ),
        content: content,
      );
    } catch (e, st) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('TopicHomeScreen _saveTopic failed: $e\n$st');
      }
    }
  }

  /// Disposes the tab controller.
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Builds the topic home scaffold: app bar, tab bar (Overview / Brain Dump / Flashcards / Notes / Example / Test / My Progress), and tab content.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SynaptiqTheme.backgroundDark,
      appBar: AppBar(
        backgroundColor: SynaptiqTheme.surfaceDark,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: SynaptiqTheme.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.topic,
              style: SynaptiqTheme.headlineStyle.copyWith(
                color: SynaptiqTheme.textPrimary,
                fontSize: 18,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (widget.category.isNotEmpty)
              Text(
                '${widget.category} Level',
                style: SynaptiqTheme.labelStyle.copyWith(
                  color: SynaptiqTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              _tabController.index == 2 ? Icons.check_rounded : Icons.share_rounded,
              color: SynaptiqTheme.textPrimary,
            ),
            onPressed: _tabController.index == 2 ? null : _showShareOptions,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: SynaptiqTheme.primary,
          unselectedLabelColor: SynaptiqTheme.textMuted,
          indicatorColor: SynaptiqTheme.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          isScrollable: true,
          tabs: const [
            Tab(text: 'Overview'),
            Tab(text: 'Brain Dump'),
            Tab(text: 'Flashcards'),
            Tab(text: 'Notes'),
            Tab(text: 'Example'),
            Tab(text: 'Test'),
            Tab(text: 'My Progress'),
          ],
        ),
      ),
      body: Stack(
        children: [
          TabBarView(
            controller: _tabController,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              _buildOverviewTab(),
              _buildBrainDumpTab(),
              _buildFlashcardsTab(),
              _buildNotesTab(),
              _buildExampleTab(),
              _buildTestTab(),
              _buildMyProgressTab(),
            ],
          ),
          // Loading overlay removed - loading happens in BuildingUnderstandingScreen
        ],
      ),
    );
  }

  /// Hero image for overview: topic-specific generated image or a cool topic-based placeholder.
  Widget _buildOverviewHero() {
    const height = 200.0;
    final url = _studyContent?.overviewImageUrl;

    if (url != null && url.isNotEmpty) {
      Widget image;
      if (url.startsWith('data:image')) {
        try {
          final base64 = url.contains(',') ? url.split(',').last : url;
          final bytes = base64Decode(base64);
          image = Image.memory(
            bytes,
            fit: BoxFit.cover,
            width: double.infinity,
            height: height,
          );
        } catch (_) {
          image = _buildOverviewPlaceholder(height);
        }
      } else {
        image = Image.network(
          url,
          fit: BoxFit.cover,
          width: double.infinity,
          height: height,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return _buildOverviewPlaceholder(height);
          },
          errorBuilder: (_, __, ___) => _buildOverviewPlaceholder(height),
        );
      }
      return SizedBox(
        width: double.infinity,
        height: height,
        child: image,
      );
    }

    return _buildOverviewPlaceholder(height);
  }

  /// Returns a topic-specific key idea for the Overview quote (instead of a single generic line).
  String _getKeyIdeaForTopic(String topic) {
    final lower = topic.toLowerCase();
    final ideas = <String, String>{
      'momentum': 'Mass in motion — the key to understanding movement and impact.',
      'force': 'The push or pull that shapes how things move and change.',
      'energy': 'The capacity for change — stored, transferred, and transformed.',
      'velocity': 'Speed with direction — where and how fast things go.',
      'acceleration': 'How quickly velocity changes — the heart of dynamics.',
      'gravity': 'The invisible force that shapes motion across the universe.',
      'friction': 'Resistance that transforms motion into heat and control.',
      'polymorphism': 'One interface, many implementations — flexibility in code.',
      'inheritance': 'Building on what exists — reuse and extend.',
      'photosynthesis': 'Light into life — how plants power the food chain.',
      'evolution': 'Change over time — adaptation and diversity of life.',
      'cells': 'The smallest units of life — structure and function.',
    };
    for (final entry in ideas.entries) {
      if (lower.contains(entry.key) || entry.key.contains(lower)) {
        return entry.value;
      }
    }
    // Generic but topic-specific fallback
    return 'Understanding $topic — one concept, many applications.';
  }

  /// Placeholder when no topic image or content: dark area, teal sparkle icon, topic name.
  /// Shown whenever there's nothing to display (no AI image yet, or image failed).
  Widget _buildOverviewPlaceholder(double height) {
    final topic = widget.topic;
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            SynaptiqTheme.surfaceDark,
            SynaptiqTheme.surfaceElevated.withValues(alpha: 0.9),
            SynaptiqTheme.backgroundDark.withValues(alpha: 0.95),
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Teal sparkle icon (like the three sparkling shapes in the design)
            Icon(
              Icons.auto_awesome,
              size: 48,
              color: SynaptiqTheme.primary.withValues(alpha: 0.9),
            ),
            const SizedBox(height: 12),
            if (_isGeneratingOverviewImage)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'AI generating image…',
                  style: TextStyle(
                    color: SynaptiqTheme.textSecondary.withValues(alpha: 0.9),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                topic,
                style: TextStyle(
                  color: SynaptiqTheme.textPrimary.withValues(alpha: 0.95),
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the Overview tab: quote, main illustration, and horizontal cards (Definition, How it Works, Real-Life Example) with Read More.
  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Key idea — topic-specific (not a single generic quote)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: Text(
              _getKeyIdeaForTopic(widget.topic),
              style: const TextStyle(
                color: SynaptiqTheme.primary,
                fontSize: 20,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
          // Topic-related image (generated in background when available)
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: _buildOverviewHero(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              widget.topic,
              style: TextStyle(
                color: SynaptiqTheme.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                OverviewCard(
                  title: 'Definition',
                  body: _getPreviewText(_definitionContent),
                  onReadMore: () => _showReadMorePopup(context, 'Definition', _definitionContent),
                ),
                const SizedBox(width: 12),
                OverviewCard(
                  title: 'How it Works',
                  body: _getPreviewText(_howItWorksContent),
                  onReadMore: () => _showReadMorePopup(context, 'How it Works', _howItWorksContent),
                ),
                const SizedBox(width: 12),
                OverviewCard(
                  title: 'Real-Life Example',
                  body: _getPreviewText(_realLifeExampleContent),
                  onReadMore: () => _showReadMorePopup(context, 'Real-Life Example', _realLifeExampleContent),
                ),
              ],
            ),
          ),
          // Spider diagram: topic in centre, straight legs to each key fact
          if (_studyContent?.mindMap != null) ...[
            const SizedBox(height: 24),
            Text(
              'Mind Map',
              style: TextStyle(
                color: SynaptiqTheme.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 380,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: PainterMindMap(
                  mindMapData: _studyContent!.mindMap!,
                  layoutInfo: (_studyContent!.mindMap is Map &&
                          (_studyContent!.mindMap as Map).containsKey('layout'))
                      ? (_studyContent!.mindMap!['layout'] as Map<String, dynamic>?)
                      : null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Builds the Brain Dump tab: top 10 key facts with image placeholders and animations.
  Widget _buildBrainDumpTab() {
    return _isLoadingContent
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircularProgressIndicator(color: SynaptiqTheme.primary),
                const SizedBox(height: 16),
                Text(
                  'Building brain dump...',
                  style: SynaptiqTheme.bodyStyle.copyWith(
                    color: SynaptiqTheme.textSecondary,
                  ),
                ),
              ],
            ),
          )
        : _studyContent?.brainDump != null &&
                _studyContent!.brainDump!.isNotEmpty
            ? _BrainDumpWithImageGeneration(
                facts: _studyContent!.brainDump!,
                topicName: widget.topic,
                orchestrator: _aiOrchestrator,
                onFactsUpdated: (updated) {
                  if (!mounted || _studyContent == null) return;
                  setState(() {
                    _studyContent = StudyContent(
                      topicName: _studyContent!.topicName,
                      notes: _studyContent!.notes,
                      mindMap: _studyContent!.mindMap,
                      brainDump: updated,
                      flashcards: _studyContent!.flashcards,
                      realLifeExamples: _studyContent!.realLifeExamples,
                      testQuestions: _studyContent!.testQuestions,
                      studyLevel: _studyContent!.studyLevel,
                      overviewImageUrl: _studyContent!.overviewImageUrl,
                    );
                  });
                },
              )
            : Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.psychology_rounded,
                      size: 64,
                      color: SynaptiqTheme.textMuted,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No brain dump yet',
                      style: SynaptiqTheme.titleStyle.copyWith(
                        color: SynaptiqTheme.textPrimary,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Generate content to see top 10 key facts',
                      style: SynaptiqTheme.labelStyle.copyWith(
                        color: SynaptiqTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              );
  }

  /// Builds the Flashcards tab: displays interactive flashcards for studying.
  Widget _buildFlashcardsTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 8, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${widget.topic} Flashcards',
                style: const TextStyle(
                  color: SynaptiqTheme.primary,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_contentError != null || !_isLoadingContent)
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _generateContent,
                  tooltip: 'Regenerate flashcards',
                ),
            ],
          ),
        ),
        if (_contentError != null)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            decoration: BoxDecoration(
              color: SynaptiqTheme.error.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: SynaptiqTheme.error.withValues(alpha: 0.4)),
            ),
            child: Text(
              _contentError!,
              style: const TextStyle(
                color: SynaptiqTheme.error,
                fontSize: 12,
              ),
            ),
          ),
        Expanded(
          child: _isLoadingContent
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(SynaptiqTheme.primary),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Generating flashcards...',
                        style: TextStyle(color: SynaptiqTheme.textSecondary),
                      ),
                    ],
                  ),
                )
              : _studyContent?.flashcards != null &&
                      _studyContent!.flashcards!.isNotEmpty
                  ? FlashcardsDisplay(
                      flashcards: _studyContent!.flashcards!,
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.style_outlined,
                            size: 64,
                            color: SynaptiqTheme.textMuted,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No flashcards available',
                            style: TextStyle(
                              color: SynaptiqTheme.textSecondary,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Click refresh to generate flashcards',
                            style: TextStyle(
                              color: SynaptiqTheme.textMuted,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }


  /// Builds the Example tab: notes sections for "Where it's used" and "Try it yourself".
  Widget _buildExampleTab() {
    // Get real-life examples from AI-generated content
    List<String> exampleBullets = [
      'Real-world situations where ${widget.topic} applies.',
      'Examples from everyday life, work, or other subjects.',
    ];
    
    if (_studyContent?.realLifeExamples != null && 
        _studyContent!.realLifeExamples!.isNotEmpty) {
      exampleBullets = _studyContent!.realLifeExamples!;
    } else if (_isLoadingContent) {
      exampleBullets = ['Loading examples from AI...'];
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_contentError != null)
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: SynaptiqTheme.error.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: SynaptiqTheme.error.withValues(alpha: 0.4)),
              ),
              child: Text(
                _contentError!,
                style: const TextStyle(
                  color: SynaptiqTheme.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          NotesSectionCard(
            title: '${widget.topic} Examples',
            sections: [
              NotesSection(
                heading: 'Where it\'s used',
                icon: Icons.public,
                bullets: exampleBullets,
              ),
              NotesSection(
                heading: 'Try it yourself',
                icon: Icons.lightbulb_outline,
                bullets: [
                  'Apply the concept in a situation you know.',
                  'Spot ${widget.topic} in the world around you.',
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Builds the Test tab: AI-generated test questions with ability to take and grade tests.
  Widget _buildTestTab() {
    final questions = _studyContent?.testQuestions ?? [];
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Test Configuration Panel — high-contrast so options stand out
          Container(
            decoration: BoxDecoration(
              color: SynaptiqTheme.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: SynaptiqTheme.borderGlow.withValues(alpha: 0.6),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: SynaptiqTheme.primary.withValues(alpha: 0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: SynaptiqTheme.primary.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.settings_rounded, color: SynaptiqTheme.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Test Configuration',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: SynaptiqTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Question Count
                  Text(
                    'Number of Questions: $_testQuestionCount',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: SynaptiqTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Theme(
                    data: Theme.of(context).copyWith(
                      sliderTheme: SliderThemeData(
                        activeTrackColor: SynaptiqTheme.primary,
                        inactiveTrackColor: SynaptiqTheme.surfaceDark,
                        thumbColor: SynaptiqTheme.primary,
                        overlayColor: SynaptiqTheme.primary.withValues(alpha: 0.2),
                        trackHeight: 6,
                      ),
                    ),
                    child: Slider(
                      value: _testQuestionCount.toDouble(),
                      min: 3,
                      max: 20,
                      divisions: 17,
                      label: '$_testQuestionCount questions',
                      onChanged: _testSubmitted
                          ? null
                          : (value) {
                              setState(() {
                                _testQuestionCount = value.toInt();
                              });
                            },
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Difficulty
                  Text(
                    'Difficulty Level',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: SynaptiqTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTestOptionChip(
                          label: 'Easy',
                          selected: _testDifficulty == 'easy',
                          onSelected: _testSubmitted ? null : () => setState(() => _testDifficulty = 'easy'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildTestOptionChip(
                          label: 'Medium',
                          selected: _testDifficulty == 'medium',
                          onSelected: _testSubmitted ? null : () => setState(() => _testDifficulty = 'medium'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildTestOptionChip(
                          label: 'Hard',
                          selected: _testDifficulty == 'hard',
                          onSelected: _testSubmitted ? null : () => setState(() => _testDifficulty = 'hard'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // Question Type
                  Text(
                    'Question Type',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: SynaptiqTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTestOptionChip(
                          label: 'Multiple Choice',
                          selected: _testQuestionType == 'multiple_choice',
                          onSelected: _testSubmitted ? null : () => setState(() => _testQuestionType = 'multiple_choice'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildTestOptionChip(
                          label: 'Long Answer',
                          selected: _testQuestionType == 'long_answer',
                          onSelected: _testSubmitted ? null : () => setState(() => _testQuestionType = 'long_answer'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _buildTestOptionChip(
                          label: 'Both',
                          selected: _testQuestionType == 'both',
                          onSelected: _testSubmitted ? null : () => setState(() => _testQuestionType = 'both'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Generate Test Button
                  if (!_testSubmitted && questions.isEmpty)
                    FilledButton.icon(
                      onPressed: _isLoadingContent ? null : _generateTest,
                      icon: const Icon(Icons.quiz, size: 20),
                      label: const Text('Generate Test'),
                      style: FilledButton.styleFrom(
                        backgroundColor: SynaptiqTheme.primary,
                        foregroundColor: SynaptiqTheme.backgroundDark,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          if (questions.isEmpty && !_isLoadingContent)
            NotesSectionCard(
              title: '${widget.topic} Test',
              sections: [
                NotesSection(
                  heading: 'How it works',
                  icon: Icons.quiz,
                  bullets: [
                    'Configure your test settings above.',
                    'Choose the number of questions, difficulty, and question type.',
                    'Click "Generate Test" to create your quiz.',
                    'Your answers will be automatically graded with explanations.',
                  ],
                ),
              ],
            )
          else if (questions.isEmpty && _isLoadingContent)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(SynaptiqTheme.primary),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Generating test questions...',
                      style: TextStyle(
                        color: SynaptiqTheme.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            // Test header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${widget.topic} Test',
                  style: const TextStyle(
                    color: SynaptiqTheme.primary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (_testSubmitted)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: SynaptiqTheme.success.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: SynaptiqTheme.success.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      'Score: ${_calculateTestScore()}%',
                      style: const TextStyle(
                        color: SynaptiqTheme.success,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Questions
            ...questions.asMap().entries.map((entry) {
              final question = entry.value;
              // Get user answer from state
              final userAnswer = _testAnswers[question.id] ?? question.userAnswer;
              final questionWithAnswer = TestQuestion(
                id: question.id,
                question: question.question,
                type: question.type,
                options: question.options,
                correctAnswer: question.correctAnswer,
                userAnswer: userAnswer,
                isCorrect: question.isCorrect,
                feedback: question.feedback,
                points: question.points,
              );
              
              return TestQuestionWidget(
                question: questionWithAnswer,
                questionNumber: entry.key + 1,
                onAnswerChanged: _onTestAnswerChanged,
                showResults: _testSubmitted,
              );
            }),
            
            const SizedBox(height: 24),
            
            // Action buttons
            if (!_testSubmitted)
              ElevatedButton.icon(
                onPressed: _markTest,
                icon: const Icon(Icons.check_circle),
                label: const Text('Submit Test'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SynaptiqTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              )
            else ...[
              ElevatedButton.icon(
                onPressed: _resetTest,
                icon: const Icon(Icons.refresh),
                label: const Text('Retake Test'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SynaptiqTheme.surfaceElevated,
                  foregroundColor: SynaptiqTheme.textPrimary,
                  side: BorderSide(color: SynaptiqTheme.primary),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _isLoadingContent ? null : _generateTest,
                icon: const Icon(Icons.refresh),
                label: const Text('Generate New Test'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SynaptiqTheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: SynaptiqTheme.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  /// High-contrast option chip for Test Configuration (Difficulty & Question Type).
  Widget _buildTestOptionChip({
    required String label,
    required bool selected,
    VoidCallback? onSelected,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSelected,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? SynaptiqTheme.primary.withValues(alpha: 0.25)
                : SynaptiqTheme.surfaceDark,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? SynaptiqTheme.primary : SynaptiqTheme.borderSubtle,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Icon(Icons.check_rounded, size: 18, color: SynaptiqTheme.primary),
                ),
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? SynaptiqTheme.primary : SynaptiqTheme.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onTestAnswerChanged(String questionId, String answer) {
    setState(() {
      _testAnswers[questionId] = answer;
    });
  }

  /// Generate a new test with user's configuration
  Future<void> _generateTest() async {
    if (_isLoadingContent || _aiOrchestrator == null) return;
    
    setState(() {
      _isLoadingContent = true;
      _contentError = null;
      _testSubmitted = false;
      _testAnswers.clear();
    });

    try {
      // Get topic name and context
      final topicName = widget.topic;
      final studyLevel = _studyContent?.studyLevel ?? 'intermediate';
      final educationContext = widget.category.isNotEmpty 
          ? '${widget.category} - ${studyLevel}'
          : studyLevel;
      
      // Get notes if available
      final notes = _studyContent?.notes ?? '';

      // Generate test with user configuration
      final testResult = await _aiOrchestrator!.executeTool(
        AgentTool.testGenerator,
        {
          'topic': topicName,
          'notes': notes,
          'questionType': _testQuestionType,
          'count': _testQuestionCount,
          'difficulty': _testDifficulty,
          'studyLevel': studyLevel,
          'educationType': educationContext,
        },
      );

      final testQuestions = (testResult['questions'] as List?)
          ?.map((q) => TestQuestion.fromJson(q as Map<String, dynamic>))
          .toList();

      if (testQuestions != null && testQuestions.isNotEmpty) {
        setState(() {
          _studyContent = StudyContent(
            topicName: _studyContent?.topicName ?? topicName,
            notes: _studyContent?.notes,
            mindMap: _studyContent?.mindMap,
            brainDump: _studyContent?.brainDump,
            flashcards: _studyContent?.flashcards,
            realLifeExamples: _studyContent?.realLifeExamples,
            testQuestions: testQuestions,
            studyLevel: _studyContent?.studyLevel ?? studyLevel,
          );
          _isLoadingContent = false;
        });
      } else {
        setState(() {
          _contentError = 'Failed to generate test questions. Please try again.';
          _isLoadingContent = false;
        });
      }
    } catch (e) {
      setState(() {
        _contentError = 'Error generating test: $e';
        _isLoadingContent = false;
      });
    }
  }

  Future<void> _markTest() async {
    if (_studyContent?.testQuestions == null) return;
    
    setState(() {
      _testSubmitted = true;
    });

    // Grade each question using AI
    for (final question in _studyContent!.testQuestions!) {
      final userAnswer = _testAnswers[question.id] ?? '';
      if (userAnswer.isEmpty) continue;

      try {
        final gradingResult = await _aiOrchestrator!.executeTool(
          AgentTool.testGrader,
          {
            'question': question.question,
            'correctAnswer': question.correctAnswer ?? '',
            'userAnswer': userAnswer,
            'questionType': question.type == QuestionType.multipleChoice
                ? 'multiple_choice'
                : 'long_answer',
            'options': question.options,
          },
        );

        // For multiple choice, isCorrect must be determined by exact comparison, not AI (avoid "Correct!" when wrong)
        final bool isCorrect = question.type == QuestionType.multipleChoice
            ? (userAnswer.trim().toUpperCase() == (question.correctAnswer ?? '').trim().toUpperCase())
            : (gradingResult['isCorrect'] as bool? ?? false);

        // Update question with grading results
        final updatedQuestion = TestQuestion(
          id: question.id,
          question: question.question,
          type: question.type,
          options: question.options,
          correctAnswer: question.correctAnswer,
          userAnswer: userAnswer,
          isCorrect: isCorrect,
          feedback: gradingResult['feedback'] as String?,
          points: question.points,
        );

        // Update in study content
        final updatedQuestions = _studyContent!.testQuestions!
            .map((q) => q.id == question.id ? updatedQuestion : q)
            .toList();

        setState(() {
          _studyContent = StudyContent(
            topicName: _studyContent!.topicName,
            notes: _studyContent!.notes,
            mindMap: _studyContent!.mindMap,
            brainDump: _studyContent!.brainDump,
            flashcards: _studyContent!.flashcards,
            realLifeExamples: _studyContent!.realLifeExamples,
            testQuestions: updatedQuestions,
            studyLevel: _studyContent!.studyLevel,
          );
        });
      } catch (e) {
        // Handle error - mark as incorrect
        final updatedQuestion = TestQuestion(
          id: question.id,
          question: question.question,
          type: question.type,
          options: question.options,
          correctAnswer: question.correctAnswer,
          userAnswer: userAnswer,
          isCorrect: false,
          feedback: 'Error grading: $e',
          points: question.points,
        );

        final updatedQuestions = _studyContent!.testQuestions!
            .map((q) => q.id == question.id ? updatedQuestion : q)
            .toList();

        setState(() {
          _studyContent = StudyContent(
            topicName: _studyContent!.topicName,
            notes: _studyContent!.notes,
            mindMap: _studyContent!.mindMap,
            brainDump: _studyContent!.brainDump,
            flashcards: _studyContent!.flashcards,
            realLifeExamples: _studyContent!.realLifeExamples,
            testQuestions: updatedQuestions,
            studyLevel: _studyContent!.studyLevel,
          );
        });
      }
    }
    
    // Save test score to progress storage
    final score = _calculateTestScore();
    if (widget.topicId != null) {
      await ProgressStorage.saveTestScore(
        widget.topicId!,
        score,
        DateTime.now(),
      );
      
      // Reload progress data
      await _loadProgressData();
    } else {
      // If no topicId, create one and save
      final topicId = DateTime.now().millisecondsSinceEpoch.toString();
      await ProgressStorage.saveTestScore(
        topicId,
        score,
        DateTime.now(),
      );
    }
    
    if (mounted) {
      setState(() {
        _currentTestScore = score;
      });
    }
  }

  void _resetTest() {
    setState(() {
      _testSubmitted = false;
      _testAnswers.clear();
      // Reset user answers in questions
      if (_studyContent?.testQuestions != null) {
        final resetQuestions = _studyContent!.testQuestions!
            .map((q) => TestQuestion(
                  id: q.id,
                  question: q.question,
                  type: q.type,
                  options: q.options,
                  correctAnswer: q.correctAnswer,
                  userAnswer: null,
                  isCorrect: null,
                  feedback: null,
                  points: q.points,
                ))
            .toList();
        _studyContent = StudyContent(
          topicName: _studyContent!.topicName,
          notes: _studyContent!.notes,
          mindMap: _studyContent!.mindMap,
          brainDump: _studyContent!.brainDump,
          flashcards: _studyContent!.flashcards,
          realLifeExamples: _studyContent!.realLifeExamples,
          testQuestions: resetQuestions,
          studyLevel: _studyContent!.studyLevel,
        );
      }
    });
  }

  int _calculateTestScore() {
    if (_studyContent?.testQuestions == null || _studyContent!.testQuestions!.isEmpty) {
      return 0;
    }
    
    int totalPoints = 0;
    int earnedPoints = 0;
    
    for (final question in _studyContent!.testQuestions!) {
      totalPoints += question.points ?? 10;
      if (question.isCorrect == true) {
        earnedPoints += question.points ?? 10;
      }
    }
    
    if (totalPoints == 0) return 0;
    return ((earnedPoints / totalPoints) * 100).round();
  }

  /// Builds the My Progress tab: ProgressInsightsSection with saved test scores and real charts.
  Widget _buildMyProgressTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: ProgressInsightsSection(
        topicName: widget.topic,
        subtitle: _currentTestScore != null
            ? 'Your latest test score: $_currentTestScore%'
            : (_testScoresHistory.isEmpty
                ? 'Complete a test to see your progress here.'
                : 'Your progress and test scores for this topic.'),
        isDark: false,
        currentScore: _currentTestScore,
        averageScore: _averageTestScore,
        testScoresHistory: _testScoresHistory,
      ),
    );
  }

  /// Builds the Notes tab per Flutter UI Format Spec: header, pill search bar, scrollable textbook-style content.
  Widget _buildNotesTab() {
    final topic = widget.topic;
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Page Header: left-aligned title + subtitle (spec)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$topic Notes',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w600,
                          color: SynaptiqTheme.accentCyan,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Study notes on $topic concepts and principles.',
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.35,
                          color: SynaptiqTheme.textSecondary,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                // Search bar: pill-style, cyan border on focus (spec)
                SizedBox(
                  width: 200,
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search notes...',
                      hintStyle: TextStyle(color: SynaptiqTheme.textMuted, fontSize: 14),
                      prefixIcon: Icon(Icons.search, color: SynaptiqTheme.textMuted, size: 22),
                      filled: true,
                      fillColor: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.5),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide(color: SynaptiqTheme.borderSubtle),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide(color: SynaptiqTheme.borderSubtle),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide(color: SynaptiqTheme.accentCyan, width: 1.5),
                      ),
                    ),
                    style: TextStyle(color: SynaptiqTheme.textPrimary, fontSize: 14),
                  ),
                ),
                const SizedBox(width: 8),
                if (_contentError != null || !_isLoadingContent)
                  IconButton(
                    icon: Icon(Icons.refresh_rounded, color: SynaptiqTheme.textSecondary),
                    onPressed: _generateContent,
                    tooltip: 'Regenerate content',
                  ),
              ],
            ),
            const SizedBox(height: 32),
          if (_contentError != null)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: SynaptiqTheme.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SynaptiqTheme.error.withValues(alpha: 0.4)),
              ),
              child: Text(
                _contentError!,
                style: const TextStyle(
                  color: SynaptiqTheme.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          if (_studyContent?.notes != null && _studyContent!.notes!.isNotEmpty)
            EnhancedNotesDisplay(notes: _studyContent!.notes!),
          if (_studyContent?.notes == null || (_studyContent!.notes?.isEmpty ?? true))
            Center(
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: SynaptiqTheme.borderSubtle),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.note_outlined,
                      size: 48,
                      color: SynaptiqTheme.textMuted,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No notes available',
                      style: TextStyle(
                        color: SynaptiqTheme.textSecondary,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Click refresh to generate study notes',
                      style: TextStyle(
                        color: SynaptiqTheme.textMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    ),
    );
  }

}

/// Fills missing brain dump images on-demand when the tab is shown (e.g. for topics saved before images were generated).
class _BrainDumpWithImageGeneration extends StatefulWidget {
  const _BrainDumpWithImageGeneration({
    required this.facts,
    required this.topicName,
    required this.orchestrator,
    required this.onFactsUpdated,
  });

  final List<BrainDumpFact> facts;
  final String topicName;
  final AgenticAIOrchestrator? orchestrator;
  final void Function(List<BrainDumpFact> updated) onFactsUpdated;

  @override
  State<_BrainDumpWithImageGeneration> createState() => _BrainDumpWithImageGenerationState();
}

class _BrainDumpWithImageGenerationState extends State<_BrainDumpWithImageGeneration> {
  bool _fillStarted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fillMissingImages());
  }

  Future<void> _fillMissingImages() async {
    if (_fillStarted || widget.orchestrator == null) return;
    final facts = widget.facts;
    final needsImage = facts.asMap().entries.where((e) {
      final f = e.value;
      return (f.imageUrl == null || f.imageUrl!.isEmpty) && f.imagePrompt.isNotEmpty;
    }).toList();
    if (needsImage.isEmpty) return;
    _fillStarted = true;

    List<BrainDumpFact> updated = facts.map((f) => f).toList();
    for (final entry in needsImage) {
      final idx = entry.key;
      final prompt = entry.value.imagePrompt;
      final url = await widget.orchestrator!.generateImageForPrompt(prompt);
      if (!mounted) return;
      if (url != null && url.isNotEmpty) {
        updated = List.from(updated);
        updated[idx] = BrainDumpFact(
          order: updated[idx].order,
          fact: updated[idx].fact,
          imagePrompt: updated[idx].imagePrompt,
          imageUrl: url,
        );
        widget.onFactsUpdated(updated);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BrainDumpDisplay(
      facts: widget.facts,
      topicName: widget.topicName,
    );
  }
}

