import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:cross_file/cross_file.dart';

import '../models/scanned_resource.dart';

/// Dialog to preview a scanned document and set/edit its name.
/// Returns the chosen name, or null if cancelled.
class ScannedResourcePreviewDialog extends StatefulWidget {
  const ScannedResourcePreviewDialog({
    super.key,
    required this.resource,
    this.initialName,
    this.isEditing = false,
  });

  /// Existing resource (for view/edit).
  final ScannedResource resource;

  /// Suggested name when adding new (optional).
  final String? initialName;

  /// If true, show "Save" and allow updating name; if false, show "Add".
  final bool isEditing;

  static Future<String?> show(
    BuildContext context, {
    required ScannedResource resource,
    String? initialName,
    bool isEditing = false,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ScannedResourcePreviewDialog(
        resource: resource,
        initialName: initialName,
        isEditing: isEditing,
      ),
    );
  }

  @override
  State<ScannedResourcePreviewDialog> createState() => _ScannedResourcePreviewDialogState();
}

class _ScannedResourcePreviewDialogState extends State<ScannedResourcePreviewDialog> {
  late TextEditingController _nameController;
  Uint8List? _imageBytes;
  bool _loadingImage = true;
  static const Color _bg = Color(0xFF3949AB);
  static const Color _buttonBg = Color(0xFF26A69A);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialName ?? widget.resource.displayName,
    );
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    if (widget.resource.type == ResourceType.image && widget.resource.filePath != null) {
      try {
        final xFile = XFile(widget.resource.filePath!);
        final bytes = await xFile.readAsBytes();
        if (mounted) {
          setState(() {
            _imageBytes = bytes;
            _loadingImage = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _loadingImage = false);
      }
    } else {
      setState(() => _loadingImage = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: _bg,
      title: Text(
        widget.isEditing ? 'View document' : 'Name your document',
        style: const TextStyle(color: Colors.white),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPreview(),
              const SizedBox(height: 16),
              TextField(
              controller: _nameController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Document name',
                labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.8)),
                hintText: 'e.g. Chapter 1 notes, Recipe scan',
                hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white, width: 1.5),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(backgroundColor: _buttonBg, foregroundColor: Colors.white),
          child: Text(widget.isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }

  Widget _buildPreview() {
    if (_loadingImage && widget.resource.type == ResourceType.image) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const CircularProgressIndicator(color: Colors.white70),
      );
    }

    switch (widget.resource.type) {
      case ResourceType.image:
        if (_imageBytes != null && _imageBytes!.isNotEmpty) {
          return SizedBox(
            width: 280,
            height: 220,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                _imageBytes!,
                fit: BoxFit.contain,
              ),
            ),
          );
        }
        return _placeholder(Icons.image, 'Image');
      case ResourceType.pdf:
        return _placeholder(Icons.picture_as_pdf, 'PDF document');
      case ResourceType.url:
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(12),
          ),
          child: SelectableText(
            widget.resource.url ?? '',
            style: const TextStyle(color: Colors.white, fontSize: 13),
            maxLines: 3,
          ),
        );
      case ResourceType.text:
        final text = widget.resource.text ?? '';
        final snippet = text.length > 200 ? '${text.substring(0, 200)}...' : text;
        return Container(
          height: 120,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.circular(12),
          ),
          child: SingleChildScrollView(
            child: SelectableText(
              snippet,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
        );
    }
  }

  Widget _placeholder(IconData icon, String label) {
    return Container(
      height: 160,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Colors.white70),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 14)),
        ],
      ),
    );
  }
}
