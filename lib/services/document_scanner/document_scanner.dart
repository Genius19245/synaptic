// Document scanner API: use native scanner with auto-resize frame when available.
// Export stub on web (returns null); export impl on mobile (ML Kit on Android).
export 'document_scanner_stub.dart'
    if (dart.library.io) 'document_scanner_impl.dart';
