import 'package:flutter/foundation.dart' show kIsWeb;

/// Type of resource that was scanned or added.
enum ResourceType {
  pdf,
  image,
  url,
  text,
}

/// A single scanned or added resource (file, URL, or text).
class ScannedResource {
  factory ScannedResource({
    required ResourceType type,
    required String displayName,
    String? filePath,
    String? url,
    String? text,
    String? id,
  }) {
    // On web, filePath can be null for PDF/image (bytes are used instead)
    // So we only assert filePath is not null on non-web platforms
    assert(
      (type == ResourceType.pdf || type == ResourceType.image)
          ? (filePath != null || kIsWeb)
          : true,
    );
    assert(type != ResourceType.url || url != null);
    assert(type != ResourceType.text || text != null);
    return ScannedResource._(
      id: id ?? _generateId(),
      type: type,
      displayName: displayName,
      filePath: filePath,
      url: url,
      text: text,
    );
  }

  ScannedResource._({
    required this.id,
    required this.type,
    required this.displayName,
    this.filePath,
    this.url,
    this.text,
  });

  final String id;
  final ResourceType type;
  final String displayName;

  /// For PDF and image: local file path (or platform path).
  final String? filePath;

  /// For URL resources.
  final String? url;

  /// For pasted/entered text.
  final String? text;

  static String _generateId() =>
      '${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().microsecond}';

  ScannedResource copyWith({
    String? id,
    ResourceType? type,
    String? displayName,
    String? filePath,
    String? url,
    String? text,
  }) {
    return ScannedResource(
      id: id ?? this.id,
      type: type ?? this.type,
      displayName: displayName ?? this.displayName,
      filePath: filePath ?? this.filePath,
      url: url ?? this.url,
      text: text ?? this.text,
    );
  }
}
