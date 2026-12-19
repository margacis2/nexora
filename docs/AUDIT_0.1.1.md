# NEXORA v0.1.1 — Audit & Baseline (Phase 0)

Generated: 2026-12-20

## Baseline Checks
- **`flutter pub get`:** Succeeded (no dependency upgrades performed).
- **`flutter analyze`:** `No issues found!` (`150.2s` cold run).
- **`flutter test --no-pub -r compact`:** `121` passed, `0` failed, `0` skipped.
- **Versions:** `pubspec.yaml` `0.1.0+1`, `minSdk = 26`, `compileSdk = 37`, `androidx.webkit:webkit:1.15.0`, `drift: ^2.35.4` (`schemaVersion = 5`, `27` tables), `flutter_riverpod: ^3.5.0`, `go_router: ^18.2.0`, `webview_flutter: ^4.14.1`, `webview_flutter_android: ^4.14.1`.

## a) File Map
- **Browser:** `lib/features/productivity/browser_screen.dart`, `lib/features/productivity/browser_services.dart`, `lib/features/productivity/browser_adblock_service.dart` (note: no social shortcut tiles currently exist in `browser_screen.dart`; home defaults to DuckDuckGo).
- **Mini-App Runtime & Recents:** `lib/features/miniapp_runtime/miniapp_runtime_screen.dart`, `lib/features/miniapp_runtime/miniapp_recents_screen.dart`, `lib/core/miniapp_runtime/miniapp_session_manager.dart`, `lib/core/miniapp_runtime/miniapp_navigation_policy.dart`, `lib/core/miniapp_runtime/miniapp_floating_control.dart`, `lib/core/miniapp_runtime/miniapp_shell_settings.dart`.
- **Installer & Manifest:** `lib/core/miniapp_installer/miniapp_installer_service.dart`, `lib/core/miniapp_installer/miniapp_manifest.dart`.
- **Local Origin Server & Bridge:** `lib/core/miniapp_runtime/miniapp_local_server.dart`, `lib/core/miniapp_runtime/miniapp_bridge_handler.dart`.
- **Permissions:** `lib/core/permissions/permission_manager.dart`, `lib/core/storage/storage_permission_service.dart`.
- **Registry & Updates:** `lib/core/miniapp_registry/miniapp_registry_service.dart`, `lib/core/updates/github_update_service.dart`, `assets/registry/apps.json`, `nexora-miniapps/`.
- **Logging & Security:** `lib/core/logging/nexora_logger.dart`, `lib/core/security/security_service.dart`.
- **Theme & Design System:** `lib/app/theme/nexora_theme.dart`, `lib/core/design/nexora_colors.dart`, `lib/core/design/nexora_shapes.dart`, `lib/core/design/nexora_motion.dart`, `lib/core/design/nexora_typography.dart`.
- **Android Native:** `android/app/src/main/kotlin/com/nexora/app/MainActivity.kt`, `android/app/src/main/kotlin/com/nexora/app/NexoraWebViewPlugin.kt`, `android/app/src/main/AndroidManifest.xml`, `android/app/build.gradle.kts`.

## b) Mini-App Launch Trace (Current)
1. User taps a mini-app in Home, Store, or Recents -> GoRouter pushes `/miniapp/:appId` (`runtime_mod.MiniAppRuntimeScreen`).
2. `_bootMiniApp()` queries `InstalledMiniApps` in Drift and parses `manifest.json` from disk (falling back to `app.manifestJson`).
3. If `type == external`, renders `_ExternalMiniAppView` with external intent launch button.
4. Otherwise checks `MiniAppSessionManager.getLiveSession(app.id)` to reuse a live `WebViewController`.
5. For local static/web/native/game apps, starts `MiniAppLocalOriginServer` on `127.0.0.1:0` with CSP + `sessionToken` and wires `NexoraBridge`. For `type == webapp`, `NexoraBridge` is **disabled** unless `exposeBridge == true`.
6. Configures Android WebView via `NexoraWebViewBridge.configureWebView` (isolated `ProfileStore` partition `nexora_app_<id>`, cookies, dark mode, hardware layer, `onRenderProcessGone`, passive touch monitor).
7. Loads saved URL from `MiniAppRecents` (if allowed) or `startUrl`, registers session in `MiniAppSessionManager` (`maxActiveSessions = 6` LRU), and mounts `WebViewWidget` inside Flutter.

## c) Why Mini-Apps Still Feel Like Embedded Web Pages
- WebViews run inside Flutter's main process (`MainActivity`) as PlatformViews rather than a dedicated Android `:web` process Activity with per-app Recents tasks (`documentLaunchMode="intoExisting"`).
- No native splash held until first paint for cold web-shell launches.
- `MiniAppSessionManager` retains up to `6` live WebViews inside the main process heap (high memory pressure under multiple heavy social apps).
- Leading `(N)` unread title badges are not parsed/exposed to Home launcher tiles.
- Existing `MiniAppPermissionCatalog` uses legacy names (`storage`, `files.read`, `clipboard.read`, `clipboard.write`, `downloads`, `media picker`) rather than the unified v2 vocabulary (`internet`, `files.pick`, `files.save`, `clipboard`, etc.).

## d) Memory Behavior
- `MiniAppSessionManager` caps live WebViews at `6` (LRU eviction on overflow, `handleTrimMemory` evicts background sessions at level >= 40/60).
- All WebViews share the main process memory footprint (plus Chromium's renderer process).

## e) Current Permission Flow
- `PermissionManager` reads/writes `MiniAppPermissions` (`appId`, `permission`, `granted`, `updatedAt`).
- No `ask|allow|deny` tri-state or `lastUsedAt` timestamp; no dedicated `Settings > Mini-apps > [app]` permission center UI.

## f) Top 10 Ranked Risks for v0.1.1
1. **Multi-process WebView crash/lifecycle bugs (`:web`):** Forgetting `WebView.setDataDirectorySuffix` before first WebView creation crashes immediately on Android 9+.
2. **Existing session loss:** Migrating `mini_app_permission_grants` or changing profile prefixes must NOT delete existing `nexora_app_*` `ProfileStore` cookies/sessions.
3. **Cross-process DB/channel sync:** `:web` Activity cannot directly access Flutter's Drift instance; it must receive validated manifest + grants via Intent extras and return changes via Intent/SharedPreferences/result.
4. **External origin bridge leakage:** Any remote `web-shell` must strictly have NO `NexoraBridge` and `allowFileAccess=false`, `allowContentAccess=false`.
5. **Manifest backward compatibility:** Old v1 manifests and the 3 bundled example apps (`focus-timer`, `password-dice`, `quick-scratchpad`) must parse and install identically.
6. **GitHub Actions script injection (Phase 7):** Untrusted issue body interpolated into `run:` shell commands would allow RCE.
7. **Theme contrast regressions (Phase 8):** Custom theme colors could make text unreadable without ≥ 4.5:1 auto-contrast adjustment.
8. **Missing Browser social tiles:** Phase 4 references social tiles on the Browser home that do not exist in `browser_screen.dart`; we must not invent fake edits to nonexistent tiles.
9. **Memory bloat on mid-range Android:** Keeping >2 warm `:web` shells could trigger LMK kills; enforce configurable cap (default 2).
10. **APK size / dependency drift:** No new dependencies or font files should be added in v0.1.1.
