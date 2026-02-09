import 'dart:convert';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:http/http.dart' as http;

/// Agent for searching the web to gather additional information about topics
class WebSearchAgent {
  final GenerativeModel _model;
  final String? _googleSearchApiKey;
  final String? _googleSearchEngineId;

  WebSearchAgent(
    this._model, {
    String? googleSearchApiKey,
    String? googleSearchEngineId,
  })  : _googleSearchApiKey = googleSearchApiKey,
        _googleSearchEngineId = googleSearchEngineId;

  /// Search the web for information about a topic at a specific education level
  Future<Map<String, dynamic>> searchWeb({
    required String topic,
    required String studyLevel,
    String? educationType,
    int maxResults = 5,
  }) async {
    try {
      // Build search query with education context
      final query = _buildSearchQuery(topic, studyLevel, educationType);

      // Perform web search
      final searchResults = await _performWebSearch(query, maxResults);

      // Process and summarize results using AI
      final summary = await _summarizeSearchResults(
        topic: topic,
        studyLevel: studyLevel,
        educationType: educationType,
        searchResults: searchResults,
      );

      return {
        'success': true,
        'topic': topic,
        'studyLevel': studyLevel,
        'searchQuery': query,
        'results': searchResults,
        'summary': summary,
        'sources': searchResults.map((r) => r['url'] as String).toList(),
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
        'topic': topic,
        'studyLevel': studyLevel,
      };
    }
  }

  /// Build an optimized search query based on topic and education level
  /// Prioritizes SaveMyExams for UK curriculum content
  String _buildSearchQuery(String topic, String studyLevel, String? educationType) {
    final buffer = StringBuffer();
    
    // Prioritize SaveMyExams for UK curriculum
    final isUKCurriculum = educationType != null && (
      educationType.toLowerCase().contains('gcse') ||
      educationType.toLowerCase().contains('a-level') ||
      educationType.toLowerCase().contains('alevel') ||
      educationType.toLowerCase().contains('edexcel') ||
      educationType.toLowerCase().contains('aqa') ||
      educationType.toLowerCase().contains('ocr')
    );
    
    if (isUKCurriculum) {
      buffer.write('site:savemyexams.co.uk ');
    }
    
    buffer.write(topic);

    // Add education level context
    if (studyLevel.toLowerCase().contains('beginner') ||
        studyLevel.toLowerCase().contains('elementary')) {
      buffer.write(' beginner introduction basics');
    } else if (studyLevel.toLowerCase().contains('intermediate') ||
        studyLevel.toLowerCase().contains('middle')) {
      buffer.write(' intermediate explanation');
    } else if (studyLevel.toLowerCase().contains('advanced') ||
        studyLevel.toLowerCase().contains('university')) {
      buffer.write(' advanced detailed');
    }

    // Add education type context
    if (educationType != null) {
      if (educationType.toLowerCase().contains('a-level') ||
          educationType.toLowerCase().contains('alevel')) {
        buffer.write(' A-Level');
      } else if (educationType.toLowerCase().contains('gcse')) {
        buffer.write(' GCSE');
      } else if (educationType.toLowerCase().contains('ib')) {
        buffer.write(' IB International Baccalaureate');
      } else if (educationType.toLowerCase().contains('ap')) {
        buffer.write(' AP Advanced Placement');
      }
    }

    // Add SaveMyExams as additional search term if not already site-restricted
    if (!isUKCurriculum) {
      buffer.write(' savemyexams');
    }
    
    buffer.write(' educational study guide revision notes');
    return buffer.toString();
  }

  /// Perform web search using Google Custom Search API or fallback to DuckDuckGo
  Future<List<Map<String, dynamic>>> _performWebSearch(
    String query,
    int maxResults,
  ) async {
    // Try Google Custom Search API if credentials are available
    if (_googleSearchApiKey != null && _googleSearchEngineId != null) {
      try {
        return await _googleCustomSearch(query, maxResults);
      } catch (e) {
        // Fallback to alternative method
        // Google Custom Search failed, will use fallback
      }
    }

    // Fallback: Use DuckDuckGo Instant Answer API or web scraping
    return await _duckDuckGoSearch(query, maxResults);
  }

