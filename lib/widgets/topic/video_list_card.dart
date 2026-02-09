import 'package:flutter/material.dart';

import '../../theme/synaptiq_theme.dart';

/// Card for video list item (topic in Action, etc.).
class VideoListCard extends StatelessWidget {
  const VideoListCard({
    super.key,
    required this.icon,
    required this.label,
    this.checked = false,
  });

  final IconData icon;
  final String label;
  final bool checked;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SynaptiqTheme.cardBorder),
      ),
      child: Row(
        children: [
          Icon(icon, color: SynaptiqTheme.iconMuted, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade800,
                fontSize: 14,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (checked) const Icon(Icons.check, color: SynaptiqTheme.accent, size: 20),
        ],
      ),
    );
  }
}
