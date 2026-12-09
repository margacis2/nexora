# NEXORA Mini-App Package Format (`.nexora`)

A `.nexora` package is a standard ZIP archive containing a verified `manifest.json` at the archive root and either offline web assets (`static`, `web`, `native`) or a sandboxed allowlisted web-app descriptor (`webapp`) / external integration (`external`).

## Package Types

| Type | Runtime Mode | Entry / Assets | Default Bridge |
|---|---|---|---|
| `"static"` / `"web"` | Local isolated loopback HTTP (`127.0.0.1:<port>`) | `index.html` + bundled assets | Origin + token gated (`NexoraBridge`) |
| `"native"` | Local isolated loopback HTTP + native permissions | `index.html` + bundled assets | Origin + token gated (`NexoraBridge`) |
| `"webapp"` | Remote HTTPS inside isolated WebView profile | HTTPS `startUrl` + non-empty `allowedHosts` + optional `injectCss`/`injectJs` | **Disabled** (`exposeBridge: false` by default) |
| `"external"` | Safe launcher for external Android app / browser | Verified URI or Android package | Never exposed |

## Required Structure

```text
my-mini-app.nexora (ZIP archive)
├── manifest.json       # Required metadata & permission declarations
├── index.html          # Required for "static", "web", and "native"
├── styles.css          # Recommended stylesheet (or custom inject CSS for "webapp")
├── app.js              # Recommended script
├── LICENSE             # Required open-source license file
├── README.md           # Recommended documentation
└── assets/             # Optional icons, CSS/JS tweaks, offline static files
```

## `manifest.json` Schema

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | `string` | Yes | Reverse-DNS identifier (`^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$`). |
| `name` | `string` | Yes | Display name (1–80 characters). |
| `version` | `string` | Yes | Semantic version (`MAJOR.MINOR.PATCH`). |
| `developer` | `string` | Yes | Author or organization name. |
| `description` | `string` | Yes | Concise summary. |
| `type` | `string` | Yes | `"static"`, `"web"`, `"native"`, `"webapp"`, or `"external"`. |
| `entry` | `string` | For non-webapp | Relative path (`index.html`) or URI for `"external"`. Defaults to `startUrl` for `"webapp"`. |
| `startUrl` | `string` | For `"webapp"` | Initial HTTPS URL (`https://` required; HTTP disallowed). |
| `allowedHosts` | `string[]` | For `"webapp"` | Non-empty host allowlist (e.g. `"instagram.com"`, `"*.instagram.com"`). Broad wildcards (`"*"`, `"*.*"`, `"*.com"`) are rejected. |
| `userAgent` | `string` | No | `"mobile"` (default for `"webapp"`) or `"default"`. |
| `injectCss` | `string` | No | Relative path to CSS inside `.nexora` (max `256 KB`). |
| `injectJs` | `string` | No | Relative path to JS inside `.nexora` (max `256 KB`). |
| `cssVersion` | `string` | No | Version string enabling CSS-only updates via the registry without updating the host APK. |
| `exposeBridge` | `boolean` | No | Opt-in bridge exposure for `"webapp"` origins matching `allowedHosts` (default `false`). |
| `minimumHostVersion` | `string` | Yes | Minimum NEXORA host semver (e.g. `"0.1.0"`). |
| `permissions` | `string[]` | Yes | Allowlisted permissions: `storage`, `files.read`, `share`, `clipboard.read`, `clipboard.write`, `notifications`, `navigation`, `camera`, `microphone`, `location`, `downloads`. |
| `network` | `boolean` | Yes | Whether external HTTPS requests are permitted. |
| `offline` | `boolean` | Yes | Whether core functionality works offline. |
| `icon` | `string` | No | Relative path to PNG/SVG icon inside archive. |
| `license` | `string` | Yes | SPDX license identifier (e.g. `"MIT"`, `"Apache-2.0"`). |
| `externalPackage` | `string` | No | Optional Android package ID for `"external"` type fallback. |
| `signature` | `string` | No | Optional base64 Ed25519 signature over `${id}@${version}:${sha256}`. |

## Security Rules

- No path traversal (`..`), absolute paths, drive letters, or symbolic links in ZIP entries.
- Maximum archive entry count: `500`. Maximum single file: `10 MB`. Maximum extracted size: `30 MB`.
- Injected CSS/JS assets (`injectCss` / `injectJs`) must not exceed `256 KB` each.
- `"webapp"` mini-apps automatically block custom app-switching schemes (`intent://`, `market://`, `instagram://`, `fb://`) and keep links inside `allowedHosts` within the mini-app WebView; outside HTTPS hosts open only via user-confirmed NEXORA Browser prompt.
- Packages installed from registries require SHA-256 verification before registration or launch.
