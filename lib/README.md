# Synaptiq — lib structure

- **core/** — App-wide config and constants  
  - `constants/feature_flags.dart` — Feature toggles (parent email, topic field, notify parent).

- **models/** — Data models (`saved_topic`, `scanned_resource`).

- **screens/** — Full-screen widgets (`synaptiq_screen`, `topic_home_screen`, `building_understanding_screen`, `camera_capture_screen`, `overall_progress_screen`, `sessions_history_screen`).

- **services/** — Business logic and storage  
  - **document_scanner/** — Native document scanner (stub/impl): `document_scanner.dart` (barrel), `document_scanner_stub.dart`, `document_scanner_impl.dart`.  
  - Root: `topic_storage`, `achievement_service`, `parent_notification_service`.

- **theme/** — `SynaptiqTheme` (colors, text styles, `ThemeData`).

- **utils/** — Helpers (`app_utils` for responsive values, formatting).

- **widgets/** — Reusable UI  
  - **building_understanding/** — `crescent_loader.dart` (crescent moon + orbiting dots).  
  - **camera/** — `document_scan_overlay.dart` (Apple-style scan frame + corner guides).  
  - **progress/** — Progress charts: `progress_line_chart`, `progress_bar_chart`, `progress_insights_section`.  
  - **topic/** — Topic-screen widgets: `overview_card`, `notes_section_card`, `mind_map_node`, etc.  
  - **water/** — Water animation for Building Understanding: `water_painters.dart` (barrel), `water_surface.dart`, `water_fill_painter.dart`, `wave_background_painter.dart`, `falling_drops_painter.dart`.  
  - Root: `synaptiq_header`, `achievement_card`, `notify_parent_email_dialog`, `progress_chart_placeholder`, `resource_input_grid`, etc.

Import progress charts via `widgets/progress_graphs.dart`. Import water painters via `widgets/water/water_painters.dart`. Import document scanner via `services/document_scanner/document_scanner.dart`.
