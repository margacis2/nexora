# Changelog

## 1.2.9
- **Fixed 5+ Reel Lag / Hang / Stuck Playback:** Removed $O(N^2)$ `querySelectorAll('video')` inside `IntersectionObserver`, stopped mutating `preload` repeatedly against Instagram's MSE/blob loader, unobserves detached `<video>` nodes & strips off-screen `ratechange` listeners, skipped image scans on `/reels/`, throttled `MutationObserver` to `1200ms` on `/reels/`, fast-pathed `1.0x` playback with zero `getBoundingClientRect()` reflows on `play`, skipped redundant `ensurePanelUi()` writes, and removed forced `contain`/`translateZ(0)` GPU texture allocations (`cssVersion: 12`).

## 1.2.8
- **Fixed Reels Playback Speed (`0.5x` / `1x` / `1.5x` / `2x`):** Fixed stuck `reels2xLocked` / `_locked` / `_rate2xActive` flags that forced `2x` even after selecting `1x` or `1.5x`; made `reelsPlaybackRate` the single source of truth; added **`0.5x`** slow-motion speed to `sanitizePrefs`, `applyPlaybackRate`, `syncVideoRate`, the `NX` panel selector, and the quick-tap pill cycle (`1x -> 1.5x -> 2x -> 0.5x`). Also sets `video.defaultPlaybackRate` so looping/seeking keeps the selected speed.

## 1.2.7
- **3-State Draggable Comment Bottom Sheet (`js/instagram-comments-layout.js`):** Upgraded comment overlays to a draggable half-screen (`56dvh`), expanded (`92dvh`), and closed sheet with tap-to-toggle handle, `Half`/`Full`/`Close` buttons, `visualViewport` Android soft-keyboard resizing, independent comment scrolling, and exact feed `scrollY` restoration.
- **Continuous Explore Discovery (`js/instagram-discovery.js`):** Harvests real `/p/...` and `/reel/...` links from the user's loaded Explore grid DOM (zero invented posts) into a session queue with a floating `Explore / Prev / i/N / Next` bar and exact Explore grid `scrollY` restoration.
- **Home Feed Reel Tap-to-Open (`js/instagram-reels.js`):** Intercepts single taps on inline Home feed Reel video previews so tapping opens the canonical `/reel/<id>/` viewer instead of pausing/muting inline (never intercepts mute/like/comment/share/menu/links).
- **Reels Performance Pass (`js/instagram-core.js`, `js/instagram-media.js`, `css/instagram-tweaks.css`, `cssVersion: 11`):** rAF-throttled `MutationObserver` with `480ms` cooldown ignoring `<video>`/`<progress>` churn, single active video + next-Reel `preload="metadata"` preloader, strict GPU compositor promotion (`data-nx-active-video="1"`), removed global `scroll-behavior: smooth`, and avoided redundant `querySelectorAll('img')` scans.
- **Keyboard-Safe Floating Chrome (`css/instagram-tweaks.css`):** Auto-hides `.nx-ig-fab`, `#nx-ig-speed-toggle-pill`, and `#nx-ig-discovery-bar` whenever the Android soft keyboard opens (`data-nx-kb="1"`).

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
