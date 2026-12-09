# NEXORA Mini-App SDK Guide

See `miniapp-sdk/` in the NEXORA host repository for the canonical JavaScript SDK (`nexora-sdk.js`) and TypeScript declarations (`nexora-sdk.d.ts`).

## Quick Start (`static` / `web` / `native`)

1. Include `<script src="/__nexora_sdk.js"></script>` in `index.html`.
2. Declare only the minimum permissions needed in `manifest.json`.
3. Test offline behavior (`network: false`) and narrow `320px` viewports before opening a Pull Request.

## Hosted HTTPS Web Apps (`type: "webapp"`)

1. Set `"type": "webapp"`, `"startUrl": "https://..."`, and a strict non-empty `"allowedHosts"` array (never `"*"` or `"*.*"`).
2. Set `"userAgent": "mobile"` (or `"default"`).
3. Bundle optional `"injectCss"` / `"injectJs"` polish files (e.g., safe-area padding and dark-mode alignment) inside the archive, and set `"cssVersion"` so CSS updates can be served cleanly from the registry.
4. Do not enable `"exposeBridge": true` unless the origin genuinely owns privileged `Nexora.*` workflows; remote origins have `NexoraBridge` disabled by default.
