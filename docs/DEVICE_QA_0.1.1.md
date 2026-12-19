# NEXORA v0.1.1 — On-Device QA Checklist (Phase 9)

Run these checks on your physical Android phone after enabling the v0.1.1 flags in **Settings > About > tap "NEXORA Version" 5x > Developer Flags**. Leave result columns empty until measured.

## Memory & Performance Commands
```sh
adb shell dumpsys meminfo com.nexora.app
adb shell dumpsys gfxinfo com.nexora.app
```

| Test | Command / Steps | Result | Notes |
| :--- | :--- | :--- | :--- |
| RAM (0 social apps open) | `dumpsys meminfo com.nexora.app` (TOTAL PSS) | | |
| RAM (1 social app open) | `dumpsys meminfo com.nexora.app` + `:web` process | | |
| RAM (2 social apps open) | `dumpsys meminfo com.nexora.app` + `:web` process | | |
| RAM (3 social apps open) | Confirm oldest warm shell closes cleanly (max 2) | | |
| Scroll jank (30s scroll) | `dumpsys gfxinfo com.nexora.app` janky % | | |
| Cold start per social app | Time from tap to first paint | | |
| Resume after 10m background | Instant resume without reload | | |
| Login survives app kill | Force-stop app, reopen social web-shell | | |
| Two accounts isolated | Log into two separate social apps; confirm separate cookies | | |
| Camera & file upload | Pick image/video inside a social app | | |
| Deny permission degrades | Deny camera in Permission Center; rest of app keeps working | | |
| Back button & rotation | Back navigates WebView; rotate does not reload | | |
| Offline error screen | Airplane mode -> Retry overlay (not blank screen) | | |
| Browser regression | Tabs, private tabs, bookmarks, history, downloads | | |
| Built-in tools smoke test | PDF, Image editor, Calendar, Notes, Media, Files | | |
| Aurora theme live switch | Toggle `auroraThemes`, switch Midnight/Amoled/Paper/Aurora | | |
| Custom mini-app URL | Toggle `customMiniApps`, add HTTPS URL in < 30s | | |
