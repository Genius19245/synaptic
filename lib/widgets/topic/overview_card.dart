import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/synaptiq_theme.dart';

/// Horizontal card for Overview tab (Definition, How it Works, Real-Life Example).
/// Styled to match the futuristic dark theme — glass panel with accent border.
class OverviewCard extends StatelessWidget {
  const OverviewCard({
    super.key,
    required this.title,
    required this.body,
    required this.onReadMore,
  });

  final String title;
  final String body;
  final VoidCallback onReadMore;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: SynaptiqTheme.borderGlow.withValues(alpha: 0.35),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: SynaptiqTheme.primary.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.orbitron(
                color: SynaptiqTheme.primary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Text(
                body,
                style: TextStyle(
                  color: SynaptiqTheme.textSecondary,
                  fontSize: 13,
                  height: 1.45,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onReadMore,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                foregroundColor: SynaptiqTheme.accentCyan,
              ),
              child: const Text('Read More'),
            ),
          ],
        ),
      ),
    );
  }
}
