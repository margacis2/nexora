# NEXORA Development Status

Updated: 2026-12-09

## Environment Snapshot
- **Flutter:** 3.50.1 (stable)
- **Dart:** 3.14.0
- **Android SDK:** 37.0 / Build-Tools 36.0.0 (`minSdk = 26`, `compileSdk = 37`, `package = com.nexora.app`)
- **Java / Keytool:** Java 17 / Android Studio JBR `keytool`
- **Android NDK:** `28.2.13676358` + CMake `3.22.1` + Ninja (built CPU-only `arm64-v8a` `libnexora_llama.so`)
- **Physical device / emulator:** None attached (`adb devices` and `flutter emulators` empty). Static analysis, unit/widget tests, and split release APK builds ran cleanly; real-device runtime QA remains **`Not tested`** per [`docs/QA_CHECKLIST.md`](docs/QA_CHECKLIST.md).

## Milestone Progress
- [x] **Milestones 1–8 (`50517a9`)** — Core foundation, `.nexora` runtime & Store, built-in tools, Media & Documents, External integrations, Ecosystem wiring, Optimization & Documentation. Baseline `arm64-v8a` release APK: `25,187,157` B (`24.02 MiB`).
- [x] **Milestone 9 — UX Overhaul, Native Bridges, Bug Fixes & Verification**
  - [x] **Section 1 (`fc18644`) — Mini-App Runtime & Recents:** `"type": "webapp"`, HTTPS `startUrl` + wildcard `allowedHosts`, custom-scheme redirect blocker, isolated cookie partitions, upload/WebRTC/fullscreen support, `PopScope` multi-stage Back + Toolbar, `MiniAppSessionManager` (`N=6` LRU, Drift v2, `onTrimMemory`), Recents screen.
  - [x] **Section 2 (`df23cb9`) — Instagram Webapp Package:** `nexora-miniapps/apps/instagram` (not bundled in APK), Chrome Android UA constant, `css/instagram-tweaks.css` with remote `cssVersion` OTA updates, `build_miniapps.dart` webapp support.
  - [x] **Section 3 (`44da841`) — Converter Swap & Currency Picker:** Animated swap (units + output->input) in all 13 categories, searchable flag currency selector, pinned `USD/EUR/INR/GBP` favorites, last pair remembered, timestamp + offline stale warning.
  - [x] **Section 4 (`f7eb6f5`) — PDF Tools Library First & Viewer:** Google Drive-style Library tab first, `MANAGE_EXTERNAL_STORAGE` (sideload) / SAF (`playFlavor`) storage flow, Drift v3 cache, `PdfRenderer` lazy LRU thumbnails, continuous scroll + zoom + fast-scroll `N / M` thumb + night invert + last page + Compress & Images-to-PDF.
  - [x] **Section 5 (`98d4746`) — Image Editor:** In-app `MediaStore` Gallery & Camera, responsive proxy isolate processing + full-res export, JPEG/PNG/WebP target-KB compression, LUTs/vignette/grain/sharpen/blur, draw/text/shapes/blur-erase, eyedropper, undo/redo, before/after compare, EXIF view/strip, batch export.
  - [x] **Section 6 (`05955b9`) — Calendar:** WCAG AA `ColorScheme` dark-mode overhaul, `1900–2100` Month+Year picker, Go-to-date dialog, Today button, Drift v4 History (swipe/all/single delete) & Bookmarks (note/rename/delete), `.ics` import/export.
  - [x] **Section 7 (`4d489af`) — Browser:** Local DoH proxy (`NexoraDohProxy.kt` + `androidx.webkit ProxyController`), native AdBlock `shouldInterceptRequest` + ABP filter lists + cosmetic CSS + per-site allowlist, Tab Groups, Incognito isolation, Link & Image long-press bottom sheets (peek WebView preview, download, Lens/Bing/Yandex visual search).
  - [x] **Section 8 (`4e64ff0`) — Media Center Videos/Music Split:** MediaStore scanning (`MediaLibraryItems` Drift v5), gesture ExoPlayer video (`SRT/VTT/ASS`, speed, A-B repeat, PiP, audio/subtitle pickers, resume), gapless audio, `AndroidEqualizer`, persistent mini-player, `NexoraMediaService` `MediaSession` lock-screen/headset controls.
  - [x] **Section 9 (`5f1b18e`) — File Manager:** ES-style dual home (category counts + `StatFs` storage bar + SAF/SD quick locations), breadcrumbs, grid/list/detailed views, isolate search/duplicates/junk cleaner/Zip-Slip extraction, Trash/Recycle bin, batch rename, background Copy/Move progress & cancel/undo.
  - [x] **Section 10 (`30d7bf0`) — AI Center & GGUF:** 3-step Wizard, 8 Cloud presets + Ollama/LM Studio/llama.cpp server presets, Keystore credentials, compiled `libnexora_llama.so` (`6,931,472` B stripped CPU `arm64-v8a`, `+6.81 MiB` APK delta `< 8 MB`), isolate `dart:ffi` token streaming + abort + auto template/RAM checks, curated downloader.
  - [x] **Section 11 (`251007b`) — Maps & Explore:** `NexoraLocationPlugin.kt` (Android `FUSED_PROVIDER` / GPS + compass, foreground rationale, `> 50m` poor-accuracy warning), OLC Plus Codes (`8+2`), reverse geocode, cached/rate-limited Nominatim & Photon autocomplete, `OSRM`/`Valhalla`/`ORS` routing + alternatives + turn-by-turn guidance + `geo:` Transit/Nav handoff, bookmarks, history, `z12–13` tile cache.
  - [x] **Section 12 (In commit) — Release Signing, Licenses, Checklist & Final Verification:** Replaced silent debug signing fallback in `android/app/build.gradle.kts` (`android/key.properties` required + `docs/RELEASE_SIGNING.md`), root `NOTICE` + `OpenSourceNoticeScreen` in Settings, `docs/QA_CHECKLIST.md`, updated docs, full test suite, and split APK measurements (`armeabi-v7a`: `26,175,403` B, `arm64-v8a`: `34,069,339` B, `x86_64`: `28,627,588` B).
