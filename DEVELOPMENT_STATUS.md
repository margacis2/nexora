# NEXORA Development Status

Updated: 2026-12-09

## Environment Snapshot
- **Flutter:** 3.50.1 (stable)
- **Dart:** 3.14.0
- **Android SDK:** 37.0 / Build-Tools 36.0.0 (`minSdk = 26`, `compileSdk = 37`, `package = com.nexora.app`)
- **Java:** 17.0.12 / Android Studio JBR 25.0.4
- **Physical device / emulator:** None attached in current environment (verified via `adb devices` and `emulator -list-avds`; verification uses `flutter analyze`, `flutter test`, and offline/local Gradle verification).
- **Network / DNS condition:** External DNS (`dl.google.com`, `repo1.maven.org`) currently refuses lookups (`RCODE_REFUSED`), blocking Gradle download of uncached Android dependencies for post-Milestone 1 plugins (`:audio_session` `gradle:9.0.1`, `video_player_android` `media3:1.9.2`, `webview_flutter_android` `androidx.webkit`).

## Milestone Progress
- [x] **Milestone 1 — Core Foundation** (`b692235`)
  - `com.nexora.app` Android config (`minSdk = 26`, `compileSdk = 37`, R8 minify + resource shrinking, network security config, Keystore AES-256-GCM channel & platform intent channel).
  - Drift SQLite schema (21 indexed tables + `MigrationStrategy`), `SecurityService`, `NexoraLogger`, `NotificationService`, `UniversalSearchService`, `ModuleRegistry`, Material 3 adaptive shell (`NexoraTheme`, `AdaptiveShell`).
  - Core Release Split APKs built & measured on disk (`16.01 MiB` `armeabi-v7a`, `18.19 MiB` `arm64-v8a`, `19.43 MiB` `x86_64`).
- [x] **Milestone 2 — Mini-App Platform** (`0599829`)
  - Strict `.nexora` ZIP package validation (path traversal defense, manifest validation, SHA-256 integrity, rollback backup, storage quota/cleanup, install logs).
  - Per-mini-app permissions, isolated storage, and origin-isolated local HTTP serving (`127.0.0.1:<port>`) with capability-gated `NexoraBridge` JS SDK bridge.
- [x] **Milestone 3 — Mini-App Store & GitHub Repository** (`0599829`)
  - Machine-readable `MiniAppRegistryService` with offline cache, ETag caching, bundled seed `assets/registry/apps.json`, retry/rate-limit handling, search, categories, permissions disclosure, and local `.nexora` sideloading.
  - Complete `nexora-miniapps/` community repository template (`registry/`, `categories/`, `apps/`, `developer/` docs, `.github/workflows/validate.yml`, PR template) + JS/TS `miniapp-sdk/` + `scripts/build_miniapps.dart`.
- [x] **Milestone 4 — Basic Built-in Applications** (`371cdef`)
  - Universal Converter (13 offline unit categories + favorites/history + optional timestamped ECB currency rates).
  - PDF Tools (`PdfToolboxPlugin.kt` using Android `PdfRenderer` + `PdfDocument`: view, zoom, page navigation, rotate, reorder, extract, merge, split, share, and API 35+ / fallback text search).
  - Basic Image Editor (isolate-backed downsampled previews, crop/rotate/flip/resize, brightness/contrast/saturation/filters, JPEG/PNG export, Undo/Redo, original preserved).
  - Lightweight Browser (Android WebView, tabs, private tabs clearing cookies/cache, search engine switcher, bookmarks, history, downloads, reader mode, desktop/mobile UA, zero native bridge exposed).
  - Calendar (`table_calendar` Month/2W/Week views, recurring rules, reminders, search, `.ics` import/export).
  - Scientific Calculator, Offline Notes (Markdown preview & tags), Expense Tracker (CSV export & category breakdown), and Scoped Storage File Manager.
- [x] **Milestone 5 — Media & Documents** *(Dart/UI/tests complete; full Android APK rebuild blocked by offline Maven DNS)*
  - Documents Center (`document_parser.dart` & `documents_center_screen.dart`): TXT/LOG/JSON, Markdown, CSV tables, native PDF handoff, read-only `.docx`/`.xlsx`/`.pptx` OpenXML previews, and external office app detection/handoff (`com.collabora.libreoffice`, `com.onlyoffice.documents`) for legacy/editable formats.
  - Media Center (`media_center_screen.dart`): audio/video playback (`just_audio`, `audio_session`, `video_player`), `MediaPlaylists` & `MediaPlaybackStates` Drift persistence, queue, speed, repeat/shuffle, SRT/WebVTT subtitles, audio track selection, resume playback, and Android Picture-in-Picture.
- [x] **Milestone 6 — External Integrations** *(Dart/UI/tests complete; tested cleanly in unit/widget suites)*
  - Communication Hub (`communication_screen.dart`): `CommunicationShortcuts`, `tel:`, `mailto:`, `sms:`, share sheet, and installed app checks/intents (WhatsApp, Signal, Telegram).
  - AI Tools Center (`ai_center_screen.dart`): local (`llama.cpp` / Ollama) and opt-in cloud endpoints (OpenAI-compatible / Gemini REST), Android Keystore AES-256-GCM credential storage, local model estimation, zero bundled model weights.
  - Maps & Travel (`maps_screen.dart`): lightweight `flutter_map` + `latlong2` OSM viewer with optional disk tile cache, `MapBookmarks` Drift persistence, and `geo:` external intent handoff (`Organic Maps` / `OsmAnd`).
- [x] **Milestone 7 — Advanced Ecosystem**
  - End-to-end `AppRouter` (`lib/app/router/app_router.dart`) wiring, universal offline search, backup export/import (including optional Keystore-encrypted backup envelope), notification feed, and offline Mini-App Store packaging pipeline (`scripts/build_miniapps.dart`).
- [~] **Milestone 8 — Optimization, Security Audit & Release**
  - [x] Responsive layout hardening (`NexoraEmptyState`, `ConverterScreen`, `CalendarScreen`) verified across `320px` phone, `840px` tablet, and landscape viewports.
  - [x] Full documentation suite (`docs/ARCHITECTURE.md`, `docs/SECURITY.md`, `docs/EVALUATIONS.md`, `docs/KNOWN_LIMITATIONS.md`, `docs/APK_SIZE_REPORT.md`, `README.md`).
  - [x] Unit, widget, database migration, and integration test suite (`flutter analyze`: 0 issues; `flutter test`: `39/39` passing).
  - [ ] **Final Full Release APK & App Bundle (`.aab`) build:** Blocked in this environment due to external DNS refusal (`RCODE_REFUSED` on `dl.google.com` / `repo1.maven.org`) preventing Gradle resolution of uncached `:audio_session` (`gradle:9.0.1`), `media3:1.9.2`, and `androidx.webkit`. Milestone 1 Core APKs remain verified on disk (`build/app/outputs/flutter-apk/`).
