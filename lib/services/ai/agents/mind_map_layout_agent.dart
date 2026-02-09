import 'package:firebase_ai/firebase_ai.dart';

/// Agent for determining the best mind map layout style for studying
class MindMapLayoutAgent {
  final GenerativeModel _model;

  MindMapLayoutAgent(this._model);

  /// Determine the best mind map layout style based on topic and education level
  Future<Map<String, dynamic>> determineBestLayout({
    required String topic,
    required String studyLevel,
    required Map<String, dynamic> mindMapStructure,
    String? educationType,
  }) async {
    final children = mindMapStructure['children'] as List?;
    final nodeCount = children?.length ?? 0;
    final maxDepth = _calculateMaxDepth(mindMapStructure);
    
    final prompt = '''
You are an educational visualization expert. Analyze the following mind map structure and determine the BEST layout style for optimal studying and learning.

Topic: $topic
Study Level: $studyLevel
${educationType != null ? 'Education Type: $educationType' : ''}
Number of main branches: $nodeCount
Maximum depth: $maxDepth

Mind Map Structure:
${_formatMindMapStructure(mindMapStructure)}

Available Layout Styles:
1. **Hierarchical (Tree)**: Best for sequential learning, step-by-step concepts, processes with clear order
2. **Radial (Circular)**: Best for central concepts with equal importance branches, overview learning, visual memory
3. **Force-Directed**: Best for complex relationships, interconnected concepts, advanced topics
4. **Buchheim-Walker**: Best for balanced trees, structured content, formal learning

Consider:
- The complexity of the topic
- The number of connections between concepts
- Whether concepts are sequential or parallel
- The education level (simpler layouts for lower levels)
- Visual learning effectiveness
- Study and revision efficiency

Return JSON:
{
  "layoutStyle": "hierarchical" | "radial" | "force_directed" | "buchheim_walker",
  "reasoning": "Brief explanation of why this layout is best for studying this topic",
  "recommendations": [
    "Tip 1 for studying with this layout",
    "Tip 2 for studying with this layout"
  ],
  "nodeSpacing": 150-300 (optimal spacing in pixels),
  "orientation": "top_to_bottom" | "left_to_right" | "radial"
}
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      final text = response.text ?? '';
      
      // Parse response
      final layoutStyle = _extractLayoutStyle(text);
      final reasoning = _extractField(text, 'reasoning') ?? 
          'Optimal layout for studying this topic';
      final recommendations = _extractRecommendations(text);
      final nodeSpacing = _extractNodeSpacing(text);
      final orientation = _extractOrientation(text, layoutStyle);
      
      return {
        'layoutStyle': layoutStyle,
        'reasoning': reasoning,
        'recommendations': recommendations,
        'nodeSpacing': nodeSpacing,
        'orientation': orientation,
      };
    } catch (e) {
      // Fallback to default layout
      return _getDefaultLayout(nodeCount, maxDepth, studyLevel);
    }
  }

  String _extractLayoutStyle(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('"layoutStyle"') || lower.contains('layoutStyle')) {
      // Try to extract from JSON
      final match = RegExp(r'"layoutStyle"\s*:\s*"([^"]+)"').firstMatch(text);
      if (match != null) {
        return match.group(1) ?? 'hierarchical';
      }
    }
    
    // Fallback: determine from keywords
    if (lower.contains('radial') || lower.contains('circular')) {
      return 'radial';
    } else if (lower.contains('force') || lower.contains('network')) {
      return 'force_directed';
    } else if (lower.contains('buchheim') || lower.contains('balanced')) {
      return 'buchheim_walker';
    }
    
    return 'hierarchical';
  }

  String? _extractField(String text, String fieldName) {
    final pattern = RegExp('"$fieldName"\\s*:\\s*"([^"]+)"');
    final match = pattern.firstMatch(text);
    return match?.group(1);
  }

  List<String> _extractRecommendations(String text) {
    final recommendations = <String>[];
    
    // Try to extract from JSON array
    final arrayMatch = RegExp(r'"recommendations"\s*:\s*\[(.*?)\]', dotAll: true)
        .firstMatch(text);
    if (arrayMatch != null) {
      final arrayContent = arrayMatch.group(1) ?? '';
      final items = arrayContent.split(',').map((item) {
        return item.trim().replaceAll('"', '').replaceAll('\n', ' ').trim();
      }).where((item) => item.isNotEmpty).toList();
      recommendations.addAll(items);
    }
    
    // Fallback: extract numbered or bulleted recommendations
    if (recommendations.isEmpty) {
      final tipPattern = RegExp(r'(?:Tip|Recommendation|Suggestion)\s+\d+[:\-]\s*(.+?)(?=\n|Tip|Recommendation|$)', caseSensitive: false);
      final matches = tipPattern.allMatches(text);
      for (final match in matches) {
        final tip = match.group(1)?.trim();
        if (tip != null && tip.isNotEmpty) {
          recommendations.add(tip);
        }
      }
    }
    
    return recommendations.isEmpty 
        ? ['Focus on the central concept first', 'Review branches systematically']
        : recommendations;
  }

  int _extractNodeSpacing(String text) {
    final match = RegExp(r'"nodeSpacing"\s*:\s*(\d+)').firstMatch(text);
    if (match != null) {
      return int.tryParse(match.group(1) ?? '200') ?? 200;
    }
    return 200; // Default spacing
  }

  String _extractOrientation(String text, String layoutStyle) {
    if (layoutStyle == 'radial') {
      return 'radial';
    }
    
    final lower = text.toLowerCase();
    if (lower.contains('left_to_right') || lower.contains('horizontal')) {
      return 'left_to_right';
    } else if (lower.contains('top_to_bottom') || lower.contains('vertical')) {
      return 'top_to_bottom';
    }
    
    // Default based on layout style
    return layoutStyle == 'hierarchical' ? 'top_to_bottom' : 'left_to_right';
  }

  int _calculateMaxDepth(Map<String, dynamic> node, [int depth = 0]) {
    final children = node['children'] as List?;
    if (children == null || children.isEmpty) {
      return depth;
    }
    
    int maxChildDepth = depth;
    for (final child in children) {
      if (child is Map<String, dynamic>) {
        final childDepth = _calculateMaxDepth(child, depth + 1);
        if (childDepth > maxChildDepth) {
          maxChildDepth = childDepth;
        }
      }
    }
    
    return maxChildDepth;
  }

  String _formatMindMapStructure(Map<String, dynamic> structure) {
    final buffer = StringBuffer();
    _formatNode(structure, buffer, 0);
    return buffer.toString();
  }

  void _formatNode(Map<String, dynamic> node, StringBuffer buffer, int indent) {
    final indentStr = '  ' * indent;
    final title = node['title'] as String? ?? 'Untitled';
    buffer.writeln('$indentStr- $title');
    
    final children = node['children'] as List?;
    if (children != null) {
      for (final child in children) {
        if (child is Map<String, dynamic>) {
          _formatNode(child, buffer, indent + 1);
        }
      }
    }
  }

  Map<String, dynamic> _getDefaultLayout(int nodeCount, int maxDepth, String studyLevel) {
    // Simple heuristics for default layout
    String layoutStyle;
    String orientation;
    
    if (nodeCount <= 3 && maxDepth <= 2) {
      // Simple structure - use radial for visual appeal
      layoutStyle = 'radial';
      orientation = 'radial';
    } else if (maxDepth > 3) {
      // Deep hierarchy - use hierarchical
      layoutStyle = 'hierarchical';
      orientation = 'top_to_bottom';
    } else if (nodeCount > 5) {
      // Many branches - use force directed for better spacing
      layoutStyle = 'force_directed';
      orientation = 'radial';
    } else {
      // Default to hierarchical
      layoutStyle = 'hierarchical';
      orientation = 'top_to_bottom';
    }
    
    return {
      'layoutStyle': layoutStyle,
      'reasoning': 'Default layout based on structure analysis',
      'recommendations': [
        'Start from the center and work outward',
        'Review each branch systematically',
      ],
      'nodeSpacing': 200,
      'orientation': orientation,
    };
  }
}
