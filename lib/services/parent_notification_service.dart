import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/api_keys.dart';
import 'storage/storage_keys.dart';

/// Saves parent email for this user and sends notifications via email (e.g. SendGrid).
/// The saved email is used for daily notifications and for "Notify parent" from topic share.
/// Set SendGrid keys in lib/core/config/api_keys.dart.
class ParentNotificationService {
  ParentNotificationService._();

  static const String _keyParentEmail = StorageKeys.parentEmail;

  // --- Saved parent email (used for this user, including daily use) ---
  static Future<String?> getSavedParentEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyParentEmail);
  }

  static Future<void> setSavedParentEmail(String email) async {
    final e = email.trim();
    if (e.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyParentEmail, e);
  }

  // --- Email (SendGrid) ---
  static String get _sendGridKey => ApiKeys.sendGridApiKey;
  static String get _sendGridFrom => ApiKeys.sendGridFrom;
  static bool get _hasSendGridConfig => _sendGridKey.isNotEmpty && _sendGridFrom.isNotEmpty;

  /// Sends a test "Hello" email to the given address.
  static Future<bool> sendTestEmail(String toEmail) async {
    final email = toEmail.trim();
    if (email.isEmpty) return false;
    if (!_hasSendGridConfig) return false;
    return _sendEmail(
      to: email,
      subject: 'Hello from Synaptiq',
      body: 'Hello! This is a test email from Synaptiq. Your parent notification email is set up.',
    );
  }

  /// Sends an achievement notification email to the parent.
  static Future<bool> sendAchievementEmail({
    required String toEmail,
    required String studentTopic,
    String category = '',
  }) async {
    final email = toEmail.trim();
    if (email.isEmpty) return false;
    if (!_hasSendGridConfig) return false;
    final body = category.isNotEmpty
        ? 'Synaptiq: Your learner explored "$studentTopic" ($category). Where concepts connect.'
        : 'Synaptiq: Your learner explored "$studentTopic". Where concepts connect.';
    return _sendEmail(
      to: email,
      subject: 'Synaptiq: $studentTopic',
      body: body,
    );
  }

  static Future<bool> _sendEmail({
    required String to,
    required String subject,
    required String body,
  }) async {
    final url = Uri.parse('https://api.sendgrid.com/v3/mail/send');
    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Bearer $_sendGridKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'personalizations': [
          {'to': [{'email': to}]}
        ],
        'from': {'email': _sendGridFrom, 'name': 'Synaptiq'},
        'subject': subject,
        'content': [
          {'type': 'text/plain', 'value': body},
        ],
      }),
    );
    return response.statusCode >= 200 && response.statusCode < 300;
  }

  // --- SMS (Twilio, optional) ---
  static String get _accountSid => const String.fromEnvironment('TWILIO_ACCOUNT_SID', defaultValue: '');
  static String get _authToken => const String.fromEnvironment('TWILIO_AUTH_TOKEN', defaultValue: '');
  static String get _fromNumber => const String.fromEnvironment('TWILIO_FROM', defaultValue: '');
  static bool get _hasTwilioConfig =>
      _accountSid.isNotEmpty && _authToken.isNotEmpty && _fromNumber.isNotEmpty;

  static Future<bool> sendTestSms(String toPhoneNumber) async {
    final phone = toPhoneNumber.trim();
    if (phone.isEmpty) return false;
    if (!_hasTwilioConfig) return false;
    final url = Uri.parse(
      'https://api.twilio.com/2010-04-01/Accounts/$_accountSid/Messages.json',
    );
    final credentials = base64Encode(utf8.encode('$_accountSid:$_authToken'));
    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Basic $credentials',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {'To': phone, 'From': _fromNumber, 'Body': 'Hello'},
    );
    return response.statusCode >= 200 && response.statusCode < 300;
  }

  static Future<bool> sendAchievementSms({
    required String toPhoneNumber,
    required String studentTopic,
    String category = '',
  }) async {
    final phone = toPhoneNumber.trim();
    if (phone.isEmpty) return false;
    if (!_hasTwilioConfig) return false;
    final body = category.isNotEmpty
        ? 'Synaptiq: Your learner explored "$studentTopic" ($category). Where concepts connect.'
        : 'Synaptiq: Your learner explored "$studentTopic". Where concepts connect.';
    final url = Uri.parse(
      'https://api.twilio.com/2010-04-01/Accounts/$_accountSid/Messages.json',
    );
    final credentials = base64Encode(utf8.encode('$_accountSid:$_authToken'));
    final response = await http.post(
      url,
      headers: {
        'Authorization': 'Basic $credentials',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: {'To': phone, 'From': _fromNumber, 'Body': body},
    );
    return response.statusCode >= 200 && response.statusCode < 300;
  }
}
