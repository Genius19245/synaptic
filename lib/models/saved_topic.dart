/// A topic saved locally (shared_preferences for now; replace with Firebase later).
class SavedTopic {
  const SavedTopic({
    required this.id,
    required this.topic,
    this.category = '',
    required this.createdAtMillis,
  });

  final String id;
  final String topic;
  final String category;
  final int createdAtMillis;

  Map<String, dynamic> toJson() => {
        'id': id,
        'topic': topic,
        'category': category,
        'createdAtMillis': createdAtMillis,
      };

  static SavedTopic fromJson(Map<String, dynamic> json) {
    return SavedTopic(
      id: json['id'] as String,
      topic: json['topic'] as String,
      category: (json['category'] as String?) ?? '',
      createdAtMillis: json['createdAtMillis'] as int,
    );
  }
}
