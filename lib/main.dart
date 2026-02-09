import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'screens/auth_screen.dart';
import 'screens/synaptiq_screen.dart';
import 'screens/chat_page.dart';
import 'screens/gemini_test_screen.dart';
import 'screens/agentic_ai_screen.dart';
import 'services/firebase_auth_service.dart';
import 'theme/synaptiq_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: SynaptiqTheme.appName,
      debugShowCheckedModeBanner: false,
      theme: SynaptiqTheme.lightTheme,
      darkTheme: SynaptiqTheme.darkTheme,
      themeMode: ThemeMode.dark,
      home: StreamBuilder(
        stream: FirebaseAuthService.authStateChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasData && snapshot.data != null) {
            return const SynaptiqScreen();
          }
          return const AuthScreen();
        },
      ),
      routes: {
        '/gemini-test': (context) => const GeminiTestScreen(),
        '/chat': (context) => const ChatPage(),
        '/agentic-ai': (context) => const AgenticAIScreen(),
      },
    );
  }
}
