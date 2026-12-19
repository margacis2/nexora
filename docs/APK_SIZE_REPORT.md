# NEXORA APK Size Report

Updated: 2026-12-10 (`Milestone 10A Part A + Part B Size Diet`)  
Application ID: `com.nexora.app`  
Minimum Android SDK: API 26 (Android 8.0) | Compile SDK: 37

---

## 1. Executive Summary (Before vs After Size Diet)

Baseline (`64335fe`, pre-10A) was captured in [`docs/size-before.json`](size-before.json) before applying Milestone 10A Part A (design system, Plus Jakarta Sans Latin variable font subset, 15 module SVGs, adaptive launcher/monochrome icons, dark/light splash) and Part B (size diet).

Final post-diet obfuscated split release build command:

```sh
flutter build apk --release --target-platform android-arm,android-arm64 --split-per-abi --obfuscate --split-debug-info=build/symbols
```

Size-breakdown analysis JSON (`docs/size-after.json`) command:

```sh
flutter build apk --release --target-platform android-arm64 --split-per-abi --analyze-size
```

### Split Release APK Before / After Comparison

| Artifact / ABI | Before (Baseline `64335fe`) | After (Milestone 10A Part B, Obfuscated) | Delta (Bytes) | Delta (%) |
| :--- | ---: | ---: | ---: | ---: |
| `app-arm64-v8a-release.apk` | `34,200,611` B (`32.62 MiB` / `32.6MB` CLI) | `25,271,373` B (`24.10 MiB` / `24.1MB` CLI) | **`-8,929,238` B (`-8.52 MiB`)** | **`-26.1%`** |
| `app-armeabi-v7a-release.apk` | `26,306,675` B (`25.09 MiB`) | `23,939,915` B (`22.83 MiB` / `22.8MB` CLI) | **`-2,366,760` B (`-2.26 MiB`)** | **`-9.0%`** |
| `app-x86_64-release.apk` | `28,758,860` B (`27.43 MiB`) | **Excluded from release targets** (`x86_64` retained in debug) | **`-28,758,860` B** | **Excluded** |

- **Target Status:** Both `armeabi-v7a` (`22.83 MiB`) and `arm64-v8a` (`24.10 MiB`) are **under the 25 MB target** even after adding custom branding, adaptive launcher + splash assets, and the bundled `PlusJakartaSans-Latin.ttf` variable font.
- **Note on Installed Storage:** No physical Android device or emulator was attached locally (`adb devices` empty), so live on-device `.odex`/`.vdex` installation footprint is **not measured**. Uncompressed `arm64-v8a` APK ZIP entries total ~`27.5 MiB`.

---

## 2. Internal Breakdown of Final Obfuscated `app-arm64-v8a-release.apk` (`25,271,373` B)

Measured directly from the APK ZIP central directory:

| Category / Entry | Compressed Size | Uncompressed Size | Contents |
| :--- | ---: | ---: | :--- |
| `lib/arm64-v8a/libapp.so` | `12,059,608` B (`11.50 MiB`) | `12,059,608` B | Obfuscated AOT NEXORA Dart code (down from `14,156,760` B baseline = `-2,097,152` B) |
| `lib/arm64-v8a/libflutter.so` | `11,346,352` B (`10.82 MiB`) | `11,346,352` B | Flutter Engine runtime |
| `classes.dex` | `1,254,486` B (`1.20 MiB`) | `2,593,024` B | R8 full-mode shrunk Kotlin/Java Android bridges |
| `lib/arm64-v8a/libdartjni.so` | `131,944` B (`128.85 KiB`) | `131,944` B | Dart JNI bridge |
| `lib/arm64-v8a/libnexora_llama.so` | **`0` B** | **`0` B** | Moved out of core APK (`6,931,472` B saved); delivered via SHA-256 verified optional module pack (`assets/registry/module_packs.json`) |
| `assets/flutter_assets/` | `~207` KB | `~290` KB | `NOTICES.Z` (`115,856` B), `PlusJakartaSans-Latin.ttf` (`28,025` B comp / `50,796` B raw), `MaterialIcons-Regular.otf` (`21,670` B comp / `38,640` B raw), `nexora_logo.webp` (`12,898` B), 15 module SVGs (`~2.84` KB comp / `5,375` B raw), seed mini-apps (`~7.4` KB comp), SDK & registry JSON |
| `res/` + `resources.arsc` | `325,276` B + `12,224` B | — | Deduplicated WebP adaptive icons & dark/light splash (`res/` bitmaps shrunk from `3,067,391` B raw PNGs down to `159,260` B WebP; `resources.arsc` shrunk from `44,928` B to `12,224` B with `resConfigs "en"`) |

