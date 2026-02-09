import 'package:flutter/material.dart';
import '../../theme/synaptiq_theme.dart';

/// Momentum-style notes formatting widgets: section title, paragraphs,
/// bullet lines with accent glow, callout box, and divider line.
/// Uses SynaptiqTheme for consistency with the app.

/// Divider line between note sections (Momentum style).
class MomentumNotesDivider extends StatelessWidget {
  const MomentumNotesDivider({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.white.withOpacity(0.08);
    return Container(height: 1, width: double.infinity, color: c);
  }
}

/// Single bullet line with accent dot and soft glow (Momentum style).
class MomentumBulletLine extends StatelessWidget {
  const MomentumBulletLine({
    super.key,
    required this.text,
    this.accent,
    this.textStyle,
  });

  final String text;
  final Color? accent;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final accentColor = accent ?? SynaptiqTheme.accentCyan;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: accentColor.withOpacity(0.9),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withOpacity(0.35),
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: textStyle ??
                  const TextStyle(
                    fontSize: 16,
                    height: 1.55,
                    color: Color(0xFFD8E2F0),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Callout box for formulas or key points (Momentum style).
class MomentumCalloutBox extends StatelessWidget {
  const MomentumCalloutBox({
    super.key,
    required this.title,
    required this.body,
    this.accent,
    this.bodyWidget,
  });

  final String title;
  final String body;
  final Color? accent;
  /// If set, used instead of [body] text for rich content (e.g. math).
  final Widget? bodyWidget;

  @override
  Widget build(BuildContext context) {
    final accentColor = accent ?? SynaptiqTheme.accentCyan;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accentColor.withOpacity(0.35)),
        boxShadow: [
          BoxShadow(
            color: accentColor.withOpacity(0.12),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: accentColor,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 10),
          if (bodyWidget != null)
            bodyWidget!
          else
            Text(
              body,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                color: Color(0xFFEFF6FF),
              ),
            ),
        ],
      ),
    );
  }
}

/// Section title style for Momentum notes (26px, w700, accent).
class MomentumSectionTitle extends StatelessWidget {
  const MomentumSectionTitle({
    super.key,
    required this.title,
    this.accent,
    this.fontSize = 26,
  });

  final String title;
  final Color? accent;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final accentColor = accent ?? SynaptiqTheme.accentCyan;
    return Text(
      title,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        color: accentColor,
        letterSpacing: 0.2,
      ),
    );
  }
}

/// Paragraph text style for Momentum notes.
class MomentumParagraph extends StatelessWidget {
  const MomentumParagraph({
    super.key,
    required this.text,
    this.child,
  });

  final String? text;
  /// If set, used instead of [text] for rich content.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (child != null) return child!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text ?? '',
        style: const TextStyle(
          fontSize: 16,
          height: 1.6,
          color: Color(0xFFE6EEF8),
        ),
      ),
    );
  }
}
