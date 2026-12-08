# NEXORA Security Architecture & Boundary Analysis

## 1. Threat Model & Trust Boundaries

NEXORA distinguishes three explicit trust levels:
1. **Host Application (`com.nexora.app`)**: Trusted Flutter + Kotlin runtime.
2. **Installed `.nexora` Mini-Apps**: Untrusted/semi-trusted third-party HTML/CSS/JS bundles running inside origin-isolated WebView sessions with permission-gated native bridge access.
3. **External Web & External Apps**: Untrusted external websites (e.g., via Browser or `external` mini-apps) which NEVER receive access to `NexoraBridge`.

## 2. Cryptographic Controls & Storage

- **Android Keystore Master Key (`MainActivity.kt`):**
  - Generates an AES-256-GCM key (`nexora_master_aes_key_v1`) inside `AndroidKeyStore`.
  - Used to wrap sensitive values (e.g., user-configured AI provider API keys) before writing to `FlutterSecureStorage`.
- **Encrypted User Backups (`SecurityService`):**
  - Uses `PBKDF2-HMAC-SHA256` (120,000 iterations, random 16-byte salt) + `AES-256-GCM` authenticated encryption with AAD (`nexora-backup-v1`).
  - Rejects wrong passphrases or tampered envelopes via GCM tag authentication.
- **Package Integrity & Signatures:**
  - Every `.nexora` archive downloaded from the Mini-App Store is verified against its declared 64-hex-character SHA-256 digest before extraction.
  - Optional Ed25519 signature verification (`cryptography`) validates `${id}@${version}:${sha256}` against configured maintainer public keys.
- **Backup & Lock-Screen Privacy:**
  - `android:allowBackup="false"` and `android:fullBackupContent="false"` prevent unencrypted ADB/cloud backups of app-private SQLite/Keystore metadata.
  - Notifications default to `NotificationVisibility.private` so reminder payloads stay hidden on lock screens unless explicitly opted in.
- **Sensitive Log Redaction (`NexoraLogger`):**
  - Automatically masks `Bearer ...`, `api_key=...`, `token=...`, `password=...`, and `secret=...` before logging.

## 3. `.nexora` Installer & Extraction Hardening

- **Zip Slip Protection:** Rejects `..` path segments, leading `/`, `\`, drive letters (`:`), null bytes, symlinks, and enforces `p.isWithin(canonicalRoot, targetPath)`.
- **Zip Bomb Protection:** Enforces `maxArchiveEntries = 500`, `maxSingleFileBytes = 10 MB`, `maxTotalExtractedBytes = 30 MB`.
- **Atomic Swap & Rollback:** Extracts into a staging directory before swapping into active storage, preserving the previous version snapshot for safe rollback.
- **No Dynamic Native Code:** NEXORA never downloads or executes native `.so`/`.dex`/`.apk` payloads at runtime.

## 4. WebView Sandbox & Honest Security Boundaries

### Implemented Mitigations
- Each running mini-app binds a dedicated loopback server (`MiniAppLocalOriginServer` at `http://127.0.0.1:<ephemeral_port>`) so each mini-app has a distinct WebView Same-Origin Policy origin (`localStorage` / `IndexedDB` / cookies isolated per mini-app).
- `AndroidWebViewController` explicitly sets:
  - `setAllowFileAccess(false)`
  - `setAllowContentAccess(false)`
  - `setGeolocationEnabled(false)`
  - `setMixedContentMode(MixedContentMode.neverAllow)`
  - `setOnPlatformPermissionRequest((req) => req.deny())`
- Strict HTTP `Content-Security-Policy` headers:
  - Offline mini-apps (`network: false`) receive `connect-src 'self'` and `NavigationDelegate` blocks non-loopback requests.
- `NexoraBridge` validates **both** the ephemeral per-session token AND that the current WebView URL origin equals `http://127.0.0.1:<ephemeral_port>`.
- Every sensitive `Nexora.*` method checks manifest declarations + runtime user approval in `PermissionManager`.
- `network_security_config.xml` sets `cleartextTrafficPermitted="false"` globally and permits cleartext ONLY for `127.0.0.1` / `localhost`.

### Honest Boundary Disclosure
- Android WebView runs inside the host application's Linux UID/process sandbox (not separate OS isolated processes per mini-app). A zero-day Chromium renderer/sandbox exploit inside WebView could threaten same-process isolation; hence untrusted or sensitive third-party websites are kept outside `NexoraBridge` and risky external services fall back to system browsers / official apps.
