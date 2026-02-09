import 'package:firebase_ai/firebase_ai.dart';
import 'package:http/http.dart' as http;

/// Agent for extracting data from URLs, PDFs, and text
class DataExtractionAgent {
  final GenerativeModel _model;

  DataExtractionAgent(this._model);

  /// Extract content from a URL
  Future<Map<String, dynamic>> extractFromUrl(String url) async {
    try {
      // Fetch the URL content
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode != 200) {
        return {
          'success': false,
          'error': 'Failed to fetch URL: ${response.statusCode}',
        };
      }

      final htmlContent = response.body;
      
      // Use AI to extract and summarize key information
      final prompt = '''
Extract and summarize the key educational content from this webpage:

URL: $url
Content: ${htmlContent.length > 5000 ? htmlContent.substring(0, 5000) + '...' : htmlContent}

Provide:
1. Main topic/subject
2. Key concepts and definitions
3. Important examples
4. Summary of the content

Return as JSON:
{
  "topic": "main topic",
  "keyConcepts": ["concept1", "concept2"],
  "examples": ["example1", "example2"],
  "summary": "brief summary"
}
''';

      final aiResponse = await _model.generateContent([Content.text(prompt)]);
      final text = aiResponse.text ?? '';

      // Parse response (simplified - in production use proper JSON parsing)
      return {
        'success': true,
        'url': url,
        'rawContent': htmlContent,
        'extractedData': _parseExtractionResponse(text),
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Error extracting from URL: $e',
      };
    }
  }

  /// Extract content from PDF (requires PDF text extraction)
  Future<Map<String, dynamic>> extractFromPdf(String pdfPath) async {
    try {
      // Note: This is a placeholder - actual PDF extraction requires a PDF parsing library
      // In production, extract text from PDF first using a library like pdf_text
      // Then pass the extracted text to extractFromText()
      return {
        'success': false,
        'error': 'PDF extraction requires PDF parsing library. Please extract text first.',
        'note': 'Use a PDF library to extract text, then pass to extractFromText()',
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Error extracting from PDF: $e',
      };
    }
  }

  /// Extract and process text content
  Future<Map<String, dynamic>> extractFromText(String text) async {
    try {
      final prompt = '''
Extract and summarize key educational content from this text:

$text

Provide:
1. Main topic/subject
2. Key concepts and definitions
3. Important examples
4. Summary of the content

Return as JSON:
{
  "topic": "main topic",
  "keyConcepts": ["concept1", "concept2"],
  "examples": ["example1", "example2"],
  "summary": "brief summary",
  "notes": "formatted study notes"
}
''';

      final aiResponse = await _model.generateContent([Content.text(prompt)]);
      final extractedText = aiResponse.text ?? '';

      return {
        'success': true,
        'extractedData': _parseExtractionResponse(extractedText),
        'rawText': text,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Error extracting from text: $e',
      };
    }
  }

  /// Parse AI extraction response
  Map<String, dynamic> _parseExtractionResponse(String response) {
    // Try to extract JSON from response
    try {
      final jsonMatch = RegExp(r'\{[^}]+\}', dotAll: true).firstMatch(response);
      if (jsonMatch != null) {
        // In production, use proper JSON decoder
        // For now, return structured data
        return {
          'topic': _extractField(response, 'topic'),
          'keyConcepts': _extractListField(response, 'keyConcepts'),
          'examples': _extractListField(response, 'examples'),
          'summary': _extractField(response, 'summary'),
          'notes': _extractField(response, 'notes'),
          'rawResponse': response,
        };
      }
    } catch (e) {
      // Fallback parsing
    }

    // Fallback: return raw response
    return {
      'rawResponse': response,
      'topic': _extractTopicFromText(response),
      'summary': response.length > 500 ? response.substring(0, 500) : response,
    };
  }

  String _extractField(String text, String fieldName) {
    final pattern = RegExp('"$fieldName"\\s*:\\s*"([^"]+)"');
    final match = pattern.firstMatch(text);
    return match?.group(1) ?? '';
  }

  List<String> _extractListField(String text, String fieldName) {
    final pattern = RegExp('"$fieldName"\\s*:\\s*\\[([^\\]]+)\\]');
    final match = pattern.firstMatch(text);
    if (match == null) return [];
    
    final items = match.group(1)?.split(',') ?? [];
    return items
        .map((item) => item.trim().replaceAll('"', '').replaceAll('\n', ' '))
        .where((item) => item.isNotEmpty)
        .toList();
  }

  String _extractTopicFromText(String text) {
    // Try to find topic in first few lines
    final lines = text.split('\n').take(5).toList();
    for (final line in lines) {
      if (line.toLowerCase().contains('topic') ||
          line.toLowerCase().contains('subject')) {
        return line.trim();
      }
    }
    return lines.isNotEmpty ? lines[0].trim() : 'Unknown Topic';
  }
}
