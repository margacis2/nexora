# NEXORA APK Size Report

Generated: 2026-12-09 (Updated through Milestone 9 Section 12)  
Application ID: `com.nexora.app`  
Minimum Android SDK: API 26 (Android 8.0) | Compile SDK: 37

---

## 1. Executive Summary

All **Milestone 9 (`Sections 1–12`)** split release APKs (`flutter build apk --release --split-per-abi`) built cleanly using a verified keystore configuration (`android/key.properties` via temporary gitignored test keystore during verification; secrets excluded from Git):

- **`app-armeabi-v7a-release.apk`:** **`24.96 MiB`** (`26,175,403` bytes; reported as `25.0MB` by Flutter CLI) — remains `< 25 MiB`
- **`app-arm64-v8a-release.apk`:** **`32.49 MiB`** (`34,069,339` bytes; reported as `32.5MB` by Flutter CLI) — includes stripped CPU-only `llama.cpp` C-ABI native library (`libnexora_llama.so` = `6,931,472` B / `6.61 MiB`, within Section 10's `8 MB` threshold); core non-LLM `arm64-v8a` overhead is `25.88 MiB` (`27,137,867` B) across all 12 Milestone 9 feature overhauls.
- **`app-x86_64-release.apk`:** **`27.30 MiB`** (`28,627,588` bytes; reported as `27.3MB` by Flutter CLI) — does not bundle `libnexora_llama.so`.
- **Lean Native Strategy Maintained:** Zero bundled SQLCipher, PDFium, libVLC, Chromium, LibreOffice, MapLibre GL, or Google Play Services binaries (`NexoraPdfPlugin`, `NexoraStoragePlugin`, `NexoraMediaPlugin`, `NexoraLocationPlugin`, `NexoraDohProxy` run strictly on Android OS framework & Jetpack AndroidX APIs).

---

## 2. Final Build Measurements (Milestone 9 Complete)

### A. Split Release APK Outputs (`flutter build apk --release --split-per-abi`)

| Artifact | Path | Exact Size (Bytes) | Size (MiB) | Notes |
| :--- | :--- | ---: | ---: | :--- |
| Split Release APK (`armeabi-v7a`) | `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` | `26,175,403` | `24.96 MiB` | No bundled GGUF native `.so` (`25.0MB` CLI) |
| Split Release APK (`arm64-v8a`) | `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` | `34,069,339` | `32.49 MiB` | Includes `6,931,472` B `libnexora_llama.so` (`32.5MB` CLI) |
| Split Release APK (`x86_64`) | `build/app/outputs/flutter-apk/app-x86_64-release.apk` | `28,627,588` | `27.30 MiB` | Emulator / x86_64 target (`27.3MB` CLI) |

*(Baseline M1–M8 historical builds before M9: `armeabi-v7a` `23,790,159` B, `arm64-v8a` `25,187,157` B, `x86_64` `26,619,180` B, universal `72,773,340` B, `.aab` `69,925,248` B, `app-debug.apk` `217,496,547` B.)*

### B. Internal Breakdown of Final `app-arm64-v8a-release.apk` (`34,069,339` bytes)

Inspected directly from the final Section 12 APK ZIP central directory:

| Category / Entry | Compressed Size | Uncompressed Size | Contents |
| :--- | ---: | ---: | :--- |
| `lib/arm64-v8a/libapp.so` | `14,156,760` B | `14,156,760` B | AOT-compiled NEXORA Dart/Flutter application code (`13.50 MiB`) |
| `lib/arm64-v8a/libflutter.so` | `11,346,352` B | `11,346,352` B | Flutter Engine runtime (`Impeller`/Skia + Dart VM, `10.82 MiB`) |
| `lib/arm64-v8a/libnexora_llama.so` | `6,931,472` B | `6,931,472` B | Stripped `arm64-v8a` CPU-only `llama.cpp` C-ABI wrapper (`6.61 MiB`, `< 8 MB`) |
| `lib/arm64-v8a/libdartjni.so` | `131,944` B | `131,944` B | Dart JNI bridge (`128.85 KiB`) |
| `dex` (`classes.dex`) | `1,193,144` B | `2,405,420` B | R8-shrunk Kotlin/Java plugins (`WebView`, `DohProxy`, `Storage`, `Media`, `Location`, `PdfToolbox`, `1.14 MiB`) |
| `assets/flutter_assets` | `166,416` B | `264,741` B | Notices, tree-shaken `MaterialIcons-Regular.otf` (`38,180` B raw, `97.7%` reduction), JS SDK, seed `.nexora` apps & registry |
| `res/` + `resources.arsc` | `51,799` B | `55,128` B | R8-shrunk Android resources (`isShrinkResources = true`) |
| Manifest & ZIP metadata | `28,791` B | `103,356` B | `AndroidManifest.xml`, APK v2/v3/v1 signatures, ZIP metadata |

---

## 3. Downloaded / Bundled Mini-App Packages & Seed Registry

| Artifact | Path | Exact Size (Bytes) | Size (KiB) | Notes |
| :--- | :--- | ---: | ---: | :--- |
| Focus Timer mini-app | `assets/miniapps/focus-timer.nexora` | `3,567` | `3.48 KiB` | Offline Pomodoro & session tracker |
| Quick Scratchpad mini-app | `assets/miniapps/quick-scratchpad.nexora` | `2,299` | `2.25 KiB` | Offline persistent mini-app pad |
| Password Dice mini-app | `assets/miniapps/password-dice.nexora` | `2,241` | `2.19 KiB` | CSPRNG passphrase generator |
| Offline Seed Registry | `assets/registry/apps.json` | — | — | Bundled offline seed index including `nexora-miniapps/apps/instagram` metadata |
| Instagram Webapp Package | `nexora-miniapps/apps/instagram/` | — | — | **Not bundled in APK**; distributed as `.nexora` via `nexora-miniapps` repo |

---

## 4. Optional & Heavyweight Native Components Strategy

| Component Category | Avoided Heavy Dependency | Strategy Used in NEXORA | Extra Native `.so` Overhead |
| :--- | :--- | :--- | ---: |
| SQLite Engine | `sqlite3_flutter_libs` / `sqlcipher_flutter_libs` | Android system SQLite via `drift_sqflite` (`sqlite3.source: system`) | **0 B** |
| PDF Viewing & Tools | Bundled PDFium / MuPDF native binaries | Android `PdfRenderer` + `PdfDocument` in `PdfToolboxPlugin.kt` | **0 B** |
| Web Runtime & Browser | Bundled Chromium / GeckoView | Android System WebView + `androidx.webkit` (`ProxyController`, DoH proxy) | **0 B** |
| Media Playback | Bundled `libVLC` / `FFmpeg` native builds | Android Media3 (`just_audio`, `video_player`) + `NexoraMediaPlugin.kt` + `NexoraMediaService.kt` | **0 B** extra `.so` |
| Office Documents | Bundled LibreOffice | Pure-Dart OpenXML read-only parser + external app handoff (`Collabora`/`ONLYOFFICE`) | **0 B** |
| AI / LLM Inference | Bundled GGUF / ONNX weights (`> 500 MB`) | Thin CPU-only `arm64-v8a` `libnexora_llama.so` (`6,931,472` B) + optional download path (`<appSupport>/native_modules/arm64-v8a/`) + Cloud/Server APIs | **`6,931,472` B** (`arm64-v8a` only; `< 8 MB` threshold) |
| Offline Mapping | MapLibre GL native binaries & MBTiles packs | Pure-Dart `flutter_map` + `NexoraLocationPlugin.kt` (`LocationManager` / `SensorManager`) + small viewport OSM tile cache | **0 B** |

---

## 5. Total Installed Storage Estimate

No physical Android device or emulator was attached in this build environment (`adb devices` and `flutter emulators` returned empty), so live ART `.odex`/`.vdex` expansion could not be sampled on-device. Uncompressed entries across the final `arm64-v8a` APK total `35,395,173` B (`33.76 MiB`), with user `.nexora` packages, offline OSM tiles, and downloaded `.gguf` models managed in user-clearable app directories.

---

## 6. Build Optimization Configuration & Commands

Enabled in `android/app/build.gradle.kts`:
- `isMinifyEnabled = true` (R8 shrinking & obfuscation with `android/app/proguard-rules.pro`)
- `isShrinkResources = true` (removes unused Android resources)
- `coreLibraryDesugaringEnabled = true`
- Flutter icon font tree-shaking (`MaterialIcons-Regular.otf`: `1,645,184` B -> `38,180` B, `97.7%` reduction)
- Keystore release signing enforced via `android/key.properties` (`docs/RELEASE_SIGNING.md`, zero silent debug-signing fallback)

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
| **Section 12** | Open-Source `NOTICE` & In-App Licenses screen (`OpenSourceNoticeScreen`), `android/key.properties` signing enforcement (no debug fallback), final QA checklist & documentation | `34,069,339` B (`32.49 MiB` / `32.5MB`) | `+131,236` B (`+128.16 KiB`) | `+8,882,182` B (`+8.47 MiB`) |
| **M9 On-Device Fixes** | Image Editor top-level isolate workers (`State` leak fix), Browser async `setProfile` + R8 ProGuard keep + custom-scheme/DoH guards, Calculator compact colored keypad + smart Backspace, unified `AppRecentsService` (Stack/Grid/List + Pin/Options) & `PopScope` Back stack across modules | `34,200,611` B (`32.62 MiB` / `32.6MB`) | `+131,272` B (`+128.20 KiB`) | `+9,013,454` B (`+8.60 MiB`) |
