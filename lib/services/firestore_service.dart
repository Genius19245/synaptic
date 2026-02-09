import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'firebase_auth_service.dart';
import '../models/saved_topic.dart';

/// Firestore access for user data. Uses the **(default)** database and collection `users/{userId}/topics` for saved topics.
/// In Firebase Console → Firestore → Data, open **(default)** (not "agenticai") to see the users collection.
/// Set Firestore security rules so only the owning user can read/write (see FIREBASE_SETUP.md).
class FirestoreService {
  FirestoreService._();
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static String? get _userId => FirebaseAuthService.currentUserId;

  static CollectionReference<Map<String, dynamic>> _topicsCollection() {
    final uid = _userId;
    if (uid == null || uid.isEmpty) {
      throw StateError('User must be signed in to use Firestore topics.');
    }
    return _firestore.collection('users').doc(uid).collection('topics');
  }

  /// Creates or updates the user document at users/{uid} so the collection appears in the console and is ready for topics.
  /// Call after sign-in and when the main screen loads (signed-in user).
  static Future<void> ensureUserDocument() async {
    final user = FirebaseAuthService.currentUser;
    if (user == null) return;
    final uid = user.uid;
    final email = user.email ?? '';
    try {
      await _firestore.collection('users').doc(uid).set({
        'email': email,
        'lastLoginAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e, st) {
      debugPrint('Firestore ensureUserDocument failed: $e');
      if (kDebugMode) {
        // ignore: avoid_print
        print('Firestore ensureUserDocument stack: $st');
      }
    }
  }

  /// Save a topic to Firestore (creates or overwrites by id).
  /// If [content] is provided, stores full AI-generated study content in the same document.
  static Future<void> saveTopic(SavedTopic topic, {Map<String, dynamic>? content}) async {
    await ensureUserDocument();
    final data = Map<String, dynamic>.from(topic.toJson());
    if (content != null && content.isNotEmpty) {
      data['content'] = content;
    }
    try {
      await _topicsCollection().doc(topic.id).set(data);
      if (content != null && kDebugMode) {
        debugPrint('Firestore: saved topic ${topic.id} with content (notes, flashcards, etc.)');
      }
    } catch (e, st) {
      debugPrint('Firestore saveTopic failed: $e');
      if (kDebugMode) {
        // ignore: avoid_print
        print('Firestore saveTopic stack: $st');
      }
      rethrow;
    }
  }

  /// Load stored study content for a topic. Returns null if none or missing.
  static Future<Map<String, dynamic>?> getTopicContent(String topicId) async {
    final doc = await _topicsCollection().doc(topicId).get();
    if (!doc.exists) return null;
    final data = doc.data();
    if (data == null) return null;
    final content = data['content'];
    if (content is! Map<String, dynamic>) return null;
    return content;
  }

  /// Get all topics for the current user, newest first.
  static Future<List<SavedTopic>> getTopics() async {
    final snapshot = await _topicsCollection()
        .orderBy('createdAtMillis', descending: true)
        .get();
    return snapshot.docs.map((d) => _savedTopicFromMap(d.data())).toList();
  }

  /// Delete a topic by id.
  static Future<void> deleteTopic(String id) async {
    await _topicsCollection().doc(id).delete();
  }

  /// Stream of topics for the current user (for real-time updates).
  static Stream<List<SavedTopic>> topicsStream() {
    return _topicsCollection()
        .orderBy('createdAtMillis', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((d) => _savedTopicFromMap(d.data())).toList());
  }

  static SavedTopic _savedTopicFromMap(Map<String, dynamic> data) {
    return SavedTopic(
      id: data['id'] as String? ?? '',
      topic: data['topic'] as String? ?? '',
      category: data['category'] as String? ?? '',
      createdAtMillis: (data['createdAtMillis'] as num?)?.toInt() ?? 0,
    );
  }
}
