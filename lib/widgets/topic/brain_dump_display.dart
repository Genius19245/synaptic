import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/study_content.dart';
import '../../theme/synaptiq_theme.dart';

/// Displays the Brain Dump: top 10 key facts with image placeholders and staggered animations.
class BrainDumpDisplay extends StatefulWidget {
  const BrainDumpDisplay({
    super.key,
    required this.facts,
    this.topicName = 'Topic',
  });

  final List<BrainDumpFact> facts;
  final String topicName;

  @override
  State<BrainDumpDisplay> createState() => _BrainDumpDisplayState();
}

class _BrainDumpDisplayState extends State<BrainDumpDisplay>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _fadeAnimations;
  late List<Animation<Offset>> _slideAnimations;

  @override
  void initState() {
    super.initState();
    final count = widget.facts.length;
    _controllers = List.generate(
      count,
      (i) => AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 400 + (i * 80)),
      ),
    );
    _fadeAnimations = _controllers
        .map((c) => CurvedAnimation(parent: c, curve: Curves.easeOutCubic))
        .toList();
    _slideAnimations = _controllers
        .map(
          (c) => Tween<Offset>(
            begin: const Offset(0, 0.15),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: c, curve: Curves.easeOutCubic)),
        )
        .toList();
    for (var i = 0; i < count; i++) {
      Future.delayed(Duration(milliseconds: 80 * i), () {
        if (mounted) _controllers[i].forward();
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Text(
            '${widget.topicName} — Brain Dump',
            style: SynaptiqTheme.headlineStyle.copyWith(
              color: SynaptiqTheme.primary,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Top 10 key facts to cement the concept',
            style: SynaptiqTheme.labelStyle.copyWith(
              color: SynaptiqTheme.textSecondary,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          ...List.generate(widget.facts.length, (index) {
            final fact = widget.facts[index];
            return FadeTransition(
              opacity: _fadeAnimations[index],
              child: SlideTransition(
                position: _slideAnimations[index],
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _BrainDumpCard(
                    order: fact.order,
                    fact: fact.fact,
                    imagePrompt: fact.imagePrompt,
                    imageUrl: fact.imageUrl,
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _BrainDumpCard extends StatelessWidget {
  const _BrainDumpCard({
    required this.order,
    required this.fact,
    required this.imagePrompt,
    this.imageUrl,
  });

  final int order;
  final String fact;
  final String imagePrompt;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SynaptiqTheme.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: SynaptiqTheme.primary.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image placeholder / future image
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      SynaptiqTheme.surfaceDark,
                      SynaptiqTheme.primary.withValues(alpha: 0.15),
                    ],
                  ),
                ),
                child: imageUrl != null && imageUrl!.isNotEmpty
                    ? _buildImage(imageUrl!)
                    : _buildPlaceholder(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: SynaptiqTheme.primary.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SynaptiqTheme.primary.withValues(alpha: 0.5),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$order',
                          style: GoogleFonts.orbitron(
                            color: SynaptiqTheme.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Key fact #$order',
                        style: SynaptiqTheme.labelStyle.copyWith(
                          color: SynaptiqTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    fact,
                    style: SynaptiqTheme.bodyStyle.copyWith(
                      color: SynaptiqTheme.textPrimary,
                      fontSize: 15,
                      height: 1.45,
                    ),
                  ),
                  if (imagePrompt.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: SynaptiqTheme.surfaceDark.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.image_outlined,
                            size: 16,
                            color: SynaptiqTheme.accentCyan,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              imagePrompt,
                              style: SynaptiqTheme.labelStyle.copyWith(
                                color: SynaptiqTheme.textSecondary,
                                fontSize: 12,
                                fontStyle: FontStyle.italic,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Shows image from either a data URL (base64) or network URL.
  Widget _buildImage(String imageUrl) {
    if (imageUrl.startsWith('data:image') && imageUrl.contains('base64,')) {
      try {
        final base64Data = imageUrl.substring(imageUrl.indexOf('base64,') + 7);
        final bytes = base64Decode(base64Data);
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => _buildPlaceholder(),
        );
      } catch (_) {
        return _buildPlaceholder();
      }
    }
    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) => _buildPlaceholder(),
    );
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.auto_awesome,
            size: 40,
            color: SynaptiqTheme.primary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 8),
          Text(
            'Visual to cement concept',
            style: SynaptiqTheme.labelStyle.copyWith(
              color: SynaptiqTheme.textMuted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
