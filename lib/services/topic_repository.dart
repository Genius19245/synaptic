import 'package:flutter/foundation.dart';

import '../models/saved_topic.dart';
import '../models/study_content.dart';
import 'firebase_auth_service.dart';
import 'firestore_service.dart';
import 'topic_storage.dart';

/// Single place for saved topics: uses Firestore when user is signed in, otherwise local storage.
class TopicRepository {
  TopicRepository._();

  static bool get _isSignedIn => FirebaseAuthService.currentUser != null;

  static Future<List<SavedTopic>> getTopics() async {
    if (_isSignedIn) {
      try {
        return await FirestoreService.getTopics();
      } catch (_) {
        return await TopicStorage.getTopics();
      }
    }
    return await TopicStorage.getTopics();
  }

  /// Saves topic metadata and optionally full AI-generated study content (notes, flashcards, etc.).
  static Future<void> saveTopic(SavedTopic topic, {StudyContent? content}) async {
    final contentMap = content?.toJson();
    if (_isSignedIn) {
      try {
        await FirestoreService.saveTopic(topic, content: contentMap);
        return;
      } catch (e, st) {
        assert(() {
          // ignore: avoid_print
          print('Firestore saveTopic failed: $e\n$st');
          return true;
        }());
        debugPrint('TopicRepository: Firestore save failed, using local storage: $e');
      }
    }
    await TopicStorage.saveTopic(topic, content: contentMap);
  }

  /// Loads stored study content for a topic. Returns null if none saved (e.g. legacy topic).
  static Future<StudyContent?> getTopicContent(String topicId) async {
    Map<String, dynamic>? contentMap;
    if (_isSignedIn) {
      try {
        contentMap = await FirestoreService.getTopicContent(topicId);
      } catch (_) {
        contentMap = await TopicStorage.getTopicContent(topicId);
      }
    } else {
      contentMap = await TopicStorage.getTopicContent(topicId);
    }
    if (contentMap == null) return null;
    try {
      return StudyContent.fromJson(contentMap);
    } catch (_) {
      return null;
    }
  }

  static Future<void> deleteTopic(String id) async {
    if (_isSignedIn) {
      try {
        await FirestoreService.deleteTopic(id);
        return;
      } catch (_) {}
    }
    await TopicStorage.deleteTopic(id);
  }
}
