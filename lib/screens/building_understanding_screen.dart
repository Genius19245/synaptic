import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/synaptiq_theme.dart';
import '../widgets/building_understanding/crescent_loader.dart';
import '../widgets/water/water_painters.dart';
import '../services/services.dart';
import '../core/core.dart';
import 'topic_home_screen.dart';

/// Progress screen shown after user taps "Generate Understanding".
/// Steps: Analyzing resources → Identifying key concepts → Creating explanations.
/// Water fill and liquid glass overlay are driven by processing progress (0.0 → 1.0).
/// When Gemini is integrated: pass [progressStream] to receive real processing progress;
/// otherwise progress is derived from [stepDurationsMs] per step.
class BuildingUnderstandingScreen extends StatefulWidget {
  const BuildingUnderstandingScreen({
    super.key,
    required this.topic,
    this.category = '',
    required this.resources,
    /// When Gemini is integrated, pass durations per step (e.g. from API progress).
    /// If null, uses default 800ms per step.
    List<int>? stepDurationsMs,
    /// When Gemini is integrated, pass a stream of progress 0.0..1.0 from the API.
    /// Water fill and glass overlay will follow this; steps and navigation are derived from it.
    this.progressStream,
  }) : stepDurationsMs = stepDurationsMs ?? const [800, 800, 800];

  final String topic;
  final String category;
  final List<ScannedResource> resources;
  final List<int> stepDurationsMs;
  final Stream<double>? progressStream;

  @override
  State<BuildingUnderstandingScreen> createState() => _BuildingUnderstandingScreenState();
}

