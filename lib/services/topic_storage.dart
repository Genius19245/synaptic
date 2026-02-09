import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/saved_topic.dart';

import 'storage/storage_keys.dart';

/// Local storage for saved topics. Uses shared_preferences (IndexedDB-like on web).
/// Replace with Firebase when integrated.
class TopicStorage {
  TopicStorage._();
  static const String _keyTopics = StorageKeys.topics;

  static const String _keyContents = StorageKeys.topicContents;

  static Future<SharedPreferences> get _prefs async =>
      await SharedPreferences.getInstance();

  static Future<void> saveTopic(SavedTopic topic, {Map<String, dynamic>? content}) async {
    final prefs = await _prefs;
    final list = await getTopics();
    final updated = [
      topic,
      ...list.where((t) => t.id != topic.id),
    ];
    final encoded = updated.map((t) => jsonEncode(t.toJson())).toList();
    await prefs.setStringList(_keyTopics, encoded);
    if (content != null) {
      final map = await _getContentsMap(prefs);
      map[topic.id] = content;
      await prefs.setString(_keyContents, jsonEncode(map));
    }
  }

  static Future<Map<String, dynamic>> _getContentsMap(SharedPreferences prefs) async {
    final raw = prefs.getString(_keyContents);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return {};
    }
  }

  static Future<Map<String, dynamic>?> getTopicContent(String topicId) async {
    final prefs = await _prefs;
    final map = await _getContentsMap(prefs);
    final content = map[topicId];
    if (content is! Map<String, dynamic>) return null;
    return content;
  }

  static Future<List<SavedTopic>> getTopics() async {
    final prefs = await _prefs;
    final list = prefs.getStringList(_keyTopics);
    if (list == null || list.isEmpty) return [];
    return list
        .map((s) {
          try {
            return SavedTopic.fromJson(
                Map<String, dynamic>.from(jsonDecode(s) as Map));
          } catch (_) {
            return null;
          }
        })
        .whereType<SavedTopic>()
        .toList()
      ..sort((a, b) => b.createdAtMillis.compareTo(a.createdAtMillis));
  }

  static Future<void> deleteTopic(String id) async {
    final prefs = await _prefs;
    final list = await getTopics();
    final updated = list.where((t) => t.id != id).toList();
    final encoded = updated.map((t) => jsonEncode(t.toJson())).toList();
    await prefs.setStringList(_keyTopics, encoded);
    final map = await _getContentsMap(prefs);
    if (map.remove(id) != null) {
      await prefs.setString(_keyContents, jsonEncode(map));
    }
  }
}
