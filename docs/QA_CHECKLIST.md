# NEXORA Milestone 9 Manual QA Checklist

> **Environment Status:** No physical Android device (`adb devices` empty) or
> Android emulator (`flutter emulators` empty) was attached during implementation.
> In strict compliance with Milestone 9 Done Criteria, **all interactive
> on-device test cases remain `Not tested`** until executed on real Android
> hardware/emulator. Automated unit & widget verification (`flutter analyze`: 0
> issues; `flutter test`) is noted separately per item for traceability.

Allowed Result values: `Pass` | `Fail` | `Not tested`

---

## 1. Mini-App Runtime: Navigation, Back Button, `"webapp"` Type & Recents

| ID | Feature / Scenario | Expected Behavior | Result | Automated Test Coverage / Notes |
| :--- | :--- | :--- | :--- | :--- |
| MA-01 | `webapp` manifest validation | Accepts HTTPS `startUrl` + valid `allowedHosts`; rejects `http://`, `"*"`, and empty `allowedHosts` | Not tested | Unit-tested in `webapp_manifest_and_policy_test.dart` (`Pass`); runtime install pending device |
| MA-02 | In-app `allowedHosts` navigation | Navigating across allowed hosts stays inside mini-app WebView; external hosts prompt before in-app Browser handoff | Not tested | URL policy unit-tested (`Pass`); Android WebView pending device |
| MA-03 | Custom-scheme redirect block | `intent://`, `market://`, `instagram://`, `fb://` redirects never auto-launch external apps; stay on page or ask user confirmation | Not tested | Custom-scheme filter unit-tested (`Pass`); WebView intercept pending device |
| MA-04 | Bridge isolation on remote origins | `NexoraBridge` not injected into `webapp` remote origins by default | Not tested | Policy guard verified in unit tests; live WebView check pending |
| MA-05 | Per-mini-app WebView isolation & uploads | Isolated cookies per app ID, pull-to-refresh, loading bar, offline retry screen, file upload, WebRTC perms, downloads, fullscreen video | Not tested | Requires Android WebView runtime QA |
| MA-06 | `PopScope` Back gesture & Toolbar | Closes sheet/dialog/fullscreen -> `canGoBack` -> minimizes to Recents instead of closing app; toolbar Back/Forward/Reload/Home/Minimize works | Not tested | Back-stack state tests `Pass`; gesture/WebView pending device |
| MA-07 | iPhone-style Recents switcher & LRU | Card snapshots captured on minimize, swipe-up closes card, tap resumes live WebView (`N=6` LRU + Drift persistence + `onTrimMemory` eviction) | Not tested | `recents_widget_test.dart` passes (`320px`, dark, landscape); WebView snapshot & `onTrimMemory` pending device |

---

## 2. Instagram Mini-App (`nexora-miniapps/instagram` -> `build/miniapps/instagram.nexora`)

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| IG-01 | Package build & manual `.nexora` import | Not bundled in APK; built via `dart run scripts/build_miniapps.dart instagram` into `build/miniapps/instagram.nexora`, then imported manually via Store `Import` or Settings `Import Mini-App (.nexora)` (or `Import folder (dev mode)` in debug builds) with unsigned warning & permission summary | Not tested | Automated build script, Zip-Slip, manifest, and review dialog tests pass (`instagram_package_and_import_test.dart`); real-phone picker QA pending |
| IG-02 | Persistent login & allowlist isolation | Login on `instagram.com` survives app restart via per-app cookie/DOM isolation; off-allowlist links prompt before NEXORA Browser; `instagram://` / `intent://` redirects blocked cleanly unless user taps "Open anyway?" | Not tested | Navigation policy & `bridge: false` unit-tested; live WebView login/cookies not tested on device |
| IG-03 | Reels, comments & scroll restoration on Back | Scrolling Feed -> opening a Reel/Story/Comments/Profile Post -> pressing Back steps cleanly through overlay -> `WebView.goBack` -> Recents minimize without reloading feed or losing scroll offset | Not tested | `PopScope` priority & `instagram.js` (`scrollRestoration`) verified; real WebView `popstate` / scroll restoration **Not tested** on device |
| IG-04 | CSS tweaks, uploads, WebRTC & dark mode | Safe-area padding, `SELECTORS THAT MAY BREAK` hides app-install banners, follows NEXORA dark/light `color-scheme`, photo/video picker upload & WebRTC mic/cam permission prompts work cleanly | Not tested | Requires Android WebView runtime QA |

