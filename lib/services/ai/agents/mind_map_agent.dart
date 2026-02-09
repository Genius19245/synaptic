import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import '../imagen_service.dart';
import 'mind_map_layout_agent.dart';

/// Agent for generating mind maps from notes
class MindMapAgent {
  final GenerativeModel _model;
  final ImagenService? _imagenService;

  MindMapAgent(this._model, {ImagenService? imagenService})
      : _imagenService = imagenService;

  Future<Map<String, dynamic>> generateMindMap(
    Map<String, dynamic> parameters,
  ) async {
    final notes = parameters['notes'] as String? ?? '';
    final topic = parameters['topic'] as String? ?? '';
    final educationType = parameters['educationType'] as String? ?? '';
    final studyLevel = parameters['studyLevel'] as String? ?? educationType;

    final educationContext = educationType.isNotEmpty
        ? 'Education Context: $educationType\n'
        : '';

    final examBoard = _extractExamBoard(educationType);
    
    final systemInstructions = '''
# System Instructions — Mind Map Creator (Image Output Tool)

You are a visual learning tool designed to generate clear, structured mind maps as images for a given topic and education level.

## Core Objective

Produce a single, well-organised visual mind map that:
• Represents the full topic hierarchy
• Is easy to revise from at a glance
• Matches curriculum depth precisely

⸻

## Inputs You Will Receive
• Topic: "$topic"
• Education level: ${educationType.isNotEmpty ? educationType : 'Not specified'}
${examBoard.isNotEmpty ? '• Curriculum or exam board: $examBoard' : ''}
${notes.isNotEmpty ? '• Study Notes: $notes' : ''}

⸻

## Image Design Rules

The generated image must:
1. Have a clear central node
   • The topic title placed in the centre
2. Use logical branching
   • Main branches = core concepts
   • Sub-branches = key details or processes
3. Maintain visual clarity
   • Minimal text per node
   • No paragraphs
   • Balanced spacing
4. Reflect education level
   • Lower levels → simpler, fewer branches
   • Higher levels → deeper hierarchies and precise terminology

⸻

## Content Rules
• Use keywords, not full sentences
• Include only syllabus-relevant content
• Avoid decorative clutter or irrelevant visuals

⸻

## Constraints
• Output only the image
• Do not include captions, explanations, or text outside the image
• Do not add emojis or stylistic gimmicks

⸻

## Success Criterion

A student should be able to:
• Recall the topic structure visually
• Use the mind map for rapid revision
• Understand relationships between concepts instantly

⸻

Based on the study notes provided, create a structured mind map JSON structure for "$topic"${examBoard.isNotEmpty ? ' ($examBoard)' : ''} that accurately represents the content from the notes.

IMPORTANT: Extract key concepts, main ideas, and important details directly from the study notes. The mind map should reflect the actual content structure of the notes, not generic concepts.

Use the notes content to identify:
- Main sections and their key points
- Important definitions and concepts
- Key relationships and connections
- Important examples or applications mentioned in the notes

Return a JSON object with this structure:
{
  "mindMap": {
    "id": "root",
    "title": "$topic",
    "description": "Main topic",
    "children": [
      {
        "id": "node1",
        "title": "Main Concept 1",
        "description": "Brief keyword description",
        "children": [
          {
            "id": "node1-1",
            "title": "Sub-concept",
            "description": "Key detail"
          }
        ]
      }
    ]
  }
}

The mind map should:
- Extract concepts directly from the study notes provided
- Have 3-5 main branches based on the main sections in the notes
- Each branch should have 2-4 sub-branches based on key points in those sections
- Be hierarchical and logical, matching the structure of the notes
- Cover all key concepts from the notes - use actual terms and concepts mentioned
- Use keywords and short phrases from the notes (not full sentences)
- Match the curriculum depth for $educationType
- Include specific definitions, formulas, and key terms from the notes
- Reflect the actual content structure of the notes (sections, subsections, key points)
''';

    try {
      final response = await _model.generateContent([Content.text(systemInstructions)]);
      final text = response.text ?? '';
      
      // Try to parse JSON from response
      Map<String, dynamic> mindMapStructure;
      
      // First, try to find and parse JSON object
      try {
        // Look for JSON code blocks
        final jsonBlockMatch = RegExp(r'```(?:json)?\s*(\{[\s\S]*?\})\s*```', dotAll: true).firstMatch(text);
        final jsonString = jsonBlockMatch?.group(1) ?? text;
        
        // Try to find JSON object in the text
        final jsonStart = jsonString.indexOf('{');
        final jsonEnd = jsonString.lastIndexOf('}');
        
        if (jsonStart != -1 && jsonEnd != -1 && jsonEnd > jsonStart) {
          final extractedJson = jsonString.substring(jsonStart, jsonEnd + 1);
          final parsed = json.decode(extractedJson) as Map<String, dynamic>;
          
          // Extract mindMap structure
          if (parsed.containsKey('mindMap')) {
            mindMapStructure = parsed['mindMap'] as Map<String, dynamic>;
            // Ensure it has required fields
            mindMapStructure['id'] = mindMapStructure['id'] ?? 'root';
            mindMapStructure['title'] = mindMapStructure['title'] ?? topic;
            mindMapStructure['children'] = mindMapStructure['children'] ?? [];
          } else if (parsed.containsKey('id') || parsed.containsKey('title')) {
            // Direct structure
            mindMapStructure = parsed;
            mindMapStructure['id'] = mindMapStructure['id'] ?? 'root';
            mindMapStructure['title'] = mindMapStructure['title'] ?? topic;
            mindMapStructure['children'] = mindMapStructure['children'] ?? [];
          } else {
            throw FormatException('Invalid JSON structure');
          }
        } else {
          throw FormatException('No JSON found');
        }
      } catch (e) {
        // Fallback: parse from text using regex and create structure
        mindMapStructure = _parseMindMapFromText(text, topic);
      }
      
      // Ensure we have at least some children
      if ((mindMapStructure['children'] as List?)?.isEmpty ?? true) {
        // Create default structure based on notes
        mindMapStructure['children'] = _createDefaultStructure(notes, topic);
      }
      
      // Determine best layout style using AI
      final layoutAgent = MindMapLayoutAgent(_model);
      final layoutInfo = await layoutAgent.determineBestLayout(
        topic: topic,
        studyLevel: studyLevel,
        mindMapStructure: mindMapStructure,
        educationType: educationType.isNotEmpty ? educationType : null,
      );
      
      // Generate image using Imagen if service is available
      String? imageUrl;
      final imagenService = _imagenService;
      if (imagenService != null) {
        try {
          imageUrl = await imagenService.generateMindMapImage(
            topic: topic,
            mindMapStructure: mindMapStructure,
            educationType: educationType.isNotEmpty ? educationType : null,
          );
          // If image generation was successful, store the URL
          if (imageUrl != null && imageUrl.isNotEmpty) {
            mindMapStructure['imageUrl'] = imageUrl;
          }
        } catch (e) {
          // Continue without image if generation fails
          // Image generation is optional, so we continue with structure only
        }
      }
      
      return {
        'mindMap': {
          ...mindMapStructure,
          'layout': layoutInfo,
          if (imageUrl != null) 'imageUrl': imageUrl,
        }
      };
    } catch (e) {
      return {
        'mindMap': {
          'id': 'root',
          'title': topic,
          'description': 'Error generating mind map',
          'children': [],
        },
        'error': e.toString(),
      };
    }
  }

