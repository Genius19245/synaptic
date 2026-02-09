import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/synaptiq_theme.dart';

/// App header with logo and tagline — futuristic glass bar.
class SynaptiqHeader extends StatelessWidget {
  const SynaptiqHeader({
    super.key,
    this.onBack,
    this.onMenu,
  });

  final VoidCallback? onBack;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: SynaptiqTheme.surfaceDark.withValues(alpha: 0.85),
            border: Border(
              bottom: BorderSide(color: SynaptiqTheme.borderSubtle, width: 1),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: onBack,
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: SynaptiqTheme.textPrimary,
                  size: 28,
                ),
                style: IconButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: SynaptiqTheme.textSecondary,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    SynaptiqTheme.appName,
                    style: GoogleFonts.orbitron(
                      color: SynaptiqTheme.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    SynaptiqTheme.tagline,
                    style: GoogleFonts.dmSans(
                      color: SynaptiqTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              IconButton(
                onPressed: onMenu,
                icon: Icon(
                  Icons.more_vert_rounded,
                  color: SynaptiqTheme.textPrimary,
                  size: 24,
                ),
                style: IconButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  foregroundColor: SynaptiqTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
