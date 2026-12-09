# NEXORA

**Lightweight, Modular, Offline-First Android Super App & Mini-App Ecosystem**

- **Package ID:** `com.nexora.app`
- **Minimum Android Version:** API 26 (Android 8.0)
- **Framework:** Flutter 3.50.1 / Dart 3.14.0 / Material 3 / Riverpod / GoRouter / Drift (SQLite)
- **Privacy Guarantee:** No mandatory account, no advertisements, no tracking SDKs, local-first storage, Keystore-backed AES-256-GCM credentials & encrypted backups.

## Architecture Highlights

1. **Extensible Mini-App Platform (`.nexora`)**
   - Supports **Type A** (HTML/CSS/JS Web mini-apps), **Type B** (native-integrated mini-apps via `NexoraBridge`), and **Type C** (vetted external app/Custom Tab integrations).
   - Hardened `.nexora` ZIP installer with Zip Slip path-traversal protection, symlink rejection, ZIP bomb caps, SHA-256 verification, optional Ed25519 signature checks, atomic swap, version rollback, and per-mini-app storage/permission isolation.
   - Origin-isolated `MiniAppLocalOriginServer` (`http://127.0.0.1:<ephemeralPort>`) paired with `AndroidWebViewController` (`setAllowFileAccess(false)`, `setMixedContentMode(MixedContentMode.neverAllow)`), CSP headers (`connect-src 'self'` for offline mini-apps), and capability-token bridge verification.
   - Official **JavaScript & TypeScript SDK** in [`miniapp-sdk/`](miniapp-sdk/README.md) with 3 packaged offline example mini-apps.

2. **Mini-App Store & Official Repository Template**
   - Built-in Store consuming raw GitHub registry feeds (`registry/apps.json`) with SQLite cache, offline seed fallback, local `.nexora` import, updates, rollback, and installation logs.
   - Ready-to-publish repository template under [`nexora-miniapps/`](nexora-miniapps/README.md) (proposed repo: `github.com/margacis2/nexora-miniapps`) including GitHub Actions PR validation.

3. **Lightweight Built-In Applications**
   - **Universal Converter:** 13 offline unit categories + optional timestamped ECB currency rates.
   - **PDF Tools:** Native Android `PdfRenderer` + `PdfDocument` (`PdfToolboxPlugin.kt`) for viewing, zooming, rotating, reordering, extracting, merging, splitting, and text search without bundling PDFium.
   - **Basic Image Editor:** Isolate-backed downsampled previews, crop/rotate/flip/resize, color sliders, filters, JPEG/PNG conversion, Undo/Redo.
   - **Lightweight Browser:** Multi-tab WebView browser with private tabs, search engine selector, bookmarks, history, downloads, reader mode, desktop/mobile UA, and zero exposure of `NexoraBridge`.
   - **Calendar:** `table_calendar` Month/2W/Week views, recurring events, local reminders, search, `.ics` import/export.
   - **Notes, Scientific Calculator, Expense Tracker (CSV export), File Manager.**
   - **Media Center:** Audio & video playback on Android Media3 (`just_audio` + `video_player`) with queue, playlists, speed, repeat/shuffle, SRT/WebVTT subtitles, audio track selection, resume position, and PiP.
   - **Documents Center:** TXT, Markdown, CSV tables, native PDF handoff, read-only DOCX/XLSX/PPTX XML previews, and external office app detection.
   - **Communication Center, AI Center, Maps & Explore (`flutter_map` + OpenStreetMap + tile cache + `geo:` navigation handoff).**

## Build & Test Commands

```bash
# 1. Install dependencies
flutter pub get

# 2. (Optional) Re-package example .nexora mini-apps & registry index
dart run scripts/build_miniapps.dart

# 3. Static analysis & automated tests
flutter analyze
flutter test

# 4. Build Android APKs & App Bundle
flutter build apk --release --split-per-abi
flutter build appbundle --release
```

## Documentation

- [`DEVELOPMENT_STATUS.md`](DEVELOPMENT_STATUS.md) — Milestone progress & verified build status
- [`docs/QA_CHECKLIST.md`](docs/QA_CHECKLIST.md) — Milestone 9 manual & automated verification checklist
- [`docs/RELEASE_SIGNING.md`](docs/RELEASE_SIGNING.md) — Android keystore & `android/key.properties` signing guide
- [`NOTICE`](NOTICE) — Third-party open-source licenses & attribution summary
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) — System architecture & module structure
- [`docs/SECURITY.md`](docs/SECURITY.md) — Threat model, cryptography, WebView sandbox boundaries
- [`docs/APK_SIZE_REPORT.md`](docs/APK_SIZE_REPORT.md) — Core, Release split sizes, M9 deltas, and mini-app size measurements
- [`docs/EVALUATIONS.md`](docs/EVALUATIONS.md) — SQLCipher, PDFium, libVLC, Collabora/ONLYOFFICE, MapLibre, Matrix/WebRTC, AI evaluations
- [`docs/KNOWN_LIMITATIONS.md`](docs/KNOWN_LIMITATIONS.md) — Transparent platform & environment boundaries
