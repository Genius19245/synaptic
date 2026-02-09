import 'package:flutter/material.dart';

import '../models/scanned_resource.dart';
import '../theme/synaptiq_theme.dart';
import '../utils/app_utils.dart';

/// List of scanned resources with remove and edit (tap) support.
class ScannedResourcesList extends StatelessWidget {
  const ScannedResourcesList({
    super.key,
    required this.resources,
    required this.onRemove,
    required this.onTap,
  });

  final List<ScannedResource> resources;
  final ValueChanged<ScannedResource> onRemove;
  final ValueChanged<ScannedResource> onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Scanned resources',
          style: SynaptiqTheme.titleStyle.copyWith(
            color: SynaptiqTheme.primary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        ...resources.map((resource) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () => onTap(resource),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: SynaptiqTheme.borderSubtle,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          AppUtils.iconForResourceType(resource.type),
                          color: SynaptiqTheme.accentCyan,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            resource.displayName,
                            style: SynaptiqTheme.bodyStyle.copyWith(
                              color: SynaptiqTheme.textPrimary,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: SynaptiqTheme.textMuted,
                            size: 20,
                          ),
                          onPressed: () => onRemove(resource),
                          style: IconButton.styleFrom(
                            minimumSize: const Size(36, 36),
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            )),
      ],
    );
  }
}
