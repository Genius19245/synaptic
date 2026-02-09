import 'package:flutter/material.dart';

/// Notes display that matches the Momentum design: section headings, paragraphs,
/// bullet points with cyan glow, dividers. All text is normalized so run-together
/// words (no spaces) from the model are fixed before display.
class EnhancedNotesDisplay extends StatelessWidget {
  const EnhancedNotesDisplay({super.key, required this.notes});

  final String notes;

  @override
  Widget build(BuildContext context) {
    final sections = _parseNotes(notes);
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : 800.0;
        return ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _DividerLine(),
              const SizedBox(height: 18),
              ...sections.expand((s) => [
                    _SectionWidget(section: s),
                    const SizedBox(height: 34),
                  ]),
            ],
          ),
        );
      },
    );
  }

  static List<_NotesSection> _parseNotes(String raw) {
    final sections = <_NotesSection>[];
    final lines = raw.split('\n');
    _NotesSection? current;
    final paragraphs = <String>[];
    final bullets = <String>[];

    void flush() {
      if (current != null && (paragraphs.isNotEmpty || bullets.isNotEmpty)) {
        sections.add(_NotesSection(
          title: current.title,
          paragraphs: List.from(paragraphs),
          bullets: List.from(bullets),
        ));
        paragraphs.clear();
        bullets.clear();
      }
    }

    for (final line in lines) {
      final t = line.trim();
      if (t.isEmpty) continue;

      if (t.startsWith('### ')) {
        flush();
        current = _NotesSection(title: _normalizeText(t.substring(4).trim()), paragraphs: [], bullets: []);
      } else if (t.startsWith('## ')) {
        flush();
        current = _NotesSection(title: _normalizeText(t.substring(3).trim()), paragraphs: [], bullets: []);
      } else if (t.startsWith('# ')) {
        flush();
        current = _NotesSection(title: _normalizeText(t.substring(2).trim()), paragraphs: [], bullets: []);
      } else if (t.startsWith('- ') || t.startsWith('* ') || t.startsWith('• ')) {
        if (current == null) current = _NotesSection(title: 'Notes', paragraphs: [], bullets: []);
        bullets.add(_normalizeText(t.replaceFirst(RegExp(r'^[-*•]\s*'), '').trim()));
      } else if (RegExp(r'^\d+\.\s+').hasMatch(t)) {
        if (current == null) current = _NotesSection(title: 'Notes', paragraphs: [], bullets: []);
        bullets.add(_normalizeText(t.replaceFirst(RegExp(r'^\d+\.\s+'), '').trim()));
      } else {
        if (current == null) current = _NotesSection(title: 'Notes', paragraphs: [], bullets: []);
        paragraphs.add(_normalizeText(_stripMarkdown(t)));
      }
    }
    flush();
    if (current != null && sections.isEmpty && paragraphs.isEmpty && bullets.isEmpty) {
      sections.add(current);
    }
    return sections;
  }

  static String _stripMarkdown(String s) {
    return s
        .replaceAll(RegExp(r'\*\*(.+?)\*\*'), r'$1')
        .replaceAll(RegExp(r'\*(.+?)\*'), r'$1')
        .replaceAll(RegExp(r'__(.+?)__'), r'$1')
        .replaceAll(RegExp(r'_(.+?)_'), r'$1')
        .trim();
  }

  /// Fix broken maths/chemical equation markup from malformed LaTeX/templates.
  /// e.g. "$1 $2O2" or "C$1 $26" → remove "$1 $2" so "6CO2 + 6H2O → C6H12O6 + 6O2" displays correctly.
  static String _fixMalformedEquations(String text) {
    if (text.isEmpty) return text;
    return text
        .replaceAll(RegExp(r'\$\s*1\s+\$\s*2\s*'), '')
        .replaceAll(RegExp(r'\$\s*1\s*'), '')
        .replaceAll(RegExp(r'\$\s*2\s*'), '');
  }

  /// Inserts spaces so run-together model output becomes readable (e.g. "Considerthedirection" -> "Consider the direction").
  static String _normalizeText(String text) {
    if (text.isEmpty) return text;
    text = _fixMalformedEquations(text);
    // 1) Space between lowercase and uppercase
    text = text.replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m.group(1)} ${m.group(2)}');
    // 2) Space after . ! ? when followed by letter
    text = text.replaceAllMapped(RegExp(r'([.!?])([A-Za-z])'), (m) => '${m.group(1)} ${m.group(2)}');
    // 3) Insert space before known words when glued — only use words 4+ chars to avoid breaking
    //    e.g. "formula", "calculated", "Because", "International" (do not use "or", "at", "be")
    const words = [
      'direction', 'directions', 'consider', 'always', 'ensure', 'convert', 'account', 'assign', 'positive',
      'negative', 'opposite', 'calculation', 'calculating', 'momentum', 'problems', 'objects', 'moving',
      'remember', 'include', 'formula', 'kilogram', 'kilograms', 'grams', 'mass', 'masses', 'total',
      'clearly', 'avoid', 'errors', 'units', 'converted', 'rather', 'before', 'using', 'when', 'every',
      'particle', 'define', 'defined', 'check', 'that', 'with', 'have', 'from', 'this', 'what', 'which',
      'there', 'will', 'would', 'could', 'should', 'than', 'common', 'mistakes', 'exam', 'tips', 'start',
      'problem', 'signs', 'error', 'value', 'values', 'object', 'international', 'because', 'calculated',
    ];
    for (final w in words) {
      if (w.length < 4) continue;
      final esc = RegExp.escape(w);
      text = text.replaceAll(RegExp('(?<=[a-zA-Z])$esc(?=[a-z])'), ' $w');
      text = text.replaceAllMapped(RegExp('^$esc(?=[a-z])', caseSensitive: false), (m) => '${m.group(0)} ');
    }
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}

class _NotesSection {
  final String title;
  final List<String> paragraphs;
  final List<String> bullets;

  _NotesSection({
    required this.title,
    required this.paragraphs,
    required this.bullets,
  });
}

// --- Design constants (Momentum) ---
const _accent = Color(0xFF2FE7F5);
const _paragraphColor = Color(0xFFE6EEF8);
const _bulletTextColor = Color(0xFFD8E2F0);

class _SectionWidget extends StatelessWidget {
  const _SectionWidget({required this.section});

  final _NotesSection section;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          section.title,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            color: _accent,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 10),
        ...section.paragraphs.map((p) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                p,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.6,
                  color: _paragraphColor,
                ),
              ),
            )),
        if (section.bullets.isNotEmpty) ...[
          const SizedBox(height: 6),
          ...section.bullets.map((b) => _BulletLine(text: b)),
        ],
        const SizedBox(height: 22),
        _DividerLine(),
      ],
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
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
                color: _accent.withOpacity(0.9),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: _accent.withOpacity(0.35),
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
              style: const TextStyle(
                fontSize: 16,
                height: 1.55,
                color: _bulletTextColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DividerLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      width: double.infinity,
      color: Colors.white.withOpacity(0.08),
    );
  }
}
