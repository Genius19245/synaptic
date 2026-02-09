# Synaptiq — Implementation Documentation

This document describes what has been implemented in the Synaptiq Flutter application. It is not a summary; it records the structure, behaviour, and contents of the codebase in detail.

---

## Project structure

```
lib/
  main.dart
  theme/
    synaptiq_theme.dart
  utils/
    app_utils.dart
  models/
    saved_topic.dart
    scanned_resource.dart
  services/
    topic_storage.dart
  screens/
    synaptiq_screen.dart
    building_understanding_screen.dart
    topic_home_screen.dart
    sessions_history_screen.dart
    camera_capture_screen.dart
  widgets/
    synaptiq_header.dart
    resource_input_grid.dart
    scanned_resources_list.dart
    learning_sessions_list.dart
    scanned_resource_preview_dialog.dart
    topic/
      overview_card.dart
      notes_section_card.dart
      placeholder_image.dart
      video_list_card.dart
      mind_map_node.dart
```

---

## main.dart

- `void main()` calls `runApp(const MyApp())`.
- `MyApp` is a `StatelessWidget` that builds a `MaterialApp` with:
  - `title`: `SynaptiqTheme.appName` (string `'Synaptiq'`).
  - `debugShowCheckedModeBanner`: `false`.
  - `theme`: `SynaptiqTheme.lightTheme`.
  - `home`: `const SynaptiqScreen()`.

---

## theme/synaptiq_theme.dart

- Class `SynaptiqTheme` with private constructor (static-only usage).
- **Brand**
  - `appName`: `'Synaptiq'`.
  - `tagline`: `'Where concepts connect.'`.
  - `categoryChips`: `['GCSE', 'A-Level', 'Interest']`.
- **Colors**
  - `primary`: `Color(0xFF1A237E)`.
  - `primaryLight`: `Color(0xFF3949AB)`.
  - `surface`: `Color(0xFF283593)`.
  - `accent`: `Color(0xFF26A69A)`.
  - `accentLight`: `Color(0xFF4DB6AC)`.
  - `iconMuted`: `Color(0xFF5C6BC0)`.
  - `cardBorder`: `Color(0xFFE8EAF6)`.
  - `checkGreen`: `Color(0xFF81C784)`.
  - `white`, `white70`, `placeholderGrey`.
  - Aliases: `headerBackground` = `primary`, `primaryBackground` = `surface`, `chipBackground` = `primaryLight`, `inputMethodBackground` = `primaryLight`, `generateButton` = `accent`.
- **ThemeData**
  - `lightTheme` getter returns `ThemeData` with `ColorScheme.light` (primary, onPrimary, secondary, onSecondary), `useMaterial3: true`, and `AppBarTheme` (backgroundColor primary, foregroundColor white).

---

## utils/app_utils.dart

- Class `AppUtils` with private constructor.
- **responsiveValue(double width, {required narrow, medium, wide})**  
  Returns `narrow` if `width < 360`, `medium` if `width < 600`, else `wide`.
- **monthNamesShort**  
  List of 12 short month strings (Jan–Dec).
- **monthName(int month)**  
  Returns `monthNamesShort[month - 1]`.
- **formatSessionDate(DateTime date)**  
  Returns `'Today'` if date is today, else `'DD Mon YYYY'` (e.g. `'21 Apr 2024'`).
- **iconForTopic(String topic)**  
  Returns `Icons.eco` if topic contains 'photo', 'plant', or 'bio'; `Icons.science` if 'quantum', 'physics', or 'math'; else `Icons.menu_book`.
- **iconForResourceType(ResourceType type)**  
  Returns icon for pdf, image, url, or text from `ResourceType` enum.

---

## models/saved_topic.dart

- **SavedTopic**  
  Immutable model with: `id`, `topic`, `category` (default `''`), `createdAtMillis`.  
  Methods: `toJson()`, `fromJson()` for JSON serialisation.

