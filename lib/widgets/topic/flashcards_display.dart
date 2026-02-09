import 'dart:ui';

import 'package:flutter/material.dart';
import '../../models/study_content.dart';
import '../../theme/synaptiq_theme.dart';

/// Interactive flashcards: tap to flip — front shows keyword, back shows definition.
class FlashcardsDisplay extends StatefulWidget {
  const FlashcardsDisplay({
    super.key,
    required this.flashcards,
  });

  final List<Flashcard> flashcards;

  @override
  State<FlashcardsDisplay> createState() => _FlashcardsDisplayState();
}

class _FlashcardsDisplayState extends State<FlashcardsDisplay>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  bool _isFlipped = false;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _flipCard() {
    if (_isFlipped) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    setState(() => _isFlipped = !_isFlipped);
  }

  void _nextCard() {
    if (_currentIndex < widget.flashcards.length - 1) {
      setState(() {
        _currentIndex++;
        _isFlipped = false;
        _flipController.reset();
      });
    }
  }

  void _previousCard() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
        _isFlipped = false;
        _flipController.reset();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.flashcards.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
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
          ],
        ),
      );
    }

    final currentCard = widget.flashcards[_currentIndex];

    return Column(
      children: [
        // Progress and category
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Text(
                '${_currentIndex + 1} / ${widget.flashcards.length}',
                style: TextStyle(
                  color: SynaptiqTheme.textMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (currentCard.category != null && currentCard.category!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: SynaptiqTheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    currentCard.category!,
                    style: TextStyle(
                      color: SynaptiqTheme.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),

        // Card — tap to flip
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: GestureDetector(
              onTap: _flipCard,
              child: AnimatedBuilder(
                animation: _flipAnimation,
                builder: (context, child) {
                  final angle = _flipAnimation.value * 3.14159;
                  final isFront = _flipAnimation.value < 0.5;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle),
                    child: isFront
                        ? _buildFront(currentCard)
                        : Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()..rotateY(3.14159),
                            child: _buildBack(currentCard),
                          ),
                  );
                },
              ),
            ),
          ),
        ),

        // Hint
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            'Tap card to flip',
            style: TextStyle(
              color: SynaptiqTheme.textMuted,
              fontSize: 12,
            ),
          ),
        ),

        // Navigation
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton.filled(
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: _currentIndex > 0 ? _previousCard : null,
                style: IconButton.styleFrom(
                  backgroundColor: SynaptiqTheme.surfaceElevated,
                  foregroundColor: SynaptiqTheme.primary,
                  disabledForegroundColor: SynaptiqTheme.textMuted,
                ),
              ),
              FilledButton.icon(
                onPressed: _flipCard,
                icon: Icon(_isFlipped ? Icons.refresh_rounded : Icons.flip_rounded),
                label: Text(_isFlipped ? 'Show keyword' : 'Show definition'),
                style: FilledButton.styleFrom(
                  backgroundColor: SynaptiqTheme.primary,
                  foregroundColor: SynaptiqTheme.backgroundDark,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
              ),
              IconButton.filled(
                icon: const Icon(Icons.arrow_forward_rounded),
                onPressed: _currentIndex < widget.flashcards.length - 1
                    ? _nextCard
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: SynaptiqTheme.surfaceElevated,
                  foregroundColor: SynaptiqTheme.primary,
                  disabledForegroundColor: SynaptiqTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Front of card: keyword/term (tap to reveal definition).
  Widget _buildFront(Flashcard card) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 320),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                SynaptiqTheme.primary.withValues(alpha: 0.25),
                SynaptiqTheme.accent.withValues(alpha: 0.2),
              ],
            ),
            border: Border.all(
              color: SynaptiqTheme.primary.withValues(alpha: 0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: SynaptiqTheme.primary.withValues(alpha: 0.2),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: SynaptiqTheme.primary.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.auto_awesome,
                      size: 36,
                      color: SynaptiqTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _FlashcardText(content: card.front, isFront: true),
                  const SizedBox(height: 20),
                  Text(
                    'Tap to see definition',
                    style: TextStyle(
                      color: SynaptiqTheme.textPrimary.withValues(alpha: 0.7),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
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

  /// Back of card: definition/answer.
  Widget _buildBack(Flashcard card) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 320),
      decoration: BoxDecoration(
        color: SynaptiqTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: SynaptiqTheme.accent.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: SynaptiqTheme.accent.withValues(alpha: 0.15),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.check_circle_rounded,
                size: 40,
                color: SynaptiqTheme.success,
              ),
              const SizedBox(height: 20),
              _FlashcardText(content: card.back, isFront: false),
              const SizedBox(height: 16),
              Text(
                'Tap to show keyword again',
                style: TextStyle(
                  color: SynaptiqTheme.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders flashcard text with maths equations shown clearly (correct symbols, no truncation).
class _FlashcardText extends StatelessWidget {
  const _FlashcardText({required this.content, required this.isFront});

  final String content;
  final bool isFront;

  static final RegExp _equationLike = RegExp(
    r'[a-zA-Z]\s*=\s*[\da-zA-Z\s×*·\-\+/^√\\(\\)]+',
  );

  /// Fix common formula display: use × for multiplication, ensure SI units spelled correctly.
  static String _normalizeFormula(String text) {
    return text
        .replaceAll(RegExp(r'\bSl\s+units?\b', caseSensitive: false), 'SI units')
        .replaceAll(RegExp(r'(\d)\s*\*\s*(\d|\w)'), r'$1 × $2')
        .replaceAll(RegExp(r'(\w)\s*\*\s*(\w)'), r'$1 × $2');
  }

  @override
  Widget build(BuildContext context) {
    final normalized = _normalizeFormula(content);
    final lines = normalized.split(RegExp(r'\n+'));

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: lines.map((line) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) {
          return const SizedBox(height: 8);
        }
        final looksLikeEquation = _equationLike.hasMatch(trimmed) ||
            RegExp(r'^[a-z]\s*=\s*', caseSensitive: false).hasMatch(trimmed);

        if (looksLikeEquation) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: SynaptiqTheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: SynaptiqTheme.primary.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                trimmed,
                style: TextStyle(
                  color: SynaptiqTheme.textPrimary,
                  fontSize: isFront ? 20 : 18,
                  fontWeight: FontWeight.w600,
                  height: 1.4,
                  fontFamily: 'monospace',
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            trimmed,
            style: TextStyle(
              color: SynaptiqTheme.textPrimary,
              fontSize: isFront ? 22 : 18,
              fontWeight: isFront ? FontWeight.w700 : FontWeight.w500,
              height: isFront ? 1.35 : 1.6,
              letterSpacing: isFront ? 0.3 : 0.2,
            ),
            textAlign: TextAlign.center,
          ),
        );
      }).toList(),
    );
  }
}
