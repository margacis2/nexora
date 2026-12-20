# NEXORA Instagram Mini-App — v1.2.7 Release Notes

**Package:** `com.nexora.web.instagram` (`nexora-miniapps/apps/instagram/instagram.nexora`)  
**Version:** `1.2.7` (`cssVersion: "11"`)  
**Archive size:** `34,251` bytes  
**SHA-256:** `ef3d49a87abb1e799608025c11d08278ced7cb89a7e37d9b9a9fd118c32b437e`  
**Build command:** `dart run scripts/build_miniapps.dart instagram`

## Security & Session Guarantees
- Uses the official `https://www.instagram.com/` mobile web experience only.
- Zero credentials, session cookies, or auth tokens stored or logged by NEXORA.
- No private APIs, no scraping, no CAPTCHA/2FA bypasses.
- Existing logged-in WebView session & `ProfileStore` cookies are completely preserved.
- `NexoraBridge` remains disabled (`"bridge": false`).

## What Changed in v1.2.7
1. **3-State Draggable Comment Bottom Sheet** (`js/instagram-comments-layout.js`, `css/instagram-controls.css`)
   - Collapsed (`56dvh`, original post/Reel stays visible above) -> Expanded (`92dvh`) -> Closed (closes Instagram's real dialog & restores exact `scrollY`).
   - Pointer-drag handle bar (drag up to expand, drag down to collapse/close, tap to toggle) plus `Half` / `Full` / `Close` buttons.
   - `window.visualViewport` keyboard resize adaptation keeps the comment composer visible.
   - Independent comment scrolling with `overscroll-behavior: contain`.
2. **Continuous Explore Post & Reel Discovery** (`js/instagram-discovery.js`)
   - Captures ONLY real `/p/<id>/` and `/reel/<id>/` links already present in the user's loaded Explore grid DOM (zero invented posts).
   - Floating `Explore / Prev / i/N / Next` bar supports continuous browsing and exact Explore grid `scrollY` restoration.
3. **Home Feed Reel Tap-to-Open Fix** (`js/instagram-reels.js`)
   - Intercepts single taps on inline Home feed Reel video previews so tapping opens the canonical `/reel/<id>/` viewer instead of pausing/muting inline.
   - Never intercepts taps on mute, like, comment, share, menu, or links.
4. **Reels Performance Engineering** (`js/instagram-core.js`, `js/instagram-media.js`, `css/instagram-tweaks.css`)
   - rAF-throttled `MutationObserver` with `480ms` cooldown ignoring `<video>` / `<progress>` DOM churn.
   - Single active video (`data-nx-active-video="1"` GPU compositor promotion) + immediate next-Reel `preload="metadata"` preloader; all other videos paused with `preload="none"`.
   - Removed global `scroll-behavior: smooth` on `html, body` so flings and instant scroll restores never fight each other.
   - Skips redundant `querySelectorAll('img')` scans when image count and route are unchanged.
5. **Keyboard-Safe Floating Controls** (`css/instagram-tweaks.css`)
   - Automatically hides `.nx-ig-fab`, `#nx-ig-speed-toggle-pill`, and `#nx-ig-discovery-bar` whenever the Android soft keyboard opens (`data-nx-kb="1"`).

## Verification Status (Honest Report)
- **JS syntax & unit assertions (Node.js v24.19.0):** All 8 JS modules loaded cleanly; `resolveSheetSnap`, `normalizeItemHref`, `computeGestureTransition`, `findHomeReelUrl`, and `DEFAULT_PREFS` assertions passed.
- **Flutter package & import tests (`test/miniapp/instagram_package_and_import_test.dart`):** Verified (see final run output).
- **Live physical-device & Instagram Lite testing:** **NOT executed in this pass** because `adb devices -l` reported no connected device/emulator (no AVDs installed). Reconnect your phone via USB debugging to run the live Instagram Lite vs. v1.2.7 comparison table, capture before/after screenshots, and measure FPS/memory on device.

## Known Limitations
- Instagram Web controls server-side ABR video bitrate and DOM markup; selector-based enhancements (`findCommentDialog`, `findHomeReelUrl`, Explore queue harvesting) degrade safely to native Instagram Web behavior if Meta updates markup.
- Because third-party web pages do not expose native ExoPlayer pipelines inside WebView, smooth 60 FPS depends on the device's Chromium WebView version and hardware video decoder.
- Update the package inside NEXORA via **Mini-App Store > Import** (`build/miniapps/instagram.nexora`) or after pushing `nexora-miniapps` to GitHub.