---

## 3. Per-Contributor Diff (`docs/size-before.json` -> `docs/size-after.json`)

Computed via subtree symbol/asset summation on non-obfuscated `arm64-v8a` `--analyze-size` outputs (`docs/size-before.json` vs `docs/size-after.json`):

### Largest Reductions

| Delta | Before -> After | Contributor | Optimization Applied |
| ---: | :--- | :--- | :--- |
| `-6,931,472` B | `6,931,472` -> `0` B | `lib/arm64-v8a/libnexora_llama.so` | Extracted from `android/app/src/main/jniLibs/` to optional SHA-256 verified downloadable module pack |
| `-374,587` B | `458,491` -> `83,904` B | `package:timezone` | Replaced `timezone/data/latest_all.dart` with `timezone/data/latest_10y.dart` |
| `-82,731` B | `82,731` -> `0` B | `package:xml` | Replaced with lightweight pure-Dart OpenXML scanner in `DocumentParser`; removed `xml` from `pubspec.yaml` |
| `-62,572` B | `62,572` -> `0` B | `package:petitparser` | Removed transitively with `package:xml` |
| `-32,704` B | `44,928` -> `12,224` B | `resources.arsc` | Enabled `resourceConfigurations += listOf("en")`, R8 `fullMode`, and `nonTransitiveRClass` |
| `-12,314` B | `1,492,048` -> `1,479,734` B | `package:material_ui` | Tree-shaking & dead-widget pruning across redesigned screens |
| `-1,059` B | `774 + 285` -> `0` B | `DebugProbesKt.bin` & `kotlin-tooling-metadata.json` | Stripped via Gradle `packaging.resources.excludes` |

### Branding Additions (Part A)

| Delta | Before -> After | Contributor | Details |
| ---: | :--- | :--- | :--- |
| `+311,534` B | `13,742` -> `325,276` B | `res/` | Added Android 8+ adaptive icons, Android 13 monochrome icon, and dark/light Android 12 splash drawables (converted from `3,067,391` B PNGs to `159,260` B WebP and deduplicated across `android12splash` / night densities) |
| `+209,111` B | `1,808,472` -> `2,017,583` B | `package:nexora` | Custom design system (`lib/core/design/`), in-house SVG parser, deferred loader, `NativeModuleInstaller` |
| `+135,117` B | `27,180` -> `162,297` B | `assets/flutter_assets/assets` | Added `PlusJakartaSans-Latin.ttf` (`50,796` B raw / `28,025` B compressed), `nexora_logo.webp` (`12,898` B), and 15 module SVGs (`5,375` B raw) |

---

## 4. Remaining Top 10 Contributors (Post-Diet `docs/size-after.json`)

| Rank | Decompressed / Tree Size | Contributor |
| ---: | ---: | :--- |
| 1 | `11,346,352` B (`11,080.4 KiB`) | `lib/arm64-v8a/libflutter.so` (Flutter Engine) |
| 2 | `2,641,121` B (`2,579.2 KiB`) | `lib/arm64-v8a/libapp.so/package:flutter` |
| 3 | `2,017,583` B (`1,970.3 KiB`) | `lib/arm64-v8a/libapp.so/package:nexora` |
| 4 | `1,479,734` B (`1,445.1 KiB`) | `lib/arm64-v8a/libapp.so/package:material_ui` |
| 5 | `1,396,817` B (`1,364.1 KiB`) | `lib/arm64-v8a/libapp.so/package:image` |
| 6 | `1,254,486` B (`1,225.1 KiB`) | `classes.dex` |
| 7 | `1,224,345` B (`1,195.6 KiB`) | `lib/arm64-v8a/libapp.so/@unknown` |
| 8 | `589,222` B (`575.4 KiB`) | `lib/arm64-v8a/libapp.so/package:archive` |
| 9 | `488,190` B (`476.7 KiB`) | `lib/arm64-v8a/libapp.so/dart:mixin_deduplication` |
| 10 | `353,942` B (`345.6 KiB`) | `lib/arm64-v8a/libapp.so/@shared` |

