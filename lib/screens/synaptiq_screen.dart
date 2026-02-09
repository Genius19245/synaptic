import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';
import '../services/services.dart';
import '../services/document_scanner/document_scanner.dart';
import '../theme/synaptiq_theme.dart';
import '../utils/app_utils.dart';
import '../widgets/widgets.dart';
import 'all_flashcards_screen.dart';
import 'all_tests_screen.dart';
import 'building_understanding_screen.dart';
import 'camera_capture_screen.dart';
import 'overall_progress_screen.dart';
import 'sessions_history_screen.dart';
import '../core/constants/feature_flags.dart';
import 'topic_home_screen.dart';
import '../services/ai/ai_services.dart';

class SynaptiqScreen extends StatefulWidget {
  const SynaptiqScreen({super.key});

  @override
  State<SynaptiqScreen> createState() => _SynaptiqScreenState();
}

class _SynaptiqScreenState extends State<SynaptiqScreen> {
  final List<TextEditingController> _topicControllers = [TextEditingController()];
  final TextEditingController _parentEmailController = TextEditingController();
  int? _selectedChipIndex;
  final List<ScannedResource> _scannedResources = [];
  final ImagePicker _imagePicker = ImagePicker();
  bool _isScanning = false;
  bool _sendingTestEmail = false;
  bool _savingEmail = false;
  List<SavedTopic> _savedTopics = [];
  late AgenticAIOrchestrator _aiOrchestrator;

  @override
  void initState() {
    super.initState();
    _aiOrchestrator = AgenticAIOrchestrator(apiKey: AIConfig.apiKey);
    _loadSavedTopics();
    if (FeatureFlags.showParentEmailSetup) _loadSavedParentEmail();
    // Ensure user doc exists in Firestore (creates users collection + users/{uid}) so topics can be saved
    FirestoreService.ensureUserDocument();
  }

  /// Loads the saved parent email from storage and fills the parent email field (when feature is on).
  Future<void> _loadSavedParentEmail() async {
    if (!FeatureFlags.showParentEmailSetup) return;
    final email = await ParentNotificationService.getSavedParentEmail();
    if (email != null && email.isNotEmpty && mounted) {
      _parentEmailController.text = email;
    }
  }

  /// Loads all saved learning sessions from storage (Firestore when signed in, else local).
  Future<void> _loadSavedTopics() async {
    final list = await TopicRepository.getTopics();
    if (mounted) setState(() => _savedTopics = list);
  }

  @override
  void dispose() {
    for (final c in _topicControllers) {
      c.dispose();
    }
    _parentEmailController.dispose();
    super.dispose();
  }

  /// Appends a new topic field so the user can type another topic.
  void _addTopicField() {
    setState(() => _topicControllers.add(TextEditingController()));
  }

  /// Removes the topic field at [index]; keeps at least one field.
  void _removeTopicField(int index) {
    if (_topicControllers.length <= 1) return;
    _topicControllers[index].dispose();
    setState(() => _topicControllers.removeAt(index));
  }