  /// Google Custom Search API
  Future<List<Map<String, dynamic>>> _googleCustomSearch(
    String query,
    int maxResults,
  ) async {
    final url = Uri.parse(
      'https://www.googleapis.com/customsearch/v1?'
      'key=$_googleSearchApiKey&'
      'cx=$_googleSearchEngineId&'
      'q=${Uri.encodeComponent(query)}&'
      'num=${maxResults.clamp(1, 10)}',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final items = data['items'] as List? ?? [];

      return items.map((item) {
        return {
          'title': item['title'] as String? ?? '',
          'url': item['link'] as String? ?? '',
          'snippet': item['snippet'] as String? ?? '',
          'source': 'Google',
        };
      }).toList();
    } else {
      throw Exception('Google Search API error: ${response.statusCode}');
    }
  }

  /// DuckDuckGo search fallback (using HTML scraping or API)
  Future<List<Map<String, dynamic>>> _duckDuckGoSearch(
    String query,
    int maxResults,
  ) async {
    // Use DuckDuckGo Instant Answer API
    final url = Uri.parse(
      'https://api.duckduckgo.com/?'
      'q=${Uri.encodeComponent(query)}&'
      'format=json&'
      'no_html=1&'
      'skip_disambig=1',
    );

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final results = <Map<String, dynamic>>[];

        // Extract Abstract
        if (data['Abstract'] != null && data['Abstract'].toString().isNotEmpty) {
          results.add({
            'title': data['Heading'] as String? ?? query,
            'url': data['AbstractURL'] as String? ?? '',
            'snippet': data['Abstract'] as String? ?? '',
            'source': 'DuckDuckGo',
          });
        }

        // Extract Related Topics
        if (data['RelatedTopics'] != null) {
          final related = data['RelatedTopics'] as List;
          for (var topic in related.take(maxResults - results.length)) {
            if (topic is Map && topic['Text'] != null) {
              results.add({
                'title': topic['Text']
                    .toString()
                    .split('.')
                    .first
                    .substring(0, topic['Text'].toString().split('.').first.length.clamp(0, 100)),
                'url': topic['FirstURL'] as String? ?? '',
                'snippet': topic['Text'] as String? ?? '',
                'source': 'DuckDuckGo',
              });
            }
          }
        }

        return results.take(maxResults).toList();
      }
    } catch (e) {
      // DuckDuckGo search failed, will use fallback
    }

    // Ultimate fallback: Use Gemini's knowledge (no actual web search)
    return [
      {
        'title': 'Information about $query',
        'url': '',
        'snippet':
            'Web search is not configured. Please provide Google Custom Search API credentials for full web search functionality.',
        'source': 'Fallback',
      }
    ];
  }

  /// Summarize and process search results using AI
  Future<String> _summarizeSearchResults({
    required String topic,
    required String studyLevel,
    String? educationType,
    required List<Map<String, dynamic>> searchResults,
  }) async {
    if (searchResults.isEmpty) {
      return 'No search results found for this topic.';
    }

    // Build context from search results
    final context = searchResults
        .map((r) => 'Title: ${r['title']}\nSnippet: ${r['snippet']}\nURL: ${r['url']}')
        .join('\n\n');

    final educationContext = educationType != null
        ? 'Education Type: $educationType. '
        : '';
    
    final prompt = '''
You are an educational content expert. I've searched the web for information about "$topic" at the $studyLevel level. $educationContext

Here are the search results:

$context

Please provide a comprehensive summary that:
1. Synthesizes the key information from these sources
2. Is appropriate for $studyLevel level
3. Highlights the most important concepts and details
4. Maintains accuracy and educational value
5. Is formatted for study purposes

Provide a well-structured summary with clear sections.
''';

    try {
      final response = await _model.generateContent([Content.text(prompt)]);
      return response.text ?? 'Unable to generate summary from search results.';
    } catch (e) {
      return 'Error summarizing search results: $e';
    }
  }
}
