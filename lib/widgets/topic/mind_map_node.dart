import 'package:flutter/material.dart';

import '../../theme/synaptiq_theme.dart';

/// Central or branch node for mind map.
class MindMapNode extends StatelessWidget {
  const MindMapNode({
    super.key,
    required this.label,
    this.isCenter = false,
    this.width = 90,
    this.height = 40,
  });

  final String label;
  final bool isCenter;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final bg = isCenter
        ? SynaptiqTheme.primary
        : SynaptiqTheme.iconMuted.withValues(alpha: 0.2);
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: SynaptiqTheme.iconMuted,
          width: isCenter ? 2 : 1,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isCenter ? Colors.white : SynaptiqTheme.primary,
          fontSize: isCenter ? 14 : 12,
          fontWeight: isCenter ? FontWeight.bold : FontWeight.w500,
        ),
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Branch with icon and label for mind map.
class MindMapBranch extends StatelessWidget {
  const MindMapBranch({
    super.key,
    required this.label,
    required this.icon,
  });

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: SynaptiqTheme.iconMuted.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SynaptiqTheme.iconMuted),
          ),
          child: Icon(icon, color: SynaptiqTheme.primary, size: 24),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 110,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: SynaptiqTheme.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
