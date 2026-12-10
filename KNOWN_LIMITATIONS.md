# NEXORA Known Limitations

See the full, maintained platform limitation log in [`docs/KNOWN_LIMITATIONS.md`](docs/KNOWN_LIMITATIONS.md).

Summary highlights:
- **On-device Runtime QA:** No physical device or emulator (`adb devices` / `flutter emulators` empty) was attached; all device runtime items and hardware latency/FPS/RAM targets (PDF `< 400 ms` / 60 fps / `< 250 MB`, File Manager `10k @ 60 fps` / `< 150 ms`) remain `Not tested` / `not measured` in [`docs/QA_CHECKLIST.md`](docs/QA_CHECKLIST.md).
- **WebView Security & Instagram:** Shared host UID with logical origin/cookie isolation; Instagram web selector rules (`cssVersion`) and WebView limitations mean native AR camera effects/calls remain excluded.
- **On-Device GGUF (`arm64-v8a` CPU `llama.cpp`):** `libnexora_llama.so` (`6,931,472` B) is delivered via optional SHA-256 verified module pack (`assets/registry/module_packs.json`, not bundled inside the core APK); expect CPU-bound inference (~2–10 tok/s for `0.5B–3B` `Q4_K_M` on mid-range phones) and strict RAM headroom requirements.
- **File Manager Remote Protocols & Scoped Storage:** Remote FTP/SFTP/SMB/WebDAV backends are documented only via `RemoteStorageProvider` (`lib/features/file_manager/remote_storage_provider.dart`) to avoid native binary bloat; Android 11+ restricts direct traversal of other apps' `Android/data` & `Android/obb`.
- **Browser DoH & Reverse Image Search:** DoH proxy scopes strictly to Browser WebViews; Google Lens, Bing Visual Search, and Yandex Images supported (TinEye HTTP 403 and Brave/DDG dropped).
- **Maps Free Endpoints & Signing:** Nominatim 1 req/s, OSRM/Valhalla demo SLA limits, external `geo:` handoff for Transit, small `z12–13` OSM viewport cache limits, and mandatory `android/key.properties` release keystore (`docs/RELEASE_SIGNING.md`).
