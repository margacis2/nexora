# Changelog

## 0.1.1 (2026-12-20)
### Added
- **Feature Flags (`lib/core/feature_flags.dart`):** `webShellV2`, `permissionCenter`, `customMiniApps`, `auroraThemes` (all OFF by default) with hidden `Settings > Developer Flags` screen.
- **Manifest v2 & DB v6 (`miniapp_manifest.dart`, `app_database.dart`, `permission_service.dart`):** Optional `schemaVersion`, `kind`, `externalLinks`, `homepage`, `memory.keepWarm`, fixed v2 permission vocabulary, Drift `mini_app_permission_grants` table with `ask|allow|deny` + `lastUsedAt`.
- **Native `:web` Web-Shell Runtime (`NexoraApplication.kt`, `WebShellActivity.kt`, `nexora_webshell_bridge.dart`):** Separate process Activity (`android:process=":web"`, `documentLaunchMode="intoExisting"`), `setDataDirectorySuffix`, per-app `ProfileStore` sessions, max 2 warm shells, instant resume, offline Retry overlay, leading `(N)` unread badge parser.
- **Social Catalog (Phase 4):** 11 web-shell manifests (`social.bluesky`, `social.facebook`, `social.messenger`, `social.instagram`, `social.linkedin`, `social.reddit`, `social.threads`, `social.tiktok`, `social.tumblr`, `social.vk`, `social.x`) and `Social` Store category.
- **Permission Center (Phase 5):** Risk-graded consent sheet with trust badges (`Official`, `Verified`, `Community`, `Local`) and `Settings > Mini-apps > [app]` tri-state toggles.
- **Custom Mini-Apps & Community Pipeline (Phases 6–7):** `CreateMiniAppScreen` (URL/JSON/import + GitHub issue URL builder), `manifest.schema.json`, `submit-miniapp.yml`, `validate_submission.py`, and safe `intake.yml` workflow.
- **Aurora Theme Engine (Phase 8):** `NexoraTokensExt` `ThemeExtension` with `Midnight`, `Amoled`, `Paper`, `Aurora`, accent picker, `*.nexora-theme.json` import/export, and WCAG 2.2 `4.5:1` auto-contrast.
- **Future Hook & QA Docs (Phase 9):** `PaymentCapability` interface + `NotImplementedPaymentCapability` stub, `docs/AUDIT_0.1.1.md`, `docs/SKILLS_NOTES.md`, `docs/DEVICE_QA_0.1.1.md`.
### Changed
- Bumped app version to `0.1.1+2` (`pubspec.yaml`, `SettingsScreen`, `MiniAppManifest.currentHostVersion`).
### Security
- Reserved and unconditionally rejected `payments` permission id; blocked IPs, `localhost`, and URL shorteners in v2 web-shell hosts; kept `NexoraBridge` strictly disabled on external pages; enforced no shell interpolation of untrusted issue bodies in `intake.yml`.
### Known limits
- Third-party sites cannot receive Web Push in Android WebView (leading `(N)` title badges are best-effort only). On-device `:web` multi-process QA remains pending in `docs/DEVICE_QA_0.1.1.md`.

## 2026-12-16 — Messaging Mini-Apps Mobile-First & Session-Safe Redesign
- **Mobile-First Viewports & No Fixed `0.56` Zoom:** Removed `zoom: 0.56` from `whatsapp-shell.css` (`whatsapp-web` `v1.1.3`, `cssVersion: "5"`, `441` B CSS), updated `telegram-web` (`v1.1.1`, `cssVersion: "3"`), defaulted `loadWithOverviewMode = false` in `NexoraWebViewPlugin.kt` with runtime `1:1 Readable Text` vs `Fit Screen Width` + `Auto / Mobile / Android Tablet / Desktop` selectors, and fixed `SemVer.compareTagVersions` CSS override gating so older cached CSS never overrides newer local packages.
- **Movable Edge Floating Handle (`miniapp_floating_control.dart`):** Replaced fixed top-center `NEXORA` pill overlay with an edge-snapping `30x46` dp draggable handle (`6` dp inset clearing Android OS edge-back gestures; Left/Right persistence), expandable action bar (`Back`, `NEXORA Home`, `Options`, `Hide Handle`), passive `onWebInteraction` scroll dimming, and automatic hiding when soft keyboard (`isKeyboardOpen` above `Scaffold`), fullscreen media, or dialogs appear.
- **Session Protection & Account Linking:** Added `MiniAppSessionManager.recoverCrashedSession()` so WebView renderer crashes preserve Recents URL & login sessions, added `AlertDialog` confirmation before `Uninstall` in Store (`Reset Handle` button also added), and added the official **Link WhatsApp on This Phone** QR / 8-character code guide.
- **Verification:** `flutter analyze` `0` issues; `121` passing unit/widget tests; split APKs (`arm64-v8a` `35,132,951` B, `armeabi-v7a` `27,419,235` B, `x86_64` `29,560,128` B); verified live on `TECNO_KI8` with persistent authenticated WhatsApp Linked Devices session (`id='side'`, `3` cookies) surviving upgrades, `force-stop` restarts, and temporary cache clears.

