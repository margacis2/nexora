# NEXORA APK Size Report

Generated: 2026-12-09  
Application ID: `com.nexora.app`  
Minimum Android SDK: API 26 (Android 8.0) | Compile SDK: 37

---

## 1. Executive Summary

All final **Milestones 1–8** Android builds (`--release --split-per-abi`, universal `--release`, `--debug`, and Play Store `.aab` App Bundle) compiled cleanly.

- **ARM Split Release APKs under `< 25 MiB` Target:**
  - `app-armeabi-v7a-release.apk`: **22.69 MiB** (`23,790,159` bytes) — **Under 25 MB**
  - `app-arm64-v8a-release.apk`: **24.02 MiB** (`25,187,157` bytes; reported as `24.0MB` by Flutter CLI) — **Under 25 MiB**
  - `app-x86_64-release.apk`: **25.39 MiB** (`26,619,180` bytes; reported as `25.4MB` by Flutter CLI)
- **Play Store App Bundle (`.aab`):** **66.69 MiB** (`69,925,248` bytes across all 3 ABIs; per-device Play delivery serves ~22.7–25.4 MiB for the target ABI).
- **Zero Non-Flutter Native `.so` Bloat:** Inspecting `app-arm64-v8a-release.apk` confirms that **all native libraries (`lib/*.so`) are strictly Flutter/Dart runtime binaries** (`libapp.so`, `libflutter.so`, `libdartjni.so`), with zero bundled SQLCipher, PDFium, libVLC, Chromium, LibreOffice, MapLibre, or AI inference native libraries.

---

## 2. Final Build Measurements (Milestones 1–8 Complete)

### A. Core Application APK & App Bundle Outputs (`build/app/outputs/`)

