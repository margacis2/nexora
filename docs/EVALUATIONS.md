# NEXORA Technical & Dependency Evaluations

To satisfy NEXORA's core size budget (`< 25 MB` split release APK target) and open-source/privacy constraints, heavyweight options were evaluated against Android built-ins and lightweight pure-Dart libraries.

## 1. Database Encryption: SQLCipher vs System SQLite + Keystore AES-GCM
- **Evaluated:** `sqlcipher_flutter_libs` (`0.7.0+eol`), `sqflite_sqlcipher` (`3.4.1`), `sqlite3` (`3.9.3` `sqlite3mc`).
- **Findings:**
  - Bundling SQLCipher/OpenSSL native `.so` libraries adds ~4–8 MB across ABIs (`libsqlcipher.so` + OpenSSL).
  - `sqlcipher_flutter_libs` is marked `+eol` on pub.dev.
  - Using `drift` + `drift_sqflite` (`sqflite` -> Android system SQLite) paired with `hooks.user_defines.sqlite3.source: system` avoids bundling any native SQLite `.so` binary (~0 MB added).
- **Decision:** Use system SQLite via `drift_sqflite` for general structured storage (`allowBackup="false"`, app-private sandbox mode `0700` on Android), and protect sensitive API keys and exported backups with **Android Keystore AES-256-GCM** + **PBKDF2-HMAC-SHA256**. Revisit `sqlite3mc` if full-DB encryption at rest becomes required and budget allows +3–5 MB.

## 2. PDF Rendering & Manipulation: Android `PdfRenderer` vs PDFium (`pdfrx`)
- **Evaluated:** `pdfrx` (bundles native PDFium `.so`, ~12–15 MB per ABI) vs Android built-in `android.graphics.pdf.PdfRenderer` + `PdfDocument` (API 21+).
- **Decision:** Implemented `PdfToolboxPlugin.kt` directly over Android's OS-provided `PdfRenderer` and `PdfDocument`. Adds **0 MB** native binary overhead while delivering viewing, zooming, rotation, extraction, reordering, merging, splitting, and native text search on Android 15+ (API 35+) with a literal-stream fallback on older APIs.

## 3. Media Engine: Android Media3 (`just_audio` + `video_player`) vs `libVLC`
- **Evaluated:** `media_kit` / `flutter_vlc_player` (`libVLC` adds ~25–35 MB) vs `just_audio` + `video_player`.
- **Findings:** Both `just_audio` and `video_player` on Android share `androidx.media3:media3-exoplayer` without duplicating engines or bundling FFmpeg/VLC decoders.
- **Decision:** Use `just_audio` + `video_player` + `audio_session`. Trade-off: container/codec coverage depends on Android OS/Media3 decoders (documented clearly; `libVLC` remains an optional future split module only if exotic codecs are demanded).

## 4. Office Suite: Collabora Office & ONLYOFFICE vs Lightweight Preview + Handoff
- **Evaluated:** Embedding Collabora Online / ONLYOFFICE SDKs natively inside Android.
- **Findings:** Full LibreOfficeKit/Collabora Android binaries add 60–100+ MB and GPL/MPL/AGPL embedding complexities.
- **Decision:** Keep NEXORA lightweight with pure-Dart `archive` + `xml` read-only text/table/slide previewers for `.docx`, `.xlsx`, `.pptx` + CSV/Markdown/TXT viewers, plus explicit package checks and intent handoff to installed Collabora Office (`com.collabora.libreoffice`), ONLYOFFICE (`com.onlyoffice.documents`), or downloadable store mini-apps.

## 5. Maps: `flutter_map` + OSM Cache vs MapLibre Native
- **Evaluated:** `maplibre_gl` (bundles native C++ MapLibre GL `.so` ~12–18 MB per ABI) vs pure-Dart `flutter_map` + `latlong2`.
- **Decision:** Use `flutter_map` with OpenStreetMap attribution, `User-Agent: NEXORA-Android/0.1.0`, optional disk tile cache (`CachingOsmTileProvider`), and `geo:` intent handoff to Organic Maps (`app.organicmaps`) / OsmAnd (`net.osmand`).

## 6. Communication: External App Intents vs Matrix/Element & WebRTC
- **Evaluated:** Integrating `matrix` Dart SDK or `flutter_webrtc` in v1.0.
- **Findings:** Full E2EE Matrix (`vodozemac` Rust native `.so`) and WebRTC native binaries add substantial APK size and server/account lifecycle scope.
- **Decision:** Implement privacy-preserving external app intents (Phone, SMS, WhatsApp, Telegram, Signal, Email) with graceful fallbacks and user-managed shortcuts now; reserve Matrix/Element and WebRTC for optional future modules/mini-apps.

## 7. AI Center: Local Inference Apps & Open HTTP APIs vs Bundled Models
- **Decision:** Never bundle multi-GB GGUF/ONNX weights inside NEXORA. Support explicit local HTTP inference servers (`llama.cpp` server / Ollama), encrypted opt-in cloud endpoints (OpenAI-compatible / Gemini REST), local model disk/RAM estimation, and installed app detection (PocketPal AI, Layla).
