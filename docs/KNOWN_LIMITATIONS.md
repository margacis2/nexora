# NEXORA Known Limitations

1. **Physical Device / Emulator Verification:**
   - Core Android runtime verified live on physical `TECNO_KI8` (`arm64-v8a` — `libnexora_llama.so` offline GGUF inference, GitHub Store & OTA `.nexora` updates, `web.whatsapp.com` Desktop Chrome UA & QR login screen, `web.telegram.org/k/` sign-in, isolated `ProfileStore`, Liquid Glass shell, landscape rotation, and multi-session Recents retention), while automated `118` unit/widget tests and split release builds succeeded cleanly.
   - **Remaining unverified on-device items:** Live post-login authenticated WhatsApp/Telegram chat scrolling, peer messaging, voice recording, live chat upload/download flows (awaiting signed-in user accounts on device), and large-scale hardware benchmarks (500-page PDF FPS/RAM, `10k`-item File Manager FPS, `NexoraMediaService`, `NexoraDohProxy`, `NexoraLocationPlugin`) remain unverified in [`docs/QA_CHECKLIST.md`](QA_CHECKLIST.md) and [`docs/PDF_PROFILE_REPORT.md`](PDF_PROFILE_REPORT.md).

2. **Android WebView Process Isolation & Background Push:**
   - Android WebView executes inside NEXORA's host process UID. Per-mini-app `ProfileStore` cookie partitions, origin isolation, disabled `file://` access, custom-scheme redirect blocking, strict CSP, and disabled `NexoraBridge` on remote `webapp` origins provide logical isolation rather than OS-level multi-process sandboxing.
   - Web-based messaging clients (`WhatsApp Web`, `Telegram Web`) do not have background FCM wake-ups when NEXORA is completely closed.

3. **Instagram, WhatsApp & Telegram WebApps (`nexora-miniapps/apps/*`):**
   - Meta / Telegram update upstream web DOM structures frequently; optional shell CSS rules (`cssVersion`) are best-effort and do not modify official auth, CAPTCHA, or security controls.
   - Native-only capabilities (AR camera effects, OS-level VoIP CallKit/ConnectionService calls, and some mobile-app-only controls) do not exist in the official web clients.
   - If a remote site ever blocks embedded WebViews despite Desktop/Mobile UA switching, users can switch UA modes (`Auto` / `Desktop Site` / `Mobile Site`) or open the page in NEXORA Browser / external browser.

4. **PDF Tools, Encryption & Text Search (API 26–37):**
   - Uses native OS `PdfRenderer` + Pigeon (`PdfHostApi`) + `TextureRegistry.SurfaceProducer` (`0` heavy native `.so` libraries added vs ~12–15 MB PDFium). Text selection & freehand annotation are out of scope.
   - Password-protected PDF decryption via `PdfRenderer` `LoadParams` is supported on **Android 15+ (API 35+)** only; older API levels show an explicit prompt offering external PDF reader handoff.
   - Structured text search (`PdfRenderer.Page.getTextContents()`) requires API 35+; API 26–34 performs best-effort literal uncompressed PDF string scanning and offers external search handoff cleanly.

5. **Image Editor Formats:**
   - Editing uses downsampled preview proxies in Dart isolates (`image` package) with full-resolution rendering on export. JPEG, PNG, and Android WebP encoding are supported; **AVIF export** is omitted from pure-Dart export because universal encoding without heavy native encoders (`libavif`) is not available across all Android 8+ devices.

6. **Browser DoH Proxy & Reverse Image Search Endpoints:**
   - The local DNS-over-HTTPS resolver (`NexoraDohProxy.kt` via `androidx.webkit` `ProxyController`) routes **NEXORA Browser WebViews only** and never alters system-wide Android DNS.
   - Live visual search verification showed **Google Lens**, **Bing Visual Search**, and **Yandex Images** support URL-based lookup; **TinEye** returns HTTP 403 without paid API access and **Brave Search / DuckDuckGo** lack public URL visual search endpoints, so those three were dropped cleanly. Direct multipart uploads for `data:` / `blob:` images are attempted best-effort and fall back gracefully if rejected by upstream anti-bot protection.

7. **Office Documents (DOCX/XLSX/PPTX):**
   - Built-in support is explicitly **read-only text/table/slide preview**. Editing or legacy binary `.doc`/`.xls`/`.ppt` rendering opens installed external office suites (`Collabora Office`, `ONLYOFFICE`, etc.).

8. **On-Device AI (`llama.cpp` `libnexora_llama.so` Optional Pack):**
   - To keep the core NEXORA APK below 25 MB (`25,306,649` B / `24.13 MiB` `arm64-v8a`), stripped `libnexora_llama.so` (`6,931,472` B `arm64-v8a`) is delivered as a separate SHA-256 verified optional module pack (`assets/registry/module_packs.json`, `NativeModuleInstaller`) rather than bundled inside the APK. Running locally requires downloading/importing the module pack; **on mid-range `arm64-v8a` phones, expect ~2–10 tokens/sec** CPU inference with notable battery drain and OOM risk above ~78% total RAM.

9. **File Manager Scoped Storage & Out-of-Scope Remote Backends:**
   - Remote network filesystems (`FTP`, `SFTP`, `SMB`, `WebDAV`) are intentionally **out of core APK scope** (`lib/features/file_manager/remote_storage_provider.dart` documents the extension contract).
   - On Android 11+, scoped storage blocks direct third-party listing of `/Android/data` and `/Android/obb`; NEXORA displays a lock state + SAF grant option cleanly instead of failing silently.

9. **Maps Free Public Geocoding, Routing & Transit Limits:**
   - **Nominatim / Photon:** Respects 1 request/second rate limit + query caching + mandatory `User-Agent`, which is suitable for interactive personal lookups rather than rapid continuous bursts.
   - **OSRM Demo (`router.project-osrm.org`) & FOSSGIS Valhalla (`valhalla1.openstreetmap.de`):** Free best-effort public services with no uptime SLA; long/cross-continent routes or high request volumes may fail or rate-limit (users can point to a custom OSRM/ORS server in Map Settings).
   - **Public Transit:** Free global multi-agency transit feeds are unavailable without paid APIs; selecting `Transit` openly hands off coordinates to installed external apps (`Organic Maps` / `OsmAnd` / `Google Maps`).
   - **Offline Tiles:** `tile.openstreetmap.org` usage policy forbids bulk/automated area scraping; NEXORA restricts one-tap viewport caching to small zoom `12–13` batches.

10. **Release Signing Configuration:**
    - `android/app/build.gradle.kts` no longer falls back silently to debug signing keys. Release builds require `android/key.properties` (`docs/RELEASE_SIGNING.md`) unless explicitly invoked with `-PnexoraAllowDebugSign=true` for non-distribution local compilation checks.
