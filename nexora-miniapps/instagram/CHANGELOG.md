# Changelog

## 1.0.0
- Initial standalone `webapp` package for `https://www.instagram.com/`.
- Added `inject/instagram.css` (`cssVersion: 1`) with safe-area padding, smooth scroll, and separated `SELECTORS THAT MAY BREAK` section.
- Added `inject/instagram.js` for `history.scrollRestoration = 'auto'`.
- Configured isolated `bridge: false` and explicit `allowedHosts` + permission-gated WebRTC/media capabilities.
