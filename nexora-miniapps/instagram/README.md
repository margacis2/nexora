# Instagram Web Mini-App for NEXORA

Loads the **official `https://www.instagram.com/` mobile web experience** inside NEXORA's isolated `webapp` WebView runtime, enhanced with a modular, local-only NEXORA customization layer.

## Features (v1.1.0)

- **Floating NEXORA Customization Panel (`NX`):** Responsive settings panel with versioned localStorage persistence (`nexora_ig_prefs_v1`), configurable floating button corner, and one-tap Reset.
- **Reels & Stories Visibility:** Toggle `Show Reels tab` and `Show Stories` using centralized semantic selectors with safe fallback guards (never hides login/security controls or entire nav bars).
- **Official Following Feed Shortcut:** Opens Instagram's supported `/?variant=following` feed without scraping or collecting your following list.
- **Experimental Reels 2x Speed Gestures:** Double-tap configured corner to toggle 2x, press-and-hold + drag down to lock `2x LOCKED`, hold + drag up to release. Verifies `video.playbackRate` directly (best-effort; reports if restricted by player).
- **Experimental Simultaneous Reel + Comments Layout:** Responsive split/stacked view keeping the active Reel playing while Instagram's real comments dialog scrolls independently.
- **Appearance & Ergonomics:** Compact mode, larger text, reduced clutter, appearance override (`auto`/`dark`/`light`), and hideable install-app banners.

## Legal & Safety Notice

- **Official Web Experience Only:** Opens `https://www.instagram.com/` in an isolated WebView profile with its own cookie jar and DOM storage (`bridge: false`).
- **No Private API / No Scraping / No Credential Capture:** Never reads passwords, session cookies, or auth tokens, never bypasses CAPTCHA or security checks, and sends zero telemetry.
- **Unofficial Wrapper:** Independent open-source wrapper, **not affiliated with, endorsed by, or sponsored by Meta Platforms, Inc.**
- **Known Instagram Web Limitations:** Native-only AR camera effects and some DM features are unavailable on mobile web; Meta DOM updates can break experimental selectors or split-layout rules.

## Updating Cosmetic Selectors

1. Edit `css/instagram-tweaks.css` (`SELECTORS THAT MAY BREAK`) or `js/instagram-core.js` (`SELECTORS`).
2. Bump `cssVersion` / `version` in `manifest.json`.
3. Rebuild with `dart run scripts/build_miniapps.dart instagram`.