---

## 3. Converter: Swap & Currency Picker

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| CV-01 | Swap units & values in all categories | Animated `swap_vert`/`swap_horiz` swaps unit AND moves output to input; round-trip is idempotent | Not tested | Unit-tested in `converter_swap_test.dart`; UI touch QA pending |
| CV-02 | Searchable Currency Picker & rates | Searchable picker with flags, pinned favorites (`USD/EUR/INR/GBP`), remembers last pair, shows timestamp & stale offline banner | Not tested | Unit & widget rendering tested; live ECB rate refresh QA pending |

---

## 4. PDF Tools (Drive-Style Library First & Viewer)

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| PDF-01 | Opens on Library tab & storage flow | Lands on Library tab; shows clear `MANAGE_EXTERNAL_STORAGE` (sideload) / SAF (`playFlavor`) explainer; caches `.pdf` scan in Drift; handles `ACTION_VIEW` external PDF intents | Not tested | Widget test `pdf_library_test.dart` passes; on-device scan & intent launch pending |
| PDF-02 | Library views & multi-select | Grid/list toggle, lazy `RGB_565` `160px` WebP thumbnails, sort (name/date/size), search, Recent/Starred/Folders, long-press Share/Delete/Merge/Rename/Details | Not tested | Needs physical device PDF library |
| PDF-03 | High-DPI Continuous Viewer, Tile Zoom & Tools | Single background thread persistent `PdfRenderer`, progressive `0.35x` -> DPR full -> visible `> 1.75x` tile crop, `SurfaceProducer`/RGBA zero-PNG transfer, LRU `1/8` heap cache, `+/-2` prefetch, `"3 / 42"` draggable thumbnail scrubber, vertical/horizontal/night/rotate, API 35 password & text search, per-file page+zoom persistence, cancellable Tools tab | Not tested | Benchmark `40.2x` Raw RGBA host speedup verified (`pdf_benchmark_test.dart`); widget tests pass (`320px`, `1.3x`, dark/light, landscape); `< 400 ms` / 60 fps / `< 250 MB` hardware targets **Not tested** |

---

## 5. Image Editor

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| IE-01 | In-app MediaStore gallery & camera | Opens in-app gallery albums/search, recent files, and camera capture (no external Files app redirect) | Not tested | `image_editor_test.dart` renders gallery hub; live MediaStore/camera pending |
| IE-02 | Responsive proxy editing & tools | Downsampled preview proxy during sliders/gestures; crop/aspect/rotate/flip, filters/LUTs/vignette/grain/sharpen/blur, draw/text/shapes/blur-erase, eyedropper, undo/redo, before/after compare | Not tested | Isolate processor unit-tested; interactive touch gesture QA pending |
| IE-03 | Full-res export, batch & EXIF | Export JPEG/PNG/WebP with target-KB compression, preserve original via MediaStore gallery save, EXIF view/strip, batch export | Not tested | Requires device MediaStore write verification |

---

## 6. Calendar

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| CA-01 | Dark mode contrast & pickers | Header, month/year, weekday labels, selected/today badges have WCAG AA `ColorScheme` contrast; tap month/year opens `1900–2100` picker, "Go to date", and "Today" | Not tested | Dark contrast & picker verified in `calendar_test.dart`; visual inspection on OLED phone pending |
| CA-02 | History, Bookmarks & `.ics` | Logs viewed dates/events with swipe/all/single delete; bookmark date/event with rename/note & delete; `.ics` import/export & reminders work | Not tested | Drift v4 CRUD verified in `calendar_test.dart`; live OS alarm reminders pending |

---

## 7. Browser (DoH, AdBlock & Context Menus)

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| BR-01 | DoH DNS switcher | Presets (System, Cloudflare `1.1.1.1`/`1.1.1.3`, Google, Quad9, AdGuard, NextDNS custom ID, Custom DoH URL), test resolver (`example.com`), loopback proxy via `androidx.webkit ProxyController` | Not tested | Settings & URL validation tested in `browser_test.dart`; live DNS/WebView proxy traffic pending device |
| BR-02 | AdBlock toggle & filter lists | Downloads/caches ABP/hosts filter lists, intercepts requests via `shouldInterceptRequest`, applies cosmetic CSS, per-site allowlist, blocked count badge | Not tested | Filter parser & URL matcher unit-tested; live WebView interception pending |
| BR-03 | Link & Image long-press bottom sheets | Link sheet (New tab, Tab group, Incognito, Peek WebView preview, Copy address/text, Share, Download); Image sheet (Open, Copy image/address, Download to `Downloads/Nexora`, Share, Visual Search via Lens/Bing/Yandex) | Not tested | Visual search URL encoding unit-tested; Android `HitTestResult` + JS fallback pending device |
| BR-04 | Tab Groups & Incognito isolation | Grouped tabs, separate incognito cookie jar & zero history, `NexoraBridge` strictly disabled | Not tested | Pending physical device QA |

