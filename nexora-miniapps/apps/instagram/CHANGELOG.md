# Changelog

## 1.2.0
- Unified `nexora-miniapps/apps/instagram/` (`com.nexora.web.instagram`) as the canonical source of truth.
- Added draggable floating `NX` button with persisted coordinates + corner presets, smooth panel open/close transitions, Home Feed shortcut (`https://www.instagram.com/`), manual 2x speed toggle fallback, and explicit `isAuthOrSecurityContext` safety guards for login/CAPTCHA/verification pages.

## 1.1.0
- Added modular customization layer (`css/instagram-tweaks.css`, `css/instagram-controls.css`, `js/instagram-settings.js`, `js/instagram-core.js`, `js/instagram-navigation.js`, `js/instagram-reels.js`, `js/instagram-comments-layout.js`, `js/instagram-panel.js`).
- Added floating NEXORA customization panel (`NX`) with versioned `nexora_ig_prefs_v1` localStorage persistence and Reset.
- Added Reels tab visibility toggle, Stories tray visibility toggle, and Official Following feed shortcut (`/?variant=following`).
- Added experimental Reels 2x playback speed gestures (double-tap corner, hold+drag down to lock `2x LOCKED`, hold+drag up to unlock) with `playbackRate` verification.
- Added experimental simultaneous Reel + Comments split/stacked layout.
- Added Compact mode, Larger text, Reduced visual clutter, configurable floating button corner, and Appearance mode (`auto`/`dark`/`light`).

## 1.0.2
- Updated `cssVersion: 2` with `100dvh` viewport sizing and SPA `popstate` scroll-position restoration.

## 1.0.0
- Initial standalone `webapp` package for `https://www.instagram.com/`.
