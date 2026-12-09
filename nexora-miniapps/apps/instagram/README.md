# Instagram Web Mini-App (`com.nexora.web.instagram`)

Official mobile web experience of Instagram (`https://www.instagram.com/`) packaged as a `type: "webapp"` NEXORA mini-app.

## Terms of Service & Privacy Guarantee

- Loads **strictly** the official `https://www.instagram.com/` web app inside NEXORA's isolated WebView profile (`nexora_app_com.nexora.web.instagram`).
- **No private API calls, no scraping, no credential interception, and no login bypass.**
- `NexoraBridge` is **disabled** (`exposeBridge: false`); Instagram never receives access to NEXORA device APIs outside explicit Android WebView file/camera/download prompts approved by the user.
- Custom app-switching redirects (`intent://`, `instagram://`, Play Store redirects) are blocked so Reels, posts, comments, profiles, and logins stay inside NEXORA cleanly.

## CSS Update Path Without Releasing a New NEXORA APK

Instagram periodically modifies CSS class names on "Open in app" / login banners. All selector overrides live in [`css/instagram-tweaks.css`](css/instagram-tweaks.css) with a manifest/registry `cssVersion` field and registry `cssUrl` link:

1. Edit selectors in `nexora-miniapps/apps/instagram/css/instagram-tweaks.css`.
2. Bump `"cssVersion"` (e.g. `"1.0.1"`) in `manifest.json` and regenerate `registry/apps.json` via `dart run scripts/build_miniapps.dart`.
3. NEXORA's `MiniAppRegistryService.syncCssOverrideIfNeeded()` downloads the updated CSS directly into SQLite (`MiniAppCssOverrides`) when `cssVersion` advances, without needing any host APK release or full `.nexora` reinstall.
