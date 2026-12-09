# NEXORA Mini-App SDK

Build lightweight, offline-first HTML/CSS/JavaScript mini-apps for NEXORA.

## Including the SDK

NEXORA automatically serves `/__nexora_sdk.js` on the mini-app's isolated local origin (`http://127.0.0.1:<ephemeral_port>/__nexora_sdk.js`):

```html
<script src="/__nexora_sdk.js"></script>
```

TypeScript developers can copy or reference `typescript/nexora-sdk.d.ts`.

## Permission Model

Every privileged `Nexora.*` call requires:
1. Declaration inside `manifest.json` `permissions` array.
2. Explicit user approval inside NEXORA's runtime permission dialog.

Available permissions:
- `storage` — Per-mini-app isolated SQLite key-value store (`Nexora.storage.*`).
- `files.read` — Open system file picker (`Nexora.files.pick`).
- `share` — Open Android share sheet (`Nexora.share.open`).
- `clipboard.read` — Read device clipboard (`Nexora.clipboard.read`).
- `clipboard.write` — Copy text to clipboard (`Nexora.clipboard.write`).
- `notifications` — Post local notifications (`Nexora.notifications.request`).
- `navigation` — Request safe external HTTPS or allowlisted navigation (`Nexora.navigation.open`).
- `camera` — Allow WebView WebRTC camera access when prompted.
- `microphone` — Allow WebView WebRTC microphone access when prompted.
- `location` — Allow HTML5 geolocation prompts in mini-apps.
- `downloads` — Save files downloaded inside `"webapp"` mini-apps.

`Nexora.app.getInfo()`, `Nexora.theme.get()`, and `Nexora.navigation.close()` do not require special permissions.

## Testing Locally

1. Package your mini-app folder (`manifest.json`, `index.html`, `styles.css`, `app.js`, `LICENSE`, `README.md`) into a `.nexora` ZIP archive (or run `dart run scripts/build_miniapps.dart`).
2. Import the `.nexora` file via **Mini-App Store → Import Local .nexora** inside NEXORA.
3. Verify offline execution (`network: false`), permission prompts, and responsive rendering from `320px` width upward.