---

## models/scanned_resource.dart

- **ResourceType** enum: `pdf`, `image`, `url`, `text`.
- **ScannedResource**  
  Factory constructor with: `type`, `displayName`, optional `filePath`, `url`, `text`, `id`.  
  Asserts: pdf/image require path; url requires url; text requires text.  
  Private constructor stores: `id` (generated if not provided), `type`, `displayName`, `filePath`, `url`, `text`.  
  Methods: `copyWith(...)` for immutable updates.

---

## services/topic_storage.dart

- **TopicStorage**  
  Private constructor; all methods static.
- Storage key: `'synaptiq_saved_topics'`. Uses `SharedPreferences` (IndexedDB-like on web).
- **saveTopic(SavedTopic topic)**  
  Loads current list, replaces/inserts topic by id, encodes as JSON string list, saves.
- **getTopics()**  
  Returns list of `SavedTopic` from storage, decoded from JSON, sorted by `createdAtMillis` descending.
- **deleteTopic(String id)**  
  Removes topic with given id and saves.

---

## screens/synaptiq_screen.dart (start screen)

- **SynaptiqScreen**  
  Stateful; home screen of the app.
- **State**
  - `_topicController`: text field for topic.
  - `_selectedChipIndex`: selected category chip (GCSE, A-Level, Interest) or null.
  - `_scannedResources`: list of `ScannedResource`.
  - `_imagePicker`: `ImagePicker()`.
  - `_isScanning`: guards against concurrent scan operations.
  - `_savedTopics`: list of `SavedTopic` from storage.
- **initState**  
  Calls `_loadSavedTopics()`.
- **dispose**  
  Disposes `_topicController`.
- ** _loadSavedTopics()**  
  Fetches topics from `TopicStorage.getTopics()` and sets `_savedTopics` if mounted.
- **_openSavedTopic(SavedTopic t)**  
  Pushes `TopicHomeScreen` with topic, category, topicId; on pop calls `_loadSavedTopics()`.
- **_openMenu()**  
  Shows `showMenu<String>` with one item: value `'sessions'`, label "Sessions / History" and history icon. On selection pushes `SessionsHistoryScreen`; on return calls `_loadSavedTopics()`.
- **Scan/add resource methods**
  - **_scanPdf()**: `FilePicker` for PDF; creates `ScannedResource` (pdf), shows `ScannedResourcePreviewDialog`; on name confirmed adds to `_scannedResources`.
  - **_scanImage()**: Bottom sheet with Camera, Gallery, Choose file. Camera → _scanWithCamera; file → _pickImageFile; Gallery → image_picker then preview dialog and add.
  - **_pickImageFile()**: FilePicker for image; preview dialog; add.
  - **_addUrl()**: Dialog with TextField; creates url resource; preview dialog; add.
  - **_addText()**: Dialog with multiline TextField; creates text resource; preview dialog; add.
  - **_scanWithCamera()**: Opens `CameraCaptureScreen.capture(context)`; on path, creates image resource, preview dialog, add; shows snackbar "Scanned document added".
- **_removeResource(ScannedResource)**  
  Removes from `_scannedResources`.
- **_openResourcePreview(ScannedResource)**  
  Shows preview dialog in edit mode; if name changed, updates that resource in list.
- **_showError(String message)**  
  Shows red SnackBar.
- **Build**
  - Uses `LayoutBuilder`; computes horizontal padding, vertical spacing, question font size, grid item min size via `AppUtils.responsiveValue` and screen size (isNarrow &lt; 400, isShort &lt; 600).
  - Scaffold background `SynaptiqTheme.primaryBackground`.
  - Header: `SynaptiqHeader(onMenu: _openMenu)` (no onBack).
  - Body: scrollable column with: "What do you want to understand today?", topic `TextField`, "Scan with camera" button, chip row (GCSE, A-Level, Interest), "Add Resources" title, `ResourceInputGrid` with four items (Upload PDF, Add Image, Enter URL, Input Text), enabled when not `_isScanning`. If `_scannedResources.isNotEmpty`, `ScannedResourcesList` with onRemove and onTap. If `_savedTopics.isNotEmpty`, `LearningSessionsList` with onTopicTap = _openSavedTopic. Then "Generate Understanding" button.
