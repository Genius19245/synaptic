import 'dart:io';

import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';

/// Native document scanner (Android): ML Kit with auto edge detection and resize.
/// Returns first scanned image path, or null on iOS / error / no images.
Future<String?> scanDocumentWithNativeScanner() async {
  if (!Platform.isAndroid) return null;
  try {
    final options = DocumentScannerOptions(
      documentFormat: DocumentFormat.jpeg,
      mode: ScannerMode.full,
      pageLimit: 1,
      isGalleryImport: false,
    );
    final scanner = DocumentScanner(options: options);
    final result = await scanner.scanDocument();
    await scanner.close();
    if (result.images.isNotEmpty) {
      return result.images.first;
    }
    return null;
  } catch (_) {
    return null;
  }
}
