# NEXORA Known Limitations

See the full, maintained platform limitation log in [`docs/KNOWN_LIMITATIONS.md`](docs/KNOWN_LIMITATIONS.md).

Summary highlights:
- **On-device Runtime QA:** No physical device or emulator (`adb devices` / `flutter emulators` empty) was attached; device runtime items remain `Not tested` in [`docs/QA_CHECKLIST.md`](docs/QA_CHECKLIST.md).
- **WebView Security & Instagram:** Shared host UID with logical origin/cookie isolation; Instagram web selector rules (`cssVersion`) and WebView limitations mean native AR camera effects/calls remain excluded.
- **On-Device GGUF (`arm64-v8a` CPU `llama.cpp`):** Expect CPU-bound inference (~2–10 tok/s for `0.5B–3B` `Q4_K_M` on mid-range phones) and strict RAM headroom requirements; `armeabi-v7a`/`x86_64` splits use Cloud/Server presets or optional sideloaded modules.
- **Browser DoH & Reverse Image Search:** DoH proxy scopes strictly to Browser WebViews; Google Lens, Bing Visual Search, and Yandex Images supported (TinEye HTTP 403 and Brave/DDG dropped).
- **Maps Free Endpoints & Signing:** Nominatim 1 req/s, OSRM/Valhalla demo SLA limits, external `geo:` handoff for Transit, small `z12–13` OSM viewport cache limits, and mandatory `android/key.properties` release keystore (`docs/RELEASE_SIGNING.md`).
