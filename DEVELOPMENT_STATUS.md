# NEXORA Development Status

Updated: 2026-12-09

## Environment Snapshot
- **Flutter:** 3.50.1 (stable)
- **Dart:** 3.14.0
- **Android SDK:** 37.0 / Build-Tools 36.0.0 (`minSdk = 26`, `compileSdk = 37`, `package = com.nexora.app`)
- **Java:** 17.0.12 / Android Studio JBR 25.0.4
- **Physical device / emulator:** None attached in current environment (verified via `adb devices` and `emulator -list-avds`; verification uses `flutter analyze`, `flutter test`, and release/debug APK builds).

## Milestone Progress
- [x] **Milestone 1 — Core Foundation**
  - Core architecture, Drift SQLite DB (`21` tables + indexes), Material 3 Light/Dark themes, adaptive navigation shell, Android Keystore AES-256-GCM channel, encrypted backup/restore, Universal Search, Notification Center.
  - **Baseline Core APK Sizes:** `16.0 MB` (`armeabi-v7a`), `18.2 MB` (`arm64-v8a`), `19.4 MB` (`x86_64`), `52.5 MB` (universal).
- [x] **Milestone 2 — Mini-App Platform**
  - `.nexora` ZIP package spec & strict `MiniAppManifest` validator (reverse-DNS ID, semver, minimumHostVersion, allowlisted permissions, license).
  - `MiniAppInstallerService` with Zip Slip path-traversal protection, symlink rejection, ZIP bomb size/entry caps, SHA-256 integrity verification, Ed25519 signature verification, atomic install/update, version rollback, enable/disable, uninstall cleanup, and install logs.
  - Origin-isolated `MiniAppLocalOriginServer` (`127.0.0.1:<ephemeralPort>`), strict CSP headers (`connect-src 'self'` for offline mini-apps), hardened `AndroidWebViewController` (`setAllowFileAccess(false)`, `setMixedContentMode(MixedContentMode.neverAllow)`), narrow permission-gated `MiniAppBridgeHandler`, and official `miniapp-sdk/` (JS + TS definitions + 3 working offline example mini-apps).
- [x] **Milestone 3 — Mini-App Store & GitHub Repository**
  - `MiniAppRegistryService` fetching raw `registry/apps.json` with fallback URL, rate-limit handling, SQLite cache, and offline bundled seed support.
  - `MiniAppStoreScreen` with browse, search, category filters, details/permissions/SHA-256 sheet, local `.nexora` import, update, rollback, uninstall, and issue logging.
  - Complete `nexora-miniapps/` repository template (`registry/`, `categories/`, `apps/`, `developer/`, `.github/workflows/validate.yml`, `.github/PULL_REQUEST_TEMPLATE.md`).
  - **Verification:** `flutter analyze` (0 issues), `flutter test` (18/18 passing).
- [ ] **Milestone 4 — Basic Built-in Applications** (In Progress)
- [ ] **Milestone 5 — Media & Documents**
- [ ] **Milestone 6 — External Integrations**
- [ ] **Milestone 7 — Advanced Ecosystem**
- [ ] **Milestone 8 — Optimization & Release**