---

## 5. `pubspec.yaml` Dependencies Audit

| Package | Post-Diet AOT (`docs/size-after.json`) | Active Usage | Status / Action |
| :--- | ---: | :--- | :--- |
| `material_ui` | `1,479,734` B | Used in 43 files | **Kept** — required by Flutter 3.50 (`flutter/material.dart` is deprecated in favor of `material_ui`) |
| `image` | `1,396,817` B | `image_editor_processor.dart` | **Kept** — only image codec/filter engine in APK (no native duplicate bundled; pure-Dart tests rely on it) |
| `archive` | `589,222` B | Mini-app `.nexora` ZIP, `document_parser.dart` | **Kept** (File Manager migrated to native `java.util.zip` cleanly) |
| `flutter_map` | `247,558` B | `maps_screen.dart` (lazy `deferred as`) | **Kept** (zero native `.so` vs ~20 MB MapLibre GL) |
| `webview_flutter_android` | `146,829` B | `nexora_webview_bridge.dart`, Browser, Mini-App Runtime | **Kept** — system WebView bridge |
| `riverpod` / `flutter_riverpod` | `108` KB | App-wide state (`29` imports) | **Kept** |
| `drift` / `drift_sqflite` / `sqflite` | `107` KB | Encrypted-ready SQLite persistence using OS `sqlite3` (`0` B extra `.so`) | **Kept** (`sqlite3_flutter_libs` excluded) |
| `go_router` | `98` KB | Adaptive routing (`deferred as` for heavy modules) | **Kept** |
| `just_audio` / `audio_session` | `88` KB+ | Background gapless audio via OS Media3 (`0` B extra `.so`) | **Kept** |
| `timezone` | `83,904` B | Scheduled local reminders (`latest_10y.dart`) | **Trimmed** from `458,491` B (`latest_all.dart`) |
| `table_calendar` | `48,885` B | Calendar module (`deferred as`) | **Kept** |
| `video_player` | `23,675` B | Video player via Media3 ExoPlayer | **Kept** |
| `xml` (+ `petitparser`) | `0` B | Replaced by pure-Dart XML tag scanner in `document_parser.dart` | **Removed** (`-145,303` B combined AOT savings) |
| `dio`, `crypto`, `cryptography`, `flutter_secure_storage`, `flutter_local_notifications`, `path_provider`, `path`, `intl`, `file_picker`, `share_plus`, `url_launcher`, `webview_flutter`, `latlong2` | `< 75` KB each | Core networking, SHA-256, AES-GCM, Keystore, notifications, intents, location | **Kept** |
| `flutter_launcher_icons`, `flutter_native_splash`, `pigeon` | `0` B runtime | Dev-time icon/splash generators and Pigeon codegen (`dev_dependencies` only) | **Dev-only** (zero runtime package footprint) |

---

## 6. Optional Native Components & Lazy Loading Summary