---

## 8. Media Center (Videos & Music Split)

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| MC-01 | Library scan & Videos / Music tabs | MediaStore video & audio scan with runtime permissions cached in Drift (`Videos`: Folders/All Grid/resume badges; `Music`: Songs/Albums/Artists/Playlists/Favorites + album art) | Not tested | Drift favorites & `320px`/landscape tabs verified in `media_center_test.dart`; device MediaStore pending |
| MC-02 | Gesture Video Player | Fullscreen brightness/volume/seek gestures, double-tap `±10s`, long-press `2x`, pinch zoom/fit/fill, lock controls, `0.25x–4x` speed, subtitles (`SRT/VTT/ASS`) + delay/size/color, audio track picker, A-B repeat, sleep timer, PiP, background audio | Not tested | Subtitle parser & queue logic unit-tested; hardware ExoPlayer gestures/PiP pending device |
| MC-03 | Audio Player, Equalizer & Controls | Now-playing screen, reorderable queue, gapless playback, `AndroidEqualizer`, persistent mini-player across app, `NexoraMediaService` `MediaSession` lock-screen/headset controls, sleep timer | Not tested | Queue unit tests pass; live `MediaSession` & Equalizer pending device |

---

## 9. File Manager (ES-Style Dual Home)

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| FM-01 | Dual Home, Volumes & Scoped Permissions | `StorageManager` + `StatFs` internal/SD/USB rings/bars, live MediaStore category counts/sizes (`+Large`), WhatsApp/Telegram quick links, `Android/data` lock indicator + SAF/sideload explainer | Not tested | `file_manager_test.dart` renders dual home at `320px @ 1.3x` dark/light & landscape; live `StorageManager`/SAF/MediaStore pending |
| FM-02 | Paginated Browser, Previews & APK Inspector | 200-entry chunk pagination, multi-tab + landscape dual-pane, clickable breadcrumbs, list/detailed/grid/thumbnail views, lazy image/video/PDF/APK thumbnails, swipeable image viewer, TXT/code editor, Zip-Slip-safe ZIP explorer, APK permissions & unknown-sources install flow, Properties + MD5/SHA-256 + EXIF | Not tested | Controller, Zip-Slip, breadcrumbs, sort/filter & UI verified in `file_manager_test.dart`; `10k @ 60 fps` / `< 150 ms` on-device benchmarks **Not tested** |
| FM-03 | Foreground DataSync Service, Undo Trash & Cleaner | Resumable/cancellable `NexoraFileJobService` notification, atomic `.part` copy/move, conflict modal (`Replace`/`Skip`/`Keep Both`/`Apply all`), self/subfolder move guard, `.nexora_trash` 30-day restore/purge, native Search stream, SHA-256 duplicates & junk cleaner | Not tested | Conflict policy, 30-day trash expiry, self-move guard, case-collision & job queue coordinator unit-tested (`file_manager_test.dart`); Android Foreground Service pending device |

---

## 10. AI Center (3-Step Wizard & GGUF)

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| AI-01 | 3-step Wizard & Cloud/Server presets | Step 1 (On-device / Cloud / Server) -> Step 2 presets (`OpenAI`, `Gemini`, `Anthropic`, `OpenRouter`, `Groq`, `DeepSeek`, `Mistral`, `Custom`, `Ollama`, `LM Studio`, `llama.cpp`) -> Step 3 `"Say hi"` test; Keystore API keys | Not tested | `ai_center_test.dart` tests wizard UI & metadata; live API endpoints & Keystore pending device |
| AI-02 | Local GGUF FFI (`libnexora_llama.so`) | In-app `.gguf` picker, header validation, quant/RAM estimate warning (`availMemBytes`), chat template auto-detect, isolate FFI streaming + stop, context/thread tuning | Not tested | GGUF parser unit-tested & `libnexora_llama.so` (`6,931,472` B `arm64-v8a`) compiled/linked cleanly; on-device Android NPU/CPU inference speed pending real `arm64` hardware |
| AI-03 | Curated Model Downloader & Chat UI | Resumable `.part` download, SHA-256 check, Markdown/code copy blocks, regenerate, system prompt, TXT/MD/PDF attachment, header switcher | Not tested | Conversation JSON roundtrip verified; live multi-hundred-MB download pending device |

