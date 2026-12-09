# NEXORA Known Limitations

1. **Physical Device / Emulator Verification:**
   - The development environment had no physical Android device (`adb devices` empty) and no Android emulator AVDs installed (`flutter emulators` empty).
   - Static checks (`flutter analyze`), unit/widget tests (`flutter test`), NDK C++ compilation (`libnexora_llama.so`), and Android split release APK builds (`flutter build apk --release --split-per-abi`) succeeded, while **all on-device runtime QA** (`WebView` rendering, `PdfRenderer`, `MediaStore`, `NexoraMediaService`, `NexoraDohProxy`, `NexoraLocationPlugin`, FFI inference speed, and external intents) remains marked **`Not tested`** in [`docs/QA_CHECKLIST.md`](QA_CHECKLIST.md).

2. **Android WebView Process Isolation:**
   - Android WebView executes inside NEXORA's host process UID. Per-mini-app cookie partitions, origin isolation, disabled `file://` access, custom-scheme redirect blocking, strict CSP, and disabled `NexoraBridge` on remote `webapp` origins provide logical isolation rather than OS-level multi-process sandboxing.

3. **Instagram Webapp (`nexora-miniapps/apps/instagram`) & Third-Party Web Embeds:**
   - Meta updates Instagram Web DOM structure and obfuscated CSS classes frequently; hide rules in `css/instagram-tweaks.css` may break over time until updated independently via `cssVersion` in the `nexora-miniapps` registry.
   - Native-only Instagram capabilities (AR camera effects, live video filters, some DM features) do not exist in the mobile web experience.
   - Websites that block mobile WebView headers or `X-Frame-Options` (e.g., WhatsApp Web) are kept explicitly as external app/browser handoffs.

4. **PDF Tools & Text Search (API < 35):**
   - Structured text extraction (`PdfRenderer.Page.getTextContents()`) requires Android 15 (API 35+). On API 26–34, search scans literal uncompressed PDF text streams cleanly and skips scanned image-only/compressed stream text without bundling PDFium (`~12–15 MB`).

5. **Image Editor Formats:**
   - Editing uses downsampled preview proxies in Dart isolates (`image` package) with full-resolution rendering on export. JPEG, PNG, and Android WebP encoding are supported; **AVIF export** is omitted from pure-Dart export because universal encoding without heavy native encoders (`libavif`) is not available across all Android 8+ devices.

6. **Browser DoH Proxy & Reverse Image Search Endpoints:**
   - The local DNS-over-HTTPS resolver (`NexoraDohProxy.kt` via `androidx.webkit` `ProxyController`) routes **NEXORA Browser WebViews only** and never alters system-wide Android DNS.
   - Live visual search verification showed **Google Lens**, **Bing Visual Search**, and **Yandex Images** support URL-based lookup; **TinEye** returns HTTP 403 without paid API access and **Brave Search / DuckDuckGo** lack public URL visual search endpoints, so those three were dropped cleanly. Direct multipart uploads for `data:` / `blob:` images are attempted best-effort and fall back gracefully if rejected by upstream anti-bot protection.

7. **Office Documents (DOCX/XLSX/PPTX):**
   - Built-in support is explicitly **read-only text/table/slide preview**. Editing or legacy binary `.doc`/`.xls`/`.ppt` rendering opens installed external office suites (`Collabora Office`, `ONLYOFFICE`, etc.).

8. **On-Device AI (`llama.cpp` `libnexora_llama.so`):**
   - Stripped `libnexora_llama.so` (`6,931,472` B, compiled CPU-only for `arm64-v8a` `< 8 MB` APK delta) runs pure CPU quantized inference; **on mid-range `arm64-v8a` phones, expect ~2–10 tokens/sec** depending on model (`0.5B–3B`), thermal throttling, and `Q4_K_M` context length, with notable battery drain and OOM risk above ~78% total RAM. `armeabi-v7a` and `x86_64` APK splits omit bundled native GGUF inference (`Cloud` / `My Server` presets and optional native path work across ABIs).

9. **Maps Free Public Geocoding, Routing & Transit Limits:**
   - **Nominatim / Photon:** Respects 1 request/second rate limit + query caching + mandatory `User-Agent`, which is suitable for interactive personal lookups rather than rapid continuous bursts.
   - **OSRM Demo (`router.project-osrm.org`) & FOSSGIS Valhalla (`valhalla1.openstreetmap.de`):** Free best-effort public services with no uptime SLA; long/cross-continent routes or high request volumes may fail or rate-limit (users can point to a custom OSRM/ORS server in Map Settings).
   - **Public Transit:** Free global multi-agency transit feeds are unavailable without paid APIs; selecting `Transit` openly hands off coordinates to installed external apps (`Organic Maps` / `OsmAnd` / `Google Maps`).
   - **Offline Tiles:** `tile.openstreetmap.org` usage policy forbids bulk/automated area scraping; NEXORA restricts one-tap viewport caching to small zoom `12–13` batches.

10. **Release Signing Configuration:**
    - `android/app/build.gradle.kts` no longer falls back silently to debug signing keys. Release builds require `android/key.properties` (`docs/RELEASE_SIGNING.md`) unless explicitly invoked with `-PnexoraAllowDebugSign=true` for non-distribution local compilation checks.