1. **Optional AI Pack (`llama.cpp`):** `libnexora_llama.so` (`6,931,472` B, SHA-256 `0f7cb7e3a2c631600283735fb6844d03f17516c7b80eac506d8e109f88c45c16`) lives in `native/llama_bridge/prebuilt/arm64-v8a/libnexora_llama.so` + [`scripts/build_module_packs.dart`](../scripts/build_module_packs.dart) and is downloaded/imported on demand by `NativeModuleInstaller` into `<appSupport>/native_modules/arm64-v8a/`.
2. **Deferred Module Loading:** Heavy route modules (`miniapp_store`, `miniapp_runtime`, `pdf_tools`, `image_editor`, `calendar`, `browser`, `media_center`, `documents`, `file_manager`, `ai_center`, `maps`) use Dart `deferred as` in `lib/app/router/app_router.dart` so cold startup avoids initializing unused feature libraries.
3. **Android Gradle / Packaging Hardening:** `android.enableR8.fullMode=true`, `android.nonTransitiveRClass=true`, `resourceConfigurations += listOf("en")`, `isMinifyEnabled = true`, `isShrinkResources = true`, `useLegacyPackaging = false`, `META-INF/*.kotlin_module` / `LICENSE*` / `DebugProbesKt.bin` / `**/*.proto` excludes, and release ABI restriction (`armeabi-v7a`, `arm64-v8a`).

---

## 7. Incremental Feature Size Tracking (Post-10A Baseline `25,271,373` B `arm64-v8a`)

| Feature Section | `arm64-v8a` Size | `armeabi-v7a` Size | `arm64-v8a` Delta | Notes |
| :--- | ---: | ---: | ---: | :--- |
| **Milestone 10A Part B Baseline** | `25,271,373` B (`24.10 MiB`) | `23,939,915` B (`22.83 MiB`) | — | Post-diet release APKs |
| **PDF Module Rebuild** (Pigeon `PdfHostApi`, `SurfaceProducer`, progressive/tile reader, Drive/WPS Library & Tools UI, `ACTION_VIEW` intent filter) | `25,353,885` B (`24.18 MiB`) | `24,087,963` B (`22.97 MiB`) | **`+82,512` B (`+80.6 KiB`, `+0.33%`)** | Zero heavy native libs (uses OS `PdfRenderer`); stays well under 25 MB |
| **File Manager Rebuild from Scratch** (Deleted legacy Dart engine; Pigeon `FileServiceHostApi`, `NexoraFileJobService` DataSync foreground service, `.nexora_trash`, ES Home/Browser/Analyzer/APK Inspector) | `25,306,649` B (`24.13 MiB`) | `23,827,731` B (`22.72 MiB`) | **`-47,236` B (`-46.1 KiB`, `-0.19%` vs PDF)** | **`arm64-v8a` shrank by 46.1 KiB** despite full native FileService (`java.util.zip`, `StorageManager`, `StatFs`, `MediaStore`); cumulative delta from 10A Part B baseline: `+35,276` B (`+0.14%`) |
| **NEXORA v0.1.1 (Phases 0–9)** (`WebShellActivity` `:web` process, `ProfileStore`, 11 social `web-shell` manifests, `PermissionService` + Drift v6, Permission Center, Create Mini-App, Aurora Themes, `PaymentCapability` stub; signed with `-PnexoraAllowDebugSign=true`) | `35,216,119` B (`33.58 MiB` / `33.6MB` CLI) | `27,535,171` B (`26.26 MiB` / `26.3MB` CLI) | **`+83,168` B (`+81.2 KiB`, `+0.24%` vs `e17201f` `35,132,951` B)** | `x86_64`: `29,643,296` B (`28.27 MiB`, `+83,168` B vs `29,560,128` B). Includes bundled `libnexora_llama.so` (`6,931,472` B) from AI Center Upgrade. Zero new Dart/native dependencies added in v0.1.1. |
| **NEXORA v0.2 Phases 1–2 + Live QA Fixes** (QA fixes: `WebShellActivity` NoActionBar + vector `ShellIconDrawable`, registry seed merge, `360dp` Home/Settings fixes; v0.2: Native Bluesky AT Protocol client + Declarative Native Mini-Apps engine; `arm64-v8a` only) | `35,347,451` B (`33.71 MiB` / `33.7MB` CLI) | — | **`+131,332` B (`+128.3 KiB`, `+0.37%` vs v0.1.1)** | Zero new dependencies; both v0.2 routes `deferred as`. Live `TECNO_KI8`: native Bluesky uses `173,923` KB PSS vs `359,982` KB PSS combined for `:web` WebView Bluesky (`-186 MB` saved). |
