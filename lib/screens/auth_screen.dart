import 'package:flutter/material.dart';

import '../services/firebase_auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/synaptiq_theme.dart';

/// Email/password sign-in and sign-up screen. On success, auth state updates and main shows SynaptiqScreen.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;
  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty) {
      _showError('Enter your email');
      return;
    }
    if (password.isEmpty) {
      _showError('Enter your password');
      return;
    }
    if (password.length < 6) {
      _showError('Password must be at least 6 characters');
      return;
    }

    setState(() => _loading = true);
    try {
      if (_isSignUp) {
        await FirebaseAuthService.signUpWithEmail(email: email, password: password);
        if (mounted) _showSuccess('Account created. You\'re signed in.');
      } else {
        await FirebaseAuthService.signInWithEmail(email: email, password: password);
        if (mounted) _showSuccess('Signed in.');
      }
      // Create/update user doc in Firestore so users/{uid} appears in the console
      await FirestoreService.ensureUserDocument();
      // Auth state will update and main.dart will show SynaptiqScreen
    } on Exception catch (e) {
      if (mounted) {
        final msg = e.toString().replaceFirst(RegExp(r'^\[.*?\]\s*'), '');
        _showError(msg.length > 80 ? 'Sign in failed. Check email and password.' : msg);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: SynaptiqTheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: SynaptiqTheme.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SynaptiqTheme.backgroundDark,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    SynaptiqTheme.appName,
                    style: SynaptiqTheme.displayMedium.copyWith(
                      color: SynaptiqTheme.accentCyan,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    SynaptiqTheme.tagline,
                    style: SynaptiqTheme.bodyStyle.copyWith(
                      color: SynaptiqTheme.textMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 48),
                  Text(
                    _isSignUp ? 'Create account' : 'Sign in',
                    style: SynaptiqTheme.headlineStyle.copyWith(
                      color: SynaptiqTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      hintText: 'you@example.com',
                      labelStyle: TextStyle(color: SynaptiqTheme.textMuted),
                      hintStyle: TextStyle(color: SynaptiqTheme.placeholderGrey),
                      filled: true,
                      fillColor: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.6),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: SynaptiqTheme.borderSubtle),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: SynaptiqTheme.borderSubtle),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: SynaptiqTheme.accentCyan, width: 1.5),
                      ),
                    ),
                    style: TextStyle(color: SynaptiqTheme.textPrimary, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      hintText: _isSignUp ? 'At least 6 characters' : 'Your password',
                      labelStyle: TextStyle(color: SynaptiqTheme.textMuted),
                      hintStyle: TextStyle(color: SynaptiqTheme.placeholderGrey),
                      filled: true,
                      fillColor: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.6),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: SynaptiqTheme.borderSubtle),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: SynaptiqTheme.borderSubtle),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: SynaptiqTheme.accentCyan, width: 1.5),
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                          color: SynaptiqTheme.textMuted,
                          size: 22,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    style: TextStyle(color: SynaptiqTheme.textPrimary, fontSize: 16),
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: _loading ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: SynaptiqTheme.primary,
                      foregroundColor: SynaptiqTheme.backgroundDark,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _loading
                        ? SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: SynaptiqTheme.backgroundDark,
                            ),
                          )
                        : Text(
                            _isSignUp ? 'Sign up' : 'Sign in',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => setState(() {
                              _isSignUp = !_isSignUp;
                            }),
                    child: Text(
                      _isSignUp
                          ? 'Already have an account? Sign in'
                          : 'Don\'t have an account? Sign up',
                      style: TextStyle(
                        color: SynaptiqTheme.accentCyan,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
