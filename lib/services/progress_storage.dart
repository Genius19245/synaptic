import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'storage/storage_keys.dart';

/// Storage for topic progress data (test scores, etc.)
class ProgressStorage {
  ProgressStorage._();
  static const String _keyProgress = StorageKeys.progress;

  static Future<SharedPreferences> get _prefs async =>
      await SharedPreferences.getInstance();

  /// Save test score for a topic
  static Future<void> saveTestScore(String topicId, int score, DateTime timestamp) async {
    final prefs = await _prefs;
    final progressData = await getProgressData();
    
    if (!progressData.containsKey(topicId)) {
      progressData[topicId] = {
        'testScores': [],
        'latestScore': null,
        'averageScore': null,
      };
    }
    
    final topicProgress = progressData[topicId]!;
    final testScores = (topicProgress['testScores'] as List?) ?? [];
    testScores.add({
      'score': score,
      'timestamp': timestamp.millisecondsSinceEpoch,
    });
    
    // Calculate average
    final scores = testScores.map((s) => s['score'] as int).toList();
    final average = scores.reduce((a, b) => a + b) / scores.length;
    
    progressData[topicId] = {
      'testScores': testScores,
      'latestScore': score,
      'averageScore': average.round(),
      'lastUpdated': timestamp.millisecondsSinceEpoch,
    };
    
    await prefs.setString(_keyProgress, jsonEncode(progressData));
  }

  /// Get progress data for all topics
  static Future<Map<String, dynamic>> getProgressData() async {
    final prefs = await _prefs;
    final jsonStr = prefs.getString(_keyProgress);
    if (jsonStr == null) return {};
    
    try {
      return Map<String, dynamic>.from(jsonDecode(jsonStr) as Map);
    } catch (_) {
      return {};
    }
  }

  /// Get latest test score for a topic
  static Future<int?> getLatestTestScore(String topicId) async {
    final progressData = await getProgressData();
    final topicProgress = progressData[topicId];
    if (topicProgress == null) return null;
    return topicProgress['latestScore'] as int?;
  }

  /// Get average test score for a topic
  static Future<int?> getAverageTestScore(String topicId) async {
    final progressData = await getProgressData();
    final topicProgress = progressData[topicId];
    if (topicProgress == null) return null;
    return topicProgress['averageScore'] as int?;
  }

  /// Get all test scores for a topic (for charts)
  static Future<List<Map<String, dynamic>>> getTestScoresHistory(String topicId) async {
    final progressData = await getProgressData();
    final topicProgress = progressData[topicId];
    if (topicProgress == null) return [];
    
    final testScores = topicProgress['testScores'] as List?;
    if (testScores == null) return [];
    
    return testScores
        .map((s) => Map<String, dynamic>.from(s as Map))
        .toList();
  }
}