  Map<String, dynamic> _parseMindMapFromText(String text, String topic) {
    // Try to extract structure from text
    final lines = text.split('\n').where((l) => l.trim().isNotEmpty && 
        !l.trim().startsWith('#') && 
        !l.trim().startsWith('```')).toList();
    
    final children = <Map<String, dynamic>>[];
    int nodeId = 1;
    
    for (final line in lines.take(15)) {
      final trimmed = line.trim();
      if (trimmed.length > 3 && !trimmed.startsWith('{') && !trimmed.startsWith('}')) {
        // Extract title (remove markdown, bullets, etc.)
        String title = trimmed
            .replaceAll(RegExp(r'^[-*•]\s*'), '')
            .replaceAll(RegExp(r'^\d+\.\s*'), '')
            .replaceAll(RegExp(r'["'']'), '')
            .trim();
        
        if (title.length > 50) {
          title = '${title.substring(0, 47)}...';
        }
        
        if (title.isNotEmpty) {
          children.add({
            'id': 'node$nodeId',
            'title': title,
            'description': title,
            'children': [],
          });
          nodeId++;
        }
      }
    }
    
    return {
      'id': 'root',
      'title': topic,
      'description': 'Main topic',
      'children': children.isEmpty ? _createDefaultStructure('', topic) : children,
    };
  }
  
  List<Map<String, dynamic>> _createDefaultStructure(String notes, String topic) {
    // Create a basic structure from notes if available
    if (notes.isEmpty) {
      return [
        {
          'id': 'node1',
          'title': 'Key Concepts',
          'children': [],
        },
        {
          'id': 'node2',
          'title': 'Applications',
          'children': [],
        },
        {
          'id': 'node3',
          'title': 'Examples',
          'children': [],
        },
      ];
    }
    
    // Extract key sections from notes
    final sections = <String>[];
    final lines = notes.split('\n');
    
    for (final line in lines) {
      if (line.trim().startsWith('## ')) {
        final section = line.trim().substring(3).trim();
        if (section.isNotEmpty && section.length < 40) {
          sections.add(section);
        }
      } else if (line.trim().startsWith('# ')) {
        final section = line.trim().substring(2).trim();
        if (section.isNotEmpty && section.length < 40 && section != topic) {
          sections.add(section);
        }
      }
    }
    
    if (sections.isEmpty) {
      // Fallback to default
      return _createDefaultStructure('', topic);
    }
    
    return sections.take(8).toList().asMap().entries.map((entry) {
      return {
        'id': 'node${entry.key + 1}',
        'title': entry.value as String,
        'children': <Map<String, dynamic>>[],
      };
    }).toList();
  }

  /// Extract exam board from education type string
  String _extractExamBoard(String educationType) {
    final lower = educationType.toLowerCase();
    if (lower.contains('edexcel')) return 'Edexcel';
    if (lower.contains('aqa')) return 'AQA';
    if (lower.contains('ocr')) return 'OCR';
    if (lower.contains('cambridge')) return 'Cambridge';
    if (lower.contains('wjec')) return 'WJEC';
    if (lower.contains('cie')) return 'CIE';
    if (lower.contains('ib')) return 'IB';
    if (lower.contains('ap')) return 'AP';
    return '';
  }
}
