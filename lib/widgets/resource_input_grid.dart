import 'package:flutter/material.dart';

import '../theme/synaptiq_theme.dart';

/// Grid item for resource input (icon + label + onTap).
class ResourceGridItem {
  const ResourceGridItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

/// 2x2 grid of resource input buttons (Upload PDF, Add Image, Enter URL, Input Text).
class ResourceInputGrid extends StatelessWidget {
  const ResourceInputGrid({
    super.key,
    required this.items,
    required this.minSize,
    required this.spacing,
    this.enabled = true,
  });

  final List<ResourceGridItem> items;
  final double minSize;
  final double spacing;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: spacing,
      crossAxisSpacing: spacing,
      childAspectRatio: 1.1,
      children: [
        for (final item in items)
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? item.onTap : null,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                constraints: BoxConstraints(minHeight: minSize),
                decoration: BoxDecoration(
                  color: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: SynaptiqTheme.borderSubtle,
                    width: 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      item.icon,
                      color: enabled ? SynaptiqTheme.accentCyan : SynaptiqTheme.textMuted,
                      size: 32,
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        item.label,
                        textAlign: TextAlign.center,
                        style: SynaptiqTheme.bodyStyle.copyWith(
                          color: enabled ? SynaptiqTheme.textPrimary : SynaptiqTheme.textMuted,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
