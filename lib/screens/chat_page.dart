import 'package:flutter/material.dart';
import 'package:flutter_ai_toolkit/flutter_ai_toolkit.dart';
import 'package:firebase_ai/firebase_ai.dart';

/// Chat page using FirebaseProvider with googleAI()
/// Requires Gemini API to be enabled in Firebase Studio
class ChatPage extends StatelessWidget {
  const ChatPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('AI Chat - Gemini'),
          backgroundColor: Colors.deepPurple,
          foregroundColor: Colors.white,
        ),
        body: LlmChatView(
          provider: FirebaseProvider(
            model: FirebaseAI.googleAI().generativeModel(
              model: 'gemini-3-pro-preview',
            ),
          ),
        ),
      );
}