  /// Saves the parent email from the text field to storage and shows a confirmation snackbar.
  Future<void> _saveParentEmail() async {
    final email = _parentEmailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter parent email first')),
      );
      return;
    }
    setState(() => _savingEmail = true);
    try {
      await ParentNotificationService.setSavedParentEmail(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Parent email saved. Used for notifications and daily updates.'),
          backgroundColor: SynaptiqTheme.checkGreen,
        ),
      );
    } finally {
      if (mounted) setState(() => _savingEmail = false);
    }
  }

  /// Sends a test "Hello" email to the parent email address (requires SendGrid).
  Future<void> _sendTestEmail() async {
    final email = _parentEmailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter parent email first')),
      );
      return;
    }
    setState(() => _sendingTestEmail = true);
    try {
      final ok = await ParentNotificationService.sendTestEmail(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'Hello email sent!' : 'Email failed. Add SendGrid API key (see README).',
          ),
          backgroundColor: ok ? SynaptiqTheme.checkGreen : Colors.orange.shade700,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red.shade700),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingTestEmail = false);
    }
  }

  /// Opens the topic home screen for the given saved topic.
  void _openSavedTopic(SavedTopic t) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => TopicHomeScreen(
          topic: t.topic,
          category: t.category,
          topicId: t.id,
        ),
      ),
    ).then((_) => _loadSavedTopics());
  }

  /// Asks for confirmation, then deletes the saved topic from storage and refreshes the list.
  Future<void> _deleteSavedTopic(SavedTopic t) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete session?'),
        content: Text(
          'Remove "${t.topic}" from your learning sessions?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await TopicRepository.deleteTopic(t.id);
      _loadSavedTopics();
    }
  }

  /// Signs out; auth state updates and main shows AuthScreen.
  Future<void> _signOut() async {
    await FirebaseAuthService.signOut();
  }

  /// Shows the 3-dot menu (Sessions, Flashcards, Tests, Progress, Sign out) and navigates on selection.
  void _openMenu() {
    showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(24, 80, 24, 0),
      items: [
        const PopupMenuItem(
          value: 'sessions',
          child: ListTile(
            leading: Icon(Icons.history),
            title: Text('Sessions / History'),
          ),
        ),
        const PopupMenuItem(
          value: 'flashcards',
          child: ListTile(
            leading: Icon(Icons.style_rounded),
            title: Text('My Flashcards'),
          ),
        ),
        const PopupMenuItem(
          value: 'tests',
          child: ListTile(
            leading: Icon(Icons.quiz_rounded),
            title: Text('My Tests'),
          ),
        ),
        const PopupMenuItem(
          value: 'progress',
          child: ListTile(
            leading: Icon(Icons.trending_up),
            title: Text('Overall progress'),
          ),
        ),
        const PopupMenuItem(
          value: 'signout',
          child: ListTile(
            leading: Icon(Icons.logout_rounded),
            title: Text('Sign out'),
          ),
        ),
      ],
    ).then((value) {
      if (!mounted) return;
      if (value == 'sessions') {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => const SessionsHistoryScreen(),
          ),
        ).then((_) => _loadSavedTopics());
      } else if (value == 'flashcards') {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => const AllFlashcardsScreen(),
          ),
        ).then((_) => _loadSavedTopics());
      } else if (value == 'tests') {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => const AllTestsScreen(),
          ),
        ).then((_) => _loadSavedTopics());
      } else if (value == 'progress') {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => const OverallProgressScreen(),
          ),
        );
      } else if (value == 'signout') {
        _signOut();
      }
    });
  }

  /// Opens file picker for PDF; extracts content using AI and adds it as a resource.
  Future<void> _scanPdf() async {
    if (_isScanning) return;
    setState(() => _isScanning = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true, // Read file data for extraction (required for web)
      );
      if (!mounted) return;
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        
        // On web, path is null, so we use bytes. On other platforms, we can use path.
        final path = kIsWeb ? null : file.path;
        final bytes = file.bytes;
        
        // Check if we have either path (mobile/desktop) or bytes (web)
        if ((path != null && path.isNotEmpty) || (bytes != null && bytes.isNotEmpty)) {
          final suggestedName = file.name.isNotEmpty ? file.name : 'Document.pdf';
          
          // Show loading dialog
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const AlertDialog(
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Extracting content from PDF...'),
                ],
              ),
            ),
          );

          try {
            // For PDF extraction, we need to extract text first
            // Note: This is a placeholder - in production, use a PDF parsing library
            // For now, we'll add the PDF and note that text extraction is needed
            final resource = ScannedResource(
              type: ResourceType.pdf,
              displayName: suggestedName,
              filePath: path, // null on web, but that's okay
            );
            
            if (mounted) {
              Navigator.pop(context); // Close loading dialog
              
              final name = await ScannedResourcePreviewDialog.show(
                context,
                resource: resource,
                initialName: suggestedName,
                isEditing: false,
              );
              
              if (name != null && mounted) {
                setState(() {
                  _scannedResources.add(resource.copyWith(displayName: name));
                });
                
                // Show info about PDF extraction
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('PDF added. Text extraction requires PDF parsing library.'),
                    duration: Duration(seconds: 3),
                  ),
                );
              }
            }
          } catch (e) {
            if (mounted) {
              Navigator.pop(context); // Close loading dialog
              _showError('Error processing PDF: $e');
            }
          }
        } else {
          if (mounted) {
            _showError('Could not access PDF file. Please try again.');
          }
        }
      }
    } catch (e) {
      if (mounted) _showError('Could not pick PDF: $e');
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  /// Shows bottom sheet (Camera / Gallery / File); adds selected image as a resource after preview.
  Future<void> _scanImage() async {
    if (_isScanning) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: SynaptiqTheme.surfaceDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.camera_alt_rounded, color: SynaptiqTheme.accentCyan),
                title: Text('Camera', style: SynaptiqTheme.titleStyle.copyWith(color: SynaptiqTheme.textPrimary)),
                onTap: () => Navigator.pop(context, 'camera'),
              ),
              ListTile(
                leading: Icon(Icons.photo_library_rounded, color: SynaptiqTheme.accentCyan),
                title: Text('Gallery', style: SynaptiqTheme.titleStyle.copyWith(color: SynaptiqTheme.textPrimary)),
                onTap: () => Navigator.pop(context, 'gallery'),
              ),
              ListTile(
                leading: Icon(Icons.folder_open_rounded, color: SynaptiqTheme.accentCyan),
                title: Text('Choose file', style: SynaptiqTheme.titleStyle.copyWith(color: SynaptiqTheme.textPrimary)),
                onTap: () => Navigator.pop(context, 'file'),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;

    if (choice == 'file') {
      await _pickImageFile();
      return;
    }

    if (choice == 'camera') {
      await _scanWithCamera();
      return;
    }

    setState(() => _isScanning = true);
    try {
      final picked = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (!mounted) return;
      final path = picked?.path;
      if (picked != null && path != null && path.isNotEmpty) {
        final suggestedName = picked.name.isNotEmpty ? picked.name : 'Image';
        final resource = ScannedResource(type: ResourceType.image, displayName: suggestedName, filePath: path);
        final name = await ScannedResourcePreviewDialog.show(context, resource: resource, initialName: suggestedName, isEditing: false);
        if (name != null && mounted) {
          setState(() => _scannedResources.add(resource.copyWith(displayName: name)));
        }
      }
    } catch (e) {
      if (mounted) _showError('Could not add image: $e');
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  /// Opens file picker for images; adds the selected file as a resource after preview/naming.
  Future<void> _pickImageFile() async {
    if (_isScanning) return;
    setState(() => _isScanning = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: kIsWeb, // On web, we need bytes; on other platforms, path is available
      );
      if (!mounted) return;
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        // On web, path is null, so we use bytes. On other platforms, we can use path.
        final path = kIsWeb ? null : file.path;
        final bytes = file.bytes;
        
        // Check if we have either path (mobile/desktop) or bytes (web)
        if ((path != null && path.isNotEmpty) || (bytes != null && bytes.isNotEmpty)) {
          final suggestedName = file.name.isNotEmpty ? file.name : 'Image';
          final resource = ScannedResource(
            type: ResourceType.image,
            displayName: suggestedName,
            filePath: path, // null on web, but that's okay
          );
          final name = await ScannedResourcePreviewDialog.show(
            context,
            resource: resource,
            initialName: suggestedName,
            isEditing: false,
          );
          if (name != null && mounted) {
            setState(() {
              _scannedResources.add(resource.copyWith(displayName: name));
            });
          }
        } else {
          if (mounted) {
            _showError('Could not access image file. Please try again.');
          }
        }
      }
    } catch (e) {
      if (mounted) _showError('Could not pick image: $e');
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  /// Shows a dialog to enter a URL; adds it as a resource after preview/naming.
  Future<void> _addUrl() async {
    final controller = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SynaptiqTheme.surfaceDark,
        title: Text('Enter URL', style: SynaptiqTheme.headlineStyle.copyWith(color: SynaptiqTheme.textPrimary)),
        content: TextField(
          controller: controller,
          style: SynaptiqTheme.bodyStyle.copyWith(color: SynaptiqTheme.textPrimary),
          decoration: InputDecoration(
            hintText: 'https://...',
            hintStyle: TextStyle(color: SynaptiqTheme.placeholderGrey),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          keyboardType: TextInputType.url,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: SynaptiqTheme.textSecondary)),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) Navigator.pop(context, text);
            },
            style: FilledButton.styleFrom(backgroundColor: SynaptiqTheme.primary, foregroundColor: SynaptiqTheme.backgroundDark),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (url != null && url.isNotEmpty && mounted) {
      final suggestedName = url.length > 50 ? '${url.substring(0, 50)}...' : url;
      final resource = ScannedResource(type: ResourceType.url, displayName: suggestedName, url: url);
      final name = await ScannedResourcePreviewDialog.show(context, resource: resource, initialName: suggestedName, isEditing: false);
      if (name != null && mounted) {
        setState(() => _scannedResources.add(resource.copyWith(displayName: name)));
      }
    }
  }

  /// Shows a dialog to paste or type text; extracts content using AI and adds it as a resource.
  Future<void> _addText() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SynaptiqTheme.surfaceDark,
        title: Text('Input text', style: SynaptiqTheme.headlineStyle.copyWith(color: SynaptiqTheme.textPrimary)),
        content: SingleChildScrollView(
          child: TextField(
            controller: controller,
            style: SynaptiqTheme.bodyStyle.copyWith(color: SynaptiqTheme.textPrimary),
            decoration: InputDecoration(
              hintText: 'Paste or type text...',
              hintStyle: TextStyle(color: SynaptiqTheme.placeholderGrey),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              alignLabelWithHint: true,
            ),
            maxLines: 6,
            keyboardType: TextInputType.multiline,
            autofocus: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(color: SynaptiqTheme.textSecondary)),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
            style: FilledButton.styleFrom(backgroundColor: SynaptiqTheme.primary, foregroundColor: SynaptiqTheme.backgroundDark),
            child: const Text('Extract'),
          ),
        ],
      ),
    );
    if (text != null && text.isNotEmpty && mounted) {
      setState(() => _isScanning = true);
      
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Processing text with AI...'),
            ],
          ),
        ),
      );

      try {
        // Extract content using AI agent
        final extractionResult = await _aiOrchestrator.executeTool(
          AgentTool.textExtractor,
          {'text': text},
        );

        if (mounted) {
          Navigator.pop(context); // Close loading dialog
          
          if (extractionResult['success'] == true) {
            final extractedData = extractionResult['extractedData'] as Map<String, dynamic>?;
            final topic = extractedData?['topic'] as String? ?? 'Text Content';
            final notes = extractedData?['notes'] as String?;
            final summary = extractedData?['summary'] as String? ?? '';
            
            // Use processed text if available, otherwise use original
            final processedText = notes ?? (summary.isNotEmpty ? summary : text);
            
            final resource = ScannedResource(
              type: ResourceType.text,
              displayName: topic,
              text: processedText,
            );
            
            final name = await ScannedResourcePreviewDialog.show(
              context,
              resource: resource,
              initialName: topic,
              isEditing: false,
            );
            
            if (name != null && mounted) {
              setState(() {
                _scannedResources.add(resource.copyWith(displayName: name));
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Text processed successfully!')),
              );
            }
          } else {
            // Fallback: add text without processing
            final suggestedName = text.length > 40 ? '${text.substring(0, 40)}...' : text;
            final resource = ScannedResource(
              type: ResourceType.text,
              displayName: suggestedName,
              text: text,
            );
            final name = await ScannedResourcePreviewDialog.show(
              context,
              resource: resource,
              initialName: suggestedName,
              isEditing: false,
            );
            if (name != null && mounted) {
              setState(() {
                _scannedResources.add(resource.copyWith(displayName: name));
              });
            }
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Text added (processing failed: ${extractionResult['error']})')),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context); // Close loading dialog
          _showError('Error processing text: $e');
        }
      } finally {
        if (mounted) setState(() => _isScanning = false);
      }
    }
  }

  /// Removes the given resource from the scanned resources list.
  void _removeResource(ScannedResource resource) {
    setState(() => _scannedResources.removeWhere((r) => r.id == resource.id));
  }

  /// Opens the resource preview dialog to edit the resource name.
  Future<void> _openResourcePreview(ScannedResource resource) async {
    final name = await ScannedResourcePreviewDialog.show(
      context,
      resource: resource,
      initialName: resource.displayName,
      isEditing: true,
    );
    if (name != null && name != resource.displayName && mounted) {
      setState(() {
        final i = _scannedResources.indexWhere((r) => r.id == resource.id);
        if (i >= 0) _scannedResources[i] = resource.copyWith(displayName: name);
      });
    }
  }

  /// Opens the device camera to scan a document/image; adds the capture as a resource.
  /// On Android: uses native ML Kit document scanner (frame auto-resizes to document).
  /// On iOS/Web: uses our camera screen with scan frame overlay.
  Future<void> _scanWithCamera() async {
    if (_isScanning) return;
    setState(() => _isScanning = true);
    try {
      // Prefer native document scanner on Android (auto-resize box to document).
      String? path = await scanDocumentWithNativeScanner();
      if (!mounted) return;
      if (path == null || path.isEmpty) {
        path = await CameraCaptureScreen.capture(context);
      }
      if (!mounted) return;
      if (path != null && path.isNotEmpty) {
        const suggestedName = 'Scanned document';
        final resource = ScannedResource(type: ResourceType.image, displayName: suggestedName, filePath: path);
        final name = await ScannedResourcePreviewDialog.show(context, resource: resource, initialName: suggestedName, isEditing: false);
        if (name != null && mounted) {
          setState(() {
            _scannedResources.add(resource.copyWith(displayName: name));
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Scanned document added'),
              backgroundColor: SynaptiqTheme.generateButton,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) _showError('Could not open camera: $e');
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  /// Shows a red snackbar with the given error message.
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: SynaptiqTheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final screenHeight = constraints.maxHeight;
        final isNarrow = screenWidth < 400;
        final isShort = screenHeight < 600;

        // Responsive spacing and font scaling (aligned with topic home)
        final verticalSpacing = isShort ? 12.0 : 20.0;
        final questionFontSize = AppUtils.responsiveValue(
          screenWidth,
          narrow: 18.0,
          medium: 22.0,
          wide: 26.0,
        );
        final gridItemMinSize = AppUtils.responsiveValue(
          screenWidth,
          narrow: 72.0,
          medium: 88.0,
          wide: 100.0,
        );

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  SynaptiqTheme.backgroundDark,
                  SynaptiqTheme.surfaceDark,
                  Color(0xFF0D1225),
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  SynaptiqHeader(onMenu: _openMenu),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: isShort ? 12 : 20),
                          if (FeatureFlags.showParentEmailSetup) ...[
                            _buildTestSmsSection(verticalSpacing),
                            SizedBox(height: verticalSpacing),
                          ],
                          // Hero section — aligned with topic home quote/card style
                          Text(
                            'What do you want to understand today?',
                            textAlign: TextAlign.center,
                            style: SynaptiqTheme.displayMedium.copyWith(
                              fontSize: questionFontSize,
                              height: 1.3,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            SynaptiqTheme.tagline,
                            textAlign: TextAlign.center,
                            style: SynaptiqTheme.labelStyle.copyWith(
                              color: SynaptiqTheme.primary,
                              fontSize: 14,
                            ),
                          ),
                          SizedBox(height: 20),
                          // Get started block — same card treatment as topic home overview
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: SynaptiqTheme.borderSubtle),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (FeatureFlags.showTopicField) ...[
                                  _buildTopicField(),
                                  const SizedBox(height: 16),
                                ],
                                _buildScanWithCameraButton(),
                                const SizedBox(height: 16),
                                _buildChipRow(isNarrow),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Add Resources',
                            style: SynaptiqTheme.titleStyle.copyWith(
                              color: SynaptiqTheme.primary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ResourceInputGrid(
                          items: [
                            ResourceGridItem(icon: Icons.upload_file, label: 'Upload PDF', onTap: _scanPdf),
                            ResourceGridItem(icon: Icons.image_outlined, label: 'Add Image', onTap: _scanImage),
                            ResourceGridItem(icon: Icons.link, label: 'Enter URL', onTap: _addUrl),
                            ResourceGridItem(icon: Icons.text_fields, label: 'Input Text', onTap: _addText),
                          ],
                          minSize: gridItemMinSize,
                          spacing: isNarrow ? 10.0 : 16.0,
                            enabled: !_isScanning,
                          ),
                          if (_scannedResources.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            ScannedResourcesList(
                              resources: _scannedResources,
                              onRemove: _removeResource,
                              onTap: _openResourcePreview,
                            ),
                          ],
                          if (_savedTopics.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            LearningSessionsList(
                              topics: _savedTopics,
                              onTopicTap: _openSavedTopic,
                              onDelete: _deleteSavedTopic,
                            ),
                          ],
                          const SizedBox(height: 20),
                          _buildGenerateButton(),
                          SizedBox(height: isShort ? 16 : 24),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Builds the parent email section (text field, Save email, Send test email) when feature is on.
  Widget _buildTestSmsSection(double verticalSpacing) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SynaptiqTheme.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Parent email',
            style: SynaptiqTheme.titleStyle.copyWith(
              color: SynaptiqTheme.textPrimary,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Save a parent/guardian email for this user. It will be used for notifications and daily updates.',
            style: SynaptiqTheme.labelStyle.copyWith(
              color: SynaptiqTheme.textSecondary,
              fontSize: 13,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _parentEmailController,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            style: SynaptiqTheme.bodyStyle.copyWith(
              color: SynaptiqTheme.textPrimary,
              fontSize: 16,
            ),
            decoration: InputDecoration(
              hintText: 'e.g. parent@example.com',
              hintStyle: TextStyle(color: SynaptiqTheme.placeholderGrey),
              filled: true,
              fillColor: SynaptiqTheme.surfaceDark,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _savingEmail ? null : _saveParentEmail,
                  icon: _savingEmail
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: SynaptiqTheme.backgroundDark,
                          ),
                        )
                      : const Icon(Icons.save_rounded, size: 20),
                  label: Text(_savingEmail ? 'Saving...' : 'Save email'),
                  style: FilledButton.styleFrom(
                    backgroundColor: SynaptiqTheme.surfaceElevated,
                    foregroundColor: SynaptiqTheme.textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _sendingTestEmail ? null : _sendTestEmail,
                  icon: _sendingTestEmail
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: SynaptiqTheme.backgroundDark,
                          ),
                        )
                      : const Icon(Icons.email_rounded, size: 20),
                  label: Text(_sendingTestEmail ? 'Sending...' : 'Send test email'),
                  style: FilledButton.styleFrom(
                    backgroundColor: SynaptiqTheme.accent,
                    foregroundColor: SynaptiqTheme.backgroundDark,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Builds the topic section: one or more topic fields with "Add another topic" and remove (when more than one).
  Widget _buildTopicField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...List.generate(_topicControllers.length, (index) {
          final canRemove = _topicControllers.length > 1;
          return Padding(
            padding: EdgeInsets.only(bottom: index < _topicControllers.length - 1 ? 10 : 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: _topicControllers[index],
                    style: SynaptiqTheme.bodyStyle.copyWith(
                      color: SynaptiqTheme.textPrimary,
                      fontSize: 16,
                    ),
                    decoration: InputDecoration(
                      hintText: index == 0 ? 'Enter a topic...' : 'Another topic...',
                      hintStyle: TextStyle(color: SynaptiqTheme.placeholderGrey, fontSize: 16),
                      filled: true,
                      fillColor: SynaptiqTheme.surfaceElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                ),
                if (canRemove) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => _removeTopicField(index),
                    icon: Icon(Icons.remove_circle_outline_rounded, color: SynaptiqTheme.textSecondary, size: 28),
                    tooltip: 'Remove this topic',
                    padding: const EdgeInsets.all(8),
                    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                  ),
                ],
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _addTopicField,
          icon: Icon(Icons.add_rounded, size: 20, color: SynaptiqTheme.primary),
          label: Text(
            'Add another topic',
            style: SynaptiqTheme.bodyStyle.copyWith(
              color: SynaptiqTheme.primary,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            alignment: Alignment.centerLeft,
          ),
        ),
      ],
    );
  }

  /// Builds the "Scan with camera" button that opens the camera capture flow.
  Widget _buildScanWithCameraButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isScanning ? null : _scanWithCamera,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
          decoration: BoxDecoration(
            color: SynaptiqTheme.surfaceElevated.withValues(alpha: 0.8),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: SynaptiqTheme.borderGlow.withValues(alpha: 0.5),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.document_scanner_rounded,
                color: SynaptiqTheme.accentCyan,
                size: 28,
              ),
              const SizedBox(width: 12),
              Text(
                'Scan with camera',
                style: SynaptiqTheme.titleStyle.copyWith(
                  color: SynaptiqTheme.textPrimary,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the row of category chips (11+, GCSE, A-Level, Key Stages, IB, etc.) for topic level.
  Widget _buildChipRow(bool wrap) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: List.generate(SynaptiqTheme.categoryChips.length, (index) {
        final isSelected = _selectedChipIndex == index;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              setState(() {
                _selectedChipIndex = _selectedChipIndex == index ? null : index;
              });
            },
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? SynaptiqTheme.primary.withValues(alpha: 0.2)
                    : SynaptiqTheme.surfaceElevated.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? SynaptiqTheme.primary.withValues(alpha: 0.6)
                      : SynaptiqTheme.borderSubtle,
                  width: 1,
                ),
              ),
              child: Text(
                SynaptiqTheme.categoryChips[index],
                style: SynaptiqTheme.bodyStyle.copyWith(
                  color: isSelected ? SynaptiqTheme.primary : SynaptiqTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  /// True if at least one topic field has non-empty text (user has added a topic).
  bool get _hasValidTopic {
    for (final c in _topicControllers) {
      if (c.text.trim().isNotEmpty) return true;
    }
    return false;
  }

  /// Collects all non-empty topic strings from the topic fields; returns the first or "My topic".
  String get _firstTopicOrPlaceholder {
    for (final c in _topicControllers) {
      final t = c.text.trim();
      if (t.isNotEmpty) return t;
    }
    return 'My topic';
  }

  /// Navigates to BuildingUnderstandingScreen with topic, category, and scanned resources; uses first typed topic or "My topic".
  void _onGenerateUnderstanding() {
    if (!_hasValidTopic) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a topic above before generating understanding.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final topic = _firstTopicOrPlaceholder;
    final category = _selectedChipIndex != null && _selectedChipIndex! < SynaptiqTheme.categoryChips.length
        ? SynaptiqTheme.categoryChips[_selectedChipIndex!]
        : '';
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => BuildingUnderstandingScreen(
          topic: topic,
          category: category,
          resources: List.from(_scannedResources),
        ),
      ),
    ).then((_) => _loadSavedTopics());
  }

  /// Builds the main "Generate understanding" button that starts the build flow.
  Widget _buildGenerateButton() {
    return Padding(
      padding: EdgeInsets.zero,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: SynaptiqTheme.primary.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: _onGenerateUnderstanding,
            style: FilledButton.styleFrom(
              backgroundColor: SynaptiqTheme.primary,
              foregroundColor: SynaptiqTheme.backgroundDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: const Text(
              'Generate Understanding',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
