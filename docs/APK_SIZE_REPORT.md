# NEXORA APK Size Report

Generated: 2026-12-09  
Application ID: `com.nexora.app`  
Minimum Android SDK: API 26 (Android 8.0) | Target/Compile SDK: 37

---

## 1. Executive Summary & Build Scope

NEXORA's host architecture separates core shell, database persistence, and lightweight Dart/platform modules from heavyweight third-party native engines and `.nexora` mini-app packages.

- **Measured Core APKs on Disk:** The Milestone 1 Core Foundation build produced release split APKs well below the **25 MB** per-ABI target (`16.01 MiB` for `armeabi-v7a`, `18.19 MiB` for `arm64-v8a`, `19.43 MiB` for `x86_64`).
- **Full Milestones 2–6 Release APK / AAB Status:** Currently **blocked in this offline build environment** because external DNS (`dl.google.com`, `repo1.maven.org`) returns `RCODE_REFUSED`. Running Gradle offline (`.\gradlew.bat assembleRelease --offline`) failed configuring `:audio_session` (`No cached version of com.android.tools.build:gradle:9.0.1 available for offline mode`), and `video_player_android` / `webview_flutter_android` also require uncached Android Maven artifacts (`androidx.media3:media3-exoplayer:1.9.2`, `androidx.webkit`).

> [!IMPORTANT]
> The APK byte counts below are directly measured from the Milestone 1 build outputs on disk in `build/app/outputs/flutter-apk/`. They do not yet include the native Android bindings added later for `webview_flutter_android`, `just_audio`, `audio_session`, and `video_player`, nor has an `.aab` App Bundle been assembled offline yet.

---

## 2. Measured Build & Asset Breakdown

### A. Core Application APK Outputs (Milestone 1 Build on Disk)

| Artifact | Path | Exact Size (Bytes) | Size (MiB) | Target Status (< 25 MB) |
| :--- | :--- | ---: | ---: | :--- |
| Split Release APK (`armeabi-v7a`) | `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` | 16,790,438 | 16.01 MiB | **Under target** |
| Split Release APK (`arm64-v8a`) | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` | 19,072,172 | 18.19 MiB | **Under target** |
| Split Release APK (`x86_64`) | `build/app/outputs/flutter-apk/app-x86_64-release.apk` | 20,373,123 | 19.43 MiB | **Under target** |
| Universal Release APK (all ABIs) | `build/app/outputs/flutter-apk/app-release.apk` | 55,025,711 | 52.48 MiB | Multi-ABI universal binary |
| Debug APK (unstripped + VM symbols) | `build/app/outputs/flutter-apk/app-debug.apk` | 173,002,088 | 164.99 MiB | Debug / dev only |
| Android App Bundle (`.aab`) | *Not built offline* | — | — | Pending Maven network access |

### B. Downloaded / Bundled Mini-App Packages & Seed Registry

| Artifact | Path | Exact Size (Bytes) | Size (KiB) | Notes |
| :--- | :--- | ---: | ---: | :--- |
| Focus Timer mini-app | `assets/miniapps/focus-timer.nexora` | 3,567 | 3.48 KiB | Offline Pomodoro & session tracker |
| Quick Scratchpad mini-app | `assets/miniapps/quick-scratchpad.nexora` | 2,299 | 2.25 KiB | Offline persistent mini-app pad |
| Password Dice mini-app | `assets/miniapps/password-dice.nexora` | 2,241 | 2.19 KiB | CSPRNG passphrase generator |
| Offline Seed Registry | `assets/registry/apps.json` | 6,879 | 6.72 KiB | 7-entry signed/SHA-256 verified catalog |
| **Total Bundled Seed Assets** | **`assets/miniapps/` + `assets/registry/`** | **14,986** | **14.63 KiB** | **~0.014 MiB** |

Downloaded `.nexora` mini-apps at runtime are stored outside the APK in app-private storage (`<files>/miniapps/<id>/`) and can be uninstalled or have their isolated storage wiped individually from the Mini-App Store or Storage screens.

### C. Optional Native & Heavyweight Components (Intentionally Omitted from Core APK)

| Component Category | Avoided Heavy Dependency | Strategy Used in NEXORA | Core APK Native Overhead |
| :--- | :--- | :--- | :--- |
| SQLite Native Engine | `sqlite3_flutter_libs` / `sqlcipher_flutter_libs` (`+eol`) | Android system SQLite via `drift_sqflite` (`pubspec.yaml` `sqlite3.source: system`) | **0 B bundled `.so`** |
| PDF Viewing & Tools | Bundled PDFium / MuPDF native binaries | Android `PdfRenderer` + `PdfDocument` in `PdfToolboxPlugin.kt` (platform channel) | **0 B external native libs** |
| Web Runtime & Browser | Bundled Chromium / GeckoView | Android System WebView via `webview_flutter_android` | **0 B browser engine** |
| Media Playback | Bundled `libVLC` / `FFmpeg` native builds | Platform Media3 / Android codecs via `just_audio` & `video_player`, plus PiP / external intents | Platform plugin bindings only |
| Office Document Suite | Bundled LibreOffice / native converters | Pure-Dart `archive` + `xml` read-only OpenXML parsers (`.docx`, `.xlsx`, `.pptx`) + CSV/Markdown/TXT (`document_parser.dart`) + system app intent handoff | **0 B office binaries** |
| AI / LLM Inference | Bundled GGUF / ONNX / PyTorch weights | On-demand local HTTP (`llama.cpp` / Ollama) or opt-in cloud endpoints (Android Keystore API keys) | **0 B model weights** |
| Offline Mapping | MapLibre GL native binaries & MBTiles packs | Pure-Dart `flutter_map` + OSM tiles / `geo:` external map intent handoff | **0 B native map libs** |

### D. Estimated Total Installed Storage

Without an attached Android device (`adb devices` returned no physical device or AVD in this environment), runtime ART compilation (`.odex`/`.vdex`), extracted WebView caches, and user files cannot be measured on-device.

At first launch from a split release install (`arm64-v8a`), baseline storage consists of:
- **Split APK + Flutter AOT (`libflutter.so` + `libapp.so`) + DEX**: ~`18.2 MiB` compressed package baseline (plus Android system APK expansion / ART artifacts).
- **Pre-seeded Mini-Apps**: `14.6 KiB` bundled seed assets (`assets/miniapps/` + `assets/registry/apps.json`).
- **User Mini-App Packages, Cache & Documents**: `0 B` initially, growing strictly per user downloads, local imports, bookmarks, and notes.

---

## 3. Optimization Settings Enabled

In `android/app/build.gradle.kts`:
- `isMinifyEnabled = true` (R8 code shrinking & obfuscation with `android/app/proguard-rules.pro`)
- `isShrinkResources = true` (removes unused Android resources)
- `coreLibraryDesugaringEnabled = true` (required for `flutter_local_notifications` while keeping `minSdk = 26`)

---

## 4. How to Reproduce Full Final Release APK & AAB Builds

Once internet / Maven DNS access to `dl.google.com` and `repo1.maven.org` is available, run:

```bash
flutter clean
flutter pub get
flutter build apk --release --split-per-abi
flutter build apk --release
flutter build appbundle --release
```

Then verify resulting sizes in `build/app/outputs/flutter-apk/` and `build/app/outputs/bundle/release/app-release.aab`.