| Artifact | Path | Exact Size (Bytes) | Size (MiB) | Notes |
| :--- | :--- | ---: | ---: | :--- |
| Split Release APK (`armeabi-v7a`) | `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` | 23,790,159 | 22.69 MiB | **Under 25 MiB target** |
| Split Release APK (`arm64-v8a`) | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` | 25,187,157 | 24.02 MiB | **Under 25 MiB target** (`24.0MB` CLI) |
| Split Release APK (`x86_64`) | `build/app/outputs/flutter-apk/app-x86_64-release.apk` | 26,619,180 | 25.39 MiB | Emulator / x86_64 target (`25.4MB` CLI) |
| Universal Release APK (all 3 ABIs) | `build/app/outputs/flutter-apk/app-release.apk` | 72,773,340 | 69.40 MiB | Multi-ABI universal binary (`69.4MB` CLI) |
| Android App Bundle (`.aab`) | `build/app/outputs/bundle/release/app-release.aab` | 69,925,248 | 66.69 MiB | Play Store multi-ABI bundle (`66.7MB` CLI) |
| Debug APK (unstripped + VM symbols) | `build/app/outputs/flutter-apk/app-debug.apk` | 217,496,547 | 207.42 MiB | Debug / dev only |

### B. Milestone 1 Core Shell vs Full Milestones 1–8 Ecosystem Comparison

| Split ABI | Core Shell Only (Milestone 1) | Full Ecosystem (Milestones 1–8) | Delta Added by All Modules & Plugins |
| :--- | ---: | ---: | ---: |
| `armeabi-v7a` | `16,790,438` B (`16.01 MiB`) | `23,790,159` B (`22.69 MiB`) | `+6,999,721` B (`+6.68 MiB`) |
| `arm64-v8a` | `19,072,172` B (`18.19 MiB`) | `25,187,157` B (`24.02 MiB`) | `+6,114,985` B (`+5.83 MiB`) |
| `x86_64` | `20,373,123` B (`19.43 MiB`) | `26,619,180` B (`25.39 MiB`) | `+6,246,057` B (`+5.96 MiB`) |

Adding the Mini-App Store/Runtime, WebView Browser, Converter, Kotlin `PdfToolboxPlugin`, Image Editor, Calendar, Calculator, Notes, Expense Tracker, File Manager, Media3 Audio/Video (`just_audio`, `video_player`, `audio_session`), OpenXML Document Previews, Communication Hub, AI Center, and OSM Maps (`flutter_map`) increased the primary `arm64-v8a` APK by only **5.83 MiB**.

### C. Internal Breakdown of `app-arm64-v8a-release.apk` (`25,187,157` bytes)

Inspected directly from the ZIP table of contents of the final release APK:

| Category / Entry | Compressed Size | Uncompressed Size | Share / Contents |
| :--- | ---: | ---: | :--- |
| `lib/arm64-v8a/libapp.so` | 12,256,216 B | 12,256,216 B | Ahead-of-Time compiled NEXORA Dart/Flutter application code |
| `lib/arm64-v8a/libflutter.so` | 11,346,352 B | 11,346,352 B | Flutter Engine runtime (`Impeller`/Skia + Dart VM) |
| `lib/arm64-v8a/libdartjni.so` | 131,944 B | 131,944 B | Dart JNI bridge |
| `dex` (`classes.dex`) | 1,149,058 B | 2,317,088 B | R8-shrunk Android/Kotlin + Media3 + WebView + PdfToolboxPlugin (`1.10 MiB`) |
| `flutter_assets` | 158,467 B | 248,805 B | Notices (`114,596` B), tree-shaken `MaterialIcons-Regular.otf` (`13,214` B / `21,992` B raw, 98.7% reduction), JS SDK, `.nexora` seed apps, `apps.json`, shaders |
| `resources` (`res/` + `resources.arsc`) | 51,411 B | 54,116 B | R8-shrunk Android resources (`isShrinkResources = true`) |
| Manifest & ZIP metadata | 27,662 B | 99,347 B | `AndroidManifest.xml`, signatures, metadata |

---

## 3. Downloaded / Bundled Mini-App Packages & Seed Registry

| Artifact | Path | Exact Size (Bytes) | Size (KiB) | Notes |
| :--- | :--- | ---: | ---: | :--- |
| Focus Timer mini-app | `assets/miniapps/focus-timer.nexora` | 3,567 | 3.48 KiB | Offline Pomodoro & session tracker |
| Quick Scratchpad mini-app | `assets/miniapps/quick-scratchpad.nexora` | 2,299 | 2.25 KiB | Offline persistent mini-app pad |
| Password Dice mini-app | `assets/miniapps/password-dice.nexora` | 2,241 | 2.19 KiB | CSPRNG passphrase generator |
| Offline Seed Registry | `assets/registry/apps.json` | 6,879 | 6.72 KiB | 7-entry SHA-256 verified catalog |
| **Total Bundled Seed Assets** | **`assets/miniapps/` + `assets/registry/`** | **14,986** | **14.63 KiB** | **~0.014 MiB** |

At runtime, user-downloaded `.nexora` packages reside separately under app-private files (`<files>/miniapps/<id>/`) and can be uninstalled or have their storage cleared independently.

---

## 4. Optional & Heavyweight Native Components (Intentionally Omitted)

| Component Category | Avoided Heavy Dependency | Strategy Used in NEXORA | Extra Native `.so` Overhead |
| :--- | :--- | :--- | ---: |
| SQLite Native Engine | `sqlite3_flutter_libs` / `sqlcipher_flutter_libs` (`+eol`) | Android system SQLite via `drift_sqflite` (`sqlite3.source: system`) | **0 B** |
| PDF Viewing & Tools | Bundled PDFium / MuPDF native binaries | Android `PdfRenderer` + `PdfDocument` in `PdfToolboxPlugin.kt` | **0 B** |
| Web Runtime & Browser | Bundled Chromium / GeckoView | Android System WebView via `webview_flutter_android` | **0 B** |
| Media Playback | Bundled `libVLC` / `FFmpeg` native builds | Android Media3 (`just_audio`, `video_player`) + OS codecs + PiP | **0 B** extra `.so` (`classes.dex` Media3 bytecode only) |
| Office Document Suite | Bundled LibreOffice / native converters | Pure-Dart `archive` + `xml` OpenXML parsers (`.docx`, `.xlsx`, `.pptx`) + CSV/MD/TXT (`document_parser.dart`) + intent handoff | **0 B** |
| AI / LLM Inference | Bundled GGUF / ONNX / PyTorch weights | On-demand local HTTP (`llama.cpp` / Ollama) or opt-in cloud endpoints (Keystore-wrapped API keys) | **0 B** |
| Offline Mapping | MapLibre GL native binaries & MBTiles packs | Pure-Dart `flutter_map` + OSM tiles / `geo:` external map intent handoff | **0 B** |

---

## 5. Total Installed Storage Estimate

No physical Android device or emulator was attached in this build environment (`adb devices` and `flutter emulators` returned empty), so on-device ART `.odex`/`.vdex` expansion could not be measured live. From the verified `arm64-v8a` release APK internals (`24.02 MiB` APK; total uncompressed entries across native libs, DEX, assets, resources, and manifest = `26,453,868` B / `25.23 MiB` before Android runtime DEX-to-OAT optimization), initial footprint remains compact at baseline plus per-user `.nexora` mini-app downloads (`~2–4 KiB` for seed apps) and user media/documents.

---

## 6. Build Optimization Configuration & Commands

Enabled in `android/app/build.gradle.kts`:
- `isMinifyEnabled = true` (R8 shrinking & obfuscation with `android/app/proguard-rules.pro`)
- `isShrinkResources = true` (removes unused Android resources)
- `coreLibraryDesugaringEnabled = true`
- Flutter icon font tree-shaking (`MaterialIcons-Regular.otf`: `1,645,184` B -> `21,992` B, `98.7%` reduction)

Reproducible build commands:

```bash
flutter build apk --release --split-per-abi
flutter build apk --release
flutter build appbundle --release
flutter build apk --debug
```

---

## 7. Milestone 9 Size Delta Log (`arm64-v8a` Split APK)

Tracked against the Milestone 8 (`50517a9`) `arm64-v8a` release split baseline of **`25,187,157` bytes (`24.02 MiB` / `24.0MB` CLI)**:

| Section | Description | New `arm64-v8a` Size | Section Delta | Cumulative Delta vs M8 |
| :--- | :--- | ---: | ---: | ---: |
| Baseline (M8 `50517a9`) | Final M1–M8 release baseline | `25,187,157` B (`24.02 MiB`) | — | — |
| **Section 1** | Mini-app `webapp` type, `NexoraWebViewPlugin.kt` (`androidx.webkit:1.15.0`), `PopScope`, `MiniAppSessionManager` & Recents UI/Drift v2 | `25,319,069` B (`24.15 MiB` / `24.1MB`) | `+131,912` B (`+128.82 KiB`) | `+131,912` B (`+0.13 MiB`) |
| **Section 2** | `nexora-miniapps/apps/instagram` webapp package (`cssVersion` support; NOT bundled in APK, seed index JSON only) | `25,319,225` B (`24.15 MiB` / `24.1MB`) | `+156` B (`+0.15 KiB`) | `+132,068` B (`+0.13 MiB`) |
| **Section 3** | Converter unit+value swap (`swapUnitAndValue`, animated rotation) & searchable flag currency picker with stale/favorite/last-pair support | `25,319,361` B (`24.15 MiB` / `24.1MB`) | `+136` B (`+0.13 KiB`) | `+132,204` B (`+0.13 MiB`) |
| **Section 4** | PDF Library first (`PdfLibraryItems` Drift v3), `NexoraStoragePlugin.kt` (`MediaStore`/SAF/`FileProvider`/`Print`), LRU continuous Viewer, `Compress` & `Images -> PDF` | `25,452,265` B (`24.27 MiB` / `24.3MB`) | `+132,904` B (`+129.79 KiB`) | `+265,108` B (`+0.25 MiB`) |
| **Section 5** | In-app `MediaStore` Gallery & Camera (`NexoraStoragePlugin.kt`), proxy isolate `ImageEditorProcessor` (`WebP`, bitmap fonts, LUTs, blur-erase, shapes, target KB, EXIF strip), before/after split & batch UI | `26,059,849` B (`24.85 MiB` / `24.9MB`) | `+607,584` B (`+593.34 KiB`) | `+872,692` B (`+0.83 MiB`) |
| **Section 6** | Calendar dark-mode WCAG AA `ColorScheme` theming, `1900–2100` Month+Year & Go-to-date pickers, Drift v4 `CalendarHistory` & `CalendarBookmarks` screens | `26,256,833` B (`25.04 MiB` / `25.0MB`) | `+196,984` B (`+192.37 KiB`) | `+1,069,676` B (`+1.02 MiB`) |
| **Section 7** | Browser DoH loopback proxy (`NexoraDohProxy.kt` + `ProxyController`), native AdBlock `shouldInterceptRequest` + ABP filter lists + cosmetic CSS, Tab Groups, long-press Link/Image sheets & visual search | `26,388,489` B (`25.17 MiB` / `25.2MB`) | `+131,656` B (`+128.57 KiB`) | `+1,201,332` B (`+1.15 MiB`) |
| **Section 8** | Media Center Videos/Music split (`MediaLibraryItems` Drift v5), `NexoraMediaPlugin.kt` (`MediaStore`/thumbnails/ID3 art) + `NexoraMediaService.kt` (`MediaSession`), gesture ExoPlayer video (`SRT/VTT/ASS`/A-B/PiP), gapless audio + `AndroidEqualizer` + persistent mini player | `26,078,389` B (`24.87 MiB` / `24.9MB`) | `-310,100` B (`-302.83 KiB`) | `+891,232` B (`+0.85 MiB`) |
| **Section 9** | Dual-home File Manager (`FileManagerEngine` isolate listing/search/ZIP traversal check/SHA-256 duplicates/junk cleaner/trash + `NexoraStoragePlugin.kt` `StatFs`, MediaStore categories & SAF tree browser) | `26,669,393` B (`25.43 MiB` / `25.4MB`) | `+591,004` B (`+577.15 KiB`) | `+1,482,236` B (`+1.41 MiB`) |
| **Section 10** | AI Center 3-step Wizard (Cloud/Server/Local presets, Keystore keys), isolate `dart:ffi` `llama.cpp` CPU-only `libnexora_llama.so` (`6,931,472` B stripped, `< 8 MB` APK cost), GGUF header parser, RAM guard & curated resumable downloader | `33,805,911` B (`32.24 MiB` / `32.2MB`) | `+7,136,518` B (`+6.81 MiB` / `+7.14 MB`) | `+8,618,754` B (`+8.22 MiB`) |
| **Section 11** | Maps & Explore foreground location (`NexoraLocationPlugin.kt` Fused/GPS/Compass), >50 m accuracy warning, Plus Codes (`OLC 8+2`), Nominatim/Photon cached autocomplete, OSRM/Valhalla/ORS routing + turn-by-turn guidance, saved places & history | `33,938,103` B (`32.37 MiB` / `32.4MB`) | `+132,192` B (`+129.09 KiB`) | `+8,750,946` B (`+8.35 MiB`) |

