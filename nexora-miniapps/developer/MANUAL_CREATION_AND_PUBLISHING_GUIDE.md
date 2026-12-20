<p align="center">
  <img src="assets/nexora-guide-hero.svg" alt="NEXORA Mini-App Builder's Guide" width="100%" />
</p>

<p align="center">
  <a href="#3-mastering-manifestjson"><img src="https://img.shields.io/badge/manifest-v1%20%7C%20v2-4F46E5?style=flat-square" alt="Manifest v1 | v2" /></a>
  <a href="#5-packaging-a-nexora-archive"><img src="https://img.shields.io/badge/format-.nexora%20(ZIP)-7C3AED?style=flat-square" alt=".nexora ZIP format" /></a>
  <a href="#6-sha-256-hash--updating-registryappsjson"><img src="https://img.shields.io/badge/integrity-SHA--256-06B6D4?style=flat-square" alt="SHA-256 verified" /></a>
  <a href="#8-pushing-to-margacis2nexora-miniapps"><img src="https://img.shields.io/badge/registry-nexora--miniapps-10B981?style=flat-square" alt="nexora-miniapps registry" /></a>
  <img src="https://img.shields.io/badge/host%20minSdk-API%2026%2B-1E293B?style=flat-square" alt="Android API 26+" />
</p>