class _BuildingUnderstandingScreenState extends State<BuildingUnderstandingScreen>
    with TickerProviderStateMixin {
  static const int _stepCount = AppConfig.buildingUnderstandingStepCount;
  int _completedSteps = 0;
  late AnimationController _fillController;
  late AnimationController _swayController;
  StreamSubscription<double>? _progressSubscription;
  
  // AI generation state
  late AgenticAIOrchestrator _aiOrchestrator;
  String _currentLoadingStep = 'Initializing AI agents...';
  double _loadingProgress = 0.0;
  StudyContent? _generatedContent;
  String? _contentError;

  static const List<String> _stepLabels = [
    'Generating topic name',
    'Creating study notes',
    'Building brain dump (top 10 key facts)',
    'Creating flashcards',
    'Finding real-life examples',
    'Creating test questions',
  ];

  static const Duration _fillTransitionDuration = AppConfig.fillTransitionDuration;

  late AnimationController _dropsController;
  final List<WaterSplash> _splashes = [];
  final Set<double> _splashedSpawnTimes = {};
  Size _lastSize = Size.zero;
  void _onDropsTick() => _updateDropsAndSplashes();

  @override
  void initState() {
    super.initState();
    _fillController = AnimationController(
      vsync: this,
      duration: _fillTransitionDuration,
      lowerBound: 0,
      upperBound: 1,
    );
    _swayController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
      lowerBound: 0,
      upperBound: 1,
    )..repeat();
    _dropsController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
      lowerBound: 0,
      upperBound: 1,
    )..repeat();
    _dropsController.addListener(_onDropsTick);
    _fillController.addListener(_onDropsTick);
    _swayController.addListener(_onDropsTick);
    
    // Initialize AI orchestrator
    _aiOrchestrator = AgenticAIOrchestrator(apiKey: AIConfig.apiKey);
    
    // Start AI content generation
    _generateContent();
  }

  @override
  void dispose() {
    _progressSubscription?.cancel();
    _dropsController.removeListener(_onDropsTick);
    _fillController.removeListener(_onDropsTick);
    _swayController.removeListener(_onDropsTick);
    _dropsController.dispose();
    _swayController.dispose();
    _fillController.dispose();
    super.dispose();
  }

  void _updateDropsAndSplashes() {
    if (_lastSize.isEmpty) return;
    final time = _dropsController.value * 8;
    final progress = _fillController.value;
    final phase = _swayController.value * 2 * math.pi;
    final w = _lastSize.width;
    final h = _lastSize.height;
    const spawnInterval = 0.45;
    const fallG = 0.028;
    for (double spawnTime = spawnInterval; spawnTime <= time; spawnTime += spawnInterval) {
      if (_splashedSpawnTimes.contains(spawnTime)) continue;
      final xNorm = (spawnTime * 17.3).floor() % 100 / 100;
      final xPx = (xNorm * 0.8 + 0.1) * w;
      final dropY = fallG * (time - spawnTime) * (time - spawnTime) * h;
      final surfaceY = waterSurfaceY(xPx, _lastSize, progress, phase);
      if (dropY >= surfaceY - 15) {
        _splashedSpawnTimes.add(spawnTime);
        _splashes.add(WaterSplash(x: xPx, y: surfaceY, startTime: time));
      }
    }
    _splashes.removeWhere((s) => time - s.startTime > 0.7);
    _splashedSpawnTimes.removeWhere((t) => time - t > 6);
    if (mounted) setState(() {});
  }

  /// When Gemini is integrated: progress stream drives water fill, steps, and navigation.
  /// Currently unused but kept for future stream-based progress updates.
  // ignore: unused_element
  void _listenToProgressStream() {
    _progressSubscription = widget.progressStream!.listen((double value) {
      if (!mounted) return;
      final clamped = value.clamp(0.0, 1.0);
      _fillController.animateTo(
        clamped,
        duration: _fillTransitionDuration,
        curve: Curves.easeOut,
      );
      final step = (clamped * _stepCount).ceil().clamp(0, _stepCount);
      if (step != _completedSteps) {
        setState(() => _completedSteps = step);
      }
      if (clamped >= 1.0) {
        _navigateToTopicHome();
      }
    });
  }

  /// Generate all study content using agentic AI with progress tracking
  Future<void> _generateContent() async {
    try {
      final studyLevel = widget.category.isNotEmpty 
          ? widget.category.toLowerCase() 
          : 'intermediate';
      
      // Build education context from category
      final educationContext = widget.category.isNotEmpty 
          ? widget.category 
          : null;
      
      // Step 1: Generate topic name (5%)
      if (!mounted) return;
      setState(() {
        _currentLoadingStep = 'Generating topic name...';
        _loadingProgress = 0.05;
        _completedSteps = 0;
      });
      await _fillController.animateTo(0.05, duration: _fillTransitionDuration);
      
      final topicNameResult = await _aiOrchestrator.executeTool(
        AgentTool.topicNameGenerator,
        {
          'subject': widget.topic,
          'context': 'Study material',
          'educationType': educationContext ?? '',
        },
      );
      final topicName = topicNameResult['topicName'] as String? ?? widget.topic;
      
      // Step 2: Generate notes (25%)
      if (!mounted) return;
      setState(() {
        _currentLoadingStep = 'Creating study notes...';
        _loadingProgress = 0.25;
        _completedSteps = 1;
      });
      await _fillController.animateTo(0.25, duration: _fillTransitionDuration);
      
      final notesResult = await _aiOrchestrator.executeTool(
        AgentTool.notesGenerator,
        {
          'topic': topicName,
          'studyLevel': studyLevel,
          'educationType': educationContext ?? '',
        },
      );
      final notes = notesResult['notes'] as String?;
      
      // Step 3: Generate brain dump — top 10 key facts with image prompts (35%)
      if (!mounted) return;
      setState(() {
        _currentLoadingStep = 'Building brain dump (top 10 key facts)...';
        _loadingProgress = 0.35;
        _completedSteps = 2;
      });
      await _fillController.animateTo(0.35, duration: _fillTransitionDuration);

      List<BrainDumpFact>? brainDump;
      if (notes != null) {
        try {
          final brainDumpResult = await _aiOrchestrator.executeTool(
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
        } catch (e) {
          // Continue without brain dump if generation fails
        }
      }
      
      // Step 4: Generate flashcards (50%)
      if (!mounted) return;
      setState(() {
        _currentLoadingStep = 'Creating flashcards...';
        _loadingProgress = 0.50;
        _completedSteps = 3;
      });
      await _fillController.animateTo(0.50, duration: _fillTransitionDuration);
      
      List<Flashcard>? flashcards;
      if (notes != null) {
        final flashcardsResult = await _aiOrchestrator.executeTool(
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
      
      // Step 5: Generate examples (70%)
      if (!mounted) return;
      setState(() {
        _currentLoadingStep = 'Finding real-life examples...';
        _loadingProgress = 0.65;
        _completedSteps = 3;
      });
      await _fillController.animateTo(0.65, duration: _fillTransitionDuration);
      
      final examplesResult = await _aiOrchestrator.executeTool(
        AgentTool.realLifeExamples,
          {
            'topic': topicName,
            'notes': notes ?? '',
            'count': AIConfig.defaultExampleCount,
            'educationType': educationContext ?? '',
          },
      );
      final examples = (examplesResult['examples'] as List?)?.cast<String>();
      
      // Step 6: Finalizing (100%)
      // Note: Tests are generated separately after user configuration
      if (!mounted) return;
      setState(() {
        _currentLoadingStep = 'Finalizing content...';
        _loadingProgress = 0.95;
        _completedSteps = 5;
      });
      await _fillController.animateTo(0.95, duration: _fillTransitionDuration);
      
      final content = StudyContent(
        topicName: topicName,
        notes: notes,
        mindMap: null,
        brainDump: brainDump,
        flashcards: flashcards,
        realLifeExamples: examples,
        testQuestions: null, // Tests generated separately after user configuration
        studyLevel: studyLevel,
      );

      if (!mounted) return;
      setState(() {
        _generatedContent = content;
        _loadingProgress = 1.0;
        _currentLoadingStep = 'Complete!';
      });
      await _fillController.animateTo(1.0, duration: _fillTransitionDuration);
      
      // Navigate to topic home screen with generated content
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) {
        _navigateToTopicHome();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _contentError = 'Error generating content: $e';
        _loadingProgress = 0.0;
      });
      
      // Show error and allow retry or navigation
      if (mounted) {
        _showErrorAndNavigate();
      }
    }
  }
  
  void _showErrorAndNavigate() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(_contentError ?? 'Unknown error occurred'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _generateContent(); // Retry
            },
            child: const Text('Retry'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _navigateToTopicHome(); // Continue anyway
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }

  void _navigateToTopicHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (context) => TopicHomeScreen(
          topic: widget.topic,
          category: widget.category,
          initialContent: _generatedContent, // Pass generated content
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SynaptiqTheme.primaryBackground,
      appBar: AppBar(
        backgroundColor: SynaptiqTheme.surfaceDark,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: SynaptiqTheme.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          SynaptiqTheme.appName,
          style: SynaptiqTheme.headlineStyle.copyWith(
            color: SynaptiqTheme.textPrimary,
            fontSize: 18,
          ),
        ),
      ),
      body: Stack(
        children: [
          CustomPaint(
            size: Size.infinite,
            painter: WaveBackgroundPainter(),
          ),
          // Water fill rising from bottom with smooth sway
          Positioned.fill(
            child: AnimatedBuilder(
              animation: Listenable.merge([_fillController, _swayController]),
              builder: (context, child) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: WaterFillPainter(
                    progress: _fillController.value,
                    phase: _swayController.value * 2 * math.pi,
                  ),
                );
              },
            ),
          ),
          // Falling drops and splashes (drops from top, splash on impact)
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                _lastSize = constraints.biggest;
                return AnimatedBuilder(
                  animation: Listenable.merge([
                    _dropsController,
                    _fillController,
                    _swayController,
                  ]),
                  builder: (context, child) {
                    return CustomPaint(
                      size: Size.infinite,
                      painter: FallingDropsPainter(
                        time: _dropsController.value * 8,
                        progress: _fillController.value,
                        phase: _swayController.value * 2 * math.pi,
                        splashes: List.from(_splashes),
                        size: _lastSize,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          // Main content (steps + loader)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 300),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    child: const Text(
                      'Building your understanding...',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 32),
                  _buildSteps(),
                  const SizedBox(height: 24),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    child: Text(
                      _currentLoadingStep,
                      key: ValueKey<String>(_currentLoadingStep),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Column(
                    children: [
                      SizedBox(
                        width: 220,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: _loadingProgress,
                            backgroundColor: Colors.white.withValues(alpha: 0.2),
                            valueColor: const AlwaysStoppedAnimation<Color>(SynaptiqTheme.primary),
                            minHeight: 6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          '${(_loadingProgress * 100).toInt()}%',
                          key: ValueKey<int>((_loadingProgress * 100).round()),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  Expanded(
                    child: Center(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.92, end: 1.0),
                        duration: const Duration(milliseconds: 1800),
                        curve: Curves.easeInOut,
                        builder: (context, value, child) {
                          return Transform.scale(
                            scale: value,
                            child: child,
                          );
                        },
                        child: const CrescentMoonLoader(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Liquid glass overlay that increases as "water" fills
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _fillController,
              builder: (context, child) {
                final p = _fillController.value;
                final glassOpacity = p < 0.35 ? 0.0 : (p - 0.35) / 0.65 * 0.42;
                if (glassOpacity <= 0) return const SizedBox.shrink();
                return IgnorePointer(
                  child: Stack(
                    children: [
                      // Base glass tint: darker at bottom, lighter at top
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              SynaptiqTheme.surfaceGlass.withValues(alpha: 0.5 * glassOpacity),
                              SynaptiqTheme.backgroundDark.withValues(alpha: 0.7 * glassOpacity),
                              SynaptiqTheme.backgroundDark.withValues(alpha: 0.88 * glassOpacity),
                            ],
                            stops: const [0.0, 0.45, 1.0],
                          ),
                        ),
                      ),
                      // Soft highlight sweep (top-left to bottom-right) for liquid glass sheen
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              SynaptiqTheme.accentCyan.withValues(alpha: 0.08 * glassOpacity),
                              Colors.transparent,
                              SynaptiqTheme.primary.withValues(alpha: 0.05 * glassOpacity),
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSteps() {
    return Column(
      children: [
        for (int i = 0; i < _stepCount; i++) ...[
          _buildStepRow(i),
          if (i < _stepCount - 1)
            Padding(
              padding: const EdgeInsets.only(left: 28),
              child: Divider(
                height: 1,
                thickness: 1,
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildStepRow(int index) {
    final isComplete = (index + 1) <= _completedSteps;
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(index),
      tween: Tween(begin: 0, end: isComplete ? 1 : 0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: 0.5 + 0.5 * t + (isComplete ? 0 : 0.3),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isComplete
                          ? SynaptiqTheme.checkGreen
                          : Colors.white.withValues(alpha: 0.5),
                      width: 2,
                    ),
                    color: isComplete
                        ? SynaptiqTheme.checkGreen.withValues(alpha: 0.25)
                        : Colors.transparent,
                    boxShadow: isComplete
                        ? [
                            BoxShadow(
                              color: SynaptiqTheme.checkGreen.withValues(alpha: 0.4),
                              blurRadius: 8,
                              spreadRadius: 0,
                            ),
                          ]
                        : null,
                  ),
                  child: isComplete
                      ? Transform.scale(
                          scale: t,
                          child: const Icon(
                            Icons.check_rounded,
                            color: SynaptiqTheme.checkGreen,
                            size: 18,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    _stepLabels[index],
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: isComplete ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
