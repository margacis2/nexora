# NEXORA Mini-App Package Format (`.nexora`)

A `.nexora` package is a standard ZIP archive containing a verified `manifest.json` at the archive root and static web assets or external integration metadata.

## Required Structure

```text
my-mini-app.nexora (ZIP archive)
├── manifest.json       # Required metadata & permission declarations
├── index.html          # Required for type "web" and "native"
├── styles.css          # Recommended stylesheet
├── app.js              # Recommended application script
├── LICENSE             # Required open-source license file
├── README.md           # Recommended documentation
└── assets/             # Optional images/icons/offline static files
```

## `manifest.json` Schema

| Field | Type | Required | Description |
|---|---|---|---|
| `id` | `string` | Yes | Reverse-DNS identifier (`^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$`). |
| `name` | `string` | Yes | Display name (1–80 characters). |
| `version` | `string` | Yes | Semantic version (`MAJOR.MINOR.PATCH`). |
| `developer` | `string` | Yes | Author or organization name. |
| `description` | `string` | Yes | Concise summary (1–500 characters). |
| `type` | `string` | Yes | `"web"`, `"native"`, or `"external"`. |
| `entry` | `string` | Yes | Relative asset path (e.g. `index.html`) or external URL/URI for `"external"`. |
| `minimumHostVersion` | `string` | Yes | Minimum NEXORA host semver (e.g. `"0.1.0"`). |
| `permissions` | `string[]` | Yes | Allowlisted bridge permissions requested by this mini-app. |
| `network` | `boolean` | Yes | Whether external HTTPS requests are needed. |
| `offline` | `boolean` | Yes | Whether core functionality works offline. |
| `icon` | `string` | No | Relative path to PNG/SVG icon inside archive. |
| `license` | `string` | Yes | SPDX license identifier (e.g. `"MIT"`, `"Apache-2.0"`). |
| `externalPackage` | `string` | No | Optional Android package ID for `"external"` type fallback. |
| `signature` | `string` | No | Optional base64 Ed25519 signature over canonical package digest. |

## Security Rules

- No path traversal (`..`), absolute paths, drive letters, or symbolic links in ZIP entries.
- Maximum archive entry count: `500`. Maximum single file: `10 MB`. Maximum extracted size: `30 MB`.
- Packages installed from registries require SHA-256 verification before registration or launch.
