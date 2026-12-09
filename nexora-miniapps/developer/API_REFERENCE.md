# NEXORA Mini-App JS API Reference

All `Nexora.*` methods return Promises and execute only after origin verification (`http://127.0.0.1:<ephemeral_port>` for local mini-apps, or explicit `exposeBridge: true` + `allowedHosts` match for `"webapp"`) and runtime user permission approval.

- `Nexora.app.getInfo()` -> `Promise<NexoraAppInfo>` (No extra permission)
- `Nexora.theme.get()` -> `Promise<NexoraThemeInfo>` (No extra permission)
- `Nexora.storage.get(key)` -> `Promise<string | null>` (Requires `storage`)
- `Nexora.storage.set(key, value)` -> `Promise<boolean>` (Requires `storage`)
- `Nexora.storage.remove(key)` -> `Promise<boolean>` (Requires `storage`)
- `Nexora.storage.keys()` -> `Promise<string[]>` (Requires `storage`)
- `Nexora.navigation.open(target)` -> `Promise<boolean>` (Requires `navigation`; allowlisted HTTPS only when `network: true`)
- `Nexora.navigation.close()` -> `Promise<boolean>` (No extra permission; closes session & removes from Recents)
- `Nexora.files.pick(options)` -> `Promise<NexoraPickedFile | null>` (Requires `files.read`)
- `Nexora.share.open(payload)` -> `Promise<boolean>` (Requires `share`)
- `Nexora.clipboard.read()` -> `Promise<string>` (Requires `clipboard.read`)
- `Nexora.clipboard.write(text)` -> `Promise<boolean>` (Requires `clipboard.write`)
- `Nexora.notifications.request(payload)` -> `Promise<boolean>` (Requires `notifications`)

## Native WebView Permissions (`"webapp"` & WebRTC / Downloads)

The following manifest permissions gate Android WebView capabilities via `PermissionManager`:
- `camera`: WebRTC video capture prompts inside WebView.
- `microphone`: WebRTC audio capture prompts inside WebView.
- `location`: HTML5 Geolocation API prompts inside WebView.
- `downloads`: Downloading files triggered from `<a download>` / server headers into NEXORA Downloads.
- `notifications`: Posting local alerts via NEXORA Notification Center.