---

## 11. Maps & Explore

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| MP-01 | Foreground GPS & Poor-Accuracy Warning | Rationale dialog -> `ACCESS_FINE_LOCATION` / `ACCESS_COARSE_LOCATION` (`FUSED_PROVIDER` / GPS + compass), live dot + accuracy circle + heading arrow + telemetry, `> 50m` or coarse-only GPS settings warning | Not tested | `isPoorAccuracy` unit-tested; Android `NexoraLocationPlugin` GPS lock pending physical outdoor test |
| MP-02 | Details Sheet, Plus Codes & Reverse Geocode | Copy/Share coordinates, OLC `8+2` Plus Code, Nominatim reverse geocode, Save Bookmark | Not tested | `PlusCodeEncoder` & `MapsScreen` detail sheet verified in `maps_test.dart`; live Nominatim pending |
| MP-03 | Directions, Polyline & Guidance | Nominatim/Photon cached autocomplete, "Use my location", Swap, `Drive/Walk/Cycle` (`OSRM`/`Valhalla`/`ORS`) + `Transit` handoff, alt routes, steps sheet, In-App guidance step advance / off-route alert, `geo:` handoff | Not tested | Route decoders, `RouteGeoMath` & Directions toggle verified in `maps_test.dart`; live routing/guidance pending GPS drive/walk |
| MP-04 | Bookmarks, History & Offline Tile Cache | Saved Places, Search History CRUD, zoom `12–13` viewport cache, Offline-Only toggle, visible `© OpenStreetMap contributors` attribution | Not tested | Attribution & History/Cache tested in widget suite; multi-tile offline behavior pending device |

---

## 12. Global UX, Accessibility, Security & Signing

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| GL-01 | Responsive Layout (`320px`, `1.3x`, Landscape, Dark/Light) | Zero `RenderFlex` overflows, clipped controls, or unreadable dark-mode text across all screens | Not tested | Automated widget tests exercise `320x640` at `1.3x` scale & `800x400` landscape across screens (`flutter test`: 100% pass); real device OEM font scaling QA pending |
| GL-02 | Open-Source `NOTICE` & Licenses screen | Accessible from `Settings -> About & Open-Source Licenses`; shows attributions (`llama.cpp`, `ImageToolbox`, `OSM`, `OLC`) and Flutter package licenses | Not tested | `settings_notice_test.dart` passes; interactive click-through pending device |
| GL-03 | Release Signing (`key.properties`) & Split APKs | `android/app/build.gradle.kts` rejects unsigned/debug release builds unless `android/key.properties` exists; `flutter build apk --release --split-per-abi` outputs `armeabi-v7a`, `arm64-v8a`; APK installs and launches on device | Not tested | Release split APKs built cleanly after Milestone 10A/PDF/FileManager (`arm64-v8a`: `25,306,649` B, `armeabi-v7a`: `23,827,731` B); physical device `adb install` pending |

---

## 13. Milestone 10A — Design System, Branding & Size Diet

| ID | Feature / Scenario | Expected Behavior | Result | Notes |
| :--- | :--- | :--- | :--- | :--- |
| DS-01 | Design Tokens, Typography & Per-Module Accents | `lib/core/design/` tokens (`#0B0D14` dark surface, `#4F46E5->#7C3AED` brand, 15 WCAG AA `ModuleTheme` accents), Plus Jakarta Sans Latin variable font, custom SVG module icons, Home pill nav & staggered motion (respecting reduce-motion) | Not tested | Verified in `design_system_test.dart` & visual widget tests (`Pass`); physical device OLED/motion QA pending |
| DS-02 | Optional Native AI Module Pack | `libnexora_llama.so` excluded from core APK (`< 25 MB` target met at `24.13 MiB` `arm64-v8a`); imported/verified via SHA-256 `NativeModuleInstaller` into app support dir | Not tested | Hash verification & pack registry tested in `ai_center_test.dart`; live download/load on `arm64-v8a` phone pending |