> **The complete manual reference for building, customizing, packaging, validating, testing, and publishing `.nexora` mini-apps to [`margacis2/nexora-miniapps`](https://github.com/margacis2/nexora-miniapps).**
> Every rule, limit, regex, command, and workflow in this guide matches the live NEXORA codebase (`lib/core/miniapp_installer/`, `lib/features/miniapp_runtime/`, `scripts/build_miniapps.dart`, and `.github/workflows/`).

---

## Table of Contents

- [1. How NEXORA Mini-Apps Work](#1-how-nexora-mini-apps-work)
- [2. Folder Structure & Naming Conventions](#2-folder-structure--naming-conventions)
- [3. Mastering `manifest.json`](#3-mastering-manifestjson)
- [4. Building Customizations (`injectCss`, `injectJs` & SDK)](#4-building-customizations-injectcss-injectjs--sdk)
- [5. Packaging a `.nexora` Archive](#5-packaging-a-nexora-archive)
- [6. SHA-256 Hash & Updating `registry/apps.json`](#6-sha-256-hash--updating-registryappsjson)
- [7. Local Validation & CI Checks](#7-local-validation--ci-checks)
- [8. Pushing to `margacis2/nexora-miniapps`](#8-pushing-to-margacis2nexora-miniapps)
- [9. Importing, Testing & Debugging on Android](#9-importing-testing--debugging-on-android)
- [10. Troubleshooting & Pre-Publish Checklist](#10-troubleshooting--pre-publish-checklist)
- [Appendix: Copy-Paste Starter Templates](#appendix-copy-paste-starter-templates)

---

## 1. How NEXORA Mini-Apps Work

A **`.nexora` file** is a standard ZIP archive containing a validated `manifest.json` at the **archive root** plus either:

- **Bundled offline files** (`index.html`, CSS, JS, images/SVGs) served from an isolated local loopback server (`http://127.0.0.1:<ephemeral_port>`), **or**
- **A sandboxed HTTPS web-app configuration** (`type: "webapp"`) with an allowlist of domains and optional custom CSS/JS injection layers, **or**
- **A lightweight external integration** (`type: "external"`) that safely opens an Android app or browser URI.

### Package Types Comparison

| `type` | Best For | Runtime Origin | `NexoraBridge` (`window.Nexora`) | Bundled in APK? |
| :--- | :--- | :--- | :--- | :--- |
| `"static"` / `"web"` | Offline HTML/CSS/JS tools | `http://127.0.0.1:<port>` | Enabled (origin + token gated) | Only official seeds |
| `"native"` | Offline tools needing file picker, clipboard, share, notifications | `http://127.0.0.1:<port>` | Enabled (permission gated) | Only official seeds |
| `"webapp"` | Official sites (Instagram, Telegram, WhatsApp) with custom CSS/JS | Remote `https://` (`startUrl`) | **Disabled by default** (`exposeBridge: false`) | **Never** (downloaded from repo) |
| `"game"` | HTML5 / Canvas / WebGL games | `http://127.0.0.1:<port>` | Enabled (permission gated) | No |
| `"external"` | Deep links / apps incompatible with WebView | External intent / browser | Never exposed | Registry metadata only |

> [!NOTE]
> Manifest v2 also adds an optional `"kind"` field (`"package"`, `"web-shell"`, `"native"`, or `"external"`). When omitted, NEXORA derives it automatically from `"type"` (e.g. `"webapp"` → `"web-shell"`), keeping all v1 `.nexora` packages 100% compatible.

### High-Level Ecosystem Flow

```mermaid
flowchart LR
  A["Your Mini-App Folder (apps/my-app/)"] --> B["Validate manifest.json"]
  B --> C["ZIP into my-app.nexora"]
  C --> D["Compute SHA-256 & Byte Size"]
  D --> E["Update registry/apps.json"]
  E --> F["Push to margacis2/nexora-miniapps"]
  F --> G["NEXORA Store Syncs Catalog"]
  G --> H["Verify SHA-256 & Extract Safely"]
  H --> I["Run Isolated Mini-App"]
```

---

## 2. Folder Structure & Naming Conventions

Choose a short, lowercase, kebab-case **slug** (e.g. `habit-notes`, `github-reader`, `instagram`). Place your folder inside `nexora-miniapps/apps/<slug>/`.

### Option A — Offline Mini-App (`"static"`, `"web"`, `"native"`, or `"game"`)

```text
nexora-miniapps/apps/my-offline-tool/
├── manifest.json          # Required metadata, entry point, permissions
├── index.html             # Required entry HTML (includes /__nexora_sdk.js if using SDK)
├── styles.css             # Local styling (respect light/dark mode & 320px width)
├── app.js                 # Local application logic
├── assets/
│   └── icon.svg           # Square SVG or 512x512 PNG/WebP icon
├── LICENSE                # Required open-source license (MIT, Apache-2.0, etc.)
├── README.md              # Clear description & usage notes
└── CHANGELOG.md           # Recommended version history
```

### Option B — Customized WebApp (`"type": "webapp"`)

```text
nexora-miniapps/apps/my-webapp/
├── manifest.json          # HTTPS startUrl, allowedHosts, userAgent, injectCss/injectJs
├── css/
│   ├── site-tweaks.css    # Safe-area insets, banners, theme overrides (ota via cssUrl!)
│   └── site-controls.css  # Styles for any custom floating UI (use unique prefix)
├── js/
│   ├── settings.js        # Versioned localStorage preferences store
│   ├── core.js            # Auth guards, throttled MutationObserver, bus
│   ├── media.js           # Optional media/video performance tweaks
│   └── panel.js           # Optional floating button + bottom sheet UI
├── assets/
│   └── icon.svg           # App icon
├── LICENSE                # Required MIT/Apache-2.0 license for your wrapper code
├── README.md              # Plain ToS note, official site notice, update instructions
├── CHANGELOG.md           # Version-by-version notes
└── my-webapp.nexora       # Built package archive (NEVER zip this inside itself!)
```

### Option C — JSON-Only Web-Shell (`"schemaVersion": 2`, `"kind": "web-shell"`)

No custom HTML/CSS/JS required — suitable for submitting through GitHub Issue Forms:

```text
nexora-miniapps/apps/social-example/
├── manifest.json          # v2 manifest only (no executable code)
└── LICENSE                # Required license file
```

---

## 3. Mastering `manifest.json`

Every rule below is enforced by `MiniAppManifest.parseJson()` in `lib/core/miniapp_installer/miniapp_manifest.dart` and/or CI scripts.

### Complete Field Reference

| Field | Type | Required | Validation Rule / Default |
| :--- | :--- | :---: | :--- |
| `id` | `string` | Yes | Reverse-DNS: `^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$` (max 100 chars). Example: `com.yourname.mytool`. |
| `name` | `string` | Yes | 1–80 characters. Displayed on Home, Store, and Recents. |
| `version` | `string` | Yes | Strict semver: `MAJOR.MINOR.PATCH` (`^\d+\.\d+\.\d+$`). Always bump for Store updates. |
| `developer` | `string` | Yes | Author or org name (`author` is also accepted by manifest v2 schema). |
| `description` | `string` | Yes | Short summary (keep ≤ 400 chars). |
| `type` | `string` | Yes | `"web"`, `"static"`, `"native"`, `"webapp"`, `"game"`, or `"external"`. |
| `kind` | `string` | No | v2 optional: `"package"`, `"web-shell"`, `"native"`, or `"external"`. |
| `schemaVersion` | `integer` | No | `1` (default) or `2`. Setting `2` enables strict v2 validation rules. |
| `category` | `string` | No | `social`, `productivity`, `utilities`, `education`, `shopping`, `entertainment`, `development`, `web-apps`. |
| `entry` | `string` | Non-webapp | Relative path (e.g. `"index.html"`). Defaults to `startUrl` for `"webapp"`. |
| `startUrl` | `string` | WebApp | **Must start with `https://`**. Plain `http://` is rejected. |
| `allowedHosts` | `string[]` | WebApp | Non-empty list of hosts (e.g. `"example.com"`, `"*.example.com"`). |
| `userAgent` | `string` | No | `"mobile"` (default for `webapp`), `"tablet"`, `"desktop"`, or `"default"`. |
| `injectCss` | `string \| string[]` | No | Relative CSS path(s) inside `.nexora`. **Max `256 KB` (`262,144` B) per file.** |
| `injectJs` | `string \| string[]` | No | Relative JS path(s) inside `.nexora`, executed **in exact array order**. **Max `256 KB` per file.** |
| `cssVersion` | `string` | No | Tag/numeric version (e.g. `"12"` or `"1.2"`). Enables CSS-only OTA updates via `cssUrl`. |
| `bridge` / `exposeBridge` | `boolean` | No | **Must be `false`** for `webapp` / `web-shell` packages. Remote origins must not receive `NexoraBridge`. |
| `minimumHostVersion` | `string` | Yes | Minimum NEXORA APK semver (currently host is `"0.1.1"`). Use `"0.1.0"` unless using newer host APIs. |
| `permissions` | `string[]` | Yes | Array from the allowlist below (use `[]` if none needed). |
| `network` | `boolean` | Yes | `true` for online apps/webapps, `false` for fully offline tools. |
| `offline` | `boolean` | Yes | `true` if core functionality works without internet. |
| `icon` | `string` | No | Relative path to `.svg`, `.png`, or `.webp` inside the archive. |
| `license` | `string` | Yes | SPDX identifier matching your `LICENSE` file (`"MIT"`, `"Apache-2.0"`, `"BSD-3-Clause"`, etc.). |
| `theme` | `object` | No | v2 optional: `{ "accent": "#4F46E5", "icon": "assets/icon.svg" }`. |
| `memory` | `object` | No | v2 optional: `{ "keepWarm": false }`. |
| `externalLinks` | `string` | No | v2 optional: `"customTab"` (default). |
| `homepage` | `string` | No | v2 optional HTTPS homepage URL. |
| `externalPackage` | `string` | No | Optional Android package ID for `"external"` bridge fallback. |
| `signature` | `string` | No | Optional base64 Ed25519 signature over `${id}@${version}:${sha256}`. |

### Security Rules for `allowedHosts`

| Pattern | Result | Why |
| :--- | :---: | :--- |
| `"example.com"` | Allowed | Exact HTTPS host match |
| `"*.example.com"` | Allowed | Matches `example.com` and subdomains (`m.example.com`, `cdn.example.com`) |
| `"*"` or `"*.*"` | **Rejected** | Over-broad wildcard forbidden |
| `"*.com"` or `"*.net"` | **Rejected** | TLD-only wildcard forbidden |
| `"localhost"`, `"foo.local"`, `"127.0.0.1"` | **Rejected** | Loopback/local hosts blocked in v2 web-shells |
| `"bit.ly"`, `"tinyurl.com"`, `"t.co"`, etc. | **Rejected** | Known URL shorteners blocked in v2 web-shells |

> [!CAUTION]
> **`payments` is reserved and unconditionally rejected** in NEXORA v0.1.1+. Do not include `"payments"` in `permissions`.
> Also remember: `allowedHosts` is **UX scoping, not a security boundary** — real isolation comes from keeping `bridge: false`, `allowFileAccess: false`, `allowContentAccess: false`, Safe Browsing ON, and HTTPS-only URLs.

### Permissions Catalog & Risk Levels

| Permission | Risk Badge | Purpose | Scope |
| :--- | :---: | :--- | :--- |
| `internet` | Low | Connect to allowlisted HTTPS endpoints | v2 web-shell |
| `navigation` | Low | `Nexora.navigation.open()` / external HTTPS handoff | v1 / SDK |
| `share` | Low | `Nexora.share.open()` system share sheet | v1 + v2 |
| `storage` | Low | Per-app isolated SQLite KV store (`Nexora.storage.*`) | v1 / SDK |
| `files.pick` / `files.read` | Medium | Pick local photos/videos/files via user prompt | v2 / v1 |
| `files.save` / `downloads` | Medium | Save downloads from `<a download>` / DownloadManager | v2 / v1 |
| `clipboard` / `clipboard.read` / `clipboard.write` | Medium | Read or copy clipboard text | v2 / v1 |
| `notifications` | Medium | Local alerts via NEXORA Notification Center | v1 + v2 |
| `media picker` / `media_picker` | Medium | WebView image/video upload chooser | v1 webapp |
| `camera` | **High** | WebRTC camera capture prompt | v1 + v2 |
| `microphone` | **High** | WebRTC microphone capture prompt | v1 + v2 |
| `location` | **High** | HTML5 Geolocation API prompt | v1 + v2 |

### `userAgent` Modes for `"type": "webapp"`

NEXORA strips `; wv` and `Version/x.y` automatically using Chromium-matched sentinels so sites see authentic Chrome Client Hints:

- **`"mobile"`** *(default)* — Authentic Chrome Android Mobile UA (`__NEXORA_MOBILE_CHROME_MATCHED__`). Best for Instagram, Telegram Web, Bluesky, X, Reddit.
- **`"tablet"`** — Drops the `Mobile` token while staying Android Chrome (`__NEXORA_TABLET_CHROME_MATCHED__`).
- **`"desktop"`** — `X11; Linux x86_64` with host Chrome version (`__NEXORA_DESKTOP_CHROME_MATCHED__`). Required for desktop-gated clients like WhatsApp Web (`web.whatsapp.com` redirects mobile UAs to `/mobile/`).
- **`"default"`** — System WebView default UA untouched.

---

## 4. Building Customizations (`injectCss`, `injectJs` & SDK)

<p align="center">
  <img src="assets/injection-lifecycle.svg" alt="NEXORA WebApp CSS and JS Injection Lifecycle" width="100%" />
</p>

### How Injection Executes Inside `MiniAppRuntimeScreen`

```mermaid
sequenceDiagram
  participant R as MiniAppRuntimeScreen
  participant DB as Drift SQLite
  participant Reg as Remote Registry
  participant WV as Android WebView

  R->>R: Read manifest.injectCssFiles & injectJsFiles
  R->>DB: Check getMiniAppCssOverride(app.id)
  alt Override cssVersion > manifest.cssVersion
    R->>R: Append override CSS after bundled CSS
  end
  R->>WV: Set colorScheme + inject style#nexora-injected-css
  loop For each chunk in injectJs[] (exact order)
    R->>WV: controller.runJavaScript(chunks[i])
  end
  R-->>Reg: Background syncCssOverrideIfNeeded() (non-blocking)
```

Key runtime behaviors you can rely on:
1. **CSS loads first** inside a single `<style id="nexora-injected-css">` element (updated in-place on navigation, never duplicated).
2. **OTA CSS updates work automatically:** When `registry/apps.json` lists a `"cssUrl"` and a `"cssVersion"` **strictly greater** than the installed `manifest.cssVersion` (numeric/dot comparison like `"12" > "11"`), NEXORA fetches and appends the updated CSS in the background — without rebuilding the APK or `.nexora` archive!
3. **JS chunks execute sequentially** in the exact order listed in `manifest.injectJs`: put `settings.js` first, `core.js` second, feature modules next, and `panel.js` (bootstrap) last.
4. **Local offline apps** do **not** need `injectJs` — just add `<script src="/__nexora_sdk.js"></script>` in `index.html` to access `window.Nexora`.

### Golden Rules for Custom CSS & JS (Learned From Real-Device QA)

1. **Prefix every selector & ID** with a unique namespace (e.g. `.nx-my-*`, `#nx-my-fab`) so your overlay never collides with the host website's CSS.
2. **Protect auth, 2FA, and security pages:** Always add an early guard (e.g. checking `/accounts/`, `/challenge`, `/consent`, `input[type="password"]`, or `iframe[src*="recaptcha"]`) and skip DOM hiding rules there.
3. **Never store credentials or tokens** in `localStorage` or JS code. Store **UI preferences only** under a versioned key like `nexora_myapp_prefs_v1`.
4. **Do NOT make `MutationObserver` thrash scrolling:**
   - Gate callbacks behind a `scroll` passive flag (`{ passive: true, capture: true }`) and a `requestAnimationFrame` + cooldown throttle (`500–1200ms` on video-heavy feeds).
   - Ignore mutations originating from `<video>`, `<progress>`, and your own `.nx-*` elements.
5. **Avoid fighting MSE/`blob:` video players on Android WebView:**
   - Never run $O(N^2)$ `querySelectorAll('video')` inside `IntersectionObserver` callbacks.
   - Unobserve detached `<video>` nodes (`!v.isConnected`).
   - Do not force `transform: translateZ(0)` or `contain: layout style` blindly on video feeds — test real-device FPS and renderer RSS!
   - Do not poke `video.playbackRate` or attach `ratechange` listeners when the user is on normal `1x` speed.
6. **Respect the Android soft keyboard:** Listen to `window.visualViewport.addEventListener('resize', ...)` and hide floating buttons (`data-nx-kb="1"`) while typing so you never cover inputs or comment composers.
7. **Always handle safe-area insets:** Use `env(safe-area-inset-top/bottom/left/right, 0px)` and `dvh` units instead of hard-coded `100vh`.
8. **Design for re-injection safety:** If a script runs again after SPA navigation, check DOM element existence by ID and avoid piling up duplicate event listeners.
9. **Use semantic selectors only:** Prefer `[role="dialog"]`, `[aria-label*="..."]`, `a[href^="/..."]`, and `<nav>` — never obfuscated generated class names. Put fragile rules in a clearly commented `SELECTORS THAT MAY BREAK` section at the bottom of your CSS.

---

## 5. Packaging a `.nexora` Archive

<p align="center">
  <img src="assets/packaging-pipeline.svg" alt="NEXORA Packaging and Publishing Pipeline" width="100%" />
</p>

### Hard Archive Limits (Enforced by `MiniAppInstallerService`)

| Constraint | Exact Limit |
| :--- | ---: |
| Maximum files inside `.nexora` | **`500` entries** |
| Maximum single file size | **`10 MB` (`10,485,760` B)** |
| Maximum total extracted size | **`30 MB` (`31,457,280` B)** |
| Maximum `injectCss` / `injectJs` file | **`256 KB` (`262,144` B)** |
| Forbidden entry paths | `..`, leading `/`, drive letters (`C:\`), symlinks |

> [!IMPORTANT]
> **`manifest.json` MUST sit at the ROOT of the ZIP archive** (`manifest.json`, NOT `my-app/manifest.json`).
> Also **never** include a previously built `*.nexora` file inside the archive!

### Option A — Official Build Script (Recommended)

From the root of the main `nexora` repository:

```sh
# Package ONE mini-app (outputs build/miniapps/<slug>.nexora + .registry.json)
dart run scripts/build_miniapps.dart my-webapp

# Rebuild ALL examples, apps/, registry/apps.json, assets/registry/apps.json & categories/*.json
dart run scripts/build_miniapps.dart
```

For a single-package build, copy the archive back to your source folder if you host `.nexora` directly inside `nexora-miniapps/apps/<slug>/`:

```powershell
Copy-Item build\miniapps\my-webapp.nexora nexora-miniapps\apps\my-webapp\my-webapp.nexora -Force
```

> [!WARNING]
> Check `scripts/build_miniapps.dart` lines 29–46 before running the full rebuild if your app needs a specific category (e.g. `web-apps` or `social`) or `featured: true` — unregistered IDs default to `'utilities'`. Also note the full rebuild's `allCategories` list currently omits `'social'`, so keep `categories/social.json` updated manually until added there.

### Option B — Manual Packaging (No Dart Required)

#### Windows PowerShell

```powershell
$src = ".\nexora-miniapps\apps\my-webapp"
$out = ".\my-webapp.nexora"

# Stage everything EXCEPT existing .nexora files and __pycache__
$stage = New-Item -ItemType Directory -Path (Join-Path $env:TEMP "nx_stage_$(Get-Random)") -Force
Get-ChildItem -Path $src -Exclude "*.nexora","__pycache__" | Copy-Item -Destination $stage -Recurse -Force

# Compress contents (note trailing \* so manifest.json is at archive root!)
if (Test-Path $out) { Remove-Item $out -Force }
$zipTemp = "$out.zip"
Compress-Archive -Path "$stage\*" -DestinationPath $zipTemp -CompressionLevel Optimal
Move-Item $zipTemp $out -Force
Remove-Item $stage -Recurse -Force
```

#### Cross-Platform Python 3 (Cleanest — guarantees `/` forward slashes!)

```python
import os, zipfile

src = "nexora-miniapps/apps/my-webapp"
out = "nexora-miniapps/apps/my-webapp/my-webapp.nexora"

with zipfile.ZipFile(out, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    for root, dirs, files in os.walk(src):
        dirs[:] = sorted(d for d in dirs if d not in ("__pycache__", ".git"))
        for name in sorted(files):
            if name.endswith(".nexora") or name.endswith(".pyc"):
                continue
            full = os.path.join(root, name)
            rel = os.path.relpath(full, src).replace(os.sep, "/")
            zf.write(full, arcname=rel)

print(f"Packed {out} ({os.path.getsize(out)} bytes)")
```

#### macOS / Linux (`zip`)

```sh
cd nexora-miniapps/apps/my-webapp
rm -f my-webapp.nexora
zip -r my-webapp.nexora . -x "*.nexora" "*.DS_Store" "__pycache__/*" "*.pyc"
```

### Verify Archive Structure Before Moving On

```sh
python3 -m zipfile -l nexora-miniapps/apps/my-webapp/my-webapp.nexora
```

You should see `manifest.json` directly at the top level (no leading folder name!).

---

## 6. SHA-256 Hash & Updating `registry/apps.json`

NEXORA **refuses to install** any registry package whose downloaded bytes do not match the exact `sha256` listed in `registry/apps.json`.

### Compute Exact SHA-256 & Byte Size

**PowerShell (Windows):**
```powershell
$file = "nexora-miniapps\apps\my-webapp\my-webapp.nexora"
(Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
(Get-Item $file).Length
```

**Linux:**
```sh
sha256sum nexora-miniapps/apps/my-webapp/my-webapp.nexora
stat -c%s nexora-miniapps/apps/my-webapp/my-webapp.nexora
```

**macOS:**
```sh
shasum -a 256 nexora-miniapps/apps/my-webapp/my-webapp.nexora
stat -f%z nexora-miniapps/apps/my-webapp/my-webapp.nexora
```

### Add or Update Your Entry in `registry/apps.json`

```json
{
  "id": "com.yourname.mywebapp",
  "slug": "my-webapp",
  "name": "My WebApp",
  "developer": "Your Name",
  "description": "Concise one-line description of what this mini-app does.",
  "category": "web-apps",
  "type": "webapp",
  "version": "1.0.0",
  "cssVersion": "1",
  "cssUrl": "https://raw.githubusercontent.com/margacis2/nexora-miniapps/main/apps/my-webapp/css/site-tweaks.css",
  "minimumHostVersion": "0.1.0",
  "packageUrl": "https://raw.githubusercontent.com/margacis2/nexora-miniapps/main/apps/my-webapp/my-webapp.nexora",
  "sha256": "<64-char-lowercase-hex-sha256>",
  "packageSizeBytes": 12345,
  "permissions": ["camera", "downloads"],
  "network": true,
  "offline": false,
  "license": "MIT",
  "sourceRepo": "https://github.com/margacis2/nexora-miniapps/tree/main/apps/my-webapp",
  "screenshots": [],
  "featured": false,
  "addedAt": "2026-12-20T00:00:00Z"
}
```

> [!WARNING]
> **Save all JSON files as UTF-8 *without* BOM!** PowerShell 5.1's `Out-File` / `Set-Content -Encoding UTF8` inserts a hidden `\uFEFF` byte-order mark that breaks `JSON.parse()` in Node.js and strict parsers. Prefer Node.js, Python (`encoding="utf-8"`), or VS Code to edit `registry/apps.json`.

### Sync Both Registry Copies (When Editing Inside the Main `nexora` Repo)

If you want your new app visible offline inside the NEXORA APK as well as live from GitHub, update **both**:
1. `nexora-miniapps/registry/apps.json`
2. `assets/registry/apps.json`

*(NEXORA merges bundled seed entries with remote entries during sync, letting remote entries win on ID conflicts.)*

---

## 7. Local Validation & CI Checks

Before pushing anything, run the exact same checks that GitHub Actions runs!

### 1. Validate a JSON-Only Web-Shell Manifest

```sh
python3 nexora-miniapps/scripts/validate_submission.py nexora-miniapps/apps/my-webapp/manifest.json
```

Expected output: `{"valid": true, "errors": [], "warnings": []}` (exit code `0`).

### 2. Validate Registry Consistency & All `apps/*/manifest.json` (Mirrors `.github/workflows/validate.yml`)

```sh
python3 - <<'PY'
import json, os, re, zipfile

ID_RE = re.compile(r'^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$')
SEMVER_RE = re.compile(r'^\d+\.\d+\.\d+$')
ALLOWED_PERMS = {
    'storage', 'files.read', 'share', 'clipboard.read', 'clipboard.write',
    'notifications', 'navigation', 'camera', 'microphone', 'location',
    'downloads', 'media picker', 'media_picker',
    'internet', 'files.pick', 'files.save', 'clipboard',
}
BAD_WILDCARD_RE = re.compile(r'^(\*|\*\.\*|\*\.[a-z0-9-]+)$')

with open('nexora-miniapps/registry/apps.json', 'r', encoding='utf-8') as f:
    registry = json.load(f)

seen = set()
for entry in registry.get('apps', []):
    aid = entry['id']
    assert ID_RE.match(aid), f'Bad id: {aid}'
    assert aid not in seen, f'Duplicate id: {aid}'
    seen.add(aid)
    assert SEMVER_RE.match(entry['version']), f'Bad version: {aid}'
    assert len(entry.get('sha256', '')) == 64, f'Bad sha256: {aid}'
    assert entry.get('packageSizeBytes', 0) <= 10 * 1024 * 1024, f'Too large: {aid}'

for root, _, files in os.walk('nexora-miniapps/apps'):
    if 'manifest.json' in files:
        mp = os.path.join(root, 'manifest.json')
        with open(mp, 'r', encoding='utf-8') as f:
            m = json.load(f)
        assert ID_RE.match(m['id']), f'Bad manifest id: {mp}'
        assert SEMVER_RE.match(m['version']), f'Bad semver: {mp}'
        assert m['type'] in ('web', 'static', 'native', 'webapp', 'external'), f'Bad type: {mp}'
        assert os.path.exists(os.path.join(root, 'LICENSE')), f'Missing LICENSE: {root}'
        for perm in m.get('permissions', []):
            assert perm in ALLOWED_PERMS, f'Disallowed perm {perm}: {mp}'
        if m['type'] == 'webapp':
            assert m['startUrl'].startswith('https://'), f'HTTP blocked: {mp}'
            assert m.get('allowedHosts'), f'Empty allowedHosts: {mp}'
            for h in m['allowedHosts']:
                assert not BAD_WILDCARD_RE.match(h.strip().lower()), f'Bad wildcard {h}: {mp}'
print(f'OK: {len(seen)} registry entries & all manifests passed.')
PY
```

> [!NOTE]
> **Known CI Quirk:** `MiniAppManifest` supports `"type": "game"` in Flutter, while `.github/workflows/validate.yml` line 57 currently only checks `('web', 'static', 'native', 'webapp', 'external')`. If you publish a `"game"` mini-app to `nexora-miniapps`, include `'game'` in `validate.yml` in the same PR.

### 3. Syntax-Check Custom JavaScript Files (Node.js)

```sh
for f in nexora-miniapps/apps/my-webapp/js/*.js; do node --check "$f" && echo "OK: $f"; done
```

### 4. Verify With Flutter's Package Tests (Inside Main `nexora` Repo)

```sh
flutter test --no-pub test/miniapp/instagram_package_and_import_test.dart -r compact
```

---

## 8. Pushing to `margacis2/nexora-miniapps`

Pick the publishing path that matches your role and app type:

```mermaid
flowchart TD
  Start["Ready to Publish"] --> Q1{"Are you a repo maintainer?"}
  Q1 -- "Yes" --> P1["Path A: Direct Sync & Push to main"]
  Q1 -- "No (Contributor)" --> Q2{"Does your app include HTML/CSS/JS?"}
  Q2 -- "Yes (Code package)" --> P2["Path B: Fork + Pull Request"]
  Q2 -- "No (JSON web-shell only)" --> P3["Path C: GitHub Issue Form (submit-miniapp.yml)"]
  P1 --> CI["validate.yml Runs Automatically"]
  P2 --> CI
  P3 --> Intake["intake.yml Runs validate_submission.py"]
  Intake --> Review["Maintainer Reviews (never auto-merges)"]
  CI --> Live["Live in NEXORA Mini-App Store"]
```

### Path A — Maintainer Direct Push (Syncing From Main `nexora` Repo)

Because `nexora-miniapps/` lives as a folder inside the main `nexora` repository, push changes to **both** GitHub repositories cleanly without mixing their git histories:

**Step 1 — Commit & push main `nexora` repo:**
```sh
git add -A
git commit -m "Add/update <app-name> v1.0.0 mini-app"
git push origin master
```

**Step 2 — Push `nexora-miniapps/` to `https://github.com/margacis2/nexora-miniapps.git` (`main`):**

*Windows PowerShell:*
```powershell
$tmp = Join-Path $env:TEMP "nexora-miniapps-push"
if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
git clone --depth 1 https://github.com/margacis2/nexora-miniapps.git $tmp

# Mirror files WITHOUT .git, __pycache__, or *.pyc
robocopy ".\nexora-miniapps" $tmp /E /XD .git __pycache__ /XF *.pyc /NFL /NDL /NJH /NJS | Out-Null

git -C $tmp config user.name  (git config user.name)
git -C $tmp config user.email (git config user.email)
git -C $tmp status -s
git -C $tmp add -A
git -C $tmp commit -m "Publish <app-name> v1.0.0"
git -C $tmp push origin main
```

*macOS / Linux:*
```sh
TMP=$(mktemp -d)
git clone --depth 1 https://github.com/margacis2/nexora-miniapps.git "$TMP"
rsync -a --exclude='.git' --exclude='__pycache__' --exclude='*.pyc' ./nexora-miniapps/ "$TMP/"
cd "$TMP"
git status -s
git add -A
git commit -m "Publish <app-name> v1.0.0"
git push origin main
```

> [!TIP]
> Always run `git status -s` before committing! Exclude `__pycache__/` and `*.pyc` (created when running `validate_submission.py`) so compiled Python bytecode is never pushed.

### Path B — Community Pull Request (Apps With Code)

1. Fork `https://github.com/margacis2/nexora-miniapps`.
2. Create a branch: `git checkout -b add-my-webapp`.
3. Add your folder at `apps/<slug>/` with `manifest.json`, `LICENSE`, `README.md`, source files, and `<slug>.nexora`.
4. Add your entry to `registry/apps.json` (verified `sha256` and exact `packageSizeBytes`).
5. Push your fork and open a Pull Request against `main`.
6. `.github/workflows/validate.yml` validates everything automatically before maintainer review.

### Path C — JSON-Only Web-Shell (GitHub Issue Form)

1. Either tap **Create Mini-App → Share to Community Registry** inside NEXORA (with the `customMiniApps` feature flag enabled), **or** open a new issue using the **Submit Web-Shell Mini-App** template (`.github/ISSUE_TEMPLATE/submit-miniapp.yml`).
2. Paste a fenced ```` ```json ```` block containing your v2 `web-shell` manifest.
3. `.github/workflows/intake.yml` safely validates the JSON via `actions/github-script@v7` + `scripts/validate_submission.py` (**zero shell interpolation** of issue body text), labels valid entries `community-unverified` + `needs-permission-review`, and waits for maintainer review (nothing ever auto-merges).

---

## 9. Importing, Testing & Debugging on Android

### Fast Local Test Without Pushing to GitHub

1. Push your `.nexora` file to your phone over USB debugging:
   ```sh
   adb push nexora-miniapps/apps/my-webapp/my-webapp.nexora /sdcard/Download/my-webapp-1.0.0.nexora
   ```
2. On Android, open **NEXORA → Mini-App Store → Import** (or **Settings → Import Mini-App (.nexora)**) and pick `Download/my-webapp-1.0.0.nexora`.
3. Review the **permission summary** and **unsigned/unverified source warning**, then tap **Install**.

### Testing Live Updates From GitHub

1. Push your bumped `version` + new `sha256` + `packageUrl` to `margacis2/nexora-miniapps` (`main`).
2. Open **Mini-App Store** and pull-to-refresh (or tap the sync icon).
   - *Note:* `raw.githubusercontent.com` CDN can cache old files for **1–5 minutes** after a push.
3. Tap **Update** on your mini-app. Your existing WebView login session (`ProfileStore` cookies) stays completely intact.

> [!IMPORTANT]
> **Critical Runtime Gotcha — Stale In-Memory Sessions After Updating JS:**
> `MiniAppSessionManager` keeps live mini-app WebViews warm in memory so switching via Recents never loses scroll position. If you **update a `webapp` mini-app** while its old version is still open in Recents, close the session from **Recents** or **force-stop/reopen NEXORA once** so the updated `injectJs[]` files run in a clean JavaScript context (without old closures or stale `ratechange` listeners). Your login cookies remain safely persisted.

### Built-In Diagnostics (`MiniAppWebViewDebugScreen`)

Inside a running `webapp` mini-app, tap the shield/debug option to inspect:
- Cookie count for the mini-app's domain (`ProfileStore` isolation check)
- Third-party cookie state
- Active Chrome User-Agent (verify no `; wv` or `Version/4.0` token)
- Live injection probe status (e.g. `css=8432B, jsChunks=8, fab=true`)

---

## 10. Troubleshooting & Pre-Publish Checklist

### Common Errors & Exact Fixes

| Error / Symptom | Root Cause | Exact Fix |
| :--- | :--- | :--- |
| `SHA-256 mismatch` | `.nexora` was rebuilt without updating `apps.json` | Recompute SHA-256 & `packageSizeBytes` and update both `registry/apps.json` files. |
| `manifest.json missing` on import | Outer folder got zipped (`my-app/manifest.json`) | Zip the **contents** of the folder so `manifest.json` is at the archive root. |
| `Unexpected token '﻿'` in Node.js | File saved as UTF-8 **with BOM** | Re-save as UTF-8 **without BOM** (`encoding="utf-8"` in Python or VS Code). |
| New JS/UI missing after updating | Old WebView session still warm in `MiniAppSessionManager` | Swipe the mini-app away in **Recents** or restart NEXORA once. |
| `Disallowed wildcard "*"` | Broad wildcard in `allowedHosts` | List exact domains or `*.example.com` subdomains only. |
| `payments is reserved` | `"payments"` listed in `permissions` | Remove `"payments"`; reserved in v0.1.1+. |
| `bridge must be false` | `"bridge": true` on `webapp` | Set `"bridge": false` and `"exposeBridge": false`. |
| OTA CSS update not applying | `cssVersion` in `apps.json` ≤ installed `cssVersion` | Bump `cssVersion` to a strictly higher numeric/dot string (e.g. `"12"` → `"13"`). |
| `5+ Reels` lag/stalls in WebView | Observer $O(N^2)$ loop or retained `<video>` nodes | Throttle `MutationObserver` on video feeds, unobserve detached nodes, avoid fighting `preload` / `1x` speed. |
| File picker only shows `.zip` | Android file manager MIME filtering | Use NEXORA's **Mini-App Store → Import** button (which picks `.nexora` directly). |

### Pre-Publish Checklist

- [ ] `manifest.json` sits at archive **root** (no nested folder, no `.nexora` inside itself).
- [ ] `id` matches `^[a-z][a-z0-9_]*(\.[a-z0-9_]+)+$` and is unique in `registry/apps.json`.
- [ ] `version` bumped (`MAJOR.MINOR.PATCH`); `cssVersion` bumped if CSS changed.
- [ ] `LICENSE` file present and matches `manifest.license`.
- [ ] `README.md` documents what the app does (and plain ToS / unofficial notice for third-party webapps).
- [ ] Every `injectCss` / `injectJs` file is **≤ `256 KB`**, UTF-8 without BOM, and passes `node --check`.
- [ ] Zero credentials, API keys, trackers, ads, or obfuscated payloads.
- [ ] `bridge: false` and `exposeBridge: false` for all `webapp` / `web-shell` packages.
- [ ] Tested on Android at `320px+` width, dark & light mode, keyboard open, and back navigation.
- [ ] `sha256` & `packageSizeBytes` match the exact pushed `.nexora` file byte-for-byte.
- [ ] `validate.yml` checks pass locally; no `__pycache__/` or `.pyc` staged in git.

---

## Appendix: Copy-Paste Starter Templates

<details>
<summary><b>Template 1: Offline Native-Integrated Mini-App (<code>manifest.json</code> + <code>index.html</code>)</b></summary>

```json
{
  "id": "com.yourname.quickcounter",
  "name": "Quick Counter",
  "version": "1.0.0",
  "developer": "Your Name",
  "description": "Offline tap counter saved privately inside NEXORA.",
  "type": "native",
  "entry": "index.html",
  "minimumHostVersion": "0.1.0",
  "permissions": ["storage"],
  "network": false,
  "offline": true,
  "icon": "assets/icon.svg",
  "license": "MIT"
}
```

```html
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover" />
  <title>Quick Counter</title>
  <script src="/__nexora_sdk.js"></script>
</head>
<body>
  <h1 id="count">0</h1>
  <button id="inc">+1</button>
  <script>
    (async () => {
      const el = document.getElementById('count');
      let n = parseInt((await Nexora.storage.get('count')) || '0', 10);
      el.textContent = n;
      document.getElementById('inc').onclick = async () => {
        n += 1;
        el.textContent = n;
        await Nexora.storage.set('count', String(n));
      };
    })();
  </script>
</body>
</html>
```

</details>

<details>
<summary><b>Template 2: Customized WebApp Package (<code>type: "webapp"</code>)</b></summary>

```json
{
  "id": "com.yourname.customweb",
  "name": "Example Web",
  "version": "1.0.0",
  "cssVersion": "1",
  "developer": "Your Name",
  "description": "Official Example mobile web experience with safe-area and theme tweaks.",
  "type": "webapp",
  "startUrl": "https://example.com/",
  "allowedHosts": [
    "example.com",
    "*.example.com"
  ],
  "userAgent": "mobile",
  "injectCss": [
    "css/site-tweaks.css",
    "css/site-controls.css"
  ],
  "injectJs": [
    "js/settings.js",
    "js/core.js",
    "js/panel.js"
  ],
  "bridge": false,
  "exposeBridge": false,
  "minimumHostVersion": "0.1.0",
  "permissions": ["notifications", "downloads"],
  "network": true,
  "offline": false,
  "icon": "assets/icon.svg",
  "license": "MIT"
}
```

</details>

<details>
<summary><b>Template 3: JSON-Only Community Web-Shell (<code>schemaVersion: 2</code>)</b></summary>

```json
{
  "schemaVersion": 2,
  "id": "community.example.reader",
  "name": "Example Reader",
  "version": "1.0.0",
  "developer": "Your GitHub Handle",
  "description": "Official Example site in an isolated NEXORA web-shell.",
  "type": "webapp",
  "kind": "web-shell",
  "category": "utilities",
  "startUrl": "https://example.org/",
  "allowedHosts": ["example.org", "*.example.org"],
  "externalLinks": "customTab",
  "userAgent": "mobile",
  "permissions": ["internet"],
  "theme": { "accent": "#4F46E5" },
  "memory": { "keepWarm": false },
  "homepage": "https://example.org/",
  "bridge": false,
  "exposeBridge": false,
  "minimumHostVersion": "0.1.1",
  "license": "MIT"
}
```

</details>

---

<p align="center">
  <sub>Built for the <b>NEXORA</b> ecosystem · <a href="PACKAGE_FORMAT.md">PACKAGE_FORMAT.md</a> · <a href="SDK.md">SDK.md</a> · <a href="API_REFERENCE.md">API_REFERENCE.md</a> · <a href="SUBMITTING.md">SUBMITTING.md</a></sub>
</p>
