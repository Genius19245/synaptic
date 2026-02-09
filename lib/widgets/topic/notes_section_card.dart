import 'package:flutter/material.dart';

import '../../theme/synaptiq_theme.dart';

/// Card with optional title and a list of section widgets (for Notes/Example tabs).
class NotesSectionCard extends StatelessWidget {
  const NotesSectionCard({
    super.key,
    this.title,
    required this.sections,
  });

  final String? title;
  final List<Widget> sections;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: SynaptiqTheme.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null && title!.isNotEmpty) ...[
            Text(
              title!,
              style: const TextStyle(
                color: SynaptiqTheme.primary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
          ],
          ...sections,
        ],
      ),
    );
  }
}

/// A single section with heading and bullet list.
class NotesSection extends StatelessWidget {
  const NotesSection({
    super.key,
    required this.heading,
    required this.icon,
    required this.bullets,
  });

  final String heading;
  final IconData icon;
  final List<String> bullets;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: SynaptiqTheme.iconMuted, size: 20),
              const SizedBox(width: 6),
              Text(
                heading,
                style: const TextStyle(
                  color: SynaptiqTheme.primary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...bullets.map((b) => Padding(
                padding: const EdgeInsets.only(left: 20, top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '• ',
                      style: TextStyle(
                        color: SynaptiqTheme.iconMuted,
                        fontSize: 14,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        b,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