## 2026-12-16 — WhatsApp & Telegram Web Near-Native Upgrade (Initial)
- **Messaging Packages (`nexora-miniapps`):** Added maintained `apps/whatsapp-web` (`v1.1.2`, `cssVersion: "4"`, Desktop Chrome UA + portrait fit CSS) and `apps/telegram-web` (`v1.1.0`, `cssVersion: "2"`, Mobile Chrome UA + safe-area shell CSS), removed stale duplicates, and rebuilt live GitHub registry + `assets/registry/apps.json`.
- **Android WebView Native Bridge:** Added dynamic Chromium-version Desktop UA (`DESKTOP_CHROME_MATCHED_SENTINEL`), `View.LAYER_TYPE_HARDWARE`, pinch/zoom support, faded scrollbars, `setWebViewUserAgent`, cookie-preserving `clearWebCache`, `android.app.DownloadManager` (`startSystemDownload`) forwarding isolated `ProfileStore` cookies + UA, and `onRenderProcessGone` crash recovery callbacks.
- **Mini-App Runtime & Downloads/Uploads:** Debounced navigation updates (`280ms`), skipped redundant hash-change CSS/JS injections, added chunked `blob:` (`20` MB cap) + `data:` download capture with share actions, MIME-aware file picker, runtime `Auto` / `Desktop Site` / `Mobile Site` UA toggle, and fixed `MiniAppWebViewDebugScreen` cookie host title.
- **Liquid Glass Shell & Performance Modes:** Added `miniapp_shell_settings.dart` with `Original`, `Nexora Material`, and `Liquid Glass` (bounded blur on shell pills/sheets only, auto-disabled on `reduceMotion` / `lowRamDevice` / `batterySaver`) plus `Battery Saver`, `Balanced`, and `Performance` runtime modes.
- **Communication Hub & Tests:** Wired `Open WhatsApp Web` / `Open Telegram Web` cards into `CommunicationScreen`, added `test/miniapp/messaging_and_shell_test.dart`, verified `flutter analyze` (`0` issues), `118` passing unit/widget tests, split APKs (`arm64-v8a` `35,067,107` B), and real-device `TECNO_KI8` testing.

## 2026-12-12 — AI Center Complete Upgrade
- **Native GGUF Runtime Fix:** Added `native/llama_bridge/prebuilt` to `android/app/build.gradle.kts` `jniLibs.srcDirs` so `lib/arm64-v8a/libnexora_llama.so` (`6,931,472` B, `6/6` symbols verified) is packaged in `app-arm64-v8a-release.apk` (`33.4 MB`) and loads offline without external downloads.
- **5-Tab AI Center Redesign:** Rebuilt `AiCenterScreen` into **Chat**, **Models**, **Image**, **Video**, and **Connections** tabs using NEXORA Material 3 components.
- **Unified Provider Selector & Termux:** Added `On device` / `My server` / `Cloud API` switching without losing chat history, Android Termux setup guide + loopback/LAN/tunnel diagnostics (`ai_server_manager.dart`), and unencrypted remote HTTP warnings.
- **Model Library, Import & Compatibility:** Added verified Hugging Face GGUF entries (including Coding, Reasoning, and Abliterated), `.gguf`/`.onnx` import with SHA-256 & executable blocking (`ai_models_catalog.dart`), and `Supported` / `Experimental` / `Not supported` checks (including `GGUF_v3` support).
- **Image & Video Generation:** Added `ai_media_engine.dart` and `ai_media_tabs.dart` for SD WebUI, ComfyUI, Cloud Image API, and Custom/ComfyUI Video APIs with honest on-device capability checks and persistent generation history.
- **Page-Aware PDF RAG:** Added `pdf_rag_engine.dart` with FlateDecode stream decompression, per-page text extraction, scanned-PDF detection, BM25 retrieval, `[filename, p. N]` citations, and Cloud upload consent dialog.