- **_buildTopicField()**  
  TextField with hint "Enter a topic...", white fill, rounded border.
- **_buildScanWithCameraButton()**  
  Tappable container with document-scanner icon and "Scan with camera"; calls _scanWithCamera when not scanning.
- **_buildChipRow(bool)**  
  Wrap of three chips using `SynaptiqTheme.categoryChips`; toggles `_selectedChipIndex` on tap.
- **_buildGenerateButton(horizontalPadding)**  
  Full-width FilledButton "Generate Understanding"; on tap calls _onGenerateUnderstanding.
- **_onGenerateUnderstanding()**  
  Reads topic (trimmed; default "My topic") and category from selected chip; pushes `BuildingUnderstandingScreen` with topic, category, `List.from(_scannedResources)`; on return calls _loadSavedTopics().

---

## screens/building_understanding_screen.dart

- **BuildingUnderstandingScreen**  
  Stateful; progress screen after "Generate Understanding".
- **Parameters**
  - `topic`, `category`, `resources` (List&lt;ScannedResource&gt;), optional `stepDurationsMs` (default `[800, 800, 800]`).
- **State**
  - `_completedSteps`: 0..3.
  - Step labels: "Analyzing resources", "Identifying key concepts", "Creating explanations".
- **initState**  
  Calls `_runProgress()`.
- **_runProgress()**  
  For each step, waits corresponding duration from `stepDurationsMs`, then increments `_completedSteps`. When all three done, `pushReplacement` to `TopicHomeScreen` with topic and category.
- **Build**
  - Scaffold background `SynaptiqTheme.primaryBackground`; AppBar background `SynaptiqTheme.headerBackground`, back button, title `SynaptiqTheme.appName`.
  - Body: stack of `CustomPaint` (wavy background) and column: "Building your understanding..." text, step list with checkmarks, expanded center with `_CrescentMoonLoader`.
- **_buildSteps()**  
  Column of three rows; each row: circle (green check when complete), step label.
- **_CrescentMoonLoader**  
  StatefulWidget; AnimationController 2500 ms repeating; CustomPaint with _CrescentMoonPainter(progress).
- **_CrescentMoonPainter**  
  Paints: outer stroked circle (white alpha), inner filled circle (SynaptiqTheme.primaryBackground) offset to form crescent; white crescent arc; three orbiting dots whose angle depends on progress.
- **_WaveBackgroundPainter**  
  Paints two wavy filled paths in lower half (light blue/indigo alpha) for decorative background.

---

## screens/topic_home_screen.dart

- **TopicHomeScreen**  
  Stateful; home for a single topic with tabs.
- **Parameters**
  - `topic`, `category`, optional `topicId`. If `topicId` is null, topic is saved as new on first load.
- **State**
  - `_tabController`: TabController(length: 5, vsync: this); listener calls setState.
- **initState**  
  If `topicId == null`, calls _saveTopic().
- **_saveTopic()**  
  Builds id `'${topic}_${DateTime.now().millisecondsSinceEpoch}'`, saves `SavedTopic` via `TopicStorage.saveTopic`.
- **dispose**  
  Disposes _tabController.
- **Build**
  - Scaffold white background; AppBar `SynaptiqTheme.headerBackground`, back button, title column (topic name, then "{category} Level -" if non-empty), actions: IconButton showing check when tab index 3 (Notes) else share.
  - TabBar five tabs: Overview, Video, Mind Map, Notes, Example.
  - TabBarView: _buildOverviewTab, _buildVideoTab, _buildMindMapTab, _buildNotesTab, _buildExampleTab.
