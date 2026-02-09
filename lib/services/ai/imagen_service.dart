import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:http/http.dart' as http;

import 'config/ai_config.dart';

/// Service for generating images using Firebase AI (reference: agentic_text_demo pattern).
/// Tries [FirebaseAI.vertexAI()] first (Vertex AI Imagen), then [FirebaseAI.googleAI()], then REST.
/// Requires Firebase.initializeApp() and Imagen enabled in your Firebase/Vertex project.
class ImagenService {
  ImagenService({String? apiKey}) : _apiKey = apiKey {
    // 1) Try Vertex AI Imagen first (reference: FirebaseAI.vertexAI().imagenModel)
    try {
      final vertex = FirebaseAI.vertexAI();
      _imagenModel = vertex.imagenModel(
        model: 'imagen-3.0-generate-002',
        generationConfig: ImagenGenerationConfig(numberOfImages: 1),
      );
      _generativeModel = vertex.generativeModel(model: AIConfig.geminiModel);
      if (kDebugMode) {
        // ignore: avoid_print
        print(
          'ImagenService: Using Vertex AI Imagen (imagen-3.0-generate-002)',
        );
      }
      return;
    } catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('ImagenService: Vertex AI not available: $e');
      }
    }
    // 2) Fall back to Google AI (Gemini Developer API)
    try {
      final ai = FirebaseAI.googleAI();
      _generativeModel = ai.generativeModel(model: AIConfig.geminiModel);
      _imagenModel = ai.imagenModel(
        model: AIConfig.imagenModel,
        generationConfig: ImagenGenerationConfig(
          numberOfImages: 1,
          aspectRatio: ImagenAspectRatio.square1x1,
          imageFormat: ImagenFormat.jpeg(compressionQuality: 85),
        ),
        safetySettings: ImagenSafetySettings(
          ImagenSafetyFilterLevel.blockMediumAndAbove,
          ImagenPersonFilterLevel.allowAdult,
        ),
      );
      if (kDebugMode) {
        // ignore: avoid_print
        print(
          'ImagenService: Using Google AI Imagen (${AIConfig.imagenModel})',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('ImagenService: Google AI Imagen init failed: $e');
      }
      _generativeModel = null;
      _imagenModel = null;
    }
  }

  GenerativeModel? _generativeModel;
  ImagenModel? _imagenModel;
  final String? _apiKey;

  bool get _useFirebase => _generativeModel != null && _imagenModel != null;

  /// Generate an image from a prompt without Gemini enhancement. Tries Firebase Imagen first, then REST if available.
  /// Use this for brain dump facts so the fact's imagePrompt is sent directly to Imagen.
  Future<Map<String, dynamic>> generateImageDirect({
    required String prompt,
  }) async {
    String? imageUrl = await _generateImageWithFirebaseImagen(prompt);
    if (imageUrl == null && _apiKey != null && _apiKey.isNotEmpty) {
      imageUrl = await _generateImageWithImagenRest(prompt);
    }
    return {
      'success': imageUrl != null,
      'prompt': prompt,
      if (imageUrl != null) 'imageUrl': imageUrl,
      if (imageUrl == null)
        'error': 'Image generation failed (Firebase Imagen and REST fallback)',
    };
  }

  /// Generate an image from a text prompt using Firebase AI (Gemini for description, Imagen for image).
  /// When Firebase is unavailable or Imagen returns nothing, tries REST API if apiKey is set.
  Future<Map<String, dynamic>> generateImage({
    required String prompt,
    int numberOfImages = 1,
    String? aspectRatio,
    String? safetyFilterLevel,
  }) async {
    // Try REST directly when Firebase AI is not available but we have an API key
    if (!_useFirebase) {
      if (_apiKey != null && _apiKey.isNotEmpty) {
        final imageUrl = await _generateImageWithImagenRest(prompt);
        return {
          'success': imageUrl != null,
          'prompt': prompt,
          if (imageUrl != null) 'imageUrl': imageUrl,
          if (imageUrl == null)
            'error': 'Firebase AI not available and REST failed.',
        };
      }
      return {
        'success': false,
        'error':
            'Firebase AI not available. Initialize Firebase and enable Gemini/Imagen, or provide an API key for REST fallback.',
      };
    }
    try {
      final enhancedPrompt =
          '''
Generate a detailed, visual description for an image based on this prompt: "$prompt"

The description should be:
- Highly detailed and specific
- Include visual elements, colors, composition, style
- Suitable for image generation
- Professional and clear

Return only the image description, no additional text.
''';

      final response = await _generativeModel!.generateContent([
        Content.text(enhancedPrompt),
      ]);

      final imageDescription = response.text ?? prompt;

      String? imageUrl = await _generateImageWithFirebaseImagen(
        imageDescription,
      );
      if (imageUrl == null && _apiKey != null && _apiKey.isNotEmpty) {
        imageUrl = await _generateImageWithImagenRest(imageDescription);
      }
      return {
        'success': imageUrl != null,
        'description': imageDescription,
        'prompt': prompt,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (imageUrl == null) 'error': 'Imagen returned no image',
      };
    } catch (e) {
      // Try REST with original prompt on any error when we have API key
      if (_apiKey != null && _apiKey.isNotEmpty) {
        final imageUrl = await _generateImageWithImagenRest(prompt);
        if (imageUrl != null) {
          return {'success': true, 'prompt': prompt, 'imageUrl': imageUrl};
        }
      }
      return {'success': false, 'error': 'Error generating image: $e'};
    }
  }

  /// Generate a topic-specific hero image for the overview tab using Firebase AI.
  /// Uses Gemini to create a detailed image prompt, then Imagen to generate the image.
  /// Returns a data URL (base64) or null on failure.
  Future<String?> generateTopicOverviewImage({
    required String topic,
    String? category,
  }) async {
    try {
      final imagePrompt = await _generateImagePromptWithFirebase(
        topic: topic,
        category: category,
        kind: 'hero',
      );
      return await _generateImageWithFirebaseImagen(imagePrompt);
    } catch (_) {
      final fallbackPrompt =
          'Modern, inspiring educational illustration of "$topic". '
          'Clean, professional design. Visual metaphor style, vibrant colors, no text.';
      return await _generateImageWithFirebaseImagen(fallbackPrompt);
    }
  }

  /// Generate a mind map visualization image using Firebase AI (Gemini for prompt, Imagen for image).
  Future<String?> generateMindMapImage({
    required String topic,
    required Map<String, dynamic> mindMapStructure,
    String? educationType,
  }) async {
    try {
      final imagePrompt = await _generateMindMapPromptWithFirebase(
        topic: topic,
        mindMapStructure: mindMapStructure,
        educationType: educationType,
      );
      return await _generateImageWithFirebaseImagen(imagePrompt);
    } catch (_) {
      return null;
    }
  }

  /// Use Firebase AI Gemini to generate the image prompt text.
  Future<String> _generateImagePromptWithFirebase({
    required String topic,
    String? category,
    required String kind,
  }) async {
    if (!_useFirebase) {
      return 'Modern educational illustration representing $topic, clean design, vibrant colors, no text';
    }

    final promptRequest =
        '''
You are an expert at creating image prompts for educational content. Create a single, detailed prompt for generating an illustration that will appear as the hero image for a learning topic.

Topic: "$topic"
${category != null && category.isNotEmpty ? 'Context: $category / study level' : ''}

Requirements for the image:
- Clearly represents or symbolizes the topic "$topic" (e.g. for "momentum" show motion, mass, velocity; for "photosynthesis" show plant, sun, leaves)
- Modern, clean, educational style suitable for students
- Visual metaphor or conceptual illustration (not a literal photograph)
- Vibrant but clear colors, professional and inspiring
- No text or labels in the image
- Single coherent scene, well-composed
- Safe for all ages

Return ONLY the image generation prompt, one paragraph, under 150 words. No quotes or preamble.
''';

    final response = await _generativeModel!.generateContent([
      Content.text(promptRequest),
    ]);

    return response.text?.trim() ??
        'Modern educational illustration representing $topic, clean design, vibrant colors, no text';
  }

  /// Use Firebase AI Gemini to generate mind map image prompt.
  Future<String> _generateMindMapPromptWithFirebase({
    required String topic,
    required Map<String, dynamic> mindMapStructure,
    String? educationType,
  }) async {
    if (!_useFirebase) {
      return 'A professional educational mind map diagram for "$topic" with central node and hierarchical branches';
    }

    final promptGenerationRequest =
        '''
You are a visual design expert specializing in educational mind maps. Create a detailed, precise prompt for generating a mind map diagram image.

Topic: "$topic"
${educationType != null ? 'Education Level: $educationType' : ''}

Mind Map Structure:
${_formatMindMapStructure(mindMapStructure)}

Create a prompt that will generate a professional, educational mind map image with:
- Central node with topic "$topic" prominently displayed
- Clear hierarchical branching structure based on the mind map structure provided
- All node labels from the structure clearly visible and readable
- Professional color scheme suitable for education
- Readable text labels on ALL nodes (no missing text)
- Clean, modern design
- Educational diagram style (not artistic illustration)
- White or light background
- Clear connections between nodes
- Text should be large enough to read clearly
- Include all main branches and sub-branches from the structure

The image must show ALL text labels from the mind map structure clearly. Every node title must be visible and readable.

Return ONLY the image generation prompt, nothing else. Make it concise but detailed (under 500 words).
''';

    final promptResponse = await _generativeModel!.generateContent([
      Content.text(promptGenerationRequest),
    ]);

    return promptResponse.text?.trim() ??
        'A professional educational mind map diagram for "$topic" with central node and hierarchical branches';
  }

  /// Use the Imagen instance to generate an image: call [ImagenModel.generateImages] with the prompt.
  /// Returns a data URL or null if the instance is unavailable or generation fails.
  Future<String?> _generateWithImagenInstance(String prompt) async {
    final imagen = _imagenModel;
    if (imagen == null) {
      if (kDebugMode) {
        // ignore: avoid_print
        print(
          'ImagenService: No Imagen instance (Firebase init failed or Imagen not enabled)',
        );
      }
      return null;
    }
    try {
      final response = await imagen.generateImages(prompt);
      if (response.images.isEmpty) {
        if (kDebugMode) {
          // ignore: avoid_print
          print('ImagenService: Imagen returned no images');
        }
        return null;
      }
      final image = response.images.first;
      final mime = image.mimeType;
      // Reference pattern: bytesBase64Encoded is Uint8List (raw bytes); convert to base64 for data URL
      final raw = image.bytesBase64Encoded;
      if (raw.isEmpty) {
        if (kDebugMode) {
          // ignore: avoid_print
          print('ImagenService: Generated image bytes are empty');
        }
        return null;
      }
      final base64 = raw is String ? raw : base64Encode(raw);
      return 'data:$mime;base64,$base64';
    } catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('ImagenService: Imagen generateImages failed: $e');
      }
      return null;
    }
  }

  /// Generate image using the Imagen instance first, then REST fallback if configured.
  Future<String?> _generateImageWithFirebaseImagen(String prompt) async {
    final imageUrl = await _generateWithImagenInstance(prompt);
    if (imageUrl != null) return imageUrl;
    if (_apiKey != null && _apiKey.isNotEmpty) {
      return _generateImageWithImagenRest(prompt);
    }
    return null;
  }

  /// Fallback: generate image via REST. Tries Imagen 4 predict (Gemini API), then legacy endpoints.
  Future<String?> _generateImageWithImagenRest(String prompt) async {
    final r = await _tryImagen4Predict(prompt);
    if (r != null) return r;
    final s = await _tryImagen3GenerateImages(prompt);
    if (s != null) return s;
    return _tryImagen2Rest(prompt);
  }

  /// Gemini API Imagen 4 :predict endpoint (ai.google.dev). Uses x-goog-api-key and instances/parameters body.
  Future<String?> _tryImagen4Predict(String prompt) async {
    final key = _apiKey;
    if (key == null || key.isEmpty) return null;
    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/${AIConfig.imagenModel}:predict',
      );
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'x-goog-api-key': key},
        body: jsonEncode({
          'instances': [
            {'prompt': prompt},
          ],
          'parameters': {'sampleCount': 1, 'aspectRatio': '1:1'},
        }),
      );
      if (res.statusCode != 200) {
        if (kDebugMode) {
          // ignore: avoid_print
          print(
            'ImagenService: Imagen 4 predict status ${res.statusCode}: ${res.body}',
          );
        }
        return null;
      }
      final data = jsonDecode(res.body) as Map<String, dynamic>?;
      if (data == null) return null;
      final predictions = data['predictions'] as List?;
      if (predictions == null || predictions.isEmpty) return null;
      final first = predictions[0];
      if (first is! Map<String, dynamic>) return null;
      final b64 = first['bytesBase64Encoded'] as String?;
      if (b64 == null || b64.isEmpty) return null;
      return 'data:image/jpeg;base64,$b64';
    } catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('ImagenService: Imagen 4 predict error: $e');
      }
      return null;
    }
  }

  Future<String?> _tryImagen3GenerateImages(String prompt) async {
    if (_apiKey == null) return null;
    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/imagen-3.0-generate-001:generateImages?key=$_apiKey',
      );
      final response = await _httpPost(url, <String, dynamic>{
        'prompt': prompt,
        'numberOfImages': 1,
        'aspectRatio': '1:1',
        'safetyFilterLevel': 'block_some',
      });
      if (response != null) {
        final generatedImages = response['generatedImages'] as List?;
        if (generatedImages != null && generatedImages.isNotEmpty) {
          final first = generatedImages[0];
          if (first is Map<String, dynamic>) {
            final base64Image = first['bytesBase64Encoded'] as String?;
            if (base64Image != null) {
              return 'data:image/png;base64,$base64Image';
            }
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<String?> _tryImagen2Rest(String prompt) async {
    if (_apiKey == null) return null;
    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/imagen-2:generateImages?key=$_apiKey',
      );
      final response = await _httpPost(url, <String, dynamic>{
        'prompt': prompt,
        'numberOfImages': 1,
      });
      if (response != null) {
        final generatedImages = response['generatedImages'] as List?;
        if (generatedImages != null && generatedImages.isNotEmpty) {
          final first = generatedImages[0];
          if (first is Map<String, dynamic>) {
            final base64Image = first['bytesBase64Encoded'] as String?;
            if (base64Image != null) {
              return 'data:image/png;base64,$base64Image';
            }
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>?> _httpPost(
    Uri url,
    Map<String, dynamic> body,
  ) async {
    try {
      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>?;
      }
    } catch (_) {}
    return null;
  }

  String _formatMindMapStructure(Map<String, dynamic> structure) {
    final buffer = StringBuffer();
    buffer.writeln('Title: ${structure['title'] ?? 'Unknown'}');
    final children = structure['children'] as List?;
    if (children != null && children.isNotEmpty) {
      buffer.writeln('Main Branches:');
      for (final child in children) {
        if (child is Map<String, dynamic>) {
          final title = child['title'] as String? ?? '';
          buffer.writeln('  - $title');
          final subChildren = child['children'] as List?;
          if (subChildren != null && subChildren.isNotEmpty) {
            for (final subChild in subChildren) {
              if (subChild is Map<String, dynamic>) {
                final subTitle = subChild['title'] as String? ?? '';
                buffer.writeln('    - $subTitle');
              }
            }
          }
        }
      }
    }
    return buffer.toString();
  }
}
