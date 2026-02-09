import 'package:flutter/material.dart';

import '../services/ai/gemini_service.dart';

/// Simple test screen to test Gemini 3 integration
class GeminiTestScreen extends StatefulWidget {
  const GeminiTestScreen({super.key});

  @override
  State<GeminiTestScreen> createState() => _GeminiTestScreenState();
}

class _GeminiTestScreenState extends State<GeminiTestScreen> {
  final TextEditingController _apiKeyController = TextEditingController();
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _responseController = TextEditingController();

  GeminiService? _geminiService;
  bool _isLoading = false;
  String _status = 'Enter your API key to start';

  @override
  void dispose() {
    _apiKeyController.dispose();
    _promptController.dispose();
    _responseController.dispose();
    super.dispose();
  }

  void _initializeGemini() {
    final apiKey = _apiKeyController.text.trim();
    if (apiKey.isEmpty) {
      setState(() {
        _status = 'Please enter a valid API key';
      });
      return;
    }

    try {
      _geminiService = GeminiService(apiKey: apiKey);
      setState(() {
        _status = 'Gemini service initialized successfully!';
      });
    } catch (e) {
      setState(() {
        _status = 'Error initializing Gemini: $e';
      });
    }
  }

  Future<void> _testGemini() async {
    if (_geminiService == null) {
      setState(() {
        _status = 'Please initialize Gemini service first';
      });
      return;
    }

    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) {
      setState(() {
        _status = 'Please enter a prompt';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _status = 'Sending request to Gemini...';
      _responseController.clear();
    });

    try {
      final response = await _geminiService!.testGemini(prompt);
      setState(() {
        _responseController.text = response;
        _status = 'Response received successfully!';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _testStreaming() async {
    if (_geminiService == null) {
      setState(() {
        _status = 'Please initialize Gemini service first';
      });
      return;
    }

    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) {
      setState(() {
        _status = 'Please enter a prompt';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _status = 'Streaming response from Gemini...';
      _responseController.clear();
    });

    try {
      final stream = _geminiService!.generateStream(prompt);
      await for (final chunk in stream) {
        setState(() {
          _responseController.text += chunk;
        });
      }
      setState(() {
        _status = 'Streaming completed!';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Error: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gemini 3 Test'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildApiKeyCard(),
            const SizedBox(height: 16),
            _buildPromptCard(),
            const SizedBox(height: 16),
            _buildStatusCard(),
            const SizedBox(height: 16),
            Expanded(child: _buildResponseCard()),
          ],
        ),
      ),
    );
  }

  Widget _buildApiKeyCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'API Key',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _apiKeyController,
              decoration: const InputDecoration(
                hintText: 'Enter your Gemini API key',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              obscureText: true,
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _initializeGemini,
              child: const Text('Initialize Gemini'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPromptCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Test Prompt',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _promptController,
              decoration: const InputDecoration(
                hintText: 'Enter your test prompt here...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _testGemini,
                    child: const Text('Test (Simple)'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _testStreaming,
                    child: const Text('Test (Streaming)'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _isLoading ? Colors.blue.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        _status,
        style: TextStyle(
          color: _isLoading ? Colors.blue : Colors.grey.shade700,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildResponseCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Response',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TextField(
                controller: _responseController,
                decoration: const InputDecoration(
                  hintText: 'Response will appear here...',
                  border: OutlineInputBorder(),
                ),
                maxLines: null,
                expands: true,
                readOnly: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