- **_buildOverviewTab()**  
  SingleChildScrollView: quote "One action, many forms.", PlaceholderImage height 180, caption "Bank Teller Example", horizontal ListView of three OverviewCards (Definition, How it Works, Real-Life Example) with placeholder body text and onReadMore no-op.
- **_buildVideoTab()**  
  SingleChildScrollView: black container 200 height with play icon and bottom bar (LinearProgressIndicator 0.3, volume icon, "02"), then title "{topic} Teller Example", then two VideoListCards ("{topic} in Action" and programming example with checked).
- **_buildMindMapTab()**  
  SingleChildScrollView: MindMapNode (topic, center, 180x52), two rows of MindMapBranches: Base Class (home icon), Derived Classes (folder); Method Overriding (settings), Real-World Example (person).
- **_buildExampleTab()**  
  SingleChildScrollView: NotesSectionCard title "{topic} Examples" with NotesSections "Code example" and "Try it yourself" and placeholder bullets.
- **_buildNotesTab()**  
  SingleChildScrollView: title "{topic} Notes", NotesSectionCard (no title) with NotesSections "What is {topic}?", "Key Concepts", "Examples" and placeholder bullets; then decorative row (eco icon, description icon).

---

## screens/sessions_history_screen.dart

- **SessionsHistoryScreen**  
  Stateful; full-screen list of learning sessions from start screen menu.
- **State**
  - `_topics`: List&lt;SavedTopic&gt;.
  - `_loading`: bool.
- **initState**  
  Calls _loadTopics().
- **_loadTopics()**  
  Fetches `TopicStorage.getTopics()`, sets _topics and _loading false.
- **_openTopic(SavedTopic t)**  
  Pushes `TopicHomeScreen` with topic, category, topicId; on return calls _loadTopics().
- **Build**
  - Scaffold background `SynaptiqTheme.primaryBackground`; AppBar "Sessions / History", back button.
  - Body: if _loading, centered CircularProgressIndicator; else if _topics.isEmpty, centered text "No learning sessions yet. Start by entering a topic and generating understanding."; else RefreshIndicator wrapping ListView with "Your Learning Sessions" heading and one padded Material ListTile per topic (icon from AppUtils.iconForTopic, title topic, subtitle category · dateLabel, chevron, onTap _openTopic). Pull-to-refresh calls _loadTopics().

---

## screens/camera_capture_screen.dart

- Referenced by synaptiq_screen for "Scan with camera"; provides `CameraCaptureScreen.capture(context)` returning a file path. Implementation details (camera package, camera_web, etc.) are in that file.

---

## widgets/synaptiq_header.dart

- **SynaptiqHeader**  
  StatelessWidget; optional `onBack`, `onMenu` callbacks.
- Build: full-width container with `SynaptiqTheme.headerBackground`, row: IconButton chevron_left (onBack), column with app name and tagline text, IconButton more_vert (onMenu).

---

## widgets/resource_input_grid.dart

- **ResourceGridItem**  
  Data: `icon`, `label`, `onTap`.
- **ResourceInputGrid**  
  StatelessWidget; `items` (List&lt;ResourceGridItem&gt;), `minSize`, `spacing`, `enabled`. Build: GridView.count 2 columns, shrinkWrap, non-scrollable; each item is a tappable container with icon and label; onTap only when enabled.

---

## widgets/scanned_resources_list.dart

- **ScannedResourcesList**  
  StatelessWidget; `resources`, `onRemove`, `onTap`. Build: "Scanned resources" heading, then for each resource a Material ListTile with icon (AppUtils.iconForResourceType), title displayName, onTap, trailing close IconButton calling onRemove.

---

## widgets/learning_sessions_list.dart

- **LearningSessionsList**  
  StatelessWidget; `topics`, `onTopicTap`. Build: "Your Learning Sessions" heading, then for each topic a Material ListTile with icon (AppUtils.iconForTopic), title topic, subtitle category · dateLabel (AppUtils.formatSessionDate), chevron, onTap onTopicTap.

