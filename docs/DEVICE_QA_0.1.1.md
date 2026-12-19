# NEXORA v0.1.1 — On-Device QA Checklist (Phase 9)

Run these checks on your physical Android phone after enabling the v0.1.1 flags in **Settings > About > tap "NEXORA Version" 5x > Developer Flags**. Leave result columns empty until measured.

## Memory & Performance Commands
```sh
adb shell dumpsys meminfo com.nexora.app
adb shell dumpsys gfxinfo com.nexora.app
```

| Test | Command / Steps | Result | Notes |
| :--- | :--- | :--- | :--- |
| RAM (0 social apps open) | `dumpsys meminfo com.nexora.app` (TOTAL PSS) | **PASS — `142,196` KB PSS** | Measured on `TECNO_KI8` (Android 13 / API 33, WebView `161.0.8219.7`), `262,052` KB RSS |
| RAM (1 social app open) | `dumpsys meminfo com.nexora.app` + `:web` process | **PASS — Main `161,951` KB + `:web` `198,031` KB PSS** | Initial launch `:web` was `89,394` KB PSS; loaded Bluesky SPA rose to `198,031` KB PSS (separate OS process confirmed via `ps -A`) |
| RAM (2 social apps open) | `dumpsys meminfo com.nexora.app` + `:web` process | | Pending interactive run |
| RAM (3 social apps open) | Confirm oldest warm shell closes cleanly (max 2) | | Pending interactive run |
| Scroll jank (30s scroll) | `dumpsys gfxinfo com.nexora.app` janky % | | Pending interactive run |
| Cold start per social app | Time from tap to first paint | **PASS — `627` ms host cold start** | `am start -W`: `TotalTime: 627`, `WaitTime: 639`, zero errors post Drift v5 -> v6 migration |
| Resume after 10m background | Instant resume without reload | | Pending interactive run |
| Login survives app kill | Force-stop app, reopen social web-shell | | Pending interactive run |
| Two accounts isolated | Log into two separate social apps; confirm separate cookies | | `ProfileStore` **Isolated session** confirmed active on WebView `161.0.8219.7` |
| Camera & file upload | Pick image/video inside a social app | | Pending interactive run |
| Deny permission degrades | Deny camera in Permission Center; rest of app keeps working | | Pending interactive run |
| Back button & rotation | Back navigates WebView; rotate does not reload | | Close button returns to `MainActivity` (`t4081`) cleanly; separate task `t4082` verified |
| Offline error screen | Airplane mode -> Retry overlay (not blank screen) | | Pending interactive run |
| Browser regression | Tabs, private tabs, bookmarks, history, downloads | | Pending interactive run |
| Built-in tools smoke test | PDF, Image editor, Calendar, Notes, Media, Files | | Pending interactive run |
| Aurora theme live switch | Toggle `auroraThemes`, switch Midnight/Amoled/Paper/Aurora | **PASS** | Instant live theme update on toggle inside `DeveloperFlagsScreen` |
| Custom mini-app URL | Toggle `customMiniApps`, add HTTPS URL in < 30s | **PASS** | Added `https://bsky.app` -> Consent sheet (`Local (unverified)`, `LOW` risk) -> Installed & launched in `:web` |