---

## widgets/scanned_resource_preview_dialog.dart

- **ScannedResourcePreviewDialog**  
  StatefulWidget; `resource`, optional `initialName`, `isEditing`. Static `show(context, ...)` returns `Future<String?>` (chosen name or null).
- Shows preview (image bytes for image type, icon for PDF/url/text), TextField for name, Add/Save and Cancel. On confirm returns name; on cancel returns null. Uses constrained dimensions for image to avoid layout issues.

---

## widgets/topic/overview_card.dart

- **OverviewCard**  
  StatelessWidget; `title`, `body`, `onReadMore`. Fixed width 140; white card with shadow and border; title (primary), body text (grey, max 3 lines), "Read More" TextButton.

---

## widgets/topic/notes_section_card.dart

- **NotesSectionCard**  
  StatelessWidget; optional `title`, required `sections` (List&lt;Widget&gt;). White card with optional title then section widgets.
- **NotesSection**  
  StatelessWidget; `heading`, `icon`, `bullets`. Row (icon + heading), then bullet list with grey text and muted bullet colour.

---

## widgets/topic/placeholder_image.dart

- **PlaceholderImage**  
  StatelessWidget; `height` (default 120), optional `width`. Grey container with rounded corners and centre image-outlined icon.

---

## widgets/topic/video_list_card.dart

- **VideoListCard**  
  StatelessWidget; `icon`, `label`, `checked`. White card with border; row: icon, label (2 lines max), optional check icon when checked.

---

## widgets/topic/mind_map_node.dart

- **MindMapNode**  
  StatelessWidget; `label`, `isCenter`, `width`, `height`. Container with rounded corners; centre node uses primary background and white text; branch node uses muted background and primary text.
- **MindMapBranch**  
  StatelessWidget; `label`, `icon`. Column: 48x48 container with icon, then label text (max 2 lines, 110 width).

---

## pubspec.yaml

- **name**: synaptiq. **description**: "Synaptiq — Where concepts connect."
- **dependencies**: flutter (sdk), camera ^0.11.0, camera_web ^0.3.5+3, cross_file ^0.3.4, cupertino_icons ^1.0.8, file_picker ^8.0.0, image_picker ^1.0.7, shared_preferences ^2.2.2.
- **dev_dependencies**: flutter_test (sdk), flutter_lints ^6.0.0.
- **environment**: sdk ^3.10.7.

---

## Navigation flows

1. **Start (SynaptiqScreen)**  
   User can: enter topic, select category chip, add resources (PDF, image, URL, text, or scan with camera), see scanned resources list and remove/edit, see "Your Learning Sessions" and tap to open TopicHomeScreen, tap header menu (⋮) → "Sessions / History" → SessionsHistoryScreen, tap "Generate Understanding" → BuildingUnderstandingScreen.

2. **BuildingUnderstandingScreen**  
   Shows steps and crescent loader; when steps complete, replaces with TopicHomeScreen(topic, category). Back button pops.

3. **TopicHomeScreen**  
   Opened from start (saved topic tap), from BuildingUnderstandingScreen (after generate), or from SessionsHistoryScreen. Back pops to previous screen. Five tabs: Overview, Video, Mind Map, Notes, Example. New topics (topicId null) are saved on first load.

4. **SessionsHistoryScreen**  
   Opened from start screen menu. Lists all saved topics; tap opens TopicHomeScreen. Pull-to-refresh reloads list. Back pops to start. On return to start, start screen refreshes saved topics list.

---

## Platform configuration

- **iOS** (Runner/Info.plist): Camera and photo library usage descriptions reference "Synaptiq". Display name Synaptiq.
- **Android** (AndroidManifest.xml): App label "Synaptiq"; camera permission and features declared.

---

End of implementation documentation.
